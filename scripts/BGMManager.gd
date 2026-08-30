extends Node

## Persistent owner for all background music. Scene scripts request a mode;
## this node keeps exactly one player alive across scene changes.

signal music_volume_changed(percent: int)

const MUSIC_BUS := "Music"
const SETTINGS_PATH := "user://settings.cfg"
const SETTINGS_SECTION := "audio"
const SETTINGS_KEY := "music_volume_percent"
const DEFAULT_VOLUME_PERCENT := 70
const BATTLE_TRACK_GAP_SECONDS := 3.0
const BGM_FADE_SECONDS := 1.0

const TITLE_TRACK := "res://bgm/Title.mp3"
const CHAPTER1_TRACK := "res://bgm/Jungle Frontier.mp3"
const BATTLE_TRACKS := [
	"res://bgm/Strategic March 1 episode.mp3",
	"res://bgm/Strategic March 2 episode.mp3",
]

var player: AudioStreamPlayer
var gap_timer: Timer
var current_track_path := ""
var playback_mode := ""
var battle_track_index := 0
var music_volume_percent := DEFAULT_VOLUME_PERCENT
var _switch_serial := 0
var _settings := ConfigFile.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	_ensure_music_bus()
	player = AudioStreamPlayer.new()
	player.name = "BGMPlayer"
	player.bus = MUSIC_BUS
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(player)
	player.finished.connect(_on_player_finished)
	gap_timer = Timer.new()
	gap_timer.name = "BattleTrackGapTimer"
	gap_timer.one_shot = true
	gap_timer.process_mode = Node.PROCESS_MODE_ALWAYS
	gap_timer.timeout.connect(_on_battle_gap_finished)
	add_child(gap_timer)
	_apply_music_volume()


func play_title_music() -> void:
	playback_mode = "title"
	_play_single_track(TITLE_TRACK)


func play_chapter1_music() -> void:
	playback_mode = "chapter1"
	_play_single_track(CHAPTER1_TRACK)


func play_battle_music() -> void:
	playback_mode = "battle"
	battle_track_index = 0
	_stop_gap_timer()
	_switch_to_track(String(BATTLE_TRACKS[battle_track_index]), true)


func stop_music() -> void:
	_switch_serial += 1
	_stop_gap_timer()
	playback_mode = ""
	current_track_path = ""
	if player != null and is_instance_valid(player):
		player.stop()


func set_music_volume(percent: int) -> void:
	music_volume_percent = clampi(percent, 0, 100)
	_apply_music_volume()
	_save_settings()
	music_volume_changed.emit(music_volume_percent)


func get_music_volume_percent() -> int:
	return music_volume_percent


func get_current_track_path() -> String:
	return current_track_path


func get_playback_mode() -> String:
	return playback_mode


func get_battle_track_index() -> int:
	return battle_track_index


func _play_single_track(path: String) -> void:
	_stop_gap_timer()
	_switch_to_track(path, false)


func _switch_to_track(path: String, force_restart: bool) -> void:
	if player == null or not is_instance_valid(player):
		return
	if not ResourceLoader.exists(path):
		push_error("BGM_TRACK_MISSING path=%s" % path)
		return
	if not force_restart and current_track_path == path and player.playing:
		return
	_switch_serial += 1
	var serial := _switch_serial
	if player.playing:
		await _fade_player_to(-80.0, BGM_FADE_SECONDS)
		if serial != _switch_serial:
			return
	player.stop()
	var stream := load(path) as AudioStream
	if stream == null:
		push_error("BGM_TRACK_LOAD_FAILED path=%s" % path)
		return
	player.stream = stream
	player.volume_db = -80.0
	current_track_path = path
	player.play()
	await _fade_player_to(0.0, BGM_FADE_SECONDS)
	if serial == _switch_serial:
		print("BGM_STARTED mode=%s track=%s index=%d" % [playback_mode, current_track_path, battle_track_index])


func _fade_player_to(target_db: float, duration: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	if duration <= 0.0:
		player.volume_db = target_db
		return
	var tween := create_tween()
	tween.tween_property(player, "volume_db", target_db, duration)
	await tween.finished


func _on_player_finished() -> void:
	if playback_mode == "battle":
		_stop_gap_timer()
		gap_timer.start(BATTLE_TRACK_GAP_SECONDS)
		print("BGM_TRACK_GAP mode=battle seconds=%.1f next_index=%d" % [BATTLE_TRACK_GAP_SECONDS, (battle_track_index + 1) % BATTLE_TRACKS.size()])
	else:
		player.play()


func _on_battle_gap_finished() -> void:
	if playback_mode != "battle":
		return
	battle_track_index = (battle_track_index + 1) % BATTLE_TRACKS.size()
	_switch_to_track(String(BATTLE_TRACKS[battle_track_index]), true)


func _stop_gap_timer() -> void:
	if gap_timer != null and is_instance_valid(gap_timer):
		gap_timer.stop()


func _ensure_music_bus() -> void:
	var bus_index := AudioServer.get_bus_index(MUSIC_BUS)
	if bus_index < 0:
		AudioServer.add_bus()
		bus_index = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(bus_index, MUSIC_BUS)
	AudioServer.set_bus_send(bus_index, "Master")


func _apply_music_volume() -> void:
	var bus_index := AudioServer.get_bus_index(MUSIC_BUS)
	if bus_index < 0:
		_ensure_music_bus()
		bus_index = AudioServer.get_bus_index(MUSIC_BUS)
	if bus_index < 0:
		return
	if music_volume_percent <= 0:
		AudioServer.set_bus_mute(bus_index, true)
		AudioServer.set_bus_volume_db(bus_index, -80.0)
	else:
		AudioServer.set_bus_mute(bus_index, false)
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(float(music_volume_percent) / 100.0))


func _load_settings() -> void:
	if _settings.load(SETTINGS_PATH) != OK:
		music_volume_percent = DEFAULT_VOLUME_PERCENT
		return
	music_volume_percent = clampi(int(_settings.get_value(SETTINGS_SECTION, SETTINGS_KEY, DEFAULT_VOLUME_PERCENT)), 0, 100)


func _save_settings() -> void:
	_settings.set_value(SETTINGS_SECTION, SETTINGS_KEY, music_volume_percent)
	var error := _settings.save(SETTINGS_PATH)
	if error != OK:
		push_warning("BGM_SETTINGS_SAVE_FAILED error=%d" % error)
