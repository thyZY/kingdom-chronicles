extends Control

@onready var tutorial_card = %TutorialCard
@onready var chapter1_open_button: Button = get_node_or_null("ScrollContainer/HBoxContainer/Chapter1Card/Chapter1OpenButton") as Button
@onready var back_button = %BackButton

var chapter_progress: Node = null
var active_battle_resume_button: Button = null
var _chapter_intro_active := false
var _debug_intro_policy := false


func _ready():
	tutorial_card.gui_input.connect(_on_tutorial_card_gui_input)
	if chapter1_open_button != null and not chapter1_open_button.pressed.is_connected(_on_chapter1_open_button_pressed):
		chapter1_open_button.pressed.connect(_on_chapter1_open_button_pressed)
	back_button.pressed.connect(_on_back_button_pressed)
	chapter_progress = get_node_or_null("/root/ChapterProgress")
	var battle_context := get_node_or_null("/root/BattleContext")
	var campaign_session := true
	if battle_context != null and battle_context.has_method("is_campaign_session"):
		campaign_session = bool(battle_context.call("is_campaign_session"))
		if not campaign_session and battle_context.has_method("begin_campaign_navigation"):
			# ChapterSelect is campaign UI even when launched directly with F6.
			# Direct Chapter1Map/DebugStageLauncher launches remain isolated DEBUG_STAGE sessions.
			battle_context.call("begin_campaign_navigation")
			campaign_session = true
	_debug_intro_policy = OS.is_debug_build()
	print("[ChapterIntroPolicy] debug_build=%s launch_context=%s policy=%s" % [str(_debug_intro_policy), _launch_context_name(battle_context), "DEBUG_SESSION" if _debug_intro_policy else "PERMANENT"])
	if battle_context != null and not campaign_session:
		print("[ChapterSelect] campaign navigation unavailable; keeping current context")
	elif battle_context != null and battle_context.has_method("is_campaign_session"):
		print("[ChapterSelect] campaign navigation active context=%s" % _launch_context_name(battle_context))
	if chapter_progress != null and chapter_progress.has_method("reload_from_disk"):
		chapter_progress.call("reload_from_disk", campaign_session)
	if chapter_progress != null and chapter_progress.has_signal("progress_changed"):
		chapter_progress.progress_changed.connect(_refresh_active_battle_resume_button)
	_create_active_battle_resume_button()
	_refresh_active_battle_resume_button()


func _on_tutorial_card_gui_input(event: InputEvent):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_tree().change_scene_to_file("res://scenes/TutorialMap.tscn")


func _on_chapter1_open_button_pressed() -> void:
	if _chapter_intro_active:
		return
	var battle_context := get_node_or_null("/root/BattleContext")
	var session_seen := battle_context != null and battle_context.has_method("has_seen_chapter_intro_this_session") and bool(battle_context.call("has_seen_chapter_intro_this_session", "chapter1"))
	var permanent_seen := chapter_progress != null and chapter_progress.has_method("has_seen_chapter_intro") and bool(chapter_progress.call("has_seen_chapter_intro", "chapter1"))
	print("[ChapterIntroPolicy] debug_build=%s launch_context=%s session_intro_seen=%s permanent_intro_seen=%s intro_policy=%s decision=%s" % [str(_debug_intro_policy), _launch_context_name(battle_context), str(session_seen), str(permanent_seen), "DEBUG_SESSION" if _debug_intro_policy else "PERMANENT", "SKIP" if ((_debug_intro_policy and session_seen) or (not _debug_intro_policy and permanent_seen)) else "PLAY"])
	if _debug_intro_policy:
		if session_seen:
			get_tree().change_scene_to_file("res://scenes/Chapter1Map.tscn")
			return
		_show_chapter1_intro(ChapterIntroScroll.IntroMode.DEBUG_SESSION)
		return
	if permanent_seen:
		get_tree().change_scene_to_file("res://scenes/Chapter1Map.tscn")
		return
	_show_chapter1_intro(ChapterIntroScroll.IntroMode.FIRST_ENTRY)


func _show_chapter1_intro(intro_mode: int) -> void:
	var intro_scene := load("res://scenes/ui/ChapterIntroScroll.tscn") as PackedScene
	if intro_scene == null:
		push_error("ChapterSelect cannot load ChapterIntroScroll")
		return
	var intro := intro_scene.instantiate()
	if not intro.has_signal("finished"):
		push_error("ChapterIntroScroll is missing finished signal")
		intro.queue_free()
		return
	_chapter_intro_active = true
	if chapter1_open_button != null:
		chapter1_open_button.disabled = true
	intro.set("chapter_id", "chapter1")
	intro.set("intro_mode", int(intro_mode))
	intro.finished.connect(_on_chapter_intro_finished.bind(intro))
	add_child(intro)
	if intro_mode == ChapterIntroScroll.IntroMode.DEBUG_SESSION:
		print("[CHAPTER_INTRO] mode=DEBUG_SESSION chapter=chapter1")
	elif intro_mode == ChapterIntroScroll.IntroMode.DEBUG_PREVIEW:
		print("[CHAPTER_INTRO] mode=DEBUG_PREVIEW chapter=chapter1")
	else:
		print("[CHAPTER_INTRO] mode=FIRST_ENTRY chapter=chapter1")


func _on_chapter_intro_finished(_result: String, intro: Node) -> void:
	if not _chapter_intro_active:
		return
	_chapter_intro_active = false
	if is_instance_valid(intro):
		intro.queue_free()
	get_tree().change_scene_to_file("res://scenes/Chapter1Map.tscn")


func _on_back_button_pressed():
	get_tree().change_scene_to_file("res://scenes/StartMenu.tscn")


func _launch_context_name(battle_context: Node) -> String:
	if battle_context == null:
		return "UNAVAILABLE"
	return String(battle_context.get("launch_context"))


func _create_active_battle_resume_button() -> void:
	active_battle_resume_button = Button.new()
	active_battle_resume_button.name = "ActiveBattleResumeButton"
	active_battle_resume_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	active_battle_resume_button.offset_left = -310.0
	active_battle_resume_button.offset_top = 16.0
	active_battle_resume_button.offset_right = -22.0
	active_battle_resume_button.offset_bottom = 94.0
	active_battle_resume_button.custom_minimum_size = Vector2(288.0, 78.0)
	active_battle_resume_button.add_theme_font_size_override("font_size", 15)
	active_battle_resume_button.add_theme_color_override("font_color", Color(0.96, 0.90, 0.74, 1.0))
	active_battle_resume_button.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.88, 1.0))
	active_battle_resume_button.add_theme_stylebox_override("normal", _resume_button_style(Color(0.08, 0.11, 0.08, 0.94), Color(0.58, 0.48, 0.28, 0.95)))
	active_battle_resume_button.add_theme_stylebox_override("hover", _resume_button_style(Color(0.15, 0.19, 0.13, 0.98), Color(0.88, 0.70, 0.36, 1.0)))
	active_battle_resume_button.add_theme_stylebox_override("pressed", _resume_button_style(Color(0.06, 0.08, 0.06, 0.98), Color(0.48, 0.38, 0.22, 1.0)))
	active_battle_resume_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	active_battle_resume_button.pressed.connect(_on_active_battle_resume_pressed)
	add_child(active_battle_resume_button)


func _resume_button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _refresh_active_battle_resume_button() -> void:
	if active_battle_resume_button == null:
		return
	var battle_context := get_node_or_null("/root/BattleContext")
	if battle_context != null and battle_context.has_method("is_campaign_session") and not bool(battle_context.call("is_campaign_session")):
		active_battle_resume_button.visible = false
		return
	var snapshot: Dictionary = chapter_progress.call("get_active_battle_save") as Dictionary if chapter_progress != null and chapter_progress.has_method("get_active_battle_save") else {}
	active_battle_resume_button.visible = not snapshot.is_empty()
	if snapshot.is_empty():
		return
	var stage_title := String(snapshot.get("stage_title", snapshot.get("stage_id", "未命名关卡")))
	var turn := int(snapshot.get("turn_number", 0))
	active_battle_resume_button.text = "继续未完成战局\n%s · 回合 %d" % [stage_title, turn]


func _on_active_battle_resume_pressed() -> void:
	var snapshot: Dictionary = chapter_progress.call("get_active_battle_save") as Dictionary if chapter_progress != null and chapter_progress.has_method("get_active_battle_save") else {}
	if snapshot.is_empty():
		_refresh_active_battle_resume_button()
		return
	var battle_context: Node = get_node_or_null("/root/BattleContext")
	if battle_context == null or not battle_context.has_method("setup_resume"):
		push_error("ChapterSelect cannot start resume: BattleContext unavailable")
		return
	battle_context.call("setup_resume", snapshot)
	get_tree().change_scene_to_file("res://scenes/TabletopViewPrototype.tscn")
