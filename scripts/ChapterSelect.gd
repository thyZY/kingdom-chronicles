extends Control

@onready var tutorial_card = %TutorialCard
@onready var chapter1_open_button: Button = get_node_or_null("ScrollContainer/HBoxContainer/Chapter1Card/Chapter1OpenButton") as Button
@onready var back_button = %BackButton

var chapter_progress: Node = null
var active_battle_resume_button: Button = null


func _ready():
	tutorial_card.gui_input.connect(_on_tutorial_card_gui_input)
	if chapter1_open_button != null and not chapter1_open_button.pressed.is_connected(_on_chapter1_open_button_pressed):
		chapter1_open_button.pressed.connect(_on_chapter1_open_button_pressed)
	back_button.pressed.connect(_on_back_button_pressed)
	chapter_progress = get_node_or_null("/root/ChapterProgress")
	if chapter_progress != null and chapter_progress.has_method("reload_from_disk"):
		chapter_progress.call("reload_from_disk", true)
	if chapter_progress != null and chapter_progress.has_signal("progress_changed"):
		chapter_progress.progress_changed.connect(_refresh_active_battle_resume_button)
	_create_active_battle_resume_button()
	_refresh_active_battle_resume_button()


func _on_tutorial_card_gui_input(event: InputEvent):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_tree().change_scene_to_file("res://scenes/TutorialMap.tscn")


func _on_chapter1_open_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/Chapter1Map.tscn")


func _on_back_button_pressed():
	get_tree().change_scene_to_file("res://scenes/StartMenu.tscn")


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
