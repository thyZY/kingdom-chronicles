extends Control

const MAIN_SCENE_PATH: String = "res://scenes/Main.tscn"
const CHAPTER_SELECT_SCENE_PATH: String = "res://scenes/ChapterSelect.tscn"
const MAP_EDITOR_SCENE_PATH: String = "res://scenes/MapEditor.tscn"
const SHOW_MAP_EDITOR_ENTRY := false

@onready var start_button: Button = get_node_or_null("MenuBox/StartButton") as Button
@onready var map_editor_button: Button = get_node_or_null("MenuBox/MapEditorButton") as Button


func _ready() -> void:
	var bgm_manager := get_node_or_null("/root/BGMManager")
	if bgm_manager != null and bgm_manager.has_method("play_title_music"):
		bgm_manager.call("play_title_music")
	if start_button != null and not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)
	else:
		push_warning("Start button not found.")

	if map_editor_button != null and not map_editor_button.pressed.is_connected(_on_map_editor_button_pressed):
		map_editor_button.pressed.connect(_on_map_editor_button_pressed)
	else:
		push_warning("Map editor button not found.")
	if map_editor_button != null and not SHOW_MAP_EDITOR_ENTRY:
		map_editor_button.visible = false
		map_editor_button.disabled = true
		map_editor_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		map_editor_button.focus_mode = Control.FOCUS_NONE


func _on_start_button_pressed() -> void:
	var battle_context := get_node_or_null("/root/BattleContext")
	if battle_context != null and battle_context.has_method("begin_campaign_navigation"):
		battle_context.call("begin_campaign_navigation")
	var chapter_progress := get_node_or_null("/root/ChapterProgress")
	if chapter_progress != null and chapter_progress.has_method("load_progress"):
		chapter_progress.call("load_progress")
	if ResourceLoader.exists(CHAPTER_SELECT_SCENE_PATH):
		get_tree().change_scene_to_file(CHAPTER_SELECT_SCENE_PATH)
	else:
		push_error("Chapter select scene missing: " + CHAPTER_SELECT_SCENE_PATH)


func _on_map_editor_button_pressed() -> void:
	if ResourceLoader.exists(MAP_EDITOR_SCENE_PATH):
		get_tree().change_scene_to_file(MAP_EDITOR_SCENE_PATH)
	else:
		push_error("Map editor scene missing: " + MAP_EDITOR_SCENE_PATH)
