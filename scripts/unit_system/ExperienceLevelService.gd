class_name ExperienceLevelService
extends RefCounted


const EXPERIENCE_THRESHOLDS: Array[int] = [0, 100, 250, 500, 900, 1400]
const ATTACK_BONUSES: Array[float] = [0.0, 0.04, 0.08, 0.12, 0.16, 0.20]
const DEFENSE_BONUSES: Array[float] = [0.0, 0.02, 0.04, 0.06, 0.08, 0.10]
const HP_BONUSES: Array[int] = [0, 20, 40, 60, 80, 100]
const LEVEL_SYMBOLS: Array[String] = ["", "\u2160", "\u2161", "\u2162", "\u2605", "\u25c6"]


static func level_for_experience(experience: int) -> int:
	var level: int = 0
	for index: int in range(EXPERIENCE_THRESHOLDS.size()):
		if experience >= EXPERIENCE_THRESHOLDS[index]:
			level = index
	return level


static func add_experience(instance: Dictionary, amount: int, alive: bool = true) -> Dictionary:
	if not alive or amount <= 0:
		return {"instance": instance, "leveled_up": false, "old_level": int(instance.get("unit_level", 0)), "new_level": int(instance.get("unit_level", 0))}
	var old_level: int = int(instance.get("unit_level", 0))
	instance["experience"] = maxi(0, int(instance.get("experience", 0)) + amount)
	var new_level: int = level_for_experience(int(instance["experience"]))
	instance["unit_level"] = new_level
	var old_max_hp: int = maxi(1, int(instance.get("max_hp", instance.get("hp_max", 1))))
	var old_hp: int = int(instance.get("current_hp", instance.get("hp", old_max_hp)))
	var hp_ratio: float = clampf(float(old_hp) / float(old_max_hp), 0.0, 1.0)
	instance = apply_level_to_instance(instance)
	if new_level != old_level:
		instance["current_hp"] = roundi(hp_ratio * float(instance.get("max_hp", old_max_hp)))
		instance["hp"] = instance["current_hp"]
	return {"instance": instance, "leveled_up": new_level > old_level, "old_level": old_level, "new_level": new_level}


static func apply_level_to_instance(instance: Dictionary) -> Dictionary:
	var level: int = clampi(int(instance.get("unit_level", 0)), 0, 5)
	var base_hp: int = int(instance.get("hp_max", instance.get("template_hp_max", instance.get("max_hp", 0))))
	instance["template_hp_max"] = int(instance.get("template_hp_max", base_hp))
	base_hp = int(instance["template_hp_max"])
	var new_max_hp: int = base_hp + HP_BONUSES[level]
	var current_hp: int = int(instance.get("current_hp", instance.get("hp", new_max_hp)))
	if not instance.has("max_hp"):
		current_hp = new_max_hp
	instance["max_hp"] = new_max_hp
	instance["current_hp"] = mini(new_max_hp, maxi(0, current_hp))
	instance["hp"] = instance["current_hp"]
	instance["level_attack_bonus"] = ATTACK_BONUSES[level]
	instance["level_defense_bonus"] = DEFENSE_BONUSES[level]
	var template_physical_armor: float = float(instance.get(
		"template_armor_physical",
		instance.get("armor_physical", instance.get("physical_armor", 0.0))
	))
	var template_magic_armor: float = float(instance.get(
		"template_armor_magic",
		instance.get("armor_magic", instance.get("magic_armor", 0.0))
	))
	instance["template_armor_physical"] = template_physical_armor
	instance["template_armor_magic"] = template_magic_armor
	instance["armor_physical"] = template_physical_armor * (1.0 + DEFENSE_BONUSES[level])
	instance["armor_magic"] = template_magic_armor * (1.0 + DEFENSE_BONUSES[level])
	instance["physical_armor"] = instance["armor_physical"]
	instance["magic_armor"] = instance["armor_magic"]
	var profiles: Array = instance.get("attack_profiles", []) as Array
	for index: int in range(profiles.size()):
		if typeof(profiles[index]) != TYPE_DICTIONARY:
			continue
		var profile: Dictionary = (profiles[index] as Dictionary).duplicate(true)
		var template_attack: int = int(profile.get("template_attack", profile.get("attack", 0)))
		profile["template_attack"] = template_attack
		profile["attack"] = roundi(float(template_attack) * (1.0 + ATTACK_BONUSES[level]))
		profiles[index] = profile
	instance["attack_profiles"] = profiles
	instance["unit_level_symbol"] = LEVEL_SYMBOLS[level]
	return instance
