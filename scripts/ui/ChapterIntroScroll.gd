class_name ChapterIntroScroll
extends Control

## Reusable chapter intro player. The content path and normal duration are
## data-driven; this scene owns only presentation, timing, and input policy.

signal finished(result: String)

enum PlaybackState { PREPARING, PLAYING, PAUSED, FINISHING, FINISHED_WAITING_INPUT, EXITING }
enum IntroMode { FIRST_ENTRY, DEBUG_PREVIEW, REPLAY, DEBUG_SESSION }

const STORY_CONFIG_PATH := "res://data/chapter_story_comics.json"
const PREPARE_DURATION := 0.3
const CONTROLS_FADE_DURATION := 0.4
const NORMAL_SPEED := 1.0
const NORMAL_SCROLL_DURATION := 16.0

@export var chapter_id := "chapter1"
@export var intro_mode: IntroMode = IntroMode.FIRST_ENTRY
@export var test_override_image_path := ""
@export var test_override_normal_duration := -1.0

@onready var comic_viewport: Control = $ComicViewport
@onready var comic_texture: TextureRect = $ComicViewport/ComicTexture
@onready var controls: Control = $Controls
@onready var pause_button: Button = $Controls/PauseButton
@onready var speed_button: Button = $Controls/SpeedButton
@onready var skip_button: Button = $Controls/SkipButton
@onready var continue_hint: Label = $ContinueHint

var playback_state: PlaybackState = PlaybackState.PREPARING
var _config: Dictionary = {}
var _normal_duration := NORMAL_SCROLL_DURATION
var _speed_multiplier := 1.0
var _prepare_remaining := PREPARE_DURATION
var _elapsed := 0.0
var _scroll_position := 0.0
var _scroll_distance := 0.0
var _exit_requested := false
var _controls_faded := false


func _ready() -> void:
	pause_button.pressed.connect(_on_pause_pressed)
	speed_button.pressed.connect(_on_speed_pressed)
	skip_button.pressed.connect(_on_skip_pressed)
	_load_story_config()
	_layout_comic(false)
	_update_controls()
	set_process(true)


func configure(requested_chapter_id: String, requested_mode: IntroMode) -> void:
	chapter_id = requested_chapter_id
	intro_mode = requested_mode


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_layout_comic(true)


func _process(delta: float) -> void:
	if playback_state == PlaybackState.PREPARING:
		_prepare_remaining -= delta
		if _prepare_remaining <= 0.0:
			if _scroll_distance <= 0.0:
				_finish_playback()
			else:
				playback_state = PlaybackState.PLAYING
				print("[ChapterIntroScroll] PLAYING chapter=%s duration=%.2f" % [chapter_id, _normal_duration])
		return
	if playback_state != PlaybackState.PLAYING:
		return
	if _scroll_distance <= 0.0:
		_finish_playback()
		return
	_elapsed += delta * _speed_multiplier
	var progress := clampf(_elapsed / maxf(_normal_duration, 0.01), 0.0, 1.0)
	_set_scroll_position(_scroll_distance * progress)
	if progress >= 1.0:
		_finish_playback()


func _input(event: InputEvent) -> void:
	if playback_state != PlaybackState.FINISHED_WAITING_INPUT or _exit_requested:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_request_exit("finished_keyboard")
	elif event is InputEventMouseButton and event.pressed:
		_request_exit("finished_mouse")


func _load_story_config() -> void:
	var file := FileAccess.open(STORY_CONFIG_PATH, FileAccess.READ)
	if file != null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if typeof(parsed) == TYPE_DICTIONARY:
			var chapters: Dictionary = (parsed as Dictionary).get("chapters", {}) as Dictionary
			_config = chapters.get(chapter_id, {}) as Dictionary
	var image_path := test_override_image_path
	if image_path.is_empty():
		image_path = String(_config.get("image", ""))
	if image_path.is_empty():
		push_error("[ChapterIntroScroll] missing comic image chapter=%s" % chapter_id)
	else:
		comic_texture.texture = load(image_path) as Texture2D
	_normal_duration = test_override_normal_duration if test_override_normal_duration > 0.0 else float(_config.get("normal_duration", NORMAL_SCROLL_DURATION))
	_normal_duration = maxf(_normal_duration, 0.01)


func _layout_comic(preserve_progress: bool) -> void:
	if comic_texture == null or comic_texture.texture == null or comic_viewport == null:
		return
	var viewport_size := comic_viewport.size
	var texture_size := comic_texture.texture.get_size()
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0 or texture_size.x <= 0.0:
		return
	var old_progress := _scroll_position / _scroll_distance if _scroll_distance > 0.0 else 0.0
	var display_height := texture_size.y * viewport_size.x / texture_size.x
	comic_texture.position = Vector2(0.0, 0.0)
	comic_texture.size = Vector2(viewport_size.x, display_height)
	_scroll_distance = maxf(0.0, display_height - viewport_size.y)
	_scroll_position = _scroll_distance * old_progress if preserve_progress else 0.0
	_set_scroll_position(_scroll_position)


func _set_scroll_position(value: float) -> void:
	_scroll_position = clampf(value, 0.0, _scroll_distance)
	if comic_texture != null:
		comic_texture.position.y = -_scroll_position


func _on_pause_pressed() -> void:
	if playback_state == PlaybackState.PLAYING:
		playback_state = PlaybackState.PAUSED
		print("[ChapterIntroScroll] PAUSED chapter=%s" % chapter_id)
	elif playback_state == PlaybackState.PAUSED:
		playback_state = PlaybackState.PLAYING
		print("[ChapterIntroScroll] RESUMED chapter=%s" % chapter_id)
	_update_controls()


func _on_speed_pressed() -> void:
	if playback_state == PlaybackState.FINISHING or playback_state == PlaybackState.FINISHED_WAITING_INPUT:
		return
	_speed_multiplier = 2.0 if is_equal_approx(_speed_multiplier, 1.0) else 1.0
	_speed_multiplier = clampf(_speed_multiplier, 1.0, 2.0)
	speed_button.text = "速度 %s×" % ("2" if is_equal_approx(_speed_multiplier, 2.0) else "1")


func _on_skip_pressed() -> void:
	if playback_state in [PlaybackState.PREPARING, PlaybackState.PLAYING, PlaybackState.PAUSED]:
		_request_exit("skip")


func _finish_playback() -> void:
	if playback_state in [PlaybackState.FINISHING, PlaybackState.FINISHED_WAITING_INPUT, PlaybackState.EXITING]:
		return
	_set_scroll_position(_scroll_distance)
	playback_state = PlaybackState.FINISHING
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_button.disabled = true
	speed_button.disabled = true
	skip_button.disabled = true
	var tween := create_tween()
	tween.tween_property(controls, "modulate:a", 0.0, CONTROLS_FADE_DURATION)
	tween.finished.connect(_on_controls_faded)
	print("[ChapterIntroScroll] FINISHING chapter=%s fade=%.2f" % [chapter_id, CONTROLS_FADE_DURATION])


func _on_controls_faded() -> void:
	controls.visible = false
	_controls_faded = true
	continue_hint.visible = true
	playback_state = PlaybackState.FINISHED_WAITING_INPUT
	if intro_mode == IntroMode.REPLAY:
		print("[CHAPTER_INTRO_REPLAY] END_REACHED chapter=%s" % chapter_id)
	elif intro_mode == IntroMode.DEBUG_PREVIEW:
		print("[CHAPTER_INTRO] mode=DEBUG_PREVIEW chapter=%s event=END_REACHED" % chapter_id)
	elif intro_mode == IntroMode.DEBUG_SESSION:
		print("[CHAPTER_INTRO] mode=DEBUG_SESSION chapter=%s event=END_REACHED" % chapter_id)
	print("[ChapterIntroScroll] FINISHED_WAITING_INPUT chapter=%s controls_disabled=true" % chapter_id)


func _request_exit(reason: String) -> void:
	if _exit_requested or playback_state == PlaybackState.EXITING:
		return
	if intro_mode == IntroMode.FIRST_ENTRY:
		var progress := get_node_or_null("/root/ChapterProgress")
		if progress == null or not progress.has_method("mark_chapter_intro_seen") or not bool(progress.call("mark_chapter_intro_seen", chapter_id)):
			push_error("[ChapterIntroScroll] cannot leave before intro_seen save succeeds reason=%s" % reason)
			return
		_mark_session_intro_seen()
	elif intro_mode == IntroMode.DEBUG_SESSION:
		_mark_session_intro_seen()
	_exit_requested = true
	playback_state = PlaybackState.EXITING
	if intro_mode == IntroMode.REPLAY:
		if reason == "skip":
			print("[CHAPTER_INTRO_REPLAY] SKIP chapter=%s" % chapter_id)
	elif intro_mode == IntroMode.DEBUG_PREVIEW:
		print("[CHAPTER_INTRO] mode=DEBUG_PREVIEW chapter=%s reason=%s save=SKIPPED" % [chapter_id, reason])
	elif intro_mode == IntroMode.DEBUG_SESSION:
		print("[CHAPTER_INTRO] mode=DEBUG_SESSION chapter=%s reason=%s save=SKIPPED" % [chapter_id, reason])
	else:
		print("[ChapterIntroScroll] EXITING chapter=%s reason=%s mode=FIRST_ENTRY" % [chapter_id, reason])
	finished.emit(reason)


func _mark_session_intro_seen() -> void:
	var battle_context := get_node_or_null("/root/BattleContext")
	if battle_context != null and battle_context.has_method("mark_chapter_intro_seen_this_session"):
		battle_context.call("mark_chapter_intro_seen_this_session", chapter_id)


func _update_controls() -> void:
	if pause_button == null:
		return
	pause_button.text = "继续" if playback_state == PlaybackState.PAUSED else "暂停"
	speed_button.text = "速度 %s×" % ("2" if is_equal_approx(_speed_multiplier, 2.0) else "1")


func get_state_name() -> String:
	return PlaybackState.keys()[playback_state]


func get_scroll_position() -> float:
	return _scroll_position


func get_scroll_distance() -> float:
	return _scroll_distance


func get_normal_duration() -> float:
	return _normal_duration


func get_speed_multiplier() -> float:
	return _speed_multiplier


func are_controls_disabled() -> bool:
	return pause_button.disabled and speed_button.disabled and skip_button.disabled
