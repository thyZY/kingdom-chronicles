class_name ProvinceBuildingRules
extends RefCounted

const PROVINCE_CATEGORIES: Array[String] = ["province", "province_township", "province_defense"]


static func is_province_building(building: Dictionary) -> bool:
	return String(building.get("category", "")) in PROVINCE_CATEGORIES


static func allowed_building_ids(buildings: Dictionary) -> Array[String]:
	var ids: Array[String] = []
	for building_id_value: Variant in buildings.keys():
		var building_id: String = String(building_id_value)
		var value: Variant = buildings.get(building_id, {})
		if typeof(value) == TYPE_DICTIONARY and is_province_building(value as Dictionary):
			ids.append(building_id)
	ids.sort()
	return ids


static func can_place(building: Dictionary, province: Dictionary, q: int, r: int) -> Dictionary:
	if not is_province_building(building):
		return {"ok": false, "reason": "不是行省建筑"}
	var province_tiles: Dictionary = {}
	var tiles_value: Variant = province.get("tiles", [])
	if typeof(tiles_value) == TYPE_ARRAY:
		for tile_value: Variant in tiles_value as Array:
			if typeof(tile_value) == TYPE_DICTIONARY:
				var tile: Dictionary = tile_value as Dictionary
				province_tiles["%d,%d" % [int(tile.get("q", 0)), int(tile.get("r", 0))]] = true
			else:
				province_tiles[String(tile_value)] = true
	if not province_tiles.has("%d,%d" % [q, r]):
		return {"ok": false, "reason": "建筑位置不在行省边界内"}
	return {"ok": true, "reason": ""}

