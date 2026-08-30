class_name UnitDatabase
extends RefCounted


const DEFAULT_PATH := "res://data/units.json"

var _units: Dictionary = {}
var _loaded_path: String = ""
var _schema_version: int = 0
var validation_errors: Array[Dictionary] = []
var validation_warnings: Array[Dictionary] = []


func load_database(path: String = DEFAULT_PATH) -> bool:
	if path == _loaded_path and not _units.is_empty():
		return validation_errors.is_empty()
	_units.clear()
	validation_errors.clear()
	validation_warnings.clear()
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		_error("", "file", "cannot open %s (error %s)" % [path, FileAccess.get_open_error()])
		return false
	var json := JSON.new()
	var parse_result: int = json.parse(file.get_as_text())
	if parse_result != OK:
		_error("", "json", "%s:%d %s" % [path, json.get_error_line(), json.get_error_message()])
		return false
	if typeof(json.data) != TYPE_DICTIONARY:
		_error("", "root", "root must be an object")
		return false
	var root: Dictionary = json.data as Dictionary
	_schema_version = int(root.get("schema_version", 1))
	var units_value: Variant = root.get("units", root)
	if typeof(units_value) == TYPE_ARRAY:
		for entry: Variant in units_value as Array:
			if typeof(entry) != TYPE_DICTIONARY:
				_error("", "units", "unit entry must be an object")
				continue
			_insert_unit(entry as Dictionary)
	elif typeof(units_value) == TYPE_DICTIONARY:
		for key: Variant in (units_value as Dictionary).keys():
			var entry: Variant = (units_value as Dictionary)[key]
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var normalized: Dictionary = (entry as Dictionary).duplicate(true)
			if not normalized.has("unit_id"):
				normalized["unit_id"] = String(normalized.get("id", key))
			_insert_unit(normalized)
	else:
		_error("", "units", "units must be an array or object")
	_loaded_path = path
	validate()
	return validation_errors.is_empty()


func all_units() -> Dictionary:
	return _units


func all_unit_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in _units.keys():
		ids.append(String(key))
	ids.sort()
	return ids


func get_unit(unit_id: String) -> Dictionary:
	var value: Variant = _units.get(unit_id, {})
	return (value as Dictionary).duplicate(true) if typeof(value) == TYPE_DICTIONARY else {}


func has_unit(unit_id: String) -> bool:
	return _units.has(unit_id)


func producible_units_for_faction(faction_group: String) -> Array[String]:
	var result: Array[String] = []
	for unit_id: String in all_unit_ids():
		var unit: Dictionary = _units[unit_id]
		if bool(unit.get("producible", false)) and String(unit.get("faction_group", "")) == faction_group:
			result.append(unit_id)
	return result


func validate() -> Array[Dictionary]:
	validation_errors.clear()
	validation_warnings.clear()
	for unit_id: String in all_unit_ids():
		var unit: Dictionary = _units[unit_id]
		_validate_unit(unit_id, unit)
	return validation_errors


func _insert_unit(raw: Dictionary) -> void:
	var unit: Dictionary = _normalize_unit(raw)
	var unit_id: String = String(unit.get("unit_id", ""))
	if unit_id == "":
		_error("", "unit_id", "unit_id is required")
		return
	if _units.has(unit_id):
		_error(unit_id, "unit_id", "duplicate unit_id")
		return
	_units[unit_id] = unit


func _normalize_unit(raw: Dictionary) -> Dictionary:
	var unit: Dictionary = raw.duplicate(true)
	unit["unit_id"] = String(unit.get("unit_id", unit.get("id", "")))
	unit["id"] = unit["unit_id"]
	unit["display_name"] = String(unit.get("display_name", unit.get("name", unit["unit_id"])))
	unit["name"] = unit["display_name"]
	unit["faction_group"] = String(unit.get("faction_group", unit.get("faction", "neutral")))
	unit["faction"] = _runtime_faction(String(unit["faction_group"]))
	var categories: Array = unit.get("categories", []) as Array
	if categories.is_empty() and unit.has("class"):
		categories.append(String(unit["class"]))
	unit["categories"] = categories
	unit["class"] = String(unit.get("class", categories[0] if not categories.is_empty() else "support"))
	unit["tags"] = unit.get("tags", []) as Array
	unit["hp_max"] = int(unit.get("hp_max", unit.get("hp", 0)))
	unit["hp"] = unit["hp_max"]
	unit["move_points"] = int(unit.get("move_points", unit.get("move", 0)))
	unit["move"] = unit["move_points"]
	unit["armor_physical"] = float(unit.get("armor_physical", unit.get("physical_armor", 0.0)))
	unit["armor_magic"] = float(unit.get("armor_magic", unit.get("magic_armor", 0.0)))
	unit["physical_armor"] = unit["armor_physical"]
	unit["magic_armor"] = unit["armor_magic"]
	unit["attack_profiles"] = unit.get("attack_profiles", []) as Array
	var primary_profile: Dictionary = _primary_profile(unit["attack_profiles"] as Array)
	unit["attack"] = int(primary_profile.get("attack", 0))
	unit["attack_type"] = String(primary_profile.get("damage_type", "physical"))
	unit["range_min"] = int(primary_profile.get("range_min", 0 if primary_profile.is_empty() else 1))
	unit["range_max"] = int(primary_profile.get("range_max", 0 if primary_profile.is_empty() else 1))
	unit["cost"] = _normalized_cost(unit.get("cost", {}))
	unit["requires_nitre_upkeep"] = int((unit["cost"] as Dictionary).get("saltpeter", 0)) > 0
	unit["housing_mode"] = String(unit.get("housing_mode", "fixed"))
	unit["housing"] = int(unit.get("housing", 0))
	var minimum_level_value: Variant = unit.get("minimum_city_level", null)
	unit["minimum_city_level"] = null if minimum_level_value == null else int(minimum_level_value)
	unit["producible"] = bool(unit.get("producible", false))
	unit["production_facility"] = unit.get("production_facility", [])
	unit["production_facility_mode"] = String(unit.get("production_facility_mode", "any"))
	unit["abilities"] = unit.get("abilities", []) as Array
	unit["vision_terrain_modifiers"] = unit.get("vision_terrain_modifiers", {}) as Dictionary
	unit["placeholder_symbol"] = String(unit.get("placeholder_symbol", "?"))
	unit["placeholder_color_key"] = String(unit.get("placeholder_color_key", unit["faction_group"]))
	unit["is_engineer"] = String(unit["unit_id"]) == "engineer"
	unit["can_attack"] = not (unit["attack_profiles"] as Array).is_empty()
	unit["generates_zoc"] = bool(unit.get("generates_zoc", unit["class"] not in ["ranged", "navy", "support"]))
	unit["road_build_charges_max"] = int(unit.get("road_build_charges_max", 10 if bool(unit["is_engineer"]) else 0))
	unit["production_turns"] = int(unit.get("production_turns", 1))
	return unit


func _validate_unit(unit_id: String, unit: Dictionary) -> void:
	if String(unit.get("display_name", "")).strip_edges() == "":
		_error(unit_id, "display_name", "display_name is required")
	for field: String in ["armor_physical", "armor_magic"]:
		var armor: float = float(unit.get(field, -1.0))
		if armor < 0.0 or armor > 1.0:
			_error(unit_id, field, "armor must be in range 0..1")
	var profiles: Array = unit.get("attack_profiles", []) as Array
	for profile_value: Variant in profiles:
		if typeof(profile_value) != TYPE_DICTIONARY:
			_error(unit_id, "attack_profiles", "profile must be an object")
			continue
		var profile: Dictionary = profile_value as Dictionary
		var range_min: int = int(profile.get("range_min", 0))
		var range_max: int = int(profile.get("range_max", 0))
		if range_min < 1 or range_max < range_min:
			_error(unit_id, "attack_profiles.range", "invalid range %d..%d" % [range_min, range_max])
		if int(profile.get("attack", profile.get("fixed_damage", 0))) < 0:
			_error(unit_id, "attack_profiles.attack", "damage cannot be negative")
	for key: Variant in (unit.get("cost", {}) as Dictionary).keys():
		if int((unit["cost"] as Dictionary)[key]) < 0:
			_error(unit_id, "cost.%s" % String(key), "cost cannot be negative")
	for ability: Variant in unit.get("abilities", []):
		var id: String = AbilityRegistry.ability_id(ability)
		if id == "" or not AbilityRegistry.has_ability(id):
			_error(unit_id, "abilities", "unknown ability_id '%s'" % id)
	var producible: bool = bool(unit.get("producible", false))
	var housing_mode: String = String(unit.get("housing_mode", ""))
	if producible and housing_mode == "fixed" and int(unit.get("housing", 0)) <= 0:
		_error(unit_id, "housing", "producible fixed-housing unit requires positive housing")
	if producible:
		var level_value: Variant = unit.get("minimum_city_level", null)
		if typeof(level_value) != TYPE_INT or int(level_value) < 1 or int(level_value) > 6:
			_error(unit_id, "minimum_city_level", "producible unit requires city level 1..6")
	if unit_id == "engineer" and housing_mode != "exempt":
		_error(unit_id, "housing_mode", "engineer must be housing exempt")
	if unit_id == "transport_ship":
		if housing_mode != "inherited" or producible or not bool(unit.get("transformation_only", false)):
			_error(unit_id, "transport_ship", "transport ship must inherit housing and be transformation-only")
	if unit_id == "high_priest" and (int(unit.get("housing", 0)) != 50 or producible):
		_error(unit_id, "high_priest", "high priest must have housing 50 and be non-producible")
	var should_require_nitre: bool = int((unit.get("cost", {}) as Dictionary).get("saltpeter", 0)) > 0
	if bool(unit.get("requires_nitre_upkeep", false)) != should_require_nitre:
		_error(unit_id, "requires_nitre_upkeep", "must be derived from production cost")


func _runtime_faction(faction_group: String) -> String:
	match faction_group:
		"ally":
			return "kingdom"
		"enemy":
			return "clan"
		"tribal":
			return "tribal"
	return faction_group


func _primary_profile(profiles: Array) -> Dictionary:
	for profile_value: Variant in profiles:
		if typeof(profile_value) == TYPE_DICTIONARY and String((profile_value as Dictionary).get("kind", "")) == "ranged":
			return profile_value as Dictionary
	for profile_value: Variant in profiles:
		if typeof(profile_value) == TYPE_DICTIONARY:
			return profile_value as Dictionary
	return {}


func _normalized_cost(value: Variant) -> Dictionary:
	var result: Dictionary = {"gold": 0, "iron": 0, "horse": 0, "crystal": 0, "science": 0, "saltpeter": 0}
	if typeof(value) != TYPE_DICTIONARY:
		return result
	for key: Variant in result.keys():
		result[key] = int((value as Dictionary).get(key, 0))
	if (value as Dictionary).has("nitre"):
		result["saltpeter"] = int((value as Dictionary).get("nitre", 0))
	return result


func _error(unit_id: String, field: String, message: String) -> void:
	validation_errors.append({"unit_id": unit_id, "field": field, "message": message, "path": _loaded_path})
