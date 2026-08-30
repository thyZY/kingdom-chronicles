class_name BattleAssetPrewarmer
extends Node

const TEST_MAP_PATH := "res://data/maps/test_map_bonadesk_large_01.json"
const UNITS_PATH := "res://data/units.json"
const GENERAL_REGISTRY := preload("res://scripts/generals/GeneralRegistry.gd")
const PORTRAIT_RESOLVER := preload("res://scripts/generals/GeneralPortraitResolver.gd")

var _pending_paths: Array[String] = []
var _started_usec := 0
var _requested_paths: Array[String] = []
var _tabletop_scene: PackedScene = null
var _scene_requested := false
var _textures_completed := false
var _active_map_path := ""
signal tabletop_scene_ready(scene: PackedScene)


func prewarm_test_stage() -> void:
	prewarm_stage(TEST_MAP_PATH)


func prewarm_stage(map_path: String) -> void:
	if not _pending_paths.is_empty() or map_path.is_empty() or not FileAccess.file_exists(map_path):
		return
	_active_map_path = map_path
	_textures_completed = false
	_requested_paths.clear()
	UnitMarker.clear_visual_stage_cache()
	var map_data := _load_json(_active_map_path)
	var unit_data := _load_json(UNITS_PATH)
	if map_data.is_empty() or unit_data.is_empty():
		return
	var unit_ids: Array = []
	var portrait_paths: Array[String] = []
	var registry := GENERAL_REGISTRY.new() as GeneralRegistry
	registry.load_registry()
	for entry_value: Variant in map_data.get("initial_units", []):
		if not (entry_value is Dictionary):
			continue
		var entry := entry_value as Dictionary
		unit_ids.append(String(entry.get("unit_id", "")))
		var general_id := String(entry.get("general_id", ""))
		if not general_id.is_empty():
			var general := registry.general_for_id(general_id)
			portrait_paths.append(PORTRAIT_RESOLVER.path_for(general, "NORMAL"))
			if general_id == "seskale":
				portrait_paths.append(PORTRAIT_RESOLVER.path_for(general, "SUN_GUARD"))
	var seen: Dictionary = {}
	for path: String in UnitMarker.visual_texture_paths_for_unit_ids(unit_ids) + portrait_paths:
		if path.is_empty() or seen.has(path) or not ResourceLoader.exists(path):
			continue
		seen[path] = true
		if ResourceLoader.load_threaded_request(path, "Texture2D", false, ResourceLoader.CACHE_MODE_REUSE) == OK:
			_pending_paths.append(path)
			_requested_paths.append(path)
	UnitMarker.set_prewarm_requested_paths(_requested_paths)
	if not _scene_requested:
		_scene_requested = ResourceLoader.load_threaded_request("res://scenes/TabletopViewPrototype.tscn", "PackedScene", false, ResourceLoader.CACHE_MODE_REUSE) == OK
	_started_usec = Time.get_ticks_usec()
	print("BATTLE_PREWARM_STARTED map=%s paths=%d scene_requested=%s" % [_active_map_path, _pending_paths.size(), _scene_requested])
	set_process(true)


func _process(_delta: float) -> void:
	for path: String in _pending_paths.duplicate():
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_LOADED:
			continue
		# The threaded request has populated Godot's reuse cache. Resolve through the
		# normal cache path so UnitMarker receives a non-null Texture2D reference.
		UnitMarker.cache_preloaded_texture(path, load(path) as Texture2D)
		_pending_paths.erase(path)
	if _scene_requested and _tabletop_scene == null and ResourceLoader.load_threaded_get_status("res://scenes/TabletopViewPrototype.tscn") == ResourceLoader.THREAD_LOAD_LOADED:
		_tabletop_scene = ResourceLoader.load_threaded_get("res://scenes/TabletopViewPrototype.tscn") as PackedScene
		print("BATTLE_PREWARM_SCENE_COMPLETE elapsed_ms=%.3f" % (float(Time.get_ticks_usec() - _started_usec) / 1000.0))
		tabletop_scene_ready.emit(_tabletop_scene)
	if _pending_paths.is_empty() and _started_usec > 0 and not _textures_completed:
		var cache_stats := UnitMarker.visual_cache_stats()
		print("BATTLE_PREWARM_TEXTURES_COMPLETE elapsed_ms=%.3f texture_cache_entries=%d spriteframes_cache_entries=%d" % [float(Time.get_ticks_usec() - _started_usec) / 1000.0, int(cache_stats["texture_cache_entries"]), int(cache_stats["spriteframes_cache_entries"])])
		_textures_completed = true
	if _textures_completed and (_tabletop_scene != null or not _scene_requested):
		_started_usec = 0
		set_process(false)


func cached_tabletop_scene() -> PackedScene:
	return _tabletop_scene


func _load_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else {}
	return parsed as Dictionary if parsed is Dictionary else {}
