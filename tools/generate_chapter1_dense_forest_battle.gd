extends SceneTree

const OUT_MAP := "res://data/maps/chapter1/chapter1_dense_forest_battle.json"
const OUT_SCENARIO := "res://data/scenarios/chapter1_dense_forest_battle.json"
const VISUAL_RECT_HELPER := preload("res://scripts/VisualRectHexMapHelper.gd")
const WIDTH := 58
const HEIGHT := 34

var tiles: Array = []
var roads: Dictionary = {}
var river_edges: Array = []
var river_edge_keys: Dictionary = {}
var assigned_province_tiles: Dictionary = {}

func _initialize() -> void:
	print("STAGE3_GEN start")
	_build_roads()
	print("STAGE3_GEN roads=%d" % roads.size())
	_build_rivers()
	print("STAGE3_GEN rivers=%d" % river_edges.size())
	_build_tiles()
	print("STAGE3_GEN tiles=%d" % tiles.size())
	var map_data := _build_map()
	print("STAGE3_GEN map_ready")
	var scenario := _build_scenario()
	print("STAGE3_GEN scenario_ready")
	_write_json(OUT_MAP, map_data)
	_write_json(OUT_SCENARIO, scenario)
	print("STAGE3_DATA_GENERATED map_tiles=%d river_edges=%d" % [tiles.size(), river_edges.size()])
	quit()

func _key(q: int, r: int) -> String:
	return "%d,%d" % [q, r]

func _coord(q: int, r: int) -> Dictionary:
	return {"q": q, "r": r}

func _inside(q: int, r: int) -> bool:
	return VISUAL_RECT_HELPER.is_in_rectangle(q, r, WIDTH, HEIGHT)

func _add_road_path(points: Array) -> void:
	if points.is_empty():
		return
	var current: Vector2i = points[0] as Vector2i
	roads[_key(current.x, current.y)] = true
	for point_value: Variant in points.slice(1):
		var target: Vector2i = point_value as Vector2i
		while current != target:
			var next := current
			if current.x != target.x:
				next.x += 1 if target.x > current.x else -1
			elif current.y != target.y:
				next.y += 1 if target.y > current.y else -1
			if not _inside(next.x, next.y):
				break
			current = next
			roads[_key(current.x, current.y)] = true

func _build_roads() -> void:
	_add_road_path([Vector2i(7, 4), Vector2i(9, 6), Vector2i(12, 9), Vector2i(13, 11)])
	_add_road_path([Vector2i(20, 4), Vector2i(21, 7), Vector2i(19, 10), Vector2i(18, 14), Vector2i(18, 15)])
	_add_road_path([Vector2i(34, 5), Vector2i(32, 8), Vector2i(29, 11), Vector2i(29, 14)])
	_add_road_path([Vector2i(29, 14), Vector2i(31, 16), Vector2i(36, 18), Vector2i(39, 22), Vector2i(36, 25), Vector2i(33, 25)])
	_add_road_path([Vector2i(22, 28), Vector2i(20, 27), Vector2i(16, 27), Vector2i(12, 27), Vector2i(8, 26)])
	_add_road_path([Vector2i(22, 28), Vector2i(21, 24), Vector2i(20, 20), Vector2i(18, 15)])
	_add_road_path([Vector2i(18, 15), Vector2i(15, 18), Vector2i(12, 22), Vector2i(8, 26)])

func _add_region_boundary(cells: Array[Vector2i], river_id: String, bridge_inside: Array[String] = []) -> void:
	var cell_set: Dictionary = {}
	var bridge_added: Dictionary = {}
	for cell: Vector2i in cells:
		if _inside(cell.x, cell.y):
			cell_set[_key(cell.x, cell.y)] = true
	for cell: Vector2i in cells:
		if not cell_set.has(_key(cell.x, cell.y)):
			continue
		for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1)]:
			var outside := cell + step
			if not _inside(outside.x, outside.y) or cell_set.has(_key(outside.x, outside.y)):
				continue
			var first := _key(cell.x, cell.y)
			var second := _key(outside.x, outside.y)
			var edge_key := first + "|" + second if first < second else second + "|" + first
			if river_edge_keys.has(edge_key):
				continue
			river_edge_keys[edge_key] = true
			var bridge := bridge_inside.has(first) and not bridge_added.has(first)
			if bridge:
				bridge_added[first] = true
			river_edges.append({
				"from": [cell.x, cell.y],
				"to": [outside.x, outside.y],
				"type": "river",
				"river_id": river_id,
				"bridge": bridge
			})


func _rectangle_cells(min_q: int, max_q: int, min_r: int, max_r: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for r in range(min_r, max_r + 1):
		for q in range(min_q, max_q + 1):
			cells.append(Vector2i(q, r))
	return cells

func _build_rivers() -> void:
	# River edges are the boundary of connected polyhex regions. Every emitted
	# edge is therefore a real shared hex side, and neighboring boundary sides
	# share the exact HexMath corner instead of merely sharing a hex coordinate.
	_add_region_boundary(_rectangle_cells(7, 31, 8, 10), "north_mid_river", [_key(12, 8), _key(20, 8)])
	_add_region_boundary(_rectangle_cells(29, 36, 22, 28), "southeast_river")
	_add_region_boundary(_rectangle_cells(4, 11, 24, 29), "southwest_river")

func _build_tiles() -> void:
	for cell: Vector2i in VISUAL_RECT_HELPER.rectangular_axial_cells(WIDTH, HEIGHT):
		var q := cell.x
		var r := cell.y
		var seed := (q * 17 + r * 31 + q * r * 7) % 100
		if seed < 0:
			seed += 100
		var terrain := "forest" if seed < 34 else "rainforest" if seed < 66 else "plain"
		if seed >= 92:
			terrain = "hill"
		if _key(q, r) in roads:
			terrain = "forest" if seed % 2 == 0 else "rainforest"
		if Vector2i(q, r) in [Vector2i(7, 3), Vector2i(20, 3), Vector2i(34, 4), Vector2i(18, 15), Vector2i(33, 25), Vector2i(8, 26)]:
			terrain = "city"
		tiles.append({"q": q, "r": r, "terrain": terrain, "road": roads.has(_key(q, r))})

func _city(id: String, name: String, q: int, r: int, level: int, owner: String, authority: String, city_type: String) -> Dictionary:
	var defense := 80 + level * 70
	return {
		"id": id, "name": name, "q": q, "r": r, "city_level": level, "max_city_level": 4,
		"city_type": city_type, "base_terrain": "plain", "owner": owner, "owner_faction": owner,
		"command_authority": authority, "is_capital": false, "is_besieged": false,
		"defense_level": level, "defense_hp": defense, "defense_max_hp": defense,
		"income": {"gold": 15, "iron": 0, "horse": 0, "crystal": 0},
		"buildings": {"blacksmith": 0, "housing": 0, "magic_academy": 0, "market": 0, "stable": 0}
	}

func _province(pid: String, name: String, city_id: String, owner: String, target_count: int) -> Dictionary:
	var city := _city_coords(city_id)
	var result: Array = []
	var queue: Array[Vector2i] = [city]
	var seen: Dictionary = {}
	while not queue.is_empty() and result.size() < target_count:
		var current: Vector2i = queue.pop_front()
		var key := _key(current.x, current.y)
		if seen.has(key) or not _inside(current.x, current.y) or assigned_province_tiles.has(key):
			continue
		seen[key] = true
		result.append(_coord(current.x, current.y))
		assigned_province_tiles[key] = pid
		for step in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1)]:
			queue.append(current + step)
	return {"province_id": pid, "name": name, "city_key": city_id, "owner": owner, "tiles": result, "building_capacity": 2, "town_capacity": 0, "buildings": [], "towns": [], "status": "normal"}

func _city_coords(city_id: String) -> Vector2i:
	match city_id:
		"player_dense_forest_city": return Vector2i(7, 3)
		"jaye_dense_forest_city": return Vector2i(20, 3)
		"herman_dense_forest_city": return Vector2i(34, 4)
		"city_1_north_river": return Vector2i(18, 15)
		"city_4_southeast_fortress": return Vector2i(33, 25)
		"city_6_southwest_outpost": return Vector2i(8, 26)
	return Vector2i.ZERO

func _unit(unit_id: String, q: int, r: int, group_id: String, controller: String, general_id: String = "", difficulty_id: String = "") -> Dictionary:
	var result := {"unit_id": unit_id, "q": q, "r": r, "group_id": group_id, "controller": controller}
	if general_id != "": result["general_id"] = general_id
	if difficulty_id != "": result["difficulty_id"] = difficulty_id
	return result

func _build_map() -> Dictionary:
	var cities: Array = [
		_city("player_dense_forest_city", "王国前进营地", 7, 3, 3, "kingdom", "player", "kingdom_outpost"),
		_city("jaye_dense_forest_city", "杰伊林间营", 20, 3, 2, "kingdom", "jaye_dense_forest_army", "kingdom_outpost"),
		_city("herman_dense_forest_city", "梅尔斯边营", 34, 4, 2, "kingdom", "herman_border_army", "kingdom_outpost"),
		_city("city_1_north_river", "北河据点", 18, 15, 2, "clan", "clan_river_guard_1", "clan_stronghold"),
		_city("city_4_southeast_fortress", "东南要塞", 33, 25, 4, "clan", "clan_southeast_garrison", "clan_stronghold"),
		_city("city_6_southwest_outpost", "西南据点", 8, 26, 3, "clan", "clan_southwest_garrison", "clan_stronghold")
	]
	var provinces: Array = [
		_province("player_dense_forest_province", "王国前进营地辖区", "player_dense_forest_city", "kingdom", 16),
		_province("jaye_dense_forest_province", "杰伊林间营辖区", "jaye_dense_forest_city", "kingdom", 12),
		_province("herman_dense_forest_province", "梅尔斯边营辖区", "herman_dense_forest_city", "kingdom", 12),
		_province("city_1_north_river_province", "北河据点辖区", "city_1_north_river", "clan", 14),
		_province("city_4_southeast_fortress_province", "东南要塞辖区", "city_4_southeast_fortress", "clan", 22),
		_province("city_6_southwest_outpost_province", "西南据点辖区", "city_6_southwest_outpost", "clan", 16)
	]
	var units: Array = []
	# Player main: 11 units.
	for item in [["kingdom_guard", 6, 3], ["kingdom_guard", 7, 4], ["kingdom_guard", 8, 3], ["kingdom_recruit", 6, 4], ["kingdom_recruit", 8, 4], ["kingdom_recruit", 7, 5], ["kingdom_recruit", 9, 4], ["provincial_cavalry", 9, 3], ["novice_archer", 6, 5], ["novice_archer", 8, 5], ["kingdom_mage", 7, 6]]:
		units.append(_unit(String(item[0]), int(item[1]), int(item[2]), "player_dense_forest_main", "player"))
	# Jaye: 9 units, with the real Stone Tower Knight carrying narr_jaye.
	for item in [["stone_tower_knight", 20, 4], ["kingdom_guard", 19, 4], ["kingdom_guard", 21, 4], ["kingdom_recruit", 19, 5], ["kingdom_recruit", 20, 5], ["kingdom_recruit", 21, 5], ["pikeman", 19, 6], ["pikeman", 20, 6], ["novice_archer", 21, 6]]:
		units.append(_unit(String(item[0]), int(item[1]), int(item[2]), "jaye_dense_forest_army", "ally_ai", "narr_jaye" if item[0] == "stone_tower_knight" else ""))
	# Herman: 9 units, 6 ranged/frontier + 3 guards.
	for item in [["rainforest_frontier", 34, 7], ["rainforest_frontier", 35, 7], ["rainforest_frontier", 33, 8], ["rainforest_frontier", 35, 8], ["novice_archer", 34, 9], ["novice_archer", 35, 9], ["kingdom_guard", 33, 9], ["kingdom_guard", 34, 10], ["pikeman", 35, 10]]:
		units.append(_unit(String(item[0]), int(item[1]), int(item[2]), "herman_border_army", "ally_ai", "herman_meyers" if item[0] == "rainforest_frontier" and item[1] == 34 else ""))
	# Clan groups 1-4 and 6, plus Hard-only additions.
	for item in [["clan_warrior", 17, 14], ["clan_warrior", 18, 14], ["clan_warrior", 17, 15], ["clan_archer", 19, 14], ["clan_warrior", 19, 15], ["clan_raider", 18, 16]]:
		units.append(_unit(String(item[0]), int(item[1]), int(item[2]), "clan_river_guard_1", "enemy_ai"))
	for item in [["clan_warrior", 12, 10], ["clan_raider", 13, 10], ["clan_archer", 14, 10], ["clan_warrior", 13, 11], ["clan_warrior", 15, 11], ["clan_archer", 14, 12]]:
		units.append(_unit(String(item[0]), int(item[1]), int(item[2]), "clan_river_guard_2", "enemy_ai"))
	for item in [["kuotlik_warrior", 28, 13], ["kuotlik_warrior", 29, 13], ["clan_warrior", 30, 13], ["clan_warrior", 28, 14], ["clan_archer", 30, 14], ["kuotlik_warrior", 29, 15], ["clan_raider", 31, 14], ["clan_warrior", 27, 14]]:
		units.append(_unit(String(item[0]), int(item[1]), int(item[2]), "clan_elite_field_army", "enemy_ai"))
	for item in [["kuotlik_warrior", 32, 24], ["clan_warrior", 33, 24], ["clan_warrior", 34, 24], ["clan_archer", 32, 25], ["clan_warrior", 34, 25], ["clan_raider", 33, 26], ["kuotlik_warrior", 35, 25]]:
		units.append(_unit(String(item[0]), int(item[1]), int(item[2]), "clan_southeast_garrison", "enemy_ai"))
	for item in [["clan_warrior", 7, 25], ["clan_warrior", 8, 25], ["clan_warrior", 9, 25], ["clan_archer", 7, 27], ["clan_warrior", 9, 27], ["clan_raider", 8, 28]]:
		units.append(_unit(String(item[0]), int(item[1]), int(item[2]), "clan_southwest_garrison", "enemy_ai"))
	for item in [["kuotlik_warrior", 27, 13], ["clan_warrior", 32, 14]]:
		# Two entries are Hard additions and deliberately stay on this group.
		units.append(_unit(String(item[0]), int(item[1]), int(item[2]), "clan_elite_field_army", "enemy_ai", "", "hard" if item[1] in [27, 32] else ""))
	units.append(_unit("kuotlik_warrior", 36, 25, "clan_southeast_garrison", "enemy_ai", "", "hard"))
	# Remove accidental duplicate coordinates from generated fixed rosters by shifting only
	# the explicitly hard additions to nearby legal cells.
	var seen: Dictionary = {}
	for entry: Dictionary in units:
		var k := _key(int(entry.q), int(entry.r))
		if seen.has(k):
			entry.r = int(entry.r) + 1
			k = _key(int(entry.q), int(entry.r))
		seen[k] = true
	return {
		"name": "第一章第三关·密林之战",
		"coordinate_system": "axial",
		"layout": "pointy_top",
		"valid_cell_layout": VISUAL_RECT_HELPER.LAYOUT_ID,
		"logical_width": WIDTH,
		"logical_height": HEIGHT,
		"width": WIDTH,
		"height": HEIGHT,
		"tiles": tiles,
		"cities": cities,
		"provinces": provinces,
		"initial_units": units,
		"edges": river_edges,
		"initial_resources": {
			"story": {"gold": 760, "iron": 72, "horse": 18, "crystal": 28, "science": 20, "saltpeter": 12},
			"hard": {"gold": 630, "iron": 60, "horse": 15, "crystal": 23, "science": 16, "saltpeter": 10}
		}
	}

func _stage3_group(group_id: String, controller: String, commander: String, active_round: int = 1) -> Dictionary:
	return {"controller": controller, "ai_commander_id": commander, "active_round": active_round, "story_active_round": active_round, "hard_active_round": active_round}

func _build_scenario() -> Dictionary:
	return {
		"scenario_id": "chapter1_dense_forest_battle",
		"map_path": OUT_MAP,
		"initial_focus_target": "player_dense_forest_main",
		"rules": {"shared_faction_fog": true, "river_edges_only": true, "river_tiles_used": 0},
		"phase_config": {"interleaved": true, "phase_order": ["PLAYER", "clan_river_guard_2", "jaye_dense_forest_army", "clan_river_guard_1", "herman_border_army", "clan_elite_field_army", "clan_southeast_garrison", "clan_southwest_garrison", "clan_cavalry_reinforcement", "NEXT ROUND"]},
		"unit_groups": {
			"player_dense_forest_main": _stage3_group("player_dense_forest_main", "player", "player_dense_forest_main"),
			"jaye_dense_forest_army": _stage3_group("jaye_dense_forest_army", "ally_ai", "jaye_dense_forest_army"),
			"herman_border_army": _stage3_group("herman_border_army", "ally_ai", "herman_border_army"),
			"clan_river_guard_1": _stage3_group("clan_river_guard_1", "enemy_ai", "clan_river_guard_1"),
			"clan_river_guard_2": _stage3_group("clan_river_guard_2", "enemy_ai", "clan_river_guard_2"),
			"clan_elite_field_army": _stage3_group("clan_elite_field_army", "enemy_ai", "clan_elite_field_army"),
			"clan_southeast_garrison": _stage3_group("clan_southeast_garrison", "enemy_ai", "clan_southeast_garrison"),
			"clan_southwest_garrison": _stage3_group("clan_southwest_garrison", "enemy_ai", "clan_southwest_garrison"),
			"clan_cavalry_reinforcement": _stage3_group("clan_cavalry_reinforcement", "enemy_ai", "clan_cavalry_reinforcement")
		},
		"group_initial_counts": {"clan_river_guard_1": 6},
		"deferred_units": {"clan_cavalry_reinforcement": [
			{"unit_id": "badger_cavalry", "q": 22, "r": 28, "controller": "enemy_ai"},
			{"unit_id": "clan_ranger", "q": 23, "r": 28, "controller": "enemy_ai"},
			{"unit_id": "clan_ranger", "q": 24, "r": 28, "controller": "enemy_ai"},
			{"unit_id": "clan_raider", "q": 23, "r": 29, "controller": "enemy_ai"},
			{"unit_id": "badger_cavalry", "q": 24, "r": 29, "controller": "enemy_ai"},
			{"unit_id": "clan_raider", "q": 25, "r": 29, "controller": "enemy_ai", "difficulty_id": "hard"}
		]},
		"ai_turn_order": {"ally": ["jaye_dense_forest_army", "herman_border_army"], "enemy": ["clan_river_guard_2", "clan_river_guard_1", "clan_elite_field_army", "clan_southeast_garrison", "clan_southwest_garrison", "clan_cavalry_reinforcement"]},
		"ai_profiles": {},
		"group_ai_states": {
			"jaye_dense_forest_army": "ADVANCE_SOUTH",
			"herman_border_army": "FEINT_GROUP_3",
			"clan_river_guard_1": "HOLD_CITY_1",
			"clan_river_guard_2": "BLOCK_PLAYER_CROSSING",
			"clan_elite_field_army": "HOLD_AND_COUNTER_HERMAN",
			"clan_southeast_garrison": "HOLD_CITY_4",
			"clan_southwest_garrison": "HOLD_CITY_6",
			"clan_cavalry_reinforcement": "INACTIVE"
		},
		"movement_zones": {
			"feint_zone": [{"q": 26, "r": 13}, {"q": 27, "r": 12}, {"q": 28, "r": 13}, {"q": 29, "r": 13}, {"q": 30, "r": 13}],
			"north_reinforcement_zone": [{"q": 31, "r": 20}, {"q": 30, "r": 19}, {"q": 30, "r": 18}, {"q": 31, "r": 19}],
			"cavalry_spawn_zone": [{"q": 22, "r": 28}, {"q": 23, "r": 28}, {"q": 24, "r": 28}]
		},
		"objectives": {
			"primary": "第一章·第三关：密林之战\n15回合内控制氏族据点",
			"initial": "突破沿河防线",
			"feint": "牵制氏族精锐，诱使东南守军北上",
			"bypass": "趁东南守军北上，夺取其主城",
			"consolidate": "巩固已占领据点，继续夺取西南与北河据点",
			"cavalry": "阻止氏族骑兵增援北河据点"
		},
		"victory": {"type": "three_objectives_deadline", "deadline_round": 15, "target_city_ids": ["city_1_north_river", "city_4_southeast_fortress", "city_6_southwest_outpost"]},
		"defeat": {"type": "deadline_zero_targets"},
		"intro": [
			{"focus_target": "player_dense_forest_city", "speaker_general_id": "narr_jaye", "dialogue": "高桥已经切断了他们北面的援路，但塞慕外围的守军仍然不少。你的主力从这里推进，先突破河对岸的防线。"},
			{"focus_target": "jaye_dense_forest_army", "speaker_general_id": "narr_jaye", "dialogue": "我会率诸侯军沿中路南下。北河据点的守军大多是之前退下来的残部，不能再给他们整顿的时间。"},
			{"focus_target": "herman_border_army", "speaker_general_id": "herman_meyers", "dialogue": "东面的那支氏族军装备最好。我会先让他们以为我们准备从这里强攻。"},
			{"focus_target": "clan_elite_field_army", "speaker_general_id": "narr_jaye", "dialogue": "一旦他们向东南驻军求援，梅尔斯就会绕开增援，直接夺取他们的后方据点。"},
			{"focus_target": "city_6_southwest_outpost", "speaker_general_id": "narr_jaye", "dialogue": "西南的守军不会轻易离开自己的城。那里不用急，先让能动的敌军自己离开有利位置。"},
			{"focus_target": "player_dense_forest_main", "speaker_general_id": "narr_jaye", "dialogue": "十五回合。夺下多少，就看我们能把他们分得多开。"}
		],
		"events": [
			{"event_id": "stage3_request_southeast_reinforcement", "trigger_type": "group_enters_zone", "group_id": "herman_border_army", "zone_id": "feint_zone", "once": true, "focus_target": "city_4_southeast_fortress", "speaker_general_id": "narr_jaye", "objective_state": "feint", "group_state_changes": {"clan_elite_field_army": "ACTIVE_FIELD_DEFENSE", "clan_southeast_garrison": "REINFORCE_GROUP_3"}, "dialogue": "赫曼已经牵制住东面的精锐。东南守军正在北上支援，正是绕袭要塞的时机。"},
			{"event_id": "stage3_herman_bypass", "trigger_type": "group_enters_zone", "group_id": "clan_southeast_garrison", "zone_id": "north_reinforcement_zone", "once": true, "focus_target": "herman_border_army", "speaker_general_id": "narr_jaye", "objective_state": "bypass", "group_state_changes": {"herman_border_army": "BYPASS_AND_SEIZE_CITY_4"}, "dialogue": "东南援军已离开主城。梅尔斯，绕开他们，直取东南要塞。"},
			{"event_id": "stage3_city4_fallen", "trigger_type": "structure_captured", "trigger_value": "city_4_southeast_fortress", "once": true, "focus_target": "city_4_southeast_fortress", "speaker_general_id": "narr_jaye", "objective_state": "consolidate", "group_state_changes": {"clan_elite_field_army": "DEMORALIZED_HOLD", "clan_southeast_garrison": "DEMORALIZED_HOLD"}, "dialogue": "东南主城失守。氏族精锐的援救节奏已经被打乱，先稳住要塞，再夺下西南与北河据点。"},
			{"event_id": "stage3_cavalry_reinforcement", "trigger_type": "group_alive_threshold", "monitor_group": "clan_river_guard_1", "initial_count": 6, "story_percent": 0.35, "hard_percent": 0.50, "once": true, "spawn_group": "clan_cavalry_reinforcement", "focus_target": "clan_cavalry_reinforcement", "speaker_general_id": "narr_jaye", "objective_state": "cavalry", "dialogue": "北河守军正在求援。骑兵从南面赶来了——别让他们重新把战线连起来。"}
		]
	}

func _write_json(path: String, value: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s" % path)
		return
	file.store_string(JSON.stringify(value, "\t"))
	file.close()
