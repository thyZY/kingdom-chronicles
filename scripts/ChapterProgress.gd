extends Node

## Persistent, data-driven campaign progress for chapter and stage selection.
## The stage order is read from stages.json so future chapters can extend the
## same unlock rule without adding stage-specific branches here.

const SAVE_PATH := "user://chapter_progress.json"
const ACTIVE_BATTLE_SAVE_PATH := "user://active_battle_save.json"
const STAGE_DATA_PATH := "res://data/stages.json"
const SCHEMA_VERSION := 3
const ACTIVE_BATTLE_SCHEMA_VERSION := 1

var progress: Dictionary = {}
var stage_catalog: Dictionary = {}
var chapter_stage_order: Dictionary = {}

signal progress_changed


func _ready() -> void:
	_load_stage_catalog()
	var battle_context := get_node_or_null("/root/BattleContext")
	if battle_context != null and battle_context.has_method("is_debug_stage") and bool(battle_context.call("is_debug_stage")):
		# Direct editor/debug stage launches get an in-memory default only. The
		# formal file is loaded when StartMenu explicitly enters campaign flow.
		progress = _default_progress()
		print("[ChapterProgress] debug isolation active; formal progress not loaded")
		return
	load_progress()


func _load_stage_catalog() -> void:
	var file := FileAccess.open(STAGE_DATA_PATH, FileAccess.READ)
	if file == null:
		push_warning("[ChapterProgress] stage catalog unavailable: %s" % STAGE_DATA_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("[ChapterProgress] stage catalog invalid: %s" % STAGE_DATA_PATH)
		return
	stage_catalog = (parsed as Dictionary).get("stages", {}) as Dictionary
	for stage_id_value: Variant in stage_catalog.keys():
		var stage_id := String(stage_id_value)
		var stage_data: Dictionary = stage_catalog.get(stage_id, {}) as Dictionary
		var chapter_id := String(stage_data.get("chapter_id", ""))
		if chapter_id.is_empty():
			continue
		if not chapter_stage_order.has(chapter_id):
			chapter_stage_order[chapter_id] = []
		(chapter_stage_order[chapter_id] as Array).append(stage_id)
	for chapter_id_value: Variant in chapter_stage_order.keys():
		var chapter_id := String(chapter_id_value)
		var ordered: Array = chapter_stage_order[chapter_id] as Array
		ordered.sort_custom(func(a: Variant, b: Variant) -> bool:
			var a_data: Dictionary = stage_catalog.get(String(a), {}) as Dictionary
			var b_data: Dictionary = stage_catalog.get(String(b), {}) as Dictionary
			var a_order := int(a_data.get("chapter_order", 9999))
			var b_order := int(b_data.get("chapter_order", 9999))
			return a_order < b_order
		)
		chapter_stage_order[chapter_id] = ordered


func _default_stage_state(unlocked: bool) -> Dictionary:
	return {
		"unlocked": unlocked,
		"story_completed": false,
		"hard_completed": false,
		"best_story_stars": 0,
		"best_hard_stars": 0,
	}


func _default_progress() -> Dictionary:
	var chapters: Dictionary = {}
	for chapter_id_value: Variant in chapter_stage_order.keys():
		var chapter_id := String(chapter_id_value)
		var stages: Dictionary = {}
		var ordered: Array = chapter_stage_order[chapter_id] as Array
		for index: int in ordered.size():
			stages[String(ordered[index])] = _default_stage_state(index == 0)
		chapters[chapter_id] = {
			"chapter_unlocked": chapter_id == "chapter1",
			"intro_seen": false,
			"stages": stages,
		}
	return {"schema_version": SCHEMA_VERSION, "chapters": chapters}


func _progress_is_valid(candidate: Variant) -> bool:
	if typeof(candidate) != TYPE_DICTIONARY:
		return false
	var root := candidate as Dictionary
	# Missing/schema-1 saves are accepted and migrated below. Future versions
	# are intentionally rejected so an unknown schema cannot be downgraded.
	if int(root.get("schema_version", 0)) > SCHEMA_VERSION:
		return false
	var chapters_value: Variant = root.get("chapters", null)
	if typeof(chapters_value) != TYPE_DICTIONARY:
		return false
	# A legacy save may contain only the chapters known at that time. Missing
	# catalog entries are filled from defaults by _migrate_progress().
	for chapter_value: Variant in (chapters_value as Dictionary).values():
		if typeof(chapter_value) != TYPE_DICTIONARY:
			return false
		var stages_value: Variant = (chapter_value as Dictionary).get("stages", {})
		if typeof(stages_value) != TYPE_DICTIONARY:
			return false
	return true


func _migrate_progress(candidate: Dictionary) -> Dictionary:
	var migrated := _default_progress()
	var source_chapters: Dictionary = candidate.get("chapters", {}) as Dictionary
	var target_chapters: Dictionary = migrated.get("chapters", {}) as Dictionary
	for chapter_id_value: Variant in target_chapters.keys():
		var chapter_id := String(chapter_id_value)
		var target_chapter: Dictionary = target_chapters[chapter_id] as Dictionary
		var source_chapter: Dictionary = source_chapters.get(chapter_id, {}) as Dictionary
		if source_chapter.has("chapter_unlocked"):
			# Unlocks are one-way. A malformed/older false value must never
			# downgrade a chapter that is already available in the default state.
			target_chapter["chapter_unlocked"] = bool(target_chapter["chapter_unlocked"]) or bool(source_chapter.get("chapter_unlocked", false))
		# Chapter introductions are independent from stage completion. Preserve
		# the flag across schema upgrades, while keeping legacy saves replayable.
		target_chapter["intro_seen"] = bool(source_chapter.get("intro_seen", target_chapter.get("intro_seen", false)))
		var target_stages: Dictionary = target_chapter.get("stages", {}) as Dictionary
		var source_stages: Dictionary = source_chapter.get("stages", {}) as Dictionary
		for stage_id_value: Variant in target_stages.keys():
			var stage_id := String(stage_id_value)
			var merged: Dictionary = target_stages[stage_id] as Dictionary
			var source_stage: Dictionary = source_stages.get(stage_id, {}) as Dictionary
			merged["unlocked"] = bool(merged.get("unlocked", false)) or bool(source_stage.get("unlocked", false))
			merged["hard_completed"] = bool(merged.get("hard_completed", false)) or bool(source_stage.get("hard_completed", false))
			merged["best_story_stars"] = maxi(int(merged.get("best_story_stars", 0)), clampi(int(source_stage.get("best_story_stars", 0)), 0, 3))
			merged["best_hard_stars"] = maxi(int(merged.get("best_hard_stars", 0)), clampi(int(source_stage.get("best_hard_stars", 0)), 0, 3))
			merged["story_completed"] = bool(merged.get("story_completed", false)) or bool(source_stage.get("story_completed", false))
			if int(source_stage.get("best_story_stars", 0)) > 0:
				# Compatibility fallback for old saves: a recorded story star result
				# is proof of Story completion. Persist the migrated flag.
				merged["story_completed"] = true
			target_stages[stage_id] = merged
		target_chapter["stages"] = target_stages
		target_chapters[chapter_id] = target_chapter
	migrated["chapters"] = target_chapters
	# Reconstruct the monotonic stage chain even when an older save omitted an
	# unlock field but retained completion data.
	for chapter_id_value: Variant in target_chapters.keys():
		var chapter_id := String(chapter_id_value)
		var chapter: Dictionary = target_chapters[chapter_id] as Dictionary
		var stages: Dictionary = chapter.get("stages", {}) as Dictionary
		var ordered: Array = chapter_stage_order.get(chapter_id, []) as Array
		for index: int in ordered.size():
			var stage_id := String(ordered[index])
			var state: Dictionary = stages.get(stage_id, {}) as Dictionary
			if index == 0 or (index > 0 and _stage_state_has_completion(stages, String(ordered[index - 1]))):
				state["unlocked"] = true if index == 0 else bool(state.get("unlocked", false)) or _stage_state_has_completion(stages, String(ordered[index - 1]))
			stages[stage_id] = state
		chapter["stages"] = stages
		target_chapters[chapter_id] = chapter
	migrated["chapters"] = target_chapters
	return migrated


func _stage_state_has_completion(stages: Dictionary, stage_id: String) -> bool:
	var state: Dictionary = stages.get(stage_id, {}) as Dictionary
	return bool(state.get("story_completed", false)) or bool(state.get("hard_completed", false)) \
		or int(state.get("best_story_stars", 0)) > 0 or int(state.get("best_hard_stars", 0)) > 0


func load_progress() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		progress = _default_progress()
		print("[ChapterProgress] default init path=%s" % SAVE_PATH)
		return save_progress()
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("[ChapterProgress] load failed, using default: %s" % SAVE_PATH)
		progress = _default_progress()
		return save_progress()
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not _progress_is_valid(parsed):
		push_warning("[ChapterProgress] corrupt or incompatible save, using default: %s" % SAVE_PATH)
		progress = _default_progress()
		return save_progress()
	progress = _migrate_progress((parsed as Dictionary).duplicate(true))
	print("[ChapterProgress] load success path=%s" % SAVE_PATH)
	# Save once when legacy fields were synthesized; this is a schema-preserving
	# migration, not a reset of the player's campaign.
	if JSON.stringify(parsed) != JSON.stringify(progress):
		return save_progress()
	progress_changed.emit()
	return true


func reload_from_disk(force: bool = false) -> bool:
	var battle_context := get_node_or_null("/root/BattleContext")
	if not force and battle_context != null and battle_context.has_method("is_debug_stage") and bool(battle_context.call("is_debug_stage")):
		progress = _default_progress()
		return true
	return load_progress()


func save_progress() -> bool:
	var temporary_path := SAVE_PATH + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_error("[ChapterProgress] save failed temp_path=%s" % temporary_path)
		return false
	file.store_string(JSON.stringify(progress, "\t"))
	file.close()
	var verify_file := FileAccess.open(temporary_path, FileAccess.READ)
	var verified: Variant = JSON.parse_string(verify_file.get_as_text()) if verify_file != null else null
	if verify_file != null:
		verify_file.close()
	if not _progress_is_valid(verified) or JSON.stringify(_migrate_progress(verified as Dictionary)) != JSON.stringify(progress):
		push_error("[ChapterProgress] save verification failed path=%s" % SAVE_PATH)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
		return false
	var target_absolute := ProjectSettings.globalize_path(SAVE_PATH)
	var temporary_absolute := ProjectSettings.globalize_path(temporary_path)
	var backup_absolute := target_absolute + ".bak"
	if FileAccess.file_exists(backup_absolute):
		DirAccess.remove_absolute(backup_absolute)
	if FileAccess.file_exists(target_absolute):
		var backup_error := DirAccess.rename_absolute(target_absolute, backup_absolute)
		if backup_error != OK:
			push_error("[ChapterProgress] save backup failed error=%d" % backup_error)
			DirAccess.remove_absolute(temporary_absolute)
			return false
	var replace_error := DirAccess.rename_absolute(temporary_absolute, target_absolute)
	if replace_error != OK:
		if FileAccess.file_exists(backup_absolute):
			DirAccess.rename_absolute(backup_absolute, target_absolute)
		push_error("[ChapterProgress] save replace failed error=%d" % replace_error)
		return false
	if FileAccess.file_exists(backup_absolute):
		DirAccess.remove_absolute(backup_absolute)
	print("[ChapterProgress] save success path=%s" % SAVE_PATH)
	progress_changed.emit()
	return true


func has_active_battle_save() -> bool:
	return not get_active_battle_save().is_empty()


func get_active_battle_save() -> Dictionary:
	# A directly opened/debug battle must not even read the formal campaign
	# snapshot. Campaign navigation explicitly sets NEW_CAMPAIGN or
	# RESUME_CAMPAIGN before this method is called.
	var battle_context := get_node_or_null("/root/BattleContext")
	if battle_context != null and battle_context.has_method("is_debug_stage") and bool(battle_context.call("is_debug_stage")):
		return {}
	if not FileAccess.file_exists(ACTIVE_BATTLE_SAVE_PATH):
		return {}
	var file := FileAccess.open(ACTIVE_BATTLE_SAVE_PATH, FileAccess.READ)
	if file == null:
		push_warning("[ChapterProgress] active battle save cannot be opened")
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not _active_battle_save_is_valid(parsed):
		push_warning("[ChapterProgress] active battle save is corrupt or incompatible")
		return {}
	return (parsed as Dictionary).get("snapshot", {}) as Dictionary


func _active_battle_save_is_valid(candidate: Variant) -> bool:
	if typeof(candidate) != TYPE_DICTIONARY:
		return false
	var root := candidate as Dictionary
	if int(root.get("schema_version", -1)) != ACTIVE_BATTLE_SCHEMA_VERSION:
		return false
	var snapshot_value: Variant = root.get("snapshot", null)
	if typeof(snapshot_value) != TYPE_DICTIONARY:
		return false
	var snapshot := snapshot_value as Dictionary
	for field: String in ["chapter_id", "stage_id", "battle_map_path", "turn_number", "units", "cities"]:
		if not snapshot.has(field):
			return false
	if String(snapshot.get("chapter_id", "")).is_empty() or String(snapshot.get("stage_id", "")).is_empty():
		return false
	if typeof(snapshot.get("units", null)) != TYPE_ARRAY or typeof(snapshot.get("cities", null)) != TYPE_DICTIONARY:
		return false
	return true


func save_active_battle_snapshot(snapshot: Dictionary) -> bool:
	# Defense in depth: callers also skip capture in DEBUG_STAGE, but this
	# boundary must remain safe if a future caller invokes it directly.
	var battle_context := get_node_or_null("/root/BattleContext")
	if battle_context != null and battle_context.has_method("is_debug_stage") and bool(battle_context.call("is_debug_stage")):
		print("[ChapterProgress] active battle save skipped context=DEBUG_STAGE formal_active_save_untouched=true")
		return true
	if snapshot.is_empty():
		push_error("[ChapterProgress] refusing to save an empty active battle snapshot")
		return false
	var root := {
		"schema_version": ACTIVE_BATTLE_SCHEMA_VERSION,
		"saved_at_unix": Time.get_unix_time_from_system(),
		"snapshot": snapshot.duplicate(true),
	}
	var temporary_path := ACTIVE_BATTLE_SAVE_PATH + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_error("[ChapterProgress] active battle save temp open failed")
		return false
	file.store_string(JSON.stringify(root, "\t"))
	file.close()
	# Verify the fully-written temporary file before replacing the live file.
	var verify_file := FileAccess.open(temporary_path, FileAccess.READ)
	var verified: Variant = JSON.parse_string(verify_file.get_as_text()) if verify_file != null else null
	if verify_file != null:
		verify_file.close()
	if not _active_battle_save_is_valid(verified):
		push_error("[ChapterProgress] active battle save verification failed")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_path))
		return false

	var target_absolute := ProjectSettings.globalize_path(ACTIVE_BATTLE_SAVE_PATH)
	var temporary_absolute := ProjectSettings.globalize_path(temporary_path)
	var backup_absolute := target_absolute + ".bak"
	if FileAccess.file_exists(backup_absolute):
		DirAccess.remove_absolute(backup_absolute)
	if FileAccess.file_exists(target_absolute):
		var backup_error := DirAccess.rename_absolute(target_absolute, backup_absolute)
		if backup_error != OK:
			push_error("[ChapterProgress] active battle save backup failed error=%d" % backup_error)
			DirAccess.remove_absolute(temporary_absolute)
			return false
	var replace_error := DirAccess.rename_absolute(temporary_absolute, target_absolute)
	if replace_error != OK:
		if FileAccess.file_exists(backup_absolute):
			DirAccess.rename_absolute(backup_absolute, target_absolute)
		push_error("[ChapterProgress] active battle save replace failed error=%d" % replace_error)
		return false
	if FileAccess.file_exists(backup_absolute):
		DirAccess.remove_absolute(backup_absolute)
	print("[ChapterProgress] active battle save success path=%s stage=%s turn=%d" % [ACTIVE_BATTLE_SAVE_PATH, String(snapshot.get("stage_id", "")), int(snapshot.get("turn_number", 0))])
	return true


func clear_active_battle_save() -> bool:
	var target_absolute := ProjectSettings.globalize_path(ACTIVE_BATTLE_SAVE_PATH)
	var temporary_absolute := ProjectSettings.globalize_path(ACTIVE_BATTLE_SAVE_PATH + ".tmp")
	var backup_absolute := target_absolute + ".bak"
	if FileAccess.file_exists(target_absolute):
		DirAccess.remove_absolute(target_absolute)
	if FileAccess.file_exists(temporary_absolute):
		DirAccess.remove_absolute(temporary_absolute)
	if FileAccess.file_exists(backup_absolute):
		DirAccess.remove_absolute(backup_absolute)
	var cleared := not FileAccess.file_exists(target_absolute) and not FileAccess.file_exists(temporary_absolute) and not FileAccess.file_exists(backup_absolute)
	print("[ChapterProgress] active battle save cleared result=%s path=%s" % ["OK" if cleared else "FAILED", ACTIVE_BATTLE_SAVE_PATH])
	return cleared


func _stage_state(chapter_id: String, stage_id: String) -> Dictionary:
	var chapter: Dictionary = (progress.get("chapters", {}) as Dictionary).get(chapter_id, {}) as Dictionary
	var stages: Dictionary = chapter.get("stages", {}) as Dictionary
	return stages.get(stage_id, {}) as Dictionary


func is_stage_unlocked(chapter_id: String, stage_id: String) -> bool:
	var chapter: Dictionary = (progress.get("chapters", {}) as Dictionary).get(chapter_id, {}) as Dictionary
	return bool(chapter.get("chapter_unlocked", false)) and bool(_stage_state(chapter_id, stage_id).get("unlocked", false))


func stage_progress(chapter_id: String, stage_id: String) -> Dictionary:
	var result := _stage_state(chapter_id, stage_id).duplicate(true)
	if not bool(result.get("story_completed", false)) and int(result.get("best_story_stars", 0)) > 0:
		result["story_completed"] = true
	return result


func is_story_completed(chapter_id: String, stage_id: String) -> bool:
	var state := stage_progress(chapter_id, stage_id)
	return bool(state.get("story_completed", false))


func has_seen_chapter_intro(chapter_id: String) -> bool:
	var chapter: Dictionary = (progress.get("chapters", {}) as Dictionary).get(chapter_id, {}) as Dictionary
	return bool(chapter.get("intro_seen", false))


func mark_chapter_intro_seen(chapter_id: String) -> bool:
	if not progress.has("chapters"):
		push_warning("[ChapterProgress] intro flag ignored because progress is not loaded")
		return false
	var chapters: Dictionary = progress.get("chapters", {}) as Dictionary
	var chapter: Dictionary = chapters.get(chapter_id, {}) as Dictionary
	if chapter.is_empty():
		push_warning("[ChapterProgress] unknown chapter intro ignored chapter=%s" % chapter_id)
		return false
	if bool(chapter.get("intro_seen", false)):
		return true
	chapter["intro_seen"] = true
	chapters[chapter_id] = chapter
	progress["chapters"] = chapters
	print("[ChapterProgress] chapter intro marked seen chapter=%s" % chapter_id)
	return save_progress()


func record_stage_result(chapter_id: String, stage_id: String, difficulty: String, completed: bool, stars: int = 0) -> bool:
	var battle_context := get_node_or_null("/root/BattleContext")
	if battle_context != null and battle_context.has_method("is_debug_stage") and bool(battle_context.call("is_debug_stage")):
		print("[ChapterProgress] result skipped context=DEBUG_STAGE formal_progress_untouched=true")
		return true
	if not progress.has("chapters"):
		push_warning("[ChapterProgress] result ignored because progress is not loaded")
		return false
	var stage := _stage_state(chapter_id, stage_id)
	if stage.is_empty():
		push_warning("[ChapterProgress] unknown stage result ignored chapter=%s stage=%s" % [chapter_id, stage_id])
		return false
	if not completed:
		print("[ChapterProgress] stage result ignored failure chapter=%s stage=%s difficulty=%s" % [chapter_id, stage_id, difficulty])
		return true
	var mode := "hard" if difficulty == "hard" else "story"
	stage["%s_completed" % mode] = true
	if stars > 0:
		var best_key := "best_%s_stars" % mode
		var old_best := int(stage.get(best_key, 0))
		if stars > old_best:
			stage[best_key] = clampi(stars, 0, 3)
			print("[ChapterProgress] stars updated chapter=%s stage=%s difficulty=%s best=%d" % [chapter_id, stage_id, mode, int(stage[best_key])])
	var chapters: Dictionary = progress.get("chapters", {}) as Dictionary
	var chapter: Dictionary = chapters.get(chapter_id, {}) as Dictionary
	var stages: Dictionary = chapter.get("stages", {}) as Dictionary
	stages[stage_id] = stage
	chapter["stages"] = stages
	chapters[chapter_id] = chapter
	progress["chapters"] = chapters
	_unlock_next_stage(chapter_id, stage_id)
	print("[ChapterProgress] stage completion recorded chapter=%s stage=%s difficulty=%s stars=%d" % [chapter_id, stage_id, mode, stars])
	return save_progress()


func _unlock_next_stage(chapter_id: String, stage_id: String) -> void:
	var ordered: Array = chapter_stage_order.get(chapter_id, []) as Array
	var index := ordered.find(stage_id)
	if index < 0 or index + 1 >= ordered.size():
		return
	var next_id := String(ordered[index + 1])
	var next_state := _stage_state(chapter_id, next_id)
	if bool(next_state.get("unlocked", false)):
		return
	next_state["unlocked"] = true
	var chapter: Dictionary = (progress.get("chapters", {}) as Dictionary).get(chapter_id, {}) as Dictionary
	var stages: Dictionary = chapter.get("stages", {}) as Dictionary
	stages[next_id] = next_state
	chapter["stages"] = stages
	var chapters: Dictionary = progress.get("chapters", {}) as Dictionary
	chapters[chapter_id] = chapter
	progress["chapters"] = chapters
	print("[ChapterProgress] stage unlocked chapter=%s stage=%s" % [chapter_id, next_id])


func reset_chapter1_progress() -> void:
	var defaults := _default_progress()
	var chapters := progress.get("chapters", {}) as Dictionary
	if defaults.has("chapters") and (defaults["chapters"] as Dictionary).has("chapter1"):
		chapters["chapter1"] = (defaults["chapters"] as Dictionary)["chapter1"]
	progress["chapters"] = chapters
	print("[ChapterProgress] chapter1 reset")
	save_progress()
