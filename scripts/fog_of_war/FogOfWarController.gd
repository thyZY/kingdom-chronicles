class_name FogOfWarController
extends RefCounted

const HEX_LINE_OF_SIGHT_SCRIPT: Script = preload("res://scripts/fog_of_war/HexLineOfSight.gd")

enum CellVisibility { UNEXPLORED, EXPLORED, VISIBLE }
const DEFAULT_UNIT_VISION_RANGE := 2
const DEFAULT_CITY_VISION_RANGE := 2
const DEBUG_VISION_TERRAIN := false
const DEBUG_FOG_LOS_PERF := false
const IGNORE_NEGATIVE_VEGETATION_VISION_TAG := "ignore_negative_vegetation_vision"
const LOS_EPSILON := 0.0001

var current_visible_cells: Dictionary = {}
var explored_cells: Dictionary = {}
var last_changed_visible_cells: Dictionary = {}
var last_perf: Dictionary = {}
var _vision_offsets_cache: Dictionary = {}
var _los_helper: Variant = HEX_LINE_OF_SIGHT_SCRIPT.new()

func refresh_visibility(grid: HexGrid, debug_perf: bool = false, refresh_id: int = 0) -> Dictionary:
	var total_start_usec: int = Time.get_ticks_usec()
	var previous_visible_cells: Dictionary = current_visible_cells.duplicate()
	var source_start_usec: int = Time.get_ticks_usec()
	var friendly_units: Array[UnitMarker] = []
	if grid != null:
		# Vision is shared by faction, not controller: player, ally_ai and any
		# other living kingdom unit are all valid sources.
		for candidate: UnitMarker in grid._units_for_faction("kingdom"):
			if candidate != null and is_instance_valid(candidate) and candidate.hp > 0:
				friendly_units.append(candidate)
	var friendly_city_keys: Array[String] = []
	var enemy_unit_count: int = 0
	if grid != null:
		for city_key_value: Variant in grid.city_lookup.keys():
			var city_key := String(city_key_value)
			var city: Dictionary = grid.city_lookup[city_key] as Dictionary
			if String(city.get("owner", "neutral")) == "kingdom":
				friendly_city_keys.append(city_key)
		for unit_value: Variant in grid.unit_lookup.values():
			var unit := unit_value as UnitMarker
			if unit != null and is_instance_valid(unit) and unit.faction != "kingdom":
				enemy_unit_count += 1
	var source_end_usec: int = Time.get_ticks_usec()

	current_visible_cells.clear()
	var visible_start_usec: int = Time.get_ticks_usec()
	var los_perf: Dictionary = {
		"candidate_targets": 0,
		"los_checks": 0,
		"intermediate_cells_checked": 0,
		"blocked_targets": 0,
		"visible_targets": 0,
		"max_line_length": 0,
	}
	var los_height_cache: Dictionary = {}
	if grid != null:
		for unit: UnitMarker in friendly_units:
			if unit != null and is_instance_valid(unit) and unit.hp > 0:
				_reveal_radius(grid, Vector2i(unit.q, unit.r), get_effective_vision_radius(grid, unit), los_perf, los_height_cache)
		for city_key: String in friendly_city_keys:
			_reveal_radius(grid, grid._coord_from_key(city_key), DEFAULT_CITY_VISION_RANGE, los_perf, los_height_cache)
	var visible_end_usec: int = Time.get_ticks_usec()

	var explored_start_usec: int = Time.get_ticks_usec()
	for key: String in current_visible_cells.keys():
		explored_cells[key] = true
	var explored_end_usec: int = Time.get_ticks_usec()

	last_changed_visible_cells.clear()
	for old_key: Variant in previous_visible_cells.keys():
		if not current_visible_cells.has(old_key):
			last_changed_visible_cells[String(old_key)] = true
	for new_key: Variant in current_visible_cells.keys():
		if not previous_visible_cells.has(new_key):
			last_changed_visible_cells[String(new_key)] = true

	last_perf = {
		"refresh_id": refresh_id,
		"vision_sources_collect_us": source_end_usec - source_start_usec,
		"current_visible_cells_us": visible_end_usec - visible_start_usec,
		"explored_cells_us": explored_end_usec - explored_start_usec,
		"friendly_source_count": friendly_units.size() + friendly_city_keys.size(),
		"enemy_unit_count": enemy_unit_count,
		"total_unit_count": grid.unit_lookup.size() if grid != null else 0,
		"map_cell_count": grid.tile_nodes.size() if grid != null else 0,
		"visible_cell_count": current_visible_cells.size(),
		"changed_visible_cell_count": last_changed_visible_cells.size(),
		"candidate_targets": los_perf["candidate_targets"],
		"los_checks": los_perf["los_checks"],
		"intermediate_cells_checked": los_perf["intermediate_cells_checked"],
		"blocked_targets": los_perf["blocked_targets"],
		"visible_targets": los_perf["visible_targets"],
		"max_line_length": los_perf["max_line_length"],
		"los_cache_entries": _los_helper.get_cached_line_count(),
		"visibility_calc_ms": float(visible_end_usec - visible_start_usec) / 1000.0,
		"total_refresh_ms": float(Time.get_ticks_usec() - total_start_usec) / 1000.0,
		"controller_total_us": Time.get_ticks_usec() - total_start_usec,
	}
	if DEBUG_FOG_LOS_PERF:
		print("[FogLOSPerf] sources=%d candidates=%d los_checks=%d intermediate=%d blocked=%d visible=%d max_line=%d visibility_ms=%.3f total_ms=%.3f" % [
			last_perf["friendly_source_count"],
			last_perf["candidate_targets"],
			last_perf["los_checks"],
			last_perf["intermediate_cells_checked"],
			last_perf["blocked_targets"],
			last_perf["visible_targets"],
			last_perf["max_line_length"],
			last_perf["visibility_calc_ms"],
			last_perf["total_refresh_ms"],
		])
	return last_perf

func get_effective_vision_radius(grid: HexGrid, unit: UnitMarker) -> int:
	if unit == null or not is_instance_valid(unit):
		return DEFAULT_UNIT_VISION_RANGE
	var base_radius: int = maxi(0, unit.vision_radius)
	var terrain_id := ""
	var elevation_modifier: int = 0
	var vegetation_modifier: int = 0
	var unit_modifier: int = 0
	if grid != null:
		var source_key := _key(Vector2i(unit.q, unit.r))
		terrain_id = String(grid.tile_lookup.get(source_key, ""))
		var terrain_value: Variant = grid.terrain_config.get(terrain_id, {})
		if typeof(terrain_value) == TYPE_DICTIONARY:
			var terrain_data := terrain_value as Dictionary
			if terrain_data.has("vision_elevation_modifier") or terrain_data.has("vision_vegetation_modifier"):
				elevation_modifier = int(terrain_data.get("vision_elevation_modifier", 0))
				vegetation_modifier = int(terrain_data.get("vision_vegetation_modifier", 0))
			else:
				elevation_modifier = int(terrain_data.get("vision_radius_modifier", 0))
		unit_modifier = int(unit.vision_terrain_modifiers.get(terrain_id, 0))
	if vegetation_modifier < 0 and unit.tags.has(IGNORE_NEGATIVE_VEGETATION_VISION_TAG):
		vegetation_modifier = 0
	var effective_radius: int = maxi(1, base_radius + elevation_modifier + vegetation_modifier + unit_modifier)
	if DEBUG_VISION_TERRAIN:
		print("[VisionTerrain] unit=%s cell=%d,%d terrain=%s base_radius=%d elevation_modifier=%d vegetation_modifier=%d unit_modifier=%d effective_radius=%d" % [
			unit.unit_id, unit.q, unit.r, terrain_id, base_radius, elevation_modifier, vegetation_modifier, unit_modifier, effective_radius
		])
	return effective_radius

func get_cell_visibility(cell: Vector2i) -> CellVisibility:
	return get_cell_visibility_key(_key(cell))

func get_cell_visibility_key(key: String) -> CellVisibility:
	if current_visible_cells.has(key): return CellVisibility.VISIBLE
	if explored_cells.has(key): return CellVisibility.EXPLORED
	return CellVisibility.UNEXPLORED

func is_cell_visible(cell: Vector2i) -> bool:
	return get_cell_visibility(cell) == CellVisibility.VISIBLE

func is_cell_explored(cell: Vector2i) -> bool:
	return explored_cells.has(_key(cell))

func is_entity_visible_to_player(entity: UnitMarker) -> bool:
	return entity != null and (entity.faction == "kingdom" or is_cell_visible(Vector2i(entity.q, entity.r)))

func _reveal_radius(grid: HexGrid, origin: Vector2i, radius: int, los_perf: Dictionary, los_height_cache: Dictionary = {}) -> void:
	var source_ground_height := _terrain_los_heights(grid, origin, los_height_cache).x
	for offset_value: Variant in _vision_offsets(radius):
		var offset: Vector2i = offset_value
		var cell := origin + offset
		var key := _key(cell)
		if not grid.tile_nodes.has(key):
			continue
		if offset == Vector2i.ZERO:
			current_visible_cells[key] = true
			continue
		los_perf["candidate_targets"] = int(los_perf["candidate_targets"]) + 1
		if _has_line_of_sight(grid, origin, offset, los_perf, source_ground_height, los_height_cache):
			current_visible_cells[key] = true
			los_perf["visible_targets"] = int(los_perf["visible_targets"]) + 1
		else:
			los_perf["blocked_targets"] = int(los_perf["blocked_targets"]) + 1

func _has_line_of_sight(grid: HexGrid, source: Vector2i, relative_target: Vector2i, los_perf: Dictionary, source_ground_height: float = -1000000.0, los_height_cache: Dictionary = {}) -> bool:
	var intermediate_offsets: Array = _los_helper.get_intermediate_offsets(relative_target)
	los_perf["los_checks"] = int(los_perf["los_checks"]) + 1
	los_perf["max_line_length"] = maxi(int(los_perf["max_line_length"]), intermediate_offsets.size() + 1)
	if intermediate_offsets.is_empty():
		return true
	var distance := intermediate_offsets.size() + 1
	if source_ground_height < -999999.0:
		source_ground_height = _terrain_los_heights(grid, source, los_height_cache).x
	var source_eye_height := source_ground_height + 1.0
	var target_eye_height := _terrain_los_heights(grid, source + relative_target, los_height_cache).x + 1.0
	for index in range(intermediate_offsets.size()):
		var intermediate_cell: Vector2i = source + intermediate_offsets[index]
		los_perf["intermediate_cells_checked"] = int(los_perf["intermediate_cells_checked"]) + 1
		var intermediate_key := _key(intermediate_cell)
		if not grid.tile_nodes.has(intermediate_key):
			continue
		var line_height := lerpf(source_eye_height, target_eye_height, float(index + 1) / float(distance))
		if _terrain_los_heights(grid, intermediate_cell, los_height_cache).y >= line_height - LOS_EPSILON:
			return false
	return true

func _terrain_los_heights(grid: HexGrid, cell: Vector2i, los_height_cache: Dictionary) -> Vector2:
	var terrain_id := String(grid.tile_lookup.get(_key(cell), ""))
	if los_height_cache.has(terrain_id):
		return los_height_cache[terrain_id] as Vector2
	var terrain_value: Variant = grid.terrain_config.get(terrain_id, {})
	if typeof(terrain_value) != TYPE_DICTIONARY:
		los_height_cache[terrain_id] = Vector2.ZERO
		return Vector2.ZERO
	var terrain_data := terrain_value as Dictionary
	var ground_height := float(terrain_data.get("vision_los_ground_height", 0.0))
	var heights := Vector2(ground_height, ground_height + float(terrain_data.get("vision_los_vegetation_height", 0.0)))
	los_height_cache[terrain_id] = heights
	return heights

func _vision_offsets(radius: int) -> Array:
	if _vision_offsets_cache.has(radius):
		return _vision_offsets_cache[radius] as Array
	var offsets: Array = []
	for q: int in range(-radius, radius + 1):
		var min_r: int = maxi(-radius, -q - radius)
		var max_r: int = mini(radius, -q + radius)
		for r: int in range(min_r, max_r + 1):
			offsets.append(Vector2i(q, r))
	_vision_offsets_cache[radius] = offsets
	return offsets

func _key(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]
