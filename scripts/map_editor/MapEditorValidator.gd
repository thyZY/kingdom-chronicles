class_name MapEditorValidator
extends RefCounted

const UNIT_DATABASE_SCRIPT := preload("res://scripts/unit_system/UnitDatabase.gd")
const CITY_LEVEL_RULES := {
	1: {"inner_slots": 1},
	2: {"inner_slots": 2},
	3: {"inner_slots": 2},
	4: {"inner_slots": 3},
	5: {"inner_slots": 4},
	6: {"inner_slots": 5}
}
const CITY_TYPE_MAX_LEVEL := {
	"kingdom_capital": 6,
	"neutral_town": 3,
	"clan_stronghold": 4
}

var terrain_config: Dictionary = {}
var unit_config: Dictionary = {}
var general_config: Dictionary = {}
var building_config: Dictionary = {}


func load_reference_data(terrain_path: String = "res://data/terrains.json", unit_path: String = "res://data/units.json", general_path: String = "res://data/generals.json", building_path: String = "res://data/buildings.json") -> void:
	terrain_config = _load_dictionary(terrain_path)
	var database: UnitDatabase = UNIT_DATABASE_SCRIPT.new()
	database.load_database(unit_path)
	unit_config = database.all_units()
	var generals_root: Dictionary = _load_dictionary(general_path)
	general_config.clear()
	var generals_value: Variant = generals_root.get("generals", [])
	if typeof(generals_value) == TYPE_ARRAY:
		for entry: Variant in generals_value as Array:
			if typeof(entry) == TYPE_DICTIONARY:
				var general: Dictionary = entry as Dictionary
				general_config[String(general.get("general_id", ""))] = general
	building_config = _load_dictionary(building_path)


func validate_map(map_data: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var valid_tiles: Dictionary = _tile_lookup(map_data.get("tiles", []))
	if valid_tiles.is_empty():
		errors.append("地图没有有效 tiles")

	_validate_tiles(map_data.get("tiles", []), valid_tiles, errors)
	_validate_cities(map_data.get("cities", []), valid_tiles, errors, warnings)
	_validate_units(map_data.get("initial_units", map_data.get("units", [])), valid_tiles, errors)
	_validate_provinces(map_data.get("provinces", []), valid_tiles, map_data.get("cities", []), errors, warnings)
	if not map_data.has("edges") or typeof(map_data.get("edges")) != TYPE_ARRAY:
		warnings.append("缺少 edges 数组，保存时会补齐为空数组")

	return {"ok": errors.is_empty(), "errors": errors, "warnings": warnings}


func _validate_tiles(tiles_value: Variant, valid_tiles: Dictionary, errors: Array[String]) -> void:
	if typeof(tiles_value) != TYPE_ARRAY:
		errors.append("tiles 必须是数组")
		return
	for tile_value: Variant in tiles_value as Array:
		if typeof(tile_value) != TYPE_DICTIONARY:
			errors.append("tiles 中存在非对象项")
			continue
		var tile: Dictionary = tile_value as Dictionary
		var terrain_id: String = String(tile.get("terrain", ""))
		if terrain_id.is_empty() or not terrain_config.has(terrain_id):
			errors.append("tile (%d,%d) 的 terrain 无效：%s" % [int(tile.get("q", 0)), int(tile.get("r", 0)), terrain_id])


func _validate_cities(cities_value: Variant, valid_tiles: Dictionary, errors: Array[String], warnings: Array[String]) -> void:
	if typeof(cities_value) != TYPE_ARRAY:
		errors.append("cities 必须是数组")
		return
	var seen_ids: Dictionary = {}
	var seen_tiles: Dictionary = {}
	for city_value: Variant in cities_value as Array:
		if typeof(city_value) != TYPE_DICTIONARY:
			errors.append("cities 中存在非对象项")
			continue
		var city: Dictionary = city_value as Dictionary
		var city_id: String = String(city.get("city_id", city.get("id", "")))
		var key: String = _key(int(city.get("q", 0)), int(city.get("r", 0)))
		if city_id.is_empty() or seen_ids.has(city_id):
			errors.append("城市 city_id 缺失或重复：%s" % city_id)
		seen_ids[city_id] = true
		if not valid_tiles.has(key):
			errors.append("城市 %s 不在地图 tiles 内" % city_id)
		if seen_tiles.has(key):
			errors.append("城市位置重复：%s" % key)
		seen_tiles[key] = true
		var city_type: String = String(city.get("city_type", "neutral_town"))
		var level: int = int(city.get("city_level", city.get("level", 1)))
		var max_level: int = int(CITY_TYPE_MAX_LEVEL.get(city_type, 3))
		if level < 1 or level > max_level:
			errors.append("城市 %s 等级 %d 超出 %s 上限 %d" % [city_id, level, city_type, max_level])
		if not CITY_LEVEL_RULES.has(level):
			warnings.append("城市 %s 使用了未定义的等级规则：%d" % [city_id, level])
		var base_terrain: String = String(city.get("base_terrain", ""))
		if base_terrain not in ["plain", "hill"]:
			errors.append("城市 %s 的 base_terrain 必须是 plain 或 hill" % city_id)
		_validate_city_buildings(city, city_id, errors)


func _validate_city_buildings(city: Dictionary, city_id: String, errors: Array[String]) -> void:
	var buildings_value: Variant = city.get("buildings", {})
	if typeof(buildings_value) == TYPE_DICTIONARY:
		for building_id_value: Variant in (buildings_value as Dictionary).keys():
			var building_id: String = String(building_id_value)
			var building_level: int = int((buildings_value as Dictionary).get(building_id, 0))
			if building_level <= 0:
				continue
			if not building_config.has(building_id):
				errors.append("城市 %s 建筑不存在：%s" % [city_id, building_id])
				continue
			var building: Dictionary = building_config[building_id] as Dictionary
			if String(building.get("category", "")).begins_with("province"):
				errors.append("城市 %s 使用了行省建筑：%s" % [city_id, building_id])
			if building_level > int(building.get("max_level", 1)):
				errors.append("城市 %s 建筑 %s 等级超出上限" % [city_id, building_id])


func _validate_units(units_value: Variant, valid_tiles: Dictionary, errors: Array[String]) -> void:
	if typeof(units_value) != TYPE_ARRAY:
		errors.append("initial_units 必须是数组")
		return
	var occupancy: Dictionary = {}
	var general_ids: Dictionary = {}
	for unit_value: Variant in units_value as Array:
		if typeof(unit_value) != TYPE_DICTIONARY:
			errors.append("initial_units 中存在非对象项")
			continue
		var record: Dictionary = unit_value as Dictionary
		var unit_id: String = String(record.get("unit_id", record.get("unit_type", "")))
		if unit_id.is_empty() or not unit_config.has(unit_id):
			errors.append("单位 unit_id 无效：%s" % unit_id)
		var key: String = _key(int(record.get("q", 0)), int(record.get("r", 0)))
		if not valid_tiles.has(key):
			errors.append("单位 %s 不在地图 tiles 内" % unit_id)
		var unit: Dictionary = unit_config.get(unit_id, {}) as Dictionary
		var role: String = "engineer" if bool(unit.get("is_engineer", unit_id == "engineer")) else "combat"
		var occupied: Dictionary = occupancy.get(key, {}) as Dictionary
		if occupied.has(role):
			errors.append("位置 %s 重复放置%s单位" % [key, "工程" if role == "engineer" else "战斗"])
		occupied[role] = true
		occupancy[key] = occupied
		var general_id: String = String(record.get("general_id", ""))
		if not general_id.is_empty():
			if not general_config.has(general_id):
				errors.append("单位 %s 绑定了不存在的将领：%s" % [unit_id, general_id])
			if general_ids.has(general_id):
				errors.append("将领重复绑定：%s" % general_id)
			general_ids[general_id] = true


func _validate_provinces(provinces_value: Variant, valid_tiles: Dictionary, cities_value: Variant, errors: Array[String], warnings: Array[String]) -> void:
	if typeof(provinces_value) != TYPE_ARRAY:
		errors.append("provinces 必须是数组")
		return
	var city_ids: Dictionary = {}
	var city_records: Dictionary = {}
	if typeof(cities_value) == TYPE_ARRAY:
		for city_value: Variant in cities_value as Array:
			if typeof(city_value) == TYPE_DICTIONARY:
				var city: Dictionary = city_value as Dictionary
				var city_id: String = String(city.get("city_id", city.get("id", "")))
				city_ids[city_id] = true
				city_records[city_id] = city
	var province_ids: Dictionary = {}
	var claimed_tiles: Dictionary = {}
	for province_value: Variant in provinces_value as Array:
		if typeof(province_value) != TYPE_DICTIONARY:
			errors.append("provinces 中存在非对象项")
			continue
		var province: Dictionary = province_value as Dictionary
		var province_id: String = String(province.get("province_id", ""))
		if province_id.is_empty() or province_ids.has(province_id):
			errors.append("行省 province_id 缺失或重复：%s" % province_id)
		province_ids[province_id] = true
		var province_tiles: Variant = province.get("tiles", [])
		if typeof(province_tiles) != TYPE_ARRAY or (province_tiles as Array).is_empty():
			errors.append("行省 %s 没有边界 tiles" % province_id)
			continue
		for tile_value: Variant in province_tiles as Array:
			var tile_key: String = _province_tile_key(tile_value)
			if tile_key.is_empty() or not valid_tiles.has(tile_key):
				errors.append("行省 %s 含有无效 tile：%s" % [province_id, tile_key])
			elif claimed_tiles.has(tile_key):
				errors.append("行省边界重叠：%s" % tile_key)
			else:
				claimed_tiles[tile_key] = province_id
		if typeof(province_tiles) == TYPE_ARRAY and not (province_tiles as Array).is_empty():
			if not ProvinceBoundaryTool.are_tiles_connected(province_tiles as Array):
				warnings.append("行省 %s 的边界不是连通区域" % province_id)
		var city_key: String = String(province.get("city_key", ""))
		if city_key.is_empty() or not city_ids.has(city_key):
			errors.append("行省 %s 的 city_key 无效：%s" % [province_id, city_key])
		elif typeof(province_tiles) == TYPE_ARRAY:
			var city: Dictionary = city_records.get(city_key, {}) as Dictionary
			var city_tile_key: String = "%d,%d" % [int(city.get("q", 0)), int(city.get("r", 0))]
			var province_tile_keys: Dictionary = {}
			for tile_value: Variant in province_tiles as Array:
				province_tile_keys[_province_tile_key(tile_value)] = true
			if not province_tile_keys.has(city_tile_key):
				errors.append("行省 %s 的中心城市不在边界内" % province_id)
		var owner: String = String(province.get("owner", ""))
		if owner.is_empty():
			warnings.append("行省 %s 没有 owner" % province_id)
		elif city_records.has(city_key) and owner != String((city_records[city_key] as Dictionary).get("owner", "")):
			errors.append("行省 %s 与中心城市 owner 不一致" % province_id)
		_validate_province_buildings(province, province_id, errors)


func _validate_province_buildings(province: Dictionary, province_id: String, errors: Array[String]) -> void:
	var buildings_value: Variant = province.get("buildings", [])
	if typeof(buildings_value) != TYPE_ARRAY:
		return
	for building_value: Variant in buildings_value as Array:
		if typeof(building_value) != TYPE_DICTIONARY:
			errors.append("行省 %s 的 buildings 含非对象项" % province_id)
			continue
		var building: Dictionary = building_value as Dictionary
		var building_id: String = String(building.get("building_id", building.get("building_type", building.get("id", ""))))
		if not building_config.has(building_id):
			errors.append("行省 %s 建筑不存在：%s" % [province_id, building_id])
			continue
		var category: String = String((building_config[building_id] as Dictionary).get("category", ""))
		if category not in ["province", "province_township", "province_defense"]:
			errors.append("行省 %s 使用了非行省建筑：%s" % [province_id, building_id])


func _tile_lookup(tiles_value: Variant) -> Dictionary:
	var lookup: Dictionary = {}
	if typeof(tiles_value) != TYPE_ARRAY:
		return lookup
	for tile_value: Variant in tiles_value as Array:
		if typeof(tile_value) == TYPE_DICTIONARY:
			var tile: Dictionary = tile_value as Dictionary
			lookup[_key(int(tile.get("q", 0)), int(tile.get("r", 0)))] = true
	return lookup


func _province_tile_key(value: Variant) -> String:
	if typeof(value) == TYPE_STRING:
		return String(value)
	if typeof(value) == TYPE_DICTIONARY:
		var tile: Dictionary = value as Dictionary
		return _key(int(tile.get("q", 0)), int(tile.get("r", 0)))
	return ""


func _key(q: int, r: int) -> String:
	return "%d,%d" % [q, r]


func _load_dictionary(path: String) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed as Dictionary if typeof(parsed) == TYPE_DICTIONARY else {}
