class_name NitreAllocator
extends RefCounted


static func allocate(units: Array, nitre_pool: int) -> Dictionary:
	var candidates: Array = []
	for unit_value: Variant in units:
		if typeof(unit_value) != TYPE_DICTIONARY:
			continue
		var unit: Dictionary = unit_value as Dictionary
		if not bool(unit.get("requires_nitre_upkeep", false)) or int(unit.get("hp", unit.get("current_hp", 1))) <= 0:
			continue
		candidates.append(unit)
	candidates.sort_custom(_comes_before)
	var allocated_ids: Array[String] = []
	var shortage_ids: Array[String] = []
	for unit: Dictionary in candidates:
		var instance_id: String = String(unit.get("instance_id", unit.get("unit_id", "")))
		if nitre_pool > 0:
			allocated_ids.append(instance_id)
			nitre_pool -= 1
		else:
			shortage_ids.append(instance_id)
	return {
		"allocated_ids": allocated_ids,
		"shortage_ids": shortage_ids,
		"remaining_nitre": nitre_pool,
		"ordered_ids": allocated_ids + shortage_ids,
	}


static func can_use_profile(unit: Dictionary, profile: Dictionary) -> bool:
	if not bool(unit.get("nitre_shortage", false)):
		return true
	if not bool(profile.get("requires_nitre", false)):
		return true
	return String(profile.get("kind", "")) == "melee" and bool(profile.get("counterattack", true))


static func _comes_before(a: Dictionary, b: Dictionary) -> bool:
	var comparisons: Array = [
		[int(a.get("nitre_priority", 0)), int(b.get("nitre_priority", 0))],
		[_ranged_damage(a), _ranged_damage(b)],
		[int(bool(a.get("can_attack_enemy_now", false))), int(bool(b.get("can_attack_enemy_now", false)))],
		[int(_is_siege(a)), int(_is_siege(b))],
		[int(_has_category(a, "navy")), int(_has_category(b, "navy"))],
	]
	for pair: Array in comparisons:
		if int(pair[0]) != int(pair[1]):
			return int(pair[0]) > int(pair[1])
	return String(a.get("instance_id", a.get("unit_id", ""))) < String(b.get("instance_id", b.get("unit_id", "")))


static func _ranged_damage(unit: Dictionary) -> int:
	var best: int = 0
	for profile_value: Variant in unit.get("attack_profiles", []):
		if typeof(profile_value) != TYPE_DICTIONARY:
			continue
		var profile: Dictionary = profile_value as Dictionary
		if String(profile.get("kind", "")) == "ranged" or int(profile.get("range_max", 1)) > 1:
			best = maxi(best, int(profile.get("attack", 0)))
	return best


static func _is_siege(unit: Dictionary) -> bool:
	var tags: Array = unit.get("tags", []) as Array
	return tags.has("siege") or tags.has("artillery")


static func _has_category(unit: Dictionary, category: String) -> bool:
	return (unit.get("categories", []) as Array).has(category)
