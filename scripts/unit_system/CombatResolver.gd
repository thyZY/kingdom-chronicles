class_name CombatResolver
extends RefCounted


const RANDOM_MIN := 0.95
const RANDOM_MAX := 1.05
const DEFAULT_CRIT_CHANCE := 0.05
const DEFAULT_CRIT_MULTIPLIER := 1.50

var rng := RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value


func set_seed(seed_value: int) -> void:
	rng.seed = seed_value


func preview(
	attacker: Dictionary,
	target: Dictionary,
	profile: Dictionary,
	context: Dictionary = {}
) -> Dictionary:
	var min_result: Dictionary = resolve(attacker, target, profile, context, {
		"random_multiplier": RANDOM_MIN,
		"crit": false,
		"skip_post_hit": true,
	})
	var max_result: Dictionary = resolve(attacker, target, profile, context, {
		"random_multiplier": RANDOM_MAX,
		"crit": false,
		"skip_post_hit": true,
	})
	var crit_min: Dictionary = resolve(attacker, target, profile, context, {
		"random_multiplier": RANDOM_MIN,
		"crit": true,
		"skip_post_hit": true,
	})
	var crit_max: Dictionary = resolve(attacker, target, profile, context, {
		"random_multiplier": RANDOM_MAX,
		"crit": true,
		"skip_post_hit": true,
	})
	return {
		"min": int(min_result.get("damage", 0)),
		"max": int(max_result.get("damage", 0)),
		"crit_min": int(crit_min.get("damage", 0)),
		"crit_max": int(crit_max.get("damage", 0)),
		"crit_chance": float(min_result.get("crit_chance", 0.0)),
		"hit_chance": 1.0 - float(context.get("dodge_chance", 0.0)),
		"hp_multiplier": float(min_result.get("hp_multiplier", 1.0)),
		"tactical_total": float(min_result.get("tactical_total", 0.0)),
		"base_attack": float(min_result.get("base_attack", 0.0)),
		"fixed_attack": float(min_result.get("fixed_attack", 0.0)),
		"after_percent_damage": float(min_result.get("after_percent_damage", 0.0)),
		"after_fixed_damage": float(min_result.get("after_fixed_damage", 0.0)),
		"effective_armor": float(min_result.get("effective_armor", 0.0)),
		"skill_multiplier": float(min_result.get("skill_multiplier", 1.0)),
		"random_range": [RANDOM_MIN, RANDOM_MAX] if bool(profile.get("uses_random", true)) else [1.0, 1.0],
		"modifier_records": min_result.get("modifier_records", []),
		"scenario_damage_multiplier": float(min_result.get("scenario_damage_multiplier", 1.0)),
		"modifier_breakdown": min_result.get("modifier_breakdown", {}),
		"profile_id": String(profile.get("profile_id", "")),
		"attack_kind": String(profile.get("kind", "")),
		"damage_type": String(profile.get("damage_type", "")),
	}


func resolve(
	attacker: Dictionary,
	target: Dictionary,
	profile: Dictionary,
	context: Dictionary = {},
	forced: Dictionary = {}
) -> Dictionary:
	var events: Array = [{"event": "attack_started"}]
	var damage_type: String = String(profile.get("damage_type", "physical"))
	var is_fixed: bool = bool(profile.get("fixed", false)) or damage_type.begins_with("fixed_")
	var is_true: bool = damage_type == "true"
	var uses_random: bool = bool(profile.get("uses_random", not is_fixed and not is_true))
	var can_crit: bool = bool(profile.get("can_crit", not is_fixed and not is_true))
	if bool(context.get("secondary_damage", false)):
		can_crit = false
	var ability_modifiers: Dictionary
	if typeof(context.get("attack_modifier_snapshot", null)) == TYPE_DICTIONARY:
		ability_modifiers = (context.get("attack_modifier_snapshot") as Dictionary).duplicate(true)
	else:
		ability_modifiers = AbilityRegistry.collect_attack_modifiers(attacker, target, context, rng, forced.get("ability_rolls", {}))
	var modifiers: Dictionary = CombatModifierCollector.collect(attacker, target, context, ability_modifiers)
	var base_attack: float = float(profile.get("attack", profile.get("fixed_damage", 0.0)))
	var fixed_attack: float = float(context.get("fixed_attack", 0.0)) + float(ability_modifiers.get("fixed_attack", 0.0))
	var hp_multiplier: float = 1.0 if is_fixed or is_true else health_multiplier(int(attacker.get("hp", 0)), int(attacker.get("max_hp", 1)))
	var tactical_total: float = 0.0 if is_fixed or is_true else float(modifiers.get("total", 0.0))
	var skill_multiplier: float = float(ability_modifiers.get("skill_multiplier", 1.0))
	if is_fixed or is_true:
		skill_multiplier = float(profile.get("skill_multiplier", 1.0))
	var crit_chance: float = 0.0
	if can_crit:
		crit_chance = clampf(
			float(profile.get("crit_chance", DEFAULT_CRIT_CHANCE))
			+ float(attacker.get("crit_chance_bonus", 0.0))
			+ float(ability_modifiers.get("crit_chance_bonus", 0.0))
			+ float(context.get("crit_chance_bonus", 0.0)),
			0.0,
			1.0
		)
	var crit_roll_success: bool = false
	if can_crit:
		crit_roll_success = bool(forced.get("crit", rng.randf() < crit_chance))
	var crit_multiplier: float = float(profile.get("crit_multiplier", DEFAULT_CRIT_MULTIPLIER)) if crit_roll_success else 1.0
	var target_is_fortification: bool = (target.get("tags", []) as Array).has("fortification_target")
	var armor: float = 0.0
	if not is_true and not target_is_fortification:
		if damage_type in ["magic", "fixed_magic"]:
			armor = float(target.get("armor_magic", target.get("magic_armor", 0.0)))
		else:
			armor = float(target.get("armor_physical", target.get("physical_armor", 0.0)))
		armor *= 1.0 + float(context.get("target_armor_bonus_percent", 0.0))
	var armor_ignore: float = clampf(float(profile.get("armor_ignore", 0.0)) + float(ability_modifiers.get("armor_ignore", 0.0)), 0.0, 1.0)
	var armor_penetration: float = clampf(float(profile.get("armor_penetration", 0.0)) + float(context.get("armor_penetration", 0.0)), 0.0, 1.0)
	var effective_armor: float = clampf(armor * (1.0 - armor_ignore) - armor_penetration, 0.0, 1.0)
	var random_multiplier: float = 1.0
	if uses_random:
		random_multiplier = clampf(float(forced.get("random_multiplier", rng.randf_range(RANDOM_MIN, RANDOM_MAX))), RANDOM_MIN, RANDOM_MAX)
	var after_percent_damage: float
	var after_fixed_damage: float
	var raw_damage: float
	if is_true:
		after_percent_damage = float(profile.get("fixed_damage", base_attack))
		after_fixed_damage = after_percent_damage
		raw_damage = after_fixed_damage
	elif is_fixed:
		after_percent_damage = float(profile.get("fixed_damage", base_attack))
		after_fixed_damage = after_percent_damage
		raw_damage = after_fixed_damage * (1.0 - effective_armor)
	else:
		after_percent_damage = (
			base_attack
			* hp_multiplier
			* maxf(0.0, 1.0 + tactical_total)
		)
		after_fixed_damage = after_percent_damage + fixed_attack
		raw_damage = (
			after_fixed_damage
			* skill_multiplier
			* crit_multiplier
			* (1.0 - effective_armor)
			* random_multiplier
		)
	raw_damage *= maxf(0.0, float(context.get("damage_transfer_ratio", 1.0)))
	# Scenario effects enter the unified final damage pipeline without changing
	# unit data or global combat rules.
	var scenario_damage_multiplier := clampf(float(context.get("scenario_damage_multiplier", 1.0)), 0.0, 1.0)
	raw_damage *= scenario_damage_multiplier
	var dodge_success: bool = bool(forced.get("dodge", rng.randf() < clampf(float(context.get("dodge_chance", 0.0)), 0.0, 1.0)))
	var successful_hit: bool = not dodge_success and bool(context.get("legal_target", true))
	var damage_cancelled: bool = false
	if successful_hit:
		var cancel_chance: float = clampf(float(target.get("incoming_damage_cancel_chance", 0.0)), 0.0, 1.0)
		damage_cancelled = bool(forced.get("damage_cancel", rng.randf() < cancel_chance)) if cancel_chance > 0.0 else false
	var damage: int = 0
	if successful_hit and not damage_cancelled:
		damage = roundi(raw_damage)
		if not bool(profile.get("allow_zero", false)):
			damage = maxi(1, damage)
	var shield_before: int = maxi(0, int(target.get("shield", 0)))
	var shield_damage: int = mini(shield_before, damage)
	var hp_damage: int = maxi(0, damage - shield_damage)
	var displayed_critical_hit: bool = crit_roll_success and successful_hit and hp_damage + shield_damage > 0
	events.append({"event": "hit" if successful_hit else "dodge"})
	if displayed_critical_hit:
		events.append({"event": "critical_hit"})
	if damage > 0:
		events.append({"event": "damage", "amount": damage})
	var result: Dictionary = {
		"damage": damage,
		"raw_damage": raw_damage,
		"scenario_damage_multiplier": scenario_damage_multiplier,
		"hp_damage": hp_damage,
		"shield_damage": shield_damage,
		"base_attack": base_attack,
		"fixed_attack": fixed_attack,
		"after_percent_damage": after_percent_damage,
		"after_fixed_damage": after_fixed_damage,
		"hp_multiplier": hp_multiplier,
		"tactical_total": tactical_total,
		"skill_multiplier": skill_multiplier,
		"crit_chance": crit_chance,
		"crit_roll_success": crit_roll_success,
		"successful_hit": successful_hit,
		"damage_cancelled": damage_cancelled,
		"displayed_critical_hit": displayed_critical_hit,
		"crit_multiplier": crit_multiplier,
		"effective_armor": effective_armor,
		"random_multiplier": random_multiplier,
		"modifier_records": modifiers.get("records", []),
		"ability_triggers": ability_modifiers.get("triggered", []),
		"attack_modifier_snapshot": ability_modifiers.duplicate(true),
		"events": events,
		"can_crit": can_crit,
		"uses_random": uses_random,
	}
	result["modifier_breakdown"] = _build_modifier_breakdown(
		attacker,
		profile,
		context,
		ability_modifiers,
		modifiers,
		base_attack,
		fixed_attack,
		after_percent_damage,
		after_fixed_damage,
		hp_multiplier,
		skill_multiplier,
		crit_multiplier,
		effective_armor,
		random_multiplier,
		raw_damage,
		damage
	)
	if not bool(forced.get("skip_post_hit", false)):
		result["post_hit_effects"] = AbilityRegistry.build_post_hit_effects(attacker, target, result, context, rng, forced.get("ability_rolls", {}))
	else:
		result["post_hit_effects"] = []
	return result


func _build_modifier_breakdown(
	_attacker: Dictionary,
	_profile: Dictionary,
	_context: Dictionary,
	_ability_modifiers: Dictionary,
	modifiers: Dictionary,
	base_attack: float,
	fixed_attack: float,
	after_percent_damage: float,
	after_fixed_damage: float,
	hp_multiplier: float,
	skill_multiplier: float,
	crit_multiplier: float,
	effective_armor: float,
	random_multiplier: float,
	raw_damage: float,
	damage: int
) -> Dictionary:
	var general_percent := 0.0
	var unit_modifier := 0.0
	var terrain_modifier := 0.0
	var building_modifier := 0.0
	var faction_modifier := 0.0
	var temporary_modifier := 0.0
	var other_modifier := 0.0
	var general_sources := ["general_commander", "general_specialty", "player_troop_mastery", "general_skill"]
	for record_value: Variant in modifiers.get("records", []):
		if typeof(record_value) != TYPE_DICTIONARY:
			continue
		var record := record_value as Dictionary
		var source := String(record.get("source", ""))
		if String(record.get("kind", "")) == "fixed_attack" or source == "player_aura_fixed_attack":
			continue
		var value := float(record.get("value", 0.0))
		if source in general_sources or source.contains("general"):
			general_percent += value
		elif source == "attacker_damage_modifier":
			unit_modifier += value
		elif source in ["attacker_terrain", "target_terrain"]:
			terrain_modifier += value
		elif source in ["attacker_fortification", "target_fortification", "garrison"]:
			building_modifier += value
		elif source == "navy_vs_land":
			faction_modifier += value
		elif source in ["morale_attack", "morale_damage_taken", "vulnerable", "transport_state"]:
			temporary_modifier += value
		else:
			other_modifier += value
	var tactical_total := float(modifiers.get("total", 0.0))
	return {
		"base_attack": base_attack,
		"general_flat": fixed_attack,
		"general_percent": general_percent,
		"unit_modifier": unit_modifier,
		"terrain_modifier": terrain_modifier,
		"building_modifier": building_modifier,
		"faction_modifier": faction_modifier,
		"scenario_modifier": float(_context.get("scenario_damage_multiplier", 1.0)),
		"temporary_modifier": temporary_modifier,
		"other_modifier": other_modifier,
		"raw_multiplier": 1.0 + tactical_total,
		"final_multiplier": raw_damage / maxf(after_fixed_damage, 0.0001),
		"final_attack": after_fixed_damage,
		"final_damage": damage,
		"after_percent_damage": after_percent_damage,
		"after_fixed_damage": after_fixed_damage,
		"hp_multiplier": hp_multiplier,
		"skill_multiplier": skill_multiplier,
		"crit_multiplier": crit_multiplier,
		"effective_armor": effective_armor,
		"random_multiplier": random_multiplier,
		"fixed_ability_attack": float(_ability_modifiers.get("fixed_attack", 0.0)),
	}


static func health_multiplier(current_hp: int, max_hp: int) -> float:
	if current_hp <= 0 or max_hp <= 0:
		return 0.0
	var ratio: float = clampf(float(current_hp) / float(max_hp), 0.0, 1.0)
	return 0.10 + 0.90 * pow(ratio, 0.70)
