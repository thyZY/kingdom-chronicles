class_name MoraleResolver
extends RefCounted

const MIN_MORALE := -3
const MAX_MORALE := 2

static func clamp_value(value: int, floor_value: int = MIN_MORALE) -> int:
	return clampi(value, clampi(floor_value, MIN_MORALE, MAX_MORALE), MAX_MORALE)

static func label_for(value: int) -> String:
	match value:
		2: return "Morale High"
		1: return "Morale Rising"
		-1: return "Morale Falling"
		-2: return "Morale Low"
		-3: return "Confused"
	return ""

static func attack_modifier(value: int) -> float:
	match value:
		2: return 0.10
		1: return 0.05
		-1: return -0.10
		-2: return -0.25
	return 0.0

static func crit_modifier(value: int) -> float:
	match value:
		-1: return -0.05
		-2, -3: return -0.15
	return 0.0
