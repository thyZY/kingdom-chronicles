extends Node

## Lightweight hand-off for the chapter map that launched the current battle.
## It intentionally carries no campaign progression or battle result state.
const LAUNCH_CONTEXT_NEW_CAMPAIGN := "NEW_CAMPAIGN"
const LAUNCH_CONTEXT_RESUME_CAMPAIGN := "RESUME_CAMPAIGN"
const LAUNCH_CONTEXT_DEBUG_STAGE := "DEBUG_STAGE"

## Directly opened map/battle scenes default to an isolated debug session. The
## campaign UI explicitly switches this to NEW_CAMPAIGN before navigation.
var launch_context: String = LAUNCH_CONTEXT_DEBUG_STAGE
var chapter_id: String = ""
var stage_id: String = ""
var battle_map_path: String = ""
var return_scene_path: String = ""
var difficulty_id: String = "story"
var scenario_path: String = ""
var resume_snapshot: Dictionary = {}
var resume_requested: bool = false
## Runtime-only state for one Godot process. It is intentionally separate from
## ChapterProgress.intro_seen, which belongs to the permanent campaign save.
var session_chapter_intro_seen: Dictionary = {}


func setup_stage(
	p_chapter_id: String,
	p_stage_id: String,
	p_battle_map_path: String,
	p_return_scene_path: String,
	p_difficulty_id: String = "story",
	p_scenario_path: String = ""
) -> void:
	# Preserve DEBUG_STAGE for editor/F6 launches. The campaign map enters with
	# NEW_CAMPAIGN, while a direct battle scene never gets formal save access.
	if launch_context not in [LAUNCH_CONTEXT_NEW_CAMPAIGN, LAUNCH_CONTEXT_RESUME_CAMPAIGN]:
		launch_context = LAUNCH_CONTEXT_DEBUG_STAGE
	else:
		launch_context = LAUNCH_CONTEXT_NEW_CAMPAIGN
	chapter_id = p_chapter_id
	stage_id = p_stage_id
	battle_map_path = p_battle_map_path
	return_scene_path = p_return_scene_path
	difficulty_id = p_difficulty_id if p_difficulty_id in ["story", "hard"] else "story"
	scenario_path = p_scenario_path
	resume_snapshot.clear()
	resume_requested = false


func setup_debug_stage(
	p_chapter_id: String,
	p_stage_id: String,
	p_battle_map_path: String,
	p_difficulty_id: String = "story",
	p_scenario_path: String = "",
	p_return_scene_path: String = "res://scenes/StartMenu.tscn"
) -> void:
	## Configure a real stage for an isolated developer launch.
	## This deliberately never enters campaign navigation or resume mode.
	launch_context = LAUNCH_CONTEXT_DEBUG_STAGE
	chapter_id = p_chapter_id
	stage_id = p_stage_id
	battle_map_path = p_battle_map_path
	return_scene_path = p_return_scene_path
	difficulty_id = p_difficulty_id if p_difficulty_id in ["story", "hard"] else "story"
	scenario_path = p_scenario_path
	resume_snapshot.clear()
	resume_requested = false


func setup_resume(snapshot: Dictionary) -> void:
	if snapshot.is_empty():
		return
	launch_context = LAUNCH_CONTEXT_RESUME_CAMPAIGN
	chapter_id = String(snapshot.get("chapter_id", ""))
	stage_id = String(snapshot.get("stage_id", ""))
	battle_map_path = String(snapshot.get("battle_map_path", ""))
	return_scene_path = String(snapshot.get("return_scene_path", "res://scenes/Chapter1Map.tscn"))
	difficulty_id = String(snapshot.get("difficulty_id", "story")) if String(snapshot.get("difficulty_id", "story")) in ["story", "hard"] else "story"
	scenario_path = String(snapshot.get("scenario_path", ""))
	resume_snapshot = snapshot.duplicate(true)
	resume_requested = true


func has_pending_resume() -> bool:
	return resume_requested and not resume_snapshot.is_empty()


func consume_resume_snapshot() -> Dictionary:
	var result := resume_snapshot.duplicate(true)
	resume_snapshot.clear()
	resume_requested = false
	return result


func clear() -> void:
	launch_context = LAUNCH_CONTEXT_DEBUG_STAGE
	chapter_id = ""
	stage_id = ""
	battle_map_path = ""
	return_scene_path = ""
	difficulty_id = "story"
	scenario_path = ""
	resume_snapshot.clear()
	resume_requested = false


func begin_campaign_navigation() -> void:
	launch_context = LAUNCH_CONTEXT_NEW_CAMPAIGN
	resume_requested = false
	resume_snapshot.clear()


func is_campaign_session() -> bool:
	return launch_context in [LAUNCH_CONTEXT_NEW_CAMPAIGN, LAUNCH_CONTEXT_RESUME_CAMPAIGN]


func is_resume_session() -> bool:
	return launch_context == LAUNCH_CONTEXT_RESUME_CAMPAIGN


func is_debug_stage() -> bool:
	return launch_context == LAUNCH_CONTEXT_DEBUG_STAGE


func has_seen_chapter_intro_this_session(chapter_id: String) -> bool:
	return bool(session_chapter_intro_seen.get(chapter_id, false))


func mark_chapter_intro_seen_this_session(chapter_id: String) -> void:
	if chapter_id.is_empty():
		return
	session_chapter_intro_seen[chapter_id] = true
	print("[BattleContext] session intro marked seen chapter=%s" % chapter_id)
