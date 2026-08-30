class_name AbilityExecutor
extends RefCounted


const OK := "OK"
const UNKNOWN_ABILITY := "UNKNOWN_ABILITY"
const ABILITY_ON_COOLDOWN := "ABILITY_ON_COOLDOWN"
const INVALID_TARGET := "INVALID_TARGET"
const OUT_OF_RANGE := "OUT_OF_RANGE"
const SUMMON_LIMIT_REACHED := "SUMMON_LIMIT_REACHED"
const FULLY_SURROUNDED := "FULLY_SURROUNDED"


static func plan_active(
	ability_id: String,
	source: Dictionary,
	target: Dictionary = {},
	context: Dictionary = {}
) -> Dictionary:
	var params: Dictionary = AbilityRegistry.find_ability(source.get("abilities", []) as Array, ability_id)
	if params.is_empty():
		return _fail(UNKNOWN_ABILITY)
	if int((source.get("cooldowns", {}) as Dictionary).get(ability_id, 0)) > 0:
		return _fail(ABILITY_ON_COOLDOWN)
	match ability_id:
		"active_heal":
			if target.is_empty() or String(target.get("faction", "")) != String(source.get("faction", "")):
				return _fail(INVALID_TARGET)
			if int(context.get("distance", 999)) > int(params.get("range", 1)):
				return _fail(OUT_OF_RANGE)
			return {
				"ok": true,
				"reason": OK,
				"events": [{
					"event": "heal",
					"amount": maxi(1, roundi(float(target.get("max_hp", 1)) * float(params.get("max_hp_percent", 0.05)))),
					"target_instance_id": String(target.get("instance_id", "")),
				}],
				"cooldown": int(params.get("cooldown", 2)),
			}
		"summon_undead":
			if bool(context.get("fully_surrounded", false)) and bool(params.get("disabled_when_fully_surrounded", true)):
				return _fail(FULLY_SURROUNDED)
			if int(context.get("summon_count", 0)) >= int(params.get("limit", 3)):
				return _fail(SUMMON_LIMIT_REACHED)
			return {
				"ok": true,
				"reason": OK,
				"events": [{"event": "summon", "unit_id": "undead_warrior", "radius": int(params.get("radius", 1))}],
				"cooldown": int(params.get("cooldown", 4)),
			}
		"flame_special_attack":
			if target.is_empty():
				return _fail(INVALID_TARGET)
			return {
				"ok": true,
				"reason": OK,
				"events": [{
					"event": "fixed_physical_damage",
					"amount": int(params.get("fixed_damage", 120)),
					"splash_ratio": float(params.get("splash_ratio", 0.2)),
					"ignite_bonus": float(params.get("ignite_bonus", 0.1)),
				}],
				"cooldown": int(params.get("cooldown", 10)),
			}
		_:
			return _fail(UNKNOWN_ABILITY)


static func _fail(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason, "events": []}
