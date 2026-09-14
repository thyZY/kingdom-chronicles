class_name CombatModifierCollector
extends RefCounted


static func collect(
	attacker: Dictionary,
	target: Dictionary,
	context: Dictionary,
	ability_modifiers: Dictionary
) -> Dictionary:
	var records: Array = []
	_append(records, "nearby_attack_aura", float(context.get("nearby_base_attack_bonus_percent", 0.0)))
	for general_record_value: Variant in context.get("general_modifier_records", []):
		if general_record_value is Dictionary:
			var general_record := general_record_value as Dictionary
			# Flat attack records are already applied through context.fixed_attack.
			# They remain visible in diagnostics but never enter the percent total.
			if _is_fixed_attack_record(general_record):
				records.append(general_record.duplicate(true))
			else:
				_append(records, String(general_record.get("source", "general")), float(general_record.get("value", 0.0)))
	_append(records, "attacker_terrain", float(context.get("attacker_terrain_attack", 0.0)))
	_append(records, "target_terrain", -float(context.get("target_terrain_defense", 0.0)))
	_append(records, "attacker_fortification", float(context.get("attacker_fortification", 0.0)))
	_append(records, "target_fortification", -float(context.get("target_fortification", 0.0)))
	_append(records, "attacker_damage_modifier", float(attacker.get("damage_modifier", 0.0)))
	_append(records, "general_skill", float(context.get("general_skill_damage_modifier", 0.0)))
	_append(records, "target_damage_taken_modifier", float(target.get("damage_taken_modifier", 0.0)))
	_append(records, "morale_attack", _morale_attack_modifier(int(attacker.get("morale", 0))))
	_append(records, "morale_damage_taken", _morale_damage_taken_modifier(int(target.get("morale", 0))))
	_append(records, "vulnerable", 0.20 if _has_status(target, "vulnerable") else 0.0)
	_append(records, "navy_vs_land", float(context.get("navy_vs_land_modifier", 0.0)))
	_append(records, "siege_cart", float(context.get("siege_cart_modifier", 0.0)))
	_append(records, "transport_state", float(context.get("transport_modifier", 0.0)))
	_append(records, "garrison", -float(context.get("garrison_reduction", 0.0)))
	for record_value: Variant in ability_modifiers.get("percent_modifiers", []):
		if typeof(record_value) == TYPE_DICTIONARY:
			var record: Dictionary = record_value as Dictionary
			_append(records, String(record.get("source", "ability")), float(record.get("value", 0.0)))
	for record_value: Variant in AbilityRegistry.collect_defense_modifiers(target, attacker, context):
		if typeof(record_value) == TYPE_DICTIONARY:
			var record: Dictionary = record_value as Dictionary
			_append(records, String(record.get("source", "defense_ability")), float(record.get("value", 0.0)))
	var total: float = 0.0
	for record_value: Variant in records:
		var record := record_value as Dictionary
		if _is_fixed_attack_record(record):
			continue
		total += float(record.get("value", 0.0))
	return {"total": total, "records": records}


static func _append(records: Array, source: String, value: float) -> void:
	if not is_zero_approx(value):
		records.append({"source": source, "value": value})


static func _is_fixed_attack_record(record: Dictionary) -> bool:
	return String(record.get("kind", "")) == "fixed_attack" or String(record.get("source", "")) == "player_aura_fixed_attack"


static func _has_status(unit: Dictionary, status_id: String) -> bool:
	for status_value: Variant in unit.get("statuses", []):
		if typeof(status_value) == TYPE_DICTIONARY and String((status_value as Dictionary).get("status_id", "")) == status_id:
			return true
	return false


static func _morale_attack_modifier(morale: int) -> float:
	return MoraleResolver.attack_modifier(morale)


static func _morale_damage_taken_modifier(morale: int) -> float:
	match morale:
		-1:
			return 0.05
		-2:
			return 0.20
		-3:
			return 0.25
		_:
			return 0.0
