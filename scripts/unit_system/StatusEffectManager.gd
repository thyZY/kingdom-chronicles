class_name StatusEffectManager
extends RefCounted


const STATUS_DEFINITIONS: Dictionary = {
	"fire_small": {"duration": 3, "stack_policy": "upgrade", "refresh_policy": "refresh", "max_hp_percent": 0.01, "nonlethal": true, "icon_placeholder": "火"},
	"fire_large": {"duration": 3, "stack_policy": "replace", "refresh_policy": "refresh", "max_hp_percent": 0.03, "nonlethal": true, "icon_placeholder": "烈"},
	"poison": {"duration": 2, "stack_policy": "refresh", "refresh_policy": "refresh", "max_hp_percent": 0.05, "nonlethal": true, "icon_placeholder": "毒"},
	"stunned": {"duration": 1, "stack_policy": "refresh", "refresh_policy": "refresh", "prevents_action": true, "icon_placeholder": "晕"},
	"morale_up": {"duration": 3, "stack_policy": "morale", "refresh_policy": "refresh", "morale": 1, "icon_placeholder": "士+"},
	"morale_high": {"duration": 3, "stack_policy": "morale", "refresh_policy": "refresh", "morale": 2, "icon_placeholder": "士++"},
	"morale_down": {"duration": 3, "stack_policy": "morale", "refresh_policy": "refresh", "morale": -1, "icon_placeholder": "士-"},
	"morale_low": {"duration": 3, "stack_policy": "morale", "refresh_policy": "degrade", "morale": -2, "icon_placeholder": "士--"},
	"confused": {"duration": 3, "stack_policy": "morale", "refresh_policy": "refresh", "morale": -3, "prevents_action": true, "icon_placeholder": "乱"},
	"vulnerable": {"duration": 1, "stack_policy": "refresh", "refresh_policy": "refresh", "damage_taken": 0.20, "icon_placeholder": "易"},
	"shield": {"duration": 10, "stack_policy": "add", "refresh_policy": "refresh", "icon_placeholder": "盾"},
	"nitre_shortage": {"duration": 1, "stack_policy": "replace", "refresh_policy": "dynamic", "icon_placeholder": "硝"},
	"storm_barrier": {"duration": 2, "stack_policy": "replace", "refresh_policy": "cooldown", "damage": 10, "dodge_chance": 0.10, "icon_placeholder": "障"},
	"surrounded": {"duration": 0, "stack_policy": "dynamic", "refresh_policy": "dynamic", "morale": -1, "temporary_environmental": true, "icon_placeholder": "围"},
	"fully_surrounded": {"duration": 0, "stack_policy": "dynamic", "refresh_policy": "dynamic", "morale": -2, "temporary_environmental": true, "icon_placeholder": "困"},
}


static func apply_status(
	statuses: Array,
	status_id: String,
	source_unit_id: String = "",
	source_faction: String = "",
	overrides: Dictionary = {}
) -> Dictionary:
	if not STATUS_DEFINITIONS.has(status_id):
		return {"ok": false, "reason": "UNKNOWN_STATUS", "statuses": statuses}
	var definition: Dictionary = (STATUS_DEFINITIONS[status_id] as Dictionary).duplicate(true)
	for key: Variant in overrides.keys():
		definition[key] = overrides[key]
	var status: Dictionary = {
		"status_id": status_id,
		"duration": int(definition.get("duration", 0)),
		"source_unit_id": source_unit_id,
		"source_faction": source_faction,
		"stack_policy": String(definition.get("stack_policy", "replace")),
		"refresh_policy": String(definition.get("refresh_policy", "refresh")),
		"effect_payload": definition,
		"icon_placeholder": String(definition.get("icon_placeholder", "?")),
		"temporary_environmental": bool(definition.get("temporary_environmental", false)),
	}
	if status_id == "fire_small" and _find_index(statuses, "fire_large") >= 0:
		return {"ok": true, "statuses": statuses, "changed": false}
	if status_id == "fire_large":
		_remove(statuses, "fire_small")
	var index: int = _find_index(statuses, status_id)
	if index >= 0:
		var existing: Dictionary = statuses[index] as Dictionary
		match String(status.get("stack_policy", "replace")):
			"add":
				var old_payload: Dictionary = existing.get("effect_payload", {}) as Dictionary
				var new_payload: Dictionary = status.get("effect_payload", {}) as Dictionary
				new_payload["amount"] = int(old_payload.get("amount", 0)) + int(new_payload.get("amount", 0))
				status["effect_payload"] = new_payload
			_:
				pass
		statuses[index] = status
	else:
		statuses.append(status)
	return {"ok": true, "statuses": statuses, "changed": true, "status": status}


static func process_turn_end(unit: Dictionary, statuses: Array) -> Dictionary:
	var events: Array = []
	var current_hp: int = int(unit.get("hp", unit.get("current_hp", 0)))
	var max_hp: int = maxi(1, int(unit.get("max_hp", unit.get("hp_max", 1))))
	var retained: Array = []
	for status_value: Variant in statuses:
		if typeof(status_value) != TYPE_DICTIONARY:
			continue
		var status: Dictionary = status_value as Dictionary
		var payload: Dictionary = status.get("effect_payload", {}) as Dictionary
		var percent: float = float(payload.get("max_hp_percent", 0.0))
		if percent > 0.0:
			var damage: int = maxi(1, roundi(float(max_hp) * percent))
			if bool(payload.get("nonlethal", false)):
				damage = mini(damage, maxi(0, current_hp - 1))
			current_hp -= damage
			events.append({"event": "status_damage", "status_id": String(status.get("status_id", "")), "damage": damage})
		if bool(status.get("temporary_environmental", false)):
			retained.append(status)
			continue
		var duration: int = int(status.get("duration", 0)) - 1
		if duration > 0:
			status["duration"] = duration
			retained.append(status)
		elif String(status.get("status_id", "")) == "morale_low":
			var degraded: Dictionary = apply_status(retained, "morale_down", String(status.get("source_unit_id", "")), String(status.get("source_faction", "")), {"duration": 2})
			retained = degraded.get("statuses", retained) as Array
	return {"hp": current_hp, "statuses": retained, "events": events}


static func sync_environmental_status(statuses: Array, status_id: String, active: bool) -> Array:
	if active:
		return apply_status(statuses, status_id).get("statuses", statuses) as Array
	_remove(statuses, status_id)
	return statuses


static func morale_value(statuses: Array) -> int:
	var value: int = 0
	for status_value: Variant in statuses:
		if typeof(status_value) != TYPE_DICTIONARY:
			continue
		var payload: Dictionary = (status_value as Dictionary).get("effect_payload", {}) as Dictionary
		var morale: int = int(payload.get("morale", 0))
		if abs(morale) > abs(value) or morale < value:
			value = morale
	return clampi(value, -3, 2)


static func can_act(statuses: Array) -> bool:
	for status_value: Variant in statuses:
		if typeof(status_value) != TYPE_DICTIONARY:
			continue
		var payload: Dictionary = (status_value as Dictionary).get("effect_payload", {}) as Dictionary
		if bool(payload.get("prevents_action", false)):
			return false
	return true


static func can_ignite_terrain(is_water: bool) -> bool:
	return not is_water


static func _find_index(statuses: Array, status_id: String) -> int:
	for index: int in range(statuses.size()):
		var value: Variant = statuses[index]
		if typeof(value) == TYPE_DICTIONARY and String((value as Dictionary).get("status_id", "")) == status_id:
			return index
	return -1


static func _remove(statuses: Array, status_id: String) -> void:
	var index: int = _find_index(statuses, status_id)
	if index >= 0:
		statuses.remove_at(index)
