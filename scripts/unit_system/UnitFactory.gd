class_name UnitFactory
extends RefCounted


static func create_instance_data(template: Dictionary, overrides: Dictionary = {}) -> Dictionary:
	var instance: Dictionary = template.duplicate(true)
	for key: Variant in overrides.keys():
		instance[key] = overrides[key]
	instance["unit_id"] = String(instance.get("unit_id", instance.get("id", "")))
	instance["id"] = instance["unit_id"]
	instance["unit_level"] = clampi(int(instance.get("unit_level", 0)), 0, 5)
	instance["experience"] = maxi(0, int(instance.get("experience", 0)))
	instance["statuses"] = _normalize_statuses(instance.get("statuses", []))
	instance["cooldowns"] = _normalize_dictionary(instance.get("cooldowns", {}))
	instance["summoned_unit_ids"] = instance.get("summoned_unit_ids", []) as Array
	instance["inherited_housing"] = int(instance.get("inherited_housing", 0))
	instance["nitre_ready"] = bool(instance.get("nitre_ready", true))
	instance["nitre_priority"] = int(instance.get("nitre_priority", 0))
	return ExperienceLevelService.apply_level_to_instance(instance)


static func migrate_legacy_instance(saved: Dictionary, database: UnitDatabase) -> Dictionary:
	var unit_id: String = String(saved.get("unit_id", saved.get("id", saved.get("unit_type", ""))))
	var template: Dictionary = database.get_unit(unit_id)
	if template.is_empty():
		return {
			"migration_error": "UNKNOWN_UNIT_ID",
			"unit_id": unit_id,
			"original": saved.duplicate(true),
		}
	var overrides: Dictionary = saved.duplicate(true)
	if overrides.has("level") and not overrides.has("unit_level"):
		overrides["unit_level"] = int(overrides["level"])
	if overrides.has("hp") and not overrides.has("current_hp"):
		overrides["current_hp"] = int(overrides["hp"])
	return create_instance_data(template, overrides)


static func effective_housing(instance: Dictionary) -> int:
	match String(instance.get("housing_mode", "fixed")):
		"exempt":
			return 0
		"inherited":
			return maxi(0, int(instance.get("inherited_housing", 0)))
		_:
			return maxi(0, int(instance.get("housing", 0)))


static func _normalize_statuses(value: Variant) -> Array:
	return (value as Array).duplicate(true) if typeof(value) == TYPE_ARRAY else []


static func _normalize_dictionary(value: Variant) -> Dictionary:
	return (value as Dictionary).duplicate(true) if typeof(value) == TYPE_DICTIONARY else {}
