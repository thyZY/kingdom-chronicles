class_name ProductionRuleService
extends RefCounted


const OK := "OK"
const UNIT_NOT_PRODUCIBLE := "UNIT_NOT_PRODUCIBLE"
const FACTION_MISMATCH := "FACTION_MISMATCH"
const CITY_LEVEL_TOO_LOW := "CITY_LEVEL_TOO_LOW"
const FACILITY_MISSING := "FACILITY_MISSING"
const FACILITY_DISABLED := "FACILITY_DISABLED"
const HOUSING_INSUFFICIENT := "HOUSING_INSUFFICIENT"
const PRODUCTION_SLOT_FULL := "PRODUCTION_SLOT_FULL"
const STORAGE_SLOT_FULL := "STORAGE_SLOT_FULL"
const RESOURCE_INSUFFICIENT := "RESOURCE_INSUFFICIENT"


static func validate(unit: Dictionary, city: Dictionary, state: Dictionary) -> Dictionary:
	if not bool(unit.get("producible", false)):
		return _fail(UNIT_NOT_PRODUCIBLE)
	var expected_faction: String = String(state.get("faction_group", ""))
	if expected_faction != "" and String(unit.get("faction_group", "")) != expected_faction:
		return _fail(FACTION_MISMATCH)
	var failures: Array[Dictionary] = []
	var facility_check: Dictionary = _validate_facility(unit, state)
	if not bool(facility_check.get("ok", false)):
		failures.append(facility_check)
	var required_level: int = int(unit.get("minimum_city_level", 0))
	var current_level: int = int(city.get("city_level", 1))
	if current_level < required_level:
		failures.append(_fail(CITY_LEVEL_TOO_LOW, {"required_city_level": required_level, "current_city_level": current_level}))
	if int(state.get("production_slots_used", 0)) >= int(state.get("production_slots_total", 1)):
		failures.append(_fail(PRODUCTION_SLOT_FULL))
	var future_capacity: int = int(state.get("display_slots_available", 0)) + int(state.get("storage_slots_available", 0))
	if future_capacity <= 0:
		failures.append(_fail(STORAGE_SLOT_FULL))
	var housing_required: int = UnitFactory.effective_housing(unit)
	var housing_available: int = int(state.get("housing_available", 0))
	if housing_required > housing_available:
		failures.append(_fail(HOUSING_INSUFFICIENT, {"required_housing": housing_required, "available_housing": housing_available}))
	var resources: Dictionary = state.get("resources", {}) as Dictionary
	var cost: Dictionary = unit.get("cost", {}) as Dictionary
	var missing: Dictionary = {}
	for key: Variant in cost.keys():
		var amount: int = int(cost[key])
		if int(resources.get(key, 0)) < amount:
			missing[key] = amount - int(resources.get(key, 0))
	if not missing.is_empty():
		failures.append(_fail(RESOURCE_INSUFFICIENT, {"missing_resources": missing}))
	if not failures.is_empty():
		var primary: Dictionary = failures[0].duplicate(true)
		var all_reasons: Array[String] = []
		for failure: Dictionary in failures:
			all_reasons.append(primary_failure_text(failure))
		primary["all_reasons"] = all_reasons
		return primary
	return {"ok": true, "reason": OK, "housing_required": housing_required, "cost": cost.duplicate(true)}


static func consume_resources_after_validation(validation: Dictionary, resources: Dictionary) -> Dictionary:
	if not bool(validation.get("ok", false)):
		return resources.duplicate(true)
	var result: Dictionary = resources.duplicate(true)
	for key: Variant in (validation.get("cost", {}) as Dictionary).keys():
		result[key] = int(result.get(key, 0)) - int((validation["cost"] as Dictionary)[key])
	return result


static func failure_text(result: Dictionary) -> String:
	var all_reasons: Array = result.get("all_reasons", []) as Array
	if all_reasons.size() > 1:
		var lines: Array[String] = ["当前不可生产原因："]
		for reason: Variant in all_reasons:
			lines.append("• %s" % String(reason))
		return "\n".join(lines)
	return _failure_detail_text(result)


static func reason_type(result: Dictionary) -> String:
	match String(result.get("reason", "")):
		FACILITY_MISSING, FACILITY_DISABLED:
			return "facility"
		CITY_LEVEL_TOO_LOW:
			return "city_level"
		PRODUCTION_SLOT_FULL, STORAGE_SLOT_FULL:
			return "queue"
		HOUSING_INSUFFICIENT:
			return "housing"
		RESOURCE_INSUFFICIENT:
			return "resources"
		_:
			return "other"


static func primary_failure_text(result: Dictionary) -> String:
	match String(result.get("reason", "")):
		CITY_LEVEL_TOO_LOW:
			return "需要城市%s" % _roman(int(result.get("required_city_level", 0)))
		HOUSING_INSUFFICIENT:
			return "\u4f4f\u623f\u4e0d\u8db3"
		FACILITY_MISSING:
			return "需要%s" % _facility_display_name(String(result.get("facility", "")))
		FACILITY_DISABLED:
			return "%s暂不可用" % _facility_display_name(String(result.get("facility", "")))
		PRODUCTION_SLOT_FULL:
			return "队列已满"
		STORAGE_SLOT_FULL:
			return "生产存放槽已满"
		RESOURCE_INSUFFICIENT:
			var missing: Dictionary = result.get("missing_resources", {}) as Dictionary
			if not missing.is_empty():
				return "%s不足" % _resource_display_name(String(missing.keys()[0]))
			return "资源不足"
		UNIT_NOT_PRODUCIBLE:
			return "\u8be5\u5355\u4f4d\u4e0d\u53ef\u751f\u4ea7"
		FACTION_MISMATCH:
			return "阵营不匹配"
		_:
			return "\u65e0\u6cd5\u751f\u4ea7"


static func _failure_detail_text(result: Dictionary) -> String:
	match String(result.get("reason", "")):
		CITY_LEVEL_TOO_LOW:
			return "%s\n当前城市等级：%s" % [
				primary_failure_text(result),
				_roman(int(result.get("current_city_level", 0))),
			]
		RESOURCE_INSUFFICIENT:
			var missing: Dictionary = result.get("missing_resources", {}) as Dictionary
			if missing.is_empty():
				return primary_failure_text(result)
			var details: Array[String] = []
			for key: Variant in missing.keys():
				details.append("%s缺少%s" % [_resource_display_name(String(key)), str(int(missing[key]))])
			return "%s\n%s" % [primary_failure_text(result), "、".join(details)]
		_:
			return primary_failure_text(result)


static func _facility_display_name(facility: String) -> String:
	return {
		"barracks": "军营",
		"province_barracks": "行省军营",
		"stable": "马厩",
		"province_stable": "马厩",
		"workshop": "工坊",
		"port": "港口",
		"magic_academy": "魔法学院",
	}.get(facility, "对应生产设施")


static func _resource_display_name(resource: String) -> String:
	return {
		"gold": "金币",
		"iron": "铁",
		"horse": "马",
		"crystal": "魔晶",
		"saltpeter": "硝石",
		"housing": "住房",
	}.get(resource, resource)


static func _validate_facility(unit: Dictionary, state: Dictionary) -> Dictionary:
	var required_value: Variant = unit.get("production_facility", [])
	var required: Array = []
	if typeof(required_value) == TYPE_STRING:
		required.append(String(required_value))
	elif typeof(required_value) == TYPE_ARRAY:
		required = required_value as Array
	if required.is_empty():
		return {"ok": true}
	var facilities: Dictionary = state.get("facilities", {}) as Dictionary
	var disabled: Dictionary = state.get("disabled_facilities", {}) as Dictionary
	if String(unit.get("production_facility_mode", "any")) == "all":
		for facility_value: Variant in required:
			var facility: String = String(facility_value)
			if not bool(facilities.get(facility, false)):
				return _fail(FACILITY_MISSING, {"facility": facility})
			if bool(disabled.get(facility, false)):
				return _fail(FACILITY_DISABLED, {"facility": facility})
		return {"ok": true}
	for facility_value: Variant in required:
		var facility: String = String(facility_value)
		if not bool(facilities.get(facility, false)):
			continue
		if bool(disabled.get(facility, false)):
			return _fail(FACILITY_DISABLED, {"facility": facility})
		return {"ok": true}
	return _fail(FACILITY_MISSING, {"facility": String(required[0])})


static func _fail(reason: String, extra: Dictionary = {}) -> Dictionary:
	var result: Dictionary = {"ok": false, "reason": reason}
	for key: Variant in extra.keys():
		result[key] = extra[key]
	return result


static func _roman(level: int) -> String:
	return {1: "\u2160", 2: "\u2161", 3: "\u2162", 4: "\u2163", 5: "\u2164", 6: "\u2165"}.get(level, str(level))
