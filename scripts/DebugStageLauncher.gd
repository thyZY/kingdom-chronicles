extends Node
class_name DebugStageLauncher

## Generic editor/F6 entry point for real campaign stages.
## The stage number is the 1-based chapter_order in data/stages.json.
## It always creates an isolated DEBUG_STAGE context and never unlocks or
## resumes a formal campaign state.

const STAGE_DATA_PATH := "res://data/stages.json"
const TABLETOP_SCENE_PATH := "res://scenes/TabletopViewPrototype.tscn"
const DEFAULT_RETURN_SCENE_PATH := "res://scenes/StartMenu.tscn"

@export_range(1, 99, 1) var chapter_id: int = 1
@export_range(1, 99, 1) var stage_id: int = 1
@export_enum("story", "hard") var difficulty: String = "story"

var stage_catalog: Dictionary = {}


func _ready() -> void:
	call_deferred("_launch_configured_stage")


func _load_stage_catalog() -> bool:
	var file := FileAccess.open(STAGE_DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("DEBUG_STAGE_LAUNCHER_CATALOG_MISSING path=%s" % STAGE_DATA_PATH)
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY or typeof((parsed as Dictionary).get("stages", null)) != TYPE_DICTIONARY:
		push_error("DEBUG_STAGE_LAUNCHER_CATALOG_INVALID path=%s" % STAGE_DATA_PATH)
		return false
	stage_catalog = (parsed as Dictionary).get("stages", {}) as Dictionary
	return true


func resolve_stage_definition(p_chapter_id: int, p_stage_id: int) -> Dictionary:
	var chapter_key := "chapter%d" % p_chapter_id
	var candidates: Array[Dictionary] = []
	for stage_key_value: Variant in stage_catalog.keys():
		var stage_key := String(stage_key_value)
		var stage_data: Dictionary = stage_catalog.get(stage_key, {}) as Dictionary
		if String(stage_data.get("chapter_id", "")) == chapter_key:
			stage_data["stage_id"] = stage_key
			candidates.append(stage_data.duplicate(true))
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("chapter_order", 9999)) < int(b.get("chapter_order", 9999))
	)
	if p_stage_id < 1 or p_stage_id > candidates.size():
		return {}
	return candidates[p_stage_id - 1]


func configure_debug_context() -> Dictionary:
	if not _load_stage_catalog():
		return {}
	var stage_data := resolve_stage_definition(chapter_id, stage_id)
	if stage_data.is_empty():
		push_error("DEBUG_STAGE_LAUNCHER_STAGE_NOT_FOUND chapter_id=%d stage_id=%d" % [chapter_id, stage_id])
		return {}
	var battle_map_path := String(stage_data.get("battle_map_path", ""))
	var scenario_path := String(stage_data.get("scenario_path", ""))
	if battle_map_path.is_empty() or not FileAccess.file_exists(battle_map_path):
		push_error("DEBUG_STAGE_LAUNCHER_MAP_MISSING path=%s" % battle_map_path)
		return {}
	if scenario_path.is_empty() or not FileAccess.file_exists(scenario_path):
		push_error("DEBUG_STAGE_LAUNCHER_SCENARIO_MISSING path=%s" % scenario_path)
		return {}
	var battle_context := get_node_or_null("/root/BattleContext")
	if battle_context == null or not battle_context.has_method("setup_debug_stage"):
		push_error("DEBUG_STAGE_LAUNCHER_CONTEXT_UNAVAILABLE")
		return {}
	battle_context.call(
		"setup_debug_stage",
		String(stage_data.get("chapter_id", "chapter%d" % chapter_id)),
		String(stage_data.get("stage_id", "")),
		battle_map_path,
		difficulty,
		scenario_path,
		DEFAULT_RETURN_SCENE_PATH,
	)
	return stage_data


func _launch_configured_stage() -> void:
	var stage_data := configure_debug_context()
	if stage_data.is_empty():
		return
	print("DEBUG_STAGE_LAUNCHER_READY launch_context=DEBUG_STAGE chapter_id=%d stage_id=%d stage_key=%s difficulty=%s map=%s scenario=%s" % [
		chapter_id,
		stage_id,
		String(stage_data.get("stage_id", "")),
		difficulty,
		String(stage_data.get("battle_map_path", "")),
		String(stage_data.get("scenario_path", "")),
	])
	var error := get_tree().change_scene_to_file(TABLETOP_SCENE_PATH)
	if error != OK:
		push_error("DEBUG_STAGE_LAUNCHER_SCENE_CHANGE_FAILED error=%d" % error)
