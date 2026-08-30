@tool
class_name ProvinceManager
extends RefCounted

const ProvinceBoundaryGeometryScript := preload("res://scripts/ProvinceBoundaryGeometry.gd")

# ── 缓存 ──────────────────────────────────────────────────────────────────
# province_id → province dict
var provinces_by_id: Dictionary = {}

# tile_key "q,r" → province_id
var province_id_by_tile_key: Dictionary = {}

# city id (from JSON cities[].id) → {province_id, tile_key}
var cities_by_id: Dictionary = {}


# ── 公开接口 ──────────────────────────────────────────────────────────────

func load_from_map_data(
	map_data: Dictionary,
	valid_tile_keys: Dictionary
) -> bool:
	provinces_by_id.clear()
	province_id_by_tile_key.clear()
	cities_by_id.clear()

	var raw_list: Array = map_data.get("provinces", [])
	if raw_list.is_empty():
		print("PROVINCE_LOAD_SUMMARY provinces=0 (no provinces field or empty array)")
		return true

	_build_cities_by_id(map_data)

	var all_success: bool = true

	for index: int in range(raw_list.size()):
		var raw_value: Variant = raw_list[index]
		if typeof(raw_value) != TYPE_DICTIONARY:
			push_error("PROVINCE_VALIDATION_ERROR index=%d: entry is not a Dictionary" % index)
			all_success = false
			continue

		var province_data: Dictionary = raw_value as Dictionary
		var result: Dictionary = _validate_and_cache(province_data, valid_tile_keys)
		if result.get("valid", false):
			var pid: String = result.get("province_id", "")
			var tile_count: int = result.get("tile_count", 0)
			var city_key_str: String = result.get("city_key", "")
			var owner: String = result.get("owner", "")
			print("PROVINCE_LOADED id=%s city=%s owner=%s tiles=%d" % [pid, city_key_str, owner, tile_count])
		else:
			all_success = false

	var province_count: int = provinces_by_id.size()
	var mapped_tiles: int = province_id_by_tile_key.size()
	print("PROVINCE_LOAD_SUMMARY provinces=%d mapped_tiles=%d" % [province_count, mapped_tiles])

	return all_success


func has_province_at_tile_key(tile_key: String) -> bool:
	return province_id_by_tile_key.has(tile_key)


func get_province_id_at_tile_key(tile_key: String) -> String:
	var pid: Variant = province_id_by_tile_key.get(tile_key, "")
	if typeof(pid) != TYPE_STRING:
		return ""
	return pid as String


func get_province_by_id(province_id: String) -> Dictionary:
	var value: Variant = provinces_by_id.get(province_id, {})
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	return value as Dictionary


func get_province_at_tile_key(tile_key: String) -> Dictionary:
	var pid: String = get_province_id_at_tile_key(tile_key)
	if pid == "":
		return {}
	return get_province_by_id(pid)


func get_all_provinces() -> Array:
	var result: Array = []
	for value: Variant in provinces_by_id.values():
		if typeof(value) == TYPE_DICTIONARY:
			result.append(value as Dictionary)
	return result


func get_province_count() -> int:
	return provinces_by_id.size()


func get_city_by_id(city_id: String) -> Dictionary:
	var value: Variant = cities_by_id.get(city_id, {})
	if typeof(value) != TYPE_DICTIONARY:
		return {}
	return value as Dictionary


func get_city_name_by_id(city_id: String) -> String:
	var city_data: Dictionary = get_city_by_id(city_id)
	return str(city_data.get("name", city_id))


# ── 内部方法 ──────────────────────────────────────────────────────────────

func _build_cities_by_id(map_data: Dictionary) -> void:
	cities_by_id.clear()
	var cities_value: Variant = map_data.get("cities", [])
	if typeof(cities_value) != TYPE_ARRAY:
		return

	var cities: Array = cities_value as Array
	for city_value: Variant in cities:
		if typeof(city_value) != TYPE_DICTIONARY:
			continue
		var city_data: Dictionary = city_value as Dictionary
		var city_id: String = str(city_data.get("id", ""))
		if city_id.is_empty():
			continue
		cities_by_id[city_id] = city_data


func _validate_and_cache(
	province_data: Dictionary,
	valid_tile_keys: Dictionary
) -> Dictionary:
	var result: Dictionary = {"valid": false}

	# province_id
	var pid: String = str(province_data.get("province_id", ""))
	if pid.is_empty():
		push_error("PROVINCE_VALIDATION_ERROR province_id is empty or missing")
		return result

	if provinces_by_id.has(pid):
		push_error("PROVINCE_VALIDATION_ERROR province_id='%s': duplicate province_id" % pid)
		return result

	# name
	var name_val: String = str(province_data.get("name", ""))
	if name_val.is_empty():
		push_error("PROVINCE_VALIDATION_ERROR province_id='%s': name is empty or missing" % pid)
		return result

	# city_key: must match a city id in map data
	var city_key_val: String = str(province_data.get("city_key", ""))
	if city_key_val.is_empty():
		push_error("PROVINCE_VALIDATION_ERROR province_id='%s': city_key is empty or missing" % pid)
		return result
	if not cities_by_id.has(city_key_val):
		push_error("PROVINCE_VALIDATION_ERROR province_id='%s': city_key='%s' does not match any city id in map data" % [pid, city_key_val])
		return result

	# owner
	var owner_val: String = str(province_data.get("owner", "normal"))
	var valid_owners: Array[String] = ["kingdom", "clan", "neutral"]
	if not valid_owners.has(owner_val):
		push_warning("PROVINCE_VALIDATION_WARNING province_id='%s': owner='%s' is not a standard value (kingdom/clan/neutral)" % [pid, owner_val])

	# tiles
	var tiles_value: Variant = province_data.get("tiles", [])
	if typeof(tiles_value) != TYPE_ARRAY:
		push_error("PROVINCE_VALIDATION_ERROR province_id='%s': tiles must be an array" % pid)
		return result

	var tiles: Array = tiles_value as Array
	if tiles.is_empty():
		push_error("PROVINCE_VALIDATION_ERROR province_id='%s': tiles array is empty" % pid)
		return result

	var tile_keys: Array[String] = []
	var seen_in_province: Dictionary = {}

	for tile_index: int in range(tiles.size()):
		var tile_entry_value: Variant = tiles[tile_index]
		if typeof(tile_entry_value) != TYPE_DICTIONARY:
			push_error("PROVINCE_VALIDATION_ERROR province_id='%s' tiles[%d]: entry is not a Dictionary" % [pid, tile_index])
			return result

		var tile_entry: Dictionary = tile_entry_value as Dictionary
		if not tile_entry.has("q") or not tile_entry.has("r"):
			push_error("PROVINCE_VALIDATION_ERROR province_id='%s' tiles[%d]: missing q or r" % [pid, tile_index])
			return result

		var tq: int = int(tile_entry.get("q", 0))
		var tr: int = int(tile_entry.get("r", 0))
		var tile_key: String = "%d,%d" % [tq, tr]

		# Check for duplicates within same province
		if seen_in_province.has(tile_key):
			push_error("PROVINCE_VALIDATION_ERROR province_id='%s' tile=(%d,%d): duplicate tile within same province" % [pid, tq, tr])
			return result
		seen_in_province[tile_key] = true

		# Check tile exists on map
		if not valid_tile_keys.has(tile_key):
			push_error("PROVINCE_VALIDATION_ERROR province_id='%s' tile=(%d,%d): tile does not exist on map" % [pid, tq, tr])
			return result

		# Check tile is not water
		var terrain_val: Variant = valid_tile_keys.get(tile_key, "")
		if typeof(terrain_val) == TYPE_STRING and terrain_val == "water":
			push_warning("PROVINCE_VALIDATION_WARNING province_id='%s' tile=(%d,%d): tile is water terrain, which may not be suitable for a province" % [pid, tq, tr])

		# Check for cross-province overlap
		if province_id_by_tile_key.has(tile_key):
			var existing_pid: String = str(province_id_by_tile_key.get(tile_key, ""))
			push_error("PROVINCE_VALIDATION_ERROR province_id='%s' tile=(%d,%d): already belongs to province '%s'" % [pid, tq, tr, existing_pid])
			return result

		tile_keys.append(tile_key)

	# building_capacity
	var building_cap: int = int(province_data.get("building_capacity", 0))
	if building_cap < 0:
		push_error("PROVINCE_VALIDATION_ERROR province_id='%s': building_capacity=%d is negative" % [pid, building_cap])
		return result

	# town_capacity
	var town_cap: int = int(province_data.get("town_capacity", 0))
	if town_cap < 0:
		push_error("PROVINCE_VALIDATION_ERROR province_id='%s': town_capacity=%d is negative" % [pid, town_cap])
		return result

	# status
	var status_val: String = str(province_data.get("status", "normal"))
	if status_val != "normal":
		push_warning("PROVINCE_VALIDATION_WARNING province_id='%s': status='%s' is not 'normal'; will not implement status logic in MVP" % [pid, status_val])

	var boundary_audit := ProvinceBoundaryGeometryScript.validate_topology(tiles)
	print("[ProvinceBoundaryAudit] province_id=%s tile_count=%d boundary_edge_count=%d boundary_vertex_count=%d open_vertex_count=%d branch_vertex_count=%d loop_count=%d closed_loop_count=%d contiguous=%s valid=%s" % [
		pid,
		int(boundary_audit.get("tile_count", 0)),
		int(boundary_audit.get("boundary_edge_count", 0)),
		int(boundary_audit.get("boundary_vertex_count", 0)),
		int(boundary_audit.get("open_vertex_count", 0)),
		int(boundary_audit.get("branch_vertex_count", 0)),
		int(boundary_audit.get("loop_count", 0)),
		int(boundary_audit.get("closed_loop_count", 0)),
		str(boundary_audit.get("contiguous", false)),
		str(boundary_audit.get("valid", false))
	])
	if not bool(boundary_audit.get("valid", false)):
		push_error("PROVINCE_BOUNDARY_VALIDATION_ERROR province_id='%s': boundary topology is not closed/contiguous" % pid)
		return result

	# ── All valid, add to caches ──
	var province_copy: Dictionary = province_data.duplicate(true)
	provinces_by_id[pid] = province_copy

	for tk: String in tile_keys:
		province_id_by_tile_key[tk] = pid

	# Link city_key → province_id（不覆写城市原有 name/owner 等字段）
	var existing_city_data: Variant = cities_by_id.get(city_key_val, {})
	if typeof(existing_city_data) == TYPE_DICTIONARY:
		var city_dict: Dictionary = existing_city_data as Dictionary
		city_dict["_province_id"] = pid
		city_dict["_province_tile_key"] = tile_keys[0] if not tile_keys.is_empty() else ""

	result["valid"] = true
	result["province_id"] = pid
	result["city_key"] = city_key_val
	result["owner"] = owner_val
	result["tile_count"] = tile_keys.size()

	return result
