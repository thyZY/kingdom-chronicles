class_name GeneralEffectResolver
extends RefCounted

const RANK_HP_PERCENT := {
	"second_lieutenant": 0.20, "first_lieutenant": 0.25, "captain": 0.30,
	"major": 0.35, "lieutenant_colonel": 0.40, "colonel": 0.45,
	"major_general": 0.50, "lieutenant_general": 0.60, "general": 0.70,
	"marshal": 0.80,
}


static func rank_hp_percent(rank: String) -> float:
	return float(RANK_HP_PERCENT.get(rank, 0.0))


static func commander_attack(commander: int) -> int:
	return roundi(float(commander) * 0.20)


static func commander_damage_bonus_percent(commander: int) -> float:
	return float(commander_attack(commander)) / 100.0


static func specialty_attack_percent(value: int) -> float:
	return float(roundi(float(value) * 0.20)) / 100.0


static func apply_rank_hp(unit: UnitMarker, general: Dictionary) -> void:
	apply_general_hp(unit, general)


static func apply_general_hp(unit: UnitMarker, general: Dictionary) -> void:
	if unit == null:
		return
	var base_hp: int = maxi(1, int(unit.get_meta("general_base_max_hp", unit.max_hp)))
	unit.set_meta("general_base_max_hp", base_hp)
	var old_max: int = maxi(1, unit.max_hp)
	var ratio: float = clampf(float(unit.hp) / float(old_max), 0.0, 1.0)
	var extra_hp_percent: float = float(general.get("extra_max_hp_percent", 0.0))
	var final_max: int = roundi(float(base_hp) * (1.0 + rank_hp_percent(String(general.get("rank", ""))) + extra_hp_percent))
	unit.max_hp = maxi(1, final_max)
	unit.hp = clampi(roundi(float(unit.max_hp) * ratio), 1, unit.max_hp)
	unit.queue_redraw()


static func collect_attack_context(unit: UnitMarker, registry: GeneralRegistry, friendly_units: Array) -> Dictionary:
	var result := {"commander_damage_bonus_percent": 0.0, "base_attack_bonus_percent": 0.0, "general_fixed_attack": 0, "records": []}
	if unit == null or registry == null:
		return result
	var own: Dictionary = registry.general_for_unit(unit)
	if String(own.get("general_id", "")) == "player_commander":
		var mastery: float = float(own.get("troop_mastery_damage_percent", 0.30))
		result["base_attack_bonus_percent"] = mastery
		(result["records"] as Array).append({"source": "player_troop_mastery", "value": mastery})
	elif not own.is_empty() and _specialty_matches(unit, String(own.get("specialty_type", ""))):
		var specialty: float = float(own.get("specialty_attack_percent_override", specialty_attack_percent(int(own.get("specialty_value", 0)))) )
		result["base_attack_bonus_percent"] = specialty
		(result["records"] as Array).append({"source": "general_specialty", "value": specialty})
	var highest_commander_bonus := 0.0
	var strongest_commander_record: Dictionary = {}
	for source_value: Variant in friendly_units:
		if not (source_value is UnitMarker):
			continue
		var source := source_value as UnitMarker
		if source.hp <= 0:
			continue
		var commander: Dictionary = registry.general_for_unit(source)
		if commander.is_empty():
			continue
		var distance := _hex_distance(Vector2i(source.q, source.r), Vector2i(unit.q, unit.r))
		if distance > 1:
			continue
		# Commander and specialty are percentage damage modifiers. Multiple
		# commanders do not stack: only the strongest aura applies.
		var bonus: float = commander_damage_bonus_percent(int(commander.get("commander", 0)))
		var general_id := String(commander.get("general_id", ""))
		var should_replace := bonus > highest_commander_bonus
		if is_equal_approx(bonus, highest_commander_bonus) and not strongest_commander_record.is_empty():
			should_replace = general_id < String(strongest_commander_record.get("general_id", ""))
		if should_replace:
			highest_commander_bonus = bonus
			strongest_commander_record = {
				"source": "general_commander",
				"value": bonus,
				"general_id": general_id,
			}
	if not strongest_commander_record.is_empty():
		(result["records"] as Array).append(strongest_commander_record)
	result["commander_damage_bonus_percent"] = highest_commander_bonus
	result["base_attack_bonus_percent"] = float(result["base_attack_bonus_percent"]) + highest_commander_bonus
	for source_value: Variant in friendly_units:
		if not (source_value is UnitMarker):
			continue
		var source := source_value as UnitMarker
		var source_general := registry.general_for_unit(source)
		if String(source_general.get("general_id", "")) != "player_commander" or source == unit:
			continue
		var aura_distance := _hex_distance(Vector2i(source.q, source.r), Vector2i(unit.q, unit.r))
		if aura_distance >= 1 and aura_distance <= 2:
			var fixed_attack_bonus := int(source_general.get("player_aura_fixed_attack", 10))
			result["general_fixed_attack"] = int(result["general_fixed_attack"]) + fixed_attack_bonus
			# This is a flat attack value, not a percentage. Keep its unit
			# explicit so the percentage collector cannot turn +10 into +1000%.
			(result["records"] as Array).append({
				"source": "player_aura_fixed_attack",
				"value": fixed_attack_bonus,
				"kind": "fixed_attack",
			})
	return result


static func _specialty_matches(unit: UnitMarker, specialty_type: String) -> bool:
	return specialty_type != "" and (unit.categories.has(specialty_type) or unit.unit_class == specialty_type)



static func _hex_distance(a: Vector2i, b: Vector2i) -> int:
	var dq: int = a.x - b.x
	var dr: int = a.y - b.y
	return maxi(abs(dq), maxi(abs(dr), abs(dq + dr)))
