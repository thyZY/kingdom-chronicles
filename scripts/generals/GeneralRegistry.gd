class_name GeneralRegistry
extends Node

const EFFECTS := preload("res://scripts/generals/GeneralEffectResolver.gd")
const SESKALE_BOSS_CONTROLLER := preload("res://scripts/generals/bosses/SeskaleBossController.gd")
const PORTRAIT_RESOLVER := preload("res://scripts/generals/GeneralPortraitResolver.gd")

var generals: Dictionary = {}
var unit_bindings: Dictionary = {}
var boss_controllers: Dictionary = {}
var boss_units: Dictionary = {}
var boss_data: Dictionary = {}
var bind_profile: Dictionary = {}


func reset_bind_profile() -> void:
	bind_profile.clear()


func _record_bind_profile(stage: String, elapsed_usec: int) -> void:
	var entry: Dictionary = bind_profile.get(stage, {"calls": 0, "total_usec": 0, "max_usec": 0}) as Dictionary
	entry["calls"] = int(entry["calls"]) + 1
	entry["total_usec"] = int(entry["total_usec"]) + elapsed_usec
	entry["max_usec"] = maxi(int(entry["max_usec"]), elapsed_usec)
	bind_profile[stage] = entry


func load_registry(path: String = "res://data/generals.json") -> bool:
	unit_bindings.clear()
	boss_controllers.clear()
	boss_units.clear()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("GeneralRegistry: cannot read %s" % path)
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("GeneralRegistry: invalid JSON %s" % path)
		return false
	var morale_effects: Dictionary = _load_morale_effects()
	var portrait_data: Dictionary = _load_portrait_data()
	var biographies: Dictionary = _load_biographies()
	boss_data = _load_boss_data()
	for raw: Variant in (parsed as Dictionary).get("generals", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var general: Dictionary = (raw as Dictionary).duplicate(true)
		var id: String = String(general.get("general_id", ""))
		if id == "":
			continue
		if morale_effects.has(id):
			for key: Variant in (morale_effects[id] as Dictionary).keys():
				general[key] = (morale_effects[id] as Dictionary)[key]
		if portrait_data.has(id):
			for key: Variant in (portrait_data[id] as Dictionary).keys():
				general[key] = (portrait_data[id] as Dictionary)[key]
		if biographies.has(id):
			general["biography"] = String(biographies[id])
		_apply_v2_skill_defaults(general)
		general["assigned_unit_runtime_id"] = ""
		general["available"] = true
		general["dead"] = false
		generals[id] = general
	return not generals.is_empty()


func _load_morale_effects() -> Dictionary:
	var file := FileAccess.open("res://data/general_morale_effects.json", FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return (parsed as Dictionary).get("effects", {}) as Dictionary if typeof(parsed) == TYPE_DICTIONARY else {}


func _load_boss_data() -> Dictionary:
	var file := FileAccess.open("res://data/seskale_boss.json", FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return (parsed as Dictionary).get("bosses", {}) as Dictionary if typeof(parsed) == TYPE_DICTIONARY else {}


func _load_portrait_data() -> Dictionary:
	var file := FileAccess.open("res://data/general_portraits.json", FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return (parsed as Dictionary).get("portraits", {}) as Dictionary if typeof(parsed) == TYPE_DICTIONARY else {}


func _load_biographies() -> Dictionary:
	var file := FileAccess.open("res://data/general_biographies.json", FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return (parsed as Dictionary).get("biographies", {}) as Dictionary if typeof(parsed) == TYPE_DICTIONARY else {}


func bind_unit(general_id: String, unit: UnitMarker) -> bool:
	var stage_start_usec := Time.get_ticks_usec()
	if unit == null or not generals.has(general_id):
		return false
	var general: Dictionary = generals[general_id] as Dictionary
	if not bool(general.get("available", false)) or bool(general.get("dead", false)) or not String(general.get("assigned_unit_runtime_id", "")).is_empty():
		return false
	var runtime_id: String = unit.runtime_id
	if runtime_id == "" or unit_bindings.has(runtime_id):
		return false
	general["assigned_unit_runtime_id"] = runtime_id
	unit_bindings[runtime_id] = general_id
	unit.general_id = general_id
	_record_bind_profile("lookup_and_assign", Time.get_ticks_usec() - stage_start_usec)
	stage_start_usec = Time.get_ticks_usec()
	if boss_data.has(general_id):
		boss_controllers[runtime_id] = SESKALE_BOSS_CONTROLLER.new(boss_data[general_id] as Dictionary)
		boss_units[runtime_id] = unit
	_record_bind_profile("boss_controller_bind", Time.get_ticks_usec() - stage_start_usec)
	stage_start_usec = Time.get_ticks_usec()
	var runtime_general: Dictionary = general_for_unit(unit)
	_record_bind_profile("runtime_general_lookup", Time.get_ticks_usec() - stage_start_usec)
	stage_start_usec = Time.get_ticks_usec()
	unit.general_display_name = String(runtime_general.get("display_name", general_id))
	unit.morale_floor = clampi(int(general.get("morale_floor", -3)), -3, 2)
	_record_bind_profile("rank_morale_assignment", Time.get_ticks_usec() - stage_start_usec)
	stage_start_usec = Time.get_ticks_usec()
	_apply_runtime_general_data(unit, runtime_general)
	_record_bind_profile("runtime_general_apply", Time.get_ticks_usec() - stage_start_usec)
	return true


func general_for_unit(unit: UnitMarker) -> Dictionary:
	if unit == null or not unit_bindings.has(unit.runtime_id):
		return {}
	var id: String = String(unit_bindings[unit.runtime_id])
	var general: Dictionary = (generals.get(id, {}) as Dictionary).duplicate(true)
	var controller: Variant = boss_controllers.get(unit.runtime_id, null)
	if controller != null:
		var runtime_general: Dictionary = controller.current_data(general)
		runtime_general["boss_phase"] = controller.boss_phase_name()
		return runtime_general
	return general


func general_for_id(general_id: String) -> Dictionary:
	return (generals.get(general_id, {}) as Dictionary).duplicate(true)


func mark_unit_dead(unit: UnitMarker) -> void:
	if unit == null or not unit_bindings.has(unit.runtime_id):
		return
	var id: String = String(unit_bindings[unit.runtime_id])
	var general: Dictionary = generals.get(id, {}) as Dictionary
	general["available"] = false
	general["dead"] = true
	unit_bindings.erase(unit.runtime_id)
	boss_controllers.erase(unit.runtime_id)
	boss_units.erase(unit.runtime_id)


func try_start_boss_transition(unit: UnitMarker) -> bool:
	var controller: Variant = boss_controllers.get(unit.runtime_id, null)
	if controller == null or not controller.try_start_transition(unit):
		return false
	_apply_runtime_general_data(unit, general_for_unit(unit))
	return true


func advance_boss_turn_for_faction(faction: String) -> Array[UnitMarker]:
	var transformed: Array[UnitMarker] = []
	for runtime_id: String in boss_controllers.keys().duplicate():
		var unit := _bound_unit_for_runtime_id(runtime_id)
		if unit == null or unit.faction != faction or unit.hp <= 0:
			continue
		var controller: Variant = boss_controllers[runtime_id]
		if controller.advance_owner_turn(unit):
			_apply_runtime_general_data(unit, general_for_unit(unit))
			transformed.append(unit)
	return transformed


func boss_phase_for_unit(unit: UnitMarker) -> String:
	var controller: Variant = boss_controllers.get(unit.runtime_id, null)
	return controller.boss_phase_name() if controller != null else ""


func _bound_unit_for_runtime_id(runtime_id: String) -> UnitMarker:
	var unit: UnitMarker = boss_units.get(runtime_id, null) as UnitMarker
	return unit if unit != null and is_instance_valid(unit) else null


func _apply_runtime_general_data(unit: UnitMarker, general: Dictionary) -> void:
	unit.general_display_name = String(general.get("display_name", unit.general_id))
	unit.general_damage_modifier = float(general.get("damage_modifier", 0.0))
	unit.general_damage_taken_modifier = float(general.get("damage_taken_modifier", 0.0))
	unit.incoming_damage_cancel_chance = float(general.get("incoming_damage_cancel_chance", 0.0))
	var move_bonus := int(general.get("move_bonus", 0))
	if move_bonus != 0 and not bool(unit.get_meta("general_move_bonus_applied", false)):
		unit.move += move_bonus
		unit.move_points_remaining += move_bonus
		unit.set_meta("general_move_bonus_applied", true)
	var portrait: String = PORTRAIT_RESOLVER.path_for(general, unit.boss_phase)
	var stage_start_usec := Time.get_ticks_usec()
	unit.set_general_badge(portrait, unit.general_display_name)
	_record_bind_profile("portrait_badge", Time.get_ticks_usec() - stage_start_usec)
	stage_start_usec = Time.get_ticks_usec()
	var before_apply_max_hp := unit.max_hp
	var before_apply_hp := unit.hp
	EFFECTS.apply_general_hp(unit, general)
	_record_bind_profile("rank_hp_modifier", Time.get_ticks_usec() - stage_start_usec)
	if String(general.get("general_id", "")) == "narr_jaye":
		var base_hp := int(unit.get_meta("general_base_max_hp", unit.max_hp))
		var rank_bonus := EFFECTS.rank_hp_percent(String(general.get("rank", "")))
		var lord_bonus := float(general.get("extra_max_hp_percent", 0.0))
		var after_rank := roundi(float(base_hp) * (1.0 + rank_bonus))
		var expected_max := roundi(float(base_hp) * (1.0 + rank_bonus + lord_bonus))
		print("NARR_HP_AUDIT unit_id=%s general_id=narr_jaye base_hp=%d before_bind_max=%d before_bind_hp=%d rank_bonus=%.2f after_rank=%d lord_bonus=%.2f after_lord=%d after_apply=%d final_runtime_max=%d hp=%d" % [unit.runtime_id, base_hp, before_apply_max_hp, before_apply_hp, rank_bonus, after_rank, lord_bonus, expected_max, unit.max_hp, unit.max_hp, unit.hp])


func apply_turn_start_effects(turn: int, friendly_units: Array) -> void:
	for source_value: Variant in friendly_units:
		if not (source_value is UnitMarker):
			continue
		var source := source_value as UnitMarker
		var general: Dictionary = general_for_unit(source)
		if String(general.get("general_id", "")) == "temimar":
			var heal := maxi(1, roundi(float(source.max_hp) * 0.05))
			source.hp = mini(source.max_hp, source.hp + heal)
			source.queue_redraw()
		if general.is_empty() or String(general.get("morale_aura", "")) != "periodic_adjacent_plus_one":
			continue
		if turn % int(general.get("morale_aura_period", 5)) != 0:
			continue
		for target_value: Variant in friendly_units:
			if not (target_value is UnitMarker):
				continue
			var target := target_value as UnitMarker
			if target == source:
				continue
			if _hex_distance(Vector2i(source.q, source.r), Vector2i(target.q, target.r)) == 1:
				target.change_morale(1)


func _apply_v2_skill_defaults(general: Dictionary) -> void:
	# Values below are runtime combat values, not UI-only descriptions.  The
	# context-dependent parts are resolved by GeneralEffectResolver/HexGrid.
	match String(general.get("general_id", "")):
		"player_commander":
			general["implemented_skill_indices"] = [0, 1, 2]
			general["troop_mastery_damage_percent"] = 0.30
			general["player_aura_fixed_attack"] = 10
			general["damage_taken_modifier"] = -0.30
		"narr_jaye":
			general["implemented_skill_indices"] = [0, 1, 2, 3, 4]
			general["extra_max_hp_percent"] = 0.30
			general["damage_modifier"] = 0.10
			general["damage_taken_modifier"] = 0.20
		"herman_meyers":
			general["implemented_skill_indices"] = [0, 2, 3]
			general["ranged_damage_modifier"] = 0.30
		"temimar":
			general["implemented_skill_indices"] = [0, 1, 2, 3]
			general["no_counter_chance"] = 0.30
		"donald_iv":
			general["implemented_skill_indices"] = [0, 3]
			general["extra_max_hp_percent"] = 0.50
			general["damage_taken_modifier"] = -0.30
			general["move_bonus"] = 3


func _hex_distance(a: Vector2i, b: Vector2i) -> int:
	var dq: int = a.x - b.x
	var dr: int = a.y - b.y
	return maxi(abs(dq), maxi(abs(dr), abs(dq + dr)))
