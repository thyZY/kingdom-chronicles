class_name AbilityRegistry
extends RefCounted


const ABILITY_IDS: Dictionary = {
	"engineer_actions": true,
	"fortify": true,
	"bonus_vs_cavalry": true,
	"bonus_vs_tower": true,
	"bonus_vs_fortification": true,
	"bonus_vs_navy": true,
	"cavalry_terrain_adjust": true,
	"kill_extra_attack": true,
	"movement_attack_bonus": true,
	"armor_piercing_heavy_strike": true,
	"lifesteal_chance": true,
	"kill_heal": true,
	"morale_down_on_hit": true,
	"negative_effect_halving": true,
	"confusion_immunity": true,
	"storm_barrier": true,
	"sunlight_armor_remove": true,
	"sunlight_power_strike": true,
	"directional_splash": true,
	"dual_attack": true,
	"artillery_melee_counter": true,
	"suppress_counterattack": true,
	"piercing_shot": true,
	"lightning_shot": true,
	"rainforest_movement": true,
	"poison_on_hit": true,
	"extra_ranged_attack": true,
	"m600_siege": true,
	"m600_armor_ignore": true,
	"radial_splash": true,
	"rocket_splash": true,
	"guaranteed_ignite": true,
	"transport_transformation": true,
	"naval_siege": true,
	"naval_damage_reduction": true,
	"ignite_resistance": true,
	"passive_heal_aura": true,
	"active_heal": true,
	"summon_undead": true,
	"attack_aura": true,
	"armor_aura": true,
	"periodic_shield": true,
	"flame_knight_aura": true,
	"high_priest_attack": true,
	"badger_death_spawn": true,
	"stun_on_hit": true,
	"blood_golem_fixed_damage": true,
	"flame_special_attack": true,
	"canoe_transport": true,
	"siege_cart_cooperation": true,
	"taka_low_hp_bonus": true,
	"taka_stationary_bonus": true,
	"critical_chance_bonus": true,
	"terrain_move_discount": true,
	"melee_true_damage": true,
	"navy_zoc_immunity": true,
	"transport_vulnerability": true,
	"transport_attack_penalty": true,
	"basic_fire_rules": true,
}


static func has_ability(ability_id: String) -> bool:
	return ABILITY_IDS.has(ability_id)


static func ability_id(entry: Variant) -> String:
	if typeof(entry) == TYPE_STRING:
		return String(entry)
	if typeof(entry) == TYPE_DICTIONARY:
		return String((entry as Dictionary).get("ability_id", (entry as Dictionary).get("id", "")))
	return ""


static func ability_params(entry: Variant) -> Dictionary:
	if typeof(entry) != TYPE_DICTIONARY:
		return {}
	var result: Dictionary = (entry as Dictionary).duplicate(true)
	result.erase("ability_id")
	result.erase("id")
	return result


static func find_ability(abilities: Array, wanted_id: String) -> Dictionary:
	for entry: Variant in abilities:
		if ability_id(entry) == wanted_id:
			return ability_params(entry)
	return {}


static func collect_attack_modifiers(
	attacker: Dictionary,
	target: Dictionary,
	context: Dictionary,
	rng: RandomNumberGenerator,
	forced_rolls: Dictionary = {}
) -> Dictionary:
	var result: Dictionary = {
		"fixed_attack": 0.0,
		"percent_modifiers": [],
		"skill_multiplier": 1.0,
		"armor_ignore": 0.0,
		"crit_chance_bonus": 0.0,
		"post_hit_effects": [],
		"triggered": [],
	}
	var abilities: Array = attacker.get("abilities", []) as Array
	var target_tags: Array = target.get("tags", []) as Array
	var target_categories: Array = target.get("categories", []) as Array
	var is_counter: bool = bool(context.get("is_counterattack", false))

	for entry: Variant in abilities:
		var id: String = ability_id(entry)
		var params: Dictionary = ability_params(entry)
		match id:
			"bonus_vs_cavalry":
				if target_categories.has("cavalry") or target_tags.has("cavalry"):
					_add_percent(result, id, float(params.get("percent", 0.15)))
			"bonus_vs_tower":
				if target_tags.has("tower") or target_tags.has("fortification_target"):
					_add_percent(result, id, float(params.get("percent", 0.25)))
			"bonus_vs_fortification", "naval_siege":
				if target_tags.has("fortification_target"):
					_add_percent(result, id, float(params.get("percent", 0.0)))
			"bonus_vs_navy":
				if target_categories.has("navy") or target_tags.has("navy"):
					_add_percent(result, id, float(params.get("percent", 0.5)))
			"movement_attack_bonus":
				if not is_counter:
					var per_tile: float = float(params.get("per_tile", 2.0))
					var cap_value: float = float(params.get("cap", 12.0))
					result["fixed_attack"] = float(result["fixed_attack"]) + minf(cap_value, float(context.get("tiles_moved", 0)) * per_tile)
			"armor_piercing_heavy_strike":
				var heavy_roll: bool = _chance(id, float(params.get("chance", 0.06)), rng, forced_rolls)
				if heavy_roll:
					result["skill_multiplier"] = float(result["skill_multiplier"]) * float(params.get("multiplier", 1.5))
					result["armor_ignore"] = maxf(float(result["armor_ignore"]), float(params.get("armor_ignore", 0.4)))
					(result["triggered"] as Array).append(id)
			"sunlight_power_strike":
				if _chance(id, float(params.get("chance", 0.1)), rng, forced_rolls):
					result["skill_multiplier"] = float(result["skill_multiplier"]) * float(params.get("multiplier", 1.5))
					(result["triggered"] as Array).append(id)
			"sunlight_armor_remove":
				if _chance(id, float(params.get("chance", 0.1)), rng, forced_rolls):
					result["armor_ignore"] = 1.0
					(result["triggered"] as Array).append(id)
			"m600_armor_ignore":
				result["armor_ignore"] = maxf(float(result["armor_ignore"]), float(params.get("percent", 0.5)))
			"critical_chance_bonus":
				result["crit_chance_bonus"] = float(result["crit_chance_bonus"]) + float(params.get("percent", 0.05))
			"lightning_shot":
				if _chance(id, float(params.get("chance", 0.15)), rng, forced_rolls):
					var target_terrain: String = String(context.get("target_terrain_id", ""))
					if target_terrain in ["ocean_deep", "ocean_shallow", "lake"]:
						_add_percent(result, id, float(params.get("ocean_bonus", 0.4)))
					elif target_terrain in ["rainforest", "rainforest_hill"]:
						_add_percent(result, id, float(params.get("rainforest_bonus", 0.2)))
					(result["triggered"] as Array).append(id)
			"transport_attack_penalty":
				_add_percent(result, id, -absf(float(params.get("percent", 0.8))))
			"taka_low_hp_bonus":
				var hp_ratio: float = float(attacker.get("hp", 0)) / maxf(1.0, float(attacker.get("max_hp", 1)))
				if hp_ratio < float(params.get("threshold", 0.5)):
					_add_percent(result, id, float(params.get("percent", 0.25)))
			"taka_stationary_bonus":
				if not bool(context.get("moved_this_turn", false)):
					_add_percent(result, id, float(params.get("percent", 0.05)))
			_:
				pass
	return result


static func collect_defense_modifiers(target: Dictionary, attacker: Dictionary, context: Dictionary) -> Array:
	var result: Array = []
	var abilities: Array = target.get("abilities", []) as Array
	var attacker_categories: Array = attacker.get("categories", []) as Array
	for entry: Variant in abilities:
		var id: String = ability_id(entry)
		var params: Dictionary = ability_params(entry)
		match id:
			"naval_damage_reduction":
				if attacker_categories.has("navy"):
					result.append({"source": id, "value": -absf(float(params.get("percent", 0.05)))})
			"transport_vulnerability":
				if attacker_categories.has("navy"):
					result.append({"source": id, "value": absf(float(params.get("percent", 0.25)))})
			_:
				pass
	return result


static func build_post_hit_effects(
	attacker: Dictionary,
	target: Dictionary,
	result: Dictionary,
	context: Dictionary,
	rng: RandomNumberGenerator,
	forced_rolls: Dictionary = {}
) -> Array:
	var effects: Array = []
	if not bool(result.get("successful_hit", false)):
		return effects
	for entry: Variant in attacker.get("abilities", []):
		var id: String = ability_id(entry)
		var params: Dictionary = ability_params(entry)
		match id:
			"poison_on_hit":
				var attack_kind: String = String(context.get("attack_kind", ""))
				var required_kind: String = String(params.get("attack_kind", ""))
				if (required_kind == "" or required_kind == attack_kind) and _chance(id, float(params.get("chance", 0.1)), rng, forced_rolls):
					effects.append({"type": "status", "status_id": "poison", "duration": int(params.get("duration", 2)), "target": "defender"})
			"morale_down_on_hit":
				if _chance(id, float(params.get("chance", 0.1)), rng, forced_rolls):
					effects.append({"type": "status", "status_id": "morale_down", "duration": 3, "target": "defender"})
			"stun_on_hit":
				if _chance(id, float(params.get("chance", 0.1)), rng, forced_rolls):
					effects.append({"type": "status", "status_id": "stunned", "duration": int(params.get("duration", 1)), "target": "defender"})
			"lifesteal_chance":
				if _chance(id, float(params.get("chance", 0.05)), rng, forced_rolls):
					effects.append({"type": "heal", "target": "attacker", "amount": roundi(float(result.get("hp_damage", 0)) * float(params.get("percent", 0.2)))})
			"melee_true_damage":
				if String(context.get("attack_kind", "")) == "melee" and _chance(id, float(params.get("chance", 0.15)), rng, forced_rolls):
					effects.append({"type": "damage", "target": "defender", "damage_type": "true", "amount": int(params.get("amount", 100)), "can_crit": false, "uses_random": false})
			"blood_golem_fixed_damage":
				if _chance(id, float(params.get("chance", 0.05)), rng, forced_rolls):
					effects.append({"type": "damage", "target": "defender", "damage_type": "fixed_physical", "amount": int(params.get("amount", 160)), "can_crit": false, "uses_random": false})
			"guaranteed_ignite":
				effects.append({"type": "status", "status_id": "fire_small", "duration": int(params.get("duration", 2)), "target": "defender", "guaranteed": true})
			_:
				pass
	return effects


static func _add_percent(result: Dictionary, source: String, value: float) -> void:
	(result["percent_modifiers"] as Array).append({"source": source, "value": value})


static func _chance(id: String, chance: float, rng: RandomNumberGenerator, forced_rolls: Dictionary) -> bool:
	if forced_rolls.has(id):
		var forced_value: Variant = forced_rolls[id]
		if typeof(forced_value) == TYPE_BOOL:
			return bool(forced_value)
		return float(forced_value) < chance
	return rng.randf() < chance
