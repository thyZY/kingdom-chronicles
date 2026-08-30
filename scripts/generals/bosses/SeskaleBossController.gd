class_name SeskaleBossController
extends RefCounted

enum Phase { NORMAL, TRANSITION, SUN_GUARD }

var phase: Phase = Phase.NORMAL
var transition_turns_remaining := 0
var transformed := false
var _config: Dictionary = {}


func _init(config: Dictionary = {}) -> void:
	_config = config.duplicate(true)


func current_phase_key() -> String:
	return "normal" if phase == Phase.NORMAL else "sun_guard" if phase == Phase.SUN_GUARD else "normal"


func boss_phase_name() -> String:
	return "NORMAL" if phase == Phase.NORMAL else "TRANSITION" if phase == Phase.TRANSITION else "SUN_GUARD"


func current_data(base_general: Dictionary) -> Dictionary:
	var result := base_general.duplicate(true)
	var phase_data: Dictionary = _config.get(current_phase_key(), {}) as Dictionary
	for key: Variant in phase_data.keys():
		result[key] = phase_data[key]
	return result


func try_start_transition(unit: UnitMarker) -> bool:
	if unit == null or phase != Phase.NORMAL or unit.max_hp <= 0:
		return false
	if float(unit.hp) / float(unit.max_hp) >= 0.50:
		return false
	phase = Phase.TRANSITION
	transition_turns_remaining = 2
	unit.damage_immune = true
	unit.boss_phase = "TRANSITION"
	unit.boss_status_text = "神使降临 · 2回合"
	return true


func advance_owner_turn(unit: UnitMarker) -> bool:
	if unit == null or phase != Phase.TRANSITION:
		return false
	transition_turns_remaining = maxi(0, transition_turns_remaining - 1)
	unit.boss_status_text = "神使降临 · %d回合" % transition_turns_remaining if transition_turns_remaining > 0 else ""
	if transition_turns_remaining > 0:
		return false
	phase = Phase.SUN_GUARD
	transformed = true
	unit.damage_immune = false
	unit.boss_phase = "SUN_GUARD"
	return true
