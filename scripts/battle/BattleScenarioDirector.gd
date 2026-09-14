extends Node
class_name BattleScenarioDirector

const FORD_OVERLAY_SCRIPT := preload("res://scripts/battle/FordOverlay.gd")
const STAGE_OBJECTIVE_HUD_SCRIPT := preload("res://scripts/battle/StageObjectiveHud.gd")
const HEX_MATH_SCRIPT := preload("res://scripts/HexMath.gd")
const GENERAL_REGISTRY_SCRIPT := preload("res://scripts/generals/GeneralRegistry.gd")
const PORTRAIT_RESOLVER := preload("res://scripts/generals/GeneralPortraitResolver.gd")
const PLACEHOLDER_PORTRAIT := preload("res://assets/generals/portraits/general_placeholder.svg")
const DEBUG_BRIDGE_DEFENSE_LABELS := false
const STAGE2_OBJECTIVE_LAYOUT_VERSION := 2

var hex_grid: HexGrid = null
var scenario: Dictionary = {}
var difficulty_id := "story"
var ford_overlay: FordOverlay = null
var triggered_events: Dictionary = {}
var dialogue_panel: PanelContainer = null
var dialogue_name: Label = null
var dialogue_text: Label = null
var dialogue_portrait: TextureRect = null
var dialogue_continue: Button = null
var dialogue_skip: Button = null
var objective_panel: PanelContainer = null
var objective_label: Label = null
var stage_objective_hud: StageObjectiveHud = null
var intro_index := 0
var intro_entries: Array = []
var input_locked := false
var event_dialogue_locked := false
var pending_cinematic_action: Dictionary = {}
var general_registry: GeneralRegistry = null
var modal_root: Control = null
var scenario_result_panel: PanelContainer = null
var scenario_result_active := false
var battle_result_locked := false
var bridge_hold_rounds := 0
var western_main_arrived := false
var xuanhe_phase := "pursuit"
var xuanhe_bridge_controller := "clan"
var xuanhe_east_defense_controller := "neutral"
var xuanhe_bridge_secured := false
var xuanhe_settlement_round := -1
var xuanhe_current_task := "initial"
var xuanhe_defeat_trigger_source := "none"
var east_bridge_defense_control: Dictionary = {}
var scenario_result_star_count := 0
var stage3_ai_states: Dictionary = {}
var stage3_current_objective_state := "initial"
var stage1_jaye_state := "ASSEMBLE_CROSSING"
var stage1_clan_strategy := "OFFENSIVE_CROSSING"
var stage1_jaye_breakthrough := false
var stage1_breakthrough_round := -1
var stage1_production_budget := 0
var stage1_production_budget_initial := 0
var stage1_production_planned := 0
var stage1_production_produced := 0
var stage1_production_budget_reduced := false


func configure(p_hex_grid: HexGrid, scenario_path: String, p_difficulty_id: String) -> void:
	hex_grid = p_hex_grid
	difficulty_id = p_difficulty_id if p_difficulty_id in ["story", "hard"] else "story"
	scenario_result_star_count = 0
	var file := FileAccess.open(scenario_path, FileAccess.READ)
	if file == null:
		push_warning("SCENARIO_DIRECTOR_NO_FILE path=%s" % scenario_path)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("SCENARIO_DIRECTOR_INVALID_JSON path=%s" % scenario_path)
		return
	scenario = parsed as Dictionary
	if hex_grid != null and hex_grid.has_signal("city_owner_changed"):
		var owner_callback := Callable(self, "_on_city_owner_changed")
		if not hex_grid.city_owner_changed.is_connected(owner_callback):
			hex_grid.city_owner_changed.connect(owner_callback)
	stage3_ai_states = (scenario.get("group_ai_states", {}) as Dictionary).duplicate(true)
	stage1_jaye_state = "ASSEMBLE_CROSSING"
	stage1_clan_strategy = "OFFENSIVE_CROSSING"
	stage1_jaye_breakthrough = false
	stage1_breakthrough_round = -1
	stage1_production_planned = 0
	stage1_production_produced = 0
	stage1_production_budget_reduced = false
	if is_scenario("chapter1_greenwater_outpost"):
		stage1_production_budget_initial = 8 if difficulty_id == "hard" else 5
		stage1_production_budget = stage1_production_budget_initial
	else:
		stage1_production_budget_initial = 0
		stage1_production_budget = 0
	_reset_east_bridge_defense_control()
	_setup_ford_overlay()
	if DEBUG_BRIDGE_DEFENSE_LABELS:
		_print_bridge_defense_debug_coords()
	if is_scenario("chapter1_xuanhe_high_bridge"):
		_print_stage2_objective_layout_audit()
	if is_scenario("chapter1_dense_forest_battle"):
		_validate_stage3_river_network()
	general_registry = GENERAL_REGISTRY_SCRIPT.new()
	general_registry.load_registry()
	print("SCENARIO_DIRECTOR_READY id=%s difficulty=%s" % [String(scenario.get("scenario_id", "")), difficulty_id])


func battle_resume_snapshot() -> Dictionary:
	return {
		"triggered_events": triggered_events.duplicate(true),
		"pending_cinematic_action": {},
		"bridge_hold_rounds": bridge_hold_rounds,
		"western_main_arrived": western_main_arrived,
		"xuanhe_phase": xuanhe_phase,
		"xuanhe_bridge_controller": xuanhe_bridge_controller,
		"xuanhe_east_defense_controller": xuanhe_east_defense_controller,
		"xuanhe_bridge_secured": xuanhe_bridge_secured,
		"xuanhe_settlement_round": xuanhe_settlement_round,
		"xuanhe_current_task": xuanhe_current_task,
		"xuanhe_defeat_trigger_source": xuanhe_defeat_trigger_source,
		"east_bridge_defense_control": east_bridge_defense_control.duplicate(true),
		"stage2_objective_layout_version": STAGE2_OBJECTIVE_LAYOUT_VERSION if is_scenario("chapter1_xuanhe_high_bridge") else 0,
		"scenario_result_star_count": scenario_result_star_count,
		"stage3_ai_states": stage3_ai_states.duplicate(true),
		"stage3_current_objective_state": stage3_current_objective_state,
		"stage1_jaye_state": stage1_jaye_state,
		"stage1_clan_strategy": stage1_clan_strategy,
		"stage1_jaye_breakthrough": stage1_jaye_breakthrough,
		"stage1_breakthrough_round": stage1_breakthrough_round,
		"stage1_production_budget": stage1_production_budget,
		"stage1_production_budget_initial": stage1_production_budget_initial,
		"stage1_production_planned": stage1_production_planned,
		"stage1_production_produced": stage1_production_produced,
		"stage1_production_budget_reduced": stage1_production_budget_reduced,
	}


func apply_battle_resume_snapshot(snapshot: Dictionary) -> void:
	triggered_events = (snapshot.get("triggered_events", triggered_events) as Dictionary).duplicate(true)
	bridge_hold_rounds = int(snapshot.get("bridge_hold_rounds", bridge_hold_rounds))
	western_main_arrived = bool(snapshot.get("western_main_arrived", western_main_arrived))
	xuanhe_phase = String(snapshot.get("xuanhe_phase", xuanhe_phase))
	xuanhe_bridge_controller = String(snapshot.get("xuanhe_bridge_controller", xuanhe_bridge_controller))
	xuanhe_east_defense_controller = String(snapshot.get("xuanhe_east_defense_controller", xuanhe_east_defense_controller))
	xuanhe_bridge_secured = bool(snapshot.get("xuanhe_bridge_secured", xuanhe_bridge_secured))
	xuanhe_settlement_round = int(snapshot.get("xuanhe_settlement_round", xuanhe_settlement_round))
	xuanhe_current_task = String(snapshot.get("xuanhe_current_task", xuanhe_current_task))
	xuanhe_defeat_trigger_source = String(snapshot.get("xuanhe_defeat_trigger_source", xuanhe_defeat_trigger_source))
	east_bridge_defense_control = (snapshot.get("east_bridge_defense_control", east_bridge_defense_control) as Dictionary).duplicate(true)
	scenario_result_star_count = int(snapshot.get("scenario_result_star_count", scenario_result_star_count))
	stage3_ai_states = (snapshot.get("stage3_ai_states", stage3_ai_states) as Dictionary).duplicate(true)
	stage3_current_objective_state = String(snapshot.get("stage3_current_objective_state", stage3_current_objective_state))
	stage1_jaye_state = String(snapshot.get("stage1_jaye_state", stage1_jaye_state))
	stage1_clan_strategy = String(snapshot.get("stage1_clan_strategy", stage1_clan_strategy))
	stage1_jaye_breakthrough = bool(snapshot.get("stage1_jaye_breakthrough", stage1_jaye_breakthrough))
	stage1_breakthrough_round = int(snapshot.get("stage1_breakthrough_round", stage1_breakthrough_round))
	stage1_production_budget = int(snapshot.get("stage1_production_budget", stage1_production_budget))
	stage1_production_budget_initial = int(snapshot.get("stage1_production_budget_initial", stage1_production_budget_initial))
	stage1_production_planned = int(snapshot.get("stage1_production_planned", stage1_production_planned))
	stage1_production_produced = int(snapshot.get("stage1_production_produced", stage1_production_produced))
	stage1_production_budget_reduced = bool(snapshot.get("stage1_production_budget_reduced", stage1_production_budget_reduced))


func configure_presentation(modal_root: Control, hud_root: Control) -> void:
	if scenario.is_empty() or modal_root == null or hud_root == null:
		return
	self.modal_root = modal_root
	_create_objective_ui(hud_root)
	_create_dialogue_ui(modal_root)
	_create_result_ui(modal_root)
	call_deferred("_start_intro")


func _setup_ford_overlay() -> void:
	var tiles_root: Dictionary = scenario.get("special_tiles", {}) as Dictionary
	var fords: Array = tiles_root.get("fords", []) as Array
	var bridges: Array = tiles_root.get("bridges", []) as Array
	var control_zones: Dictionary = tiles_root.get("control_zones", {}) as Dictionary
	if (fords.is_empty() and bridges.is_empty() and control_zones.is_empty()) or hex_grid == null:
		return
	ford_overlay = FORD_OVERLAY_SCRIPT.new() as FordOverlay
	ford_overlay.name = "FordOverlay"
	ford_overlay.z_index = 7
	hex_grid.add_child(ford_overlay)
	ford_overlay.setup_scenario_tiles(hex_grid.hex_size, hex_grid.origin, fords, control_zones)
	ford_overlay.show_bridge_defense_debug_labels = DEBUG_BRIDGE_DEFENSE_LABELS


func _create_objective_ui(hud_root: Control) -> void:
	var config: Dictionary = {}
	var node_name := "StageObjectiveHud"
	if is_scenario("chapter1_greenwater_outpost"):
		config = _stage1_victory_config()
		config["hud_mode"] = "OBJECTIVE_COUNT"
		config["max_objectives"] = 3
		config["star_rules"] = [{"stars": 1, "required_count": 1}, {"stars": 2, "required_count": 2}, {"stars": 3, "required_count": 3}]
		node_name = "Stage1ObjectiveHud"
	elif is_scenario("chapter1_xuanhe_high_bridge"):
		config = _stage2_victory_config()
		config["hud_mode"] = "OBJECTIVE_COUNT"
		config["max_objectives"] = 4
		config["star_rules"] = [{"stars": 1, "required_count": 1}, {"stars": 2, "required_count": 2}, {"stars": 3, "required_count": 4}]
		node_name = "Stage2ObjectiveHud"
	elif is_scenario("chapter1_dense_forest_battle"):
		config = _stage3_victory_config()
		config["hud_mode"] = "TIME_THRESHOLD"
		config["max_objectives"] = 3
		node_name = "Stage3ObjectiveHud"
	else:
		objective_panel = PanelContainer.new()
		objective_panel.name = "ScenarioObjectivePanel"
		objective_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		objective_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		objective_panel.offset_left = -350.0
		objective_panel.offset_top = 70.0
		objective_panel.offset_right = -12.0
		objective_panel.offset_bottom = 214.0
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.06, 0.10, 0.13, 0.88)
		style.border_color = Color(0.86, 0.64, 0.24, 0.82)
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		objective_panel.add_theme_stylebox_override("panel", style)
		objective_label = Label.new()
		objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		objective_label.add_theme_font_size_override("font_size", 15)
		objective_label.add_theme_color_override("font_color", Color(0.96, 0.91, 0.76))
		objective_label.text = _objective_text("initial")
		objective_panel.add_child(objective_label)
		hud_root.add_child(objective_panel)
		return
	stage_objective_hud = STAGE_OBJECTIVE_HUD_SCRIPT.new() as StageObjectiveHud
	stage_objective_hud.name = node_name
	stage_objective_hud.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	stage_objective_hud.offset_left = -260.0
	stage_objective_hud.offset_top = 66.0
	stage_objective_hud.offset_right = -12.0
	stage_objective_hud.offset_bottom = 220.0
	stage_objective_hud.setup(config)
	hud_root.add_child(stage_objective_hud)
	_sync_stage_objective_hud()

func _sync_stage_objective_hud() -> void:
	if stage_objective_hud == null or not is_instance_valid(stage_objective_hud):
		return
	var count := 0
	var completion_turn := -1
	if is_scenario("chapter1_greenwater_outpost"):
		count = _stage1_friendly_objective_count()
	elif is_scenario("chapter1_xuanhe_high_bridge"):
		count = stage2_objective_controlled_count()
	else:
		count = _get_stage3_controlled_target_count()
	stage_objective_hud.sync_state(hex_grid.turn_number if hex_grid != null else 1, count, completion_turn)


func _create_dialogue_ui(modal_root: Control) -> void:
	dialogue_panel = PanelContainer.new()
	dialogue_panel.name = "BattleDialoguePanel"
	dialogue_panel.visible = false
	dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialogue_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue_panel.offset_left = -380.0
	dialogue_panel.offset_top = -210.0
	dialogue_panel.offset_right = 380.0
	dialogue_panel.offset_bottom = -22.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.065, 0.09, 0.97)
	style.border_color = Color(0.83, 0.66, 0.28, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	dialogue_panel.add_theme_stylebox_override("panel", style)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	dialogue_panel.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	margin.add_child(row)
	dialogue_portrait = TextureRect.new()
	dialogue_portrait.custom_minimum_size = Vector2(116, 142)
	dialogue_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dialogue_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	row.add_child(dialogue_portrait)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	row.add_child(content)
	dialogue_name = Label.new()
	dialogue_name.add_theme_font_size_override("font_size", 20)
	dialogue_name.add_theme_color_override("font_color", Color(0.95, 0.80, 0.42))
	content.add_child(dialogue_name)
	dialogue_text = Label.new()
	dialogue_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.add_theme_font_size_override("font_size", 17)
	dialogue_text.add_theme_color_override("font_color", Color(0.94, 0.94, 0.94))
	content.add_child(dialogue_text)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 10)
	content.add_child(buttons)
	dialogue_skip = Button.new()
	dialogue_skip.text = "跳过演出"
	dialogue_skip.pressed.connect(_finish_intro)
	buttons.add_child(dialogue_skip)
	dialogue_continue = Button.new()
	dialogue_continue.text = "继续"
	dialogue_continue.pressed.connect(_continue_dialogue)
	buttons.add_child(dialogue_continue)
	modal_root.add_child(dialogue_panel)


func _create_result_ui(parent: Control) -> void:
	scenario_result_panel = PanelContainer.new()
	scenario_result_panel.name = "ScenarioResultPanel"
	scenario_result_panel.visible = false
	scenario_result_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scenario_result_panel.z_index = 2100
	scenario_result_panel.set_anchors_preset(Control.PRESET_CENTER)
	scenario_result_panel.offset_left = -220.0
	scenario_result_panel.offset_top = -130.0
	scenario_result_panel.offset_right = 220.0
	scenario_result_panel.offset_bottom = 130.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.05, 0.07, 0.98)
	style.border_color = Color(0.84, 0.62, 0.24, 0.96)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	scenario_result_panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	scenario_result_panel.add_child(column)
	var title := Label.new()
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.96, 0.75, 0.38))
	column.add_child(title)
	var reason := Label.new()
	reason.name = "Reason"
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reason.add_theme_font_size_override("font_size", 19)
	reason.add_theme_color_override("font_color", Color(0.93, 0.93, 0.91))
	column.add_child(reason)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	var restart := Button.new()
	restart.text = "重新开始"
	restart.pressed.connect(_restart_scenario)
	buttons.add_child(restart)
	var return_button := Button.new()
	return_button.text = "返回章节地图"
	return_button.pressed.connect(_return_to_chapter_map)
	buttons.add_child(return_button)
	parent.add_child(scenario_result_panel)


func show_scenario_result(victory: bool, reason: String, star_count: int = -1) -> void:
	if battle_result_locked:
		return
	scenario_result_active = true
	battle_result_locked = true
	input_locked = true
	event_dialogue_locked = true
	if hex_grid != null:
		hex_grid.set_scenario_input_locked(true)
	if dialogue_panel != null:
		dialogue_panel.hide()
		dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shown_stars := scenario_result_star_count if star_count < 0 else star_count
	var progress_saved := _record_chapter_progress(victory, shown_stars)
	if is_scenario("chapter1_greenwater_outpost"):
		print("[STAGE1_VICTORY_AUDIT] turn=%d trigger=result_settlement victory_reason=%s objective_count=%d calculated_stars=%d saved_stars=%d call_path=show_scenario_result>_record_chapter_progress" % [hex_grid.turn_number if hex_grid != null else -1, reason, _objective_count_for_current_scenario(), shown_stars, shown_stars if progress_saved else -1])
	# The temporary battle snapshot is disposable only after the permanent
	# result has been accepted. DEBUG_STAGE deliberately keeps both saves
	# untouched through HexGrid's context guard.
	if progress_saved and hex_grid != null and hex_grid.has_method("clear_active_battle_save_after_result"):
		hex_grid.call("clear_active_battle_save_after_result")
	elif not progress_saved:
		push_warning("[ChapterProgress] result save failed; active battle save retained")
	if scenario_result_panel == null:
		return
	var title := scenario_result_panel.find_child("Title", true, false) as Label
	var reason_label := scenario_result_panel.find_child("Reason", true, false) as Label
	if title != null:
		title.text = "战役胜利" if victory else "战役失败"
		title.add_theme_color_override("font_color", Color(0.62, 0.88, 0.60) if victory else Color(0.96, 0.55, 0.46))
	if reason_label != null:
		reason_label.text = reason
		if is_scenario("chapter1_dense_forest_battle") or is_scenario("chapter1_greenwater_outpost") or is_scenario("chapter1_xuanhe_high_bridge"):
			reason_label.text = "%s\n%s" % ["★".repeat(maxi(0, shown_stars)) + "☆".repeat(maxi(0, 3 - shown_stars)), reason]
	scenario_result_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	scenario_result_panel.show()
	print("SCENARIO_RESULT victory=%s reason=%s" % [str(victory), reason])


func _objective_count_for_current_scenario() -> int:
	if is_scenario("chapter1_greenwater_outpost"):
		return _stage1_friendly_objective_count()
	if is_scenario("chapter1_dense_forest_battle"):
		return _get_stage3_controlled_target_count()
	return 0


func _record_chapter_progress(victory: bool, stars: int) -> bool:
	var battle_context := get_node_or_null("/root/BattleContext")
	var chapter_progress := get_node_or_null("/root/ChapterProgress")
	if battle_context != null and battle_context.has_method("is_debug_stage") and bool(battle_context.call("is_debug_stage")):
		print("CAMPAIGN_PROGRESS_SKIPPED context=DEBUG_STAGE victory=%s stars=%d" % [str(victory), stars])
		return true
	# A failed result has no permanent progress mutation, but it is a
	# successfully handled resolution and may release the temporary battle
	# snapshot. A victory must go through the shared recorder below.
	if not victory:
		return true
	if battle_context == null or chapter_progress == null or not chapter_progress.has_method("record_stage_result"):
		push_warning("[ChapterProgress] result recorder unavailable")
		return false
	var chapter_id := String(battle_context.get("chapter_id"))
	var stage_id := String(battle_context.get("stage_id"))
	if chapter_id.is_empty() or stage_id.is_empty():
		push_warning("[ChapterProgress] result missing BattleContext stage")
		return false
	var tracks_stars := is_scenario("chapter1_dense_forest_battle") or is_scenario("chapter1_greenwater_outpost") or is_scenario("chapter1_xuanhe_high_bridge")
	var safe_stars := clampi(stars, 0, 3) if tracks_stars else 0
	var completed := victory and (not tracks_stars or safe_stars > 0)
	return bool(chapter_progress.call("record_stage_result", chapter_id, stage_id, difficulty_id, completed, safe_stars))


func _restart_scenario() -> void:
	if hex_grid == null:
		return
	var current_path := String(hex_grid.get_tree().current_scene.scene_file_path)
	if not current_path.is_empty():
		hex_grid.get_tree().change_scene_to_file(current_path)


func _return_to_chapter_map() -> void:
	var battle_context: Node = get_node_or_null("/root/BattleContext")
	var return_path := String(battle_context.get("return_scene_path")) if battle_context != null else ""
	if return_path.is_empty():
		return
	if battle_context != null and battle_context.has_method("is_campaign_session") and bool(battle_context.call("is_campaign_session")):
		var previous_context := String(battle_context.get("launch_context"))
		if battle_context.has_method("begin_campaign_navigation"):
			battle_context.call("begin_campaign_navigation")
		print("[CampaignReturn] context=NEW_CAMPAIGN return=%s previous_context=%s" % [return_path, previous_context])
	elif battle_context != null and battle_context.has_method("clear"):
		battle_context.call("clear")
		print("[CampaignReturn] context=DEBUG_STAGE return=%s" % return_path)
	get_tree().change_scene_to_file(return_path)


func _start_intro() -> void:
	if dialogue_panel == null:
		return
	intro_entries = _intro_entries()
	if intro_entries.is_empty():
		return
	input_locked = true
	hex_grid.set_scenario_input_locked(true)
	intro_index = 0
	_show_intro_entry()


func _intro_entries() -> Array:
	return scenario.get("intro", []) as Array


func _show_intro_entry() -> void:
	if intro_index >= intro_entries.size():
		_finish_intro()
		return
	var entry: Dictionary = intro_entries[intro_index] as Dictionary
	_show_dialogue(String(entry.get("dialogue", "")), String(entry.get("focus_target", "")), String(entry.get("speaker_general_id", "narr_jaye")))


func _continue_dialogue() -> void:
	if input_locked:
		intro_index += 1
		_show_intro_entry()
	elif event_dialogue_locked:
		await _finish_event_dialogue()
	else:
		_hide_dialogue()


func _finish_intro() -> void:
	_hide_dialogue()
	input_locked = false
	event_dialogue_locked = false
	if hex_grid != null:
		hex_grid.set_scenario_input_locked(false)
		hex_grid.restore_phase_input_state()
		hex_grid.focus_scenario_target(String(scenario.get("initial_focus_target", "player_reinforcement")))
		hex_grid._request_player_turn_camera_return("dialogue_finished")
	_update_objective("initial")


func _finish_event_dialogue() -> void:
	print("[CinematicTrace] event_continue usec=%d" % Time.get_ticks_usec())
	_hide_dialogue()
	if not pending_cinematic_action.is_empty():
		await _run_pending_cinematic_action()
	event_dialogue_locked = false
	if hex_grid != null:
		hex_grid.set_scenario_input_locked(false)
		hex_grid.restore_phase_input_state()
		hex_grid._request_player_turn_camera_return("dialogue_finished")


func _run_pending_cinematic_action() -> void:
	var action := pending_cinematic_action.duplicate(true)
	pending_cinematic_action.clear()
	if hex_grid == null:
		return
	var prepared: Dictionary = action.get("prepared_move", {}) as Dictionary
	var featured_unit := prepared.get("unit", null) as UnitMarker
	if featured_unit == null:
		push_warning("CINEMATIC_PREPARED_UNIT_MISSING")
		return
	var camera := hex_grid.get_node_or_null("../MapCamera") as MapCamera
	if camera != null:
		camera.begin_cinematic_follow(featured_unit)
	hex_grid.begin_cinematic_screen_audit(featured_unit)
	await hex_grid.play_prepared_cinematic_unit_move(prepared)
	var audit := hex_grid.end_cinematic_screen_audit()
	print("[ProxySync] cinematic_summary general_id=%s stats=%s" % [String(action.get("general_id", "")), str(audit)])
	if camera != null:
		camera.end_cinematic_follow()
	print("[CinematicSync] completed general_id=%s" % String(action.get("general_id", "")))


func _show_dialogue(text_value: String, focus_target: String = "", speaker_general_id: String = "narr_jaye") -> void:
	_show_dialogue_from_speaker(text_value, focus_target, speaker_general_id)


func _show_dialogue_from_speaker(text_value: String, focus_target: String, speaker_general_id: String) -> void:
	if dialogue_panel == null:
		return
	if not focus_target.is_empty():
		hex_grid.focus_scenario_target(focus_target)
		if focus_target.begins_with("greenwater_ford_") and ford_overlay != null:
			ford_overlay.set_emphasized_ford(focus_target)
		else:
			if ford_overlay != null:
				ford_overlay.set_emphasized_ford("")
	var speaker := general_registry.general_for_id(speaker_general_id) if general_registry != null else {}
	dialogue_name.text = String(speaker.get("display_name", "纳尔·杰伊"))
	dialogue_text.text = text_value
	dialogue_portrait.texture = _portrait_for_general(speaker_general_id)
	dialogue_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	dialogue_panel.show()


func _hide_dialogue() -> void:
	if dialogue_panel != null:
		dialogue_panel.hide()
		dialogue_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ford_overlay != null:
		ford_overlay.set_emphasized_ford("")


func _narr_portrait() -> Texture2D:
	return _portrait_for_general("narr_jaye")


func _portrait_for_general(general_id: String) -> Texture2D:
	if general_registry == null:
		return PLACEHOLDER_PORTRAIT
	var general := general_registry.general_for_id(general_id)
	var texture := PORTRAIT_RESOLVER.texture_for(general)
	return texture if texture != null else PLACEHOLDER_PORTRAIT


func _objective_text(state: String) -> String:
	if is_scenario("chapter1_greenwater_outpost"):
		return "※守住绿水河要塞"
	if is_scenario("chapter1_xuanhe_high_bridge"):
		return _xuanhe_objective_text(state)
	if is_scenario("chapter1_dense_forest_battle"):
		return _stage3_objective_text(state)
	var objectives: Dictionary = scenario.get("objectives", {}) as Dictionary
	return "%s\n%s" % [String(objectives.get("primary", "")), String(objectives.get(state, objectives.get("initial", "")))]


func _update_objective(state: String) -> void:
	if is_scenario("chapter1_greenwater_outpost"):
		_sync_stage_objective_hud()
		return
	if is_scenario("chapter1_dense_forest_battle"):
		stage3_current_objective_state = state
		_sync_stage_objective_hud()
		return
	if is_scenario("chapter1_xuanhe_high_bridge"):
		xuanhe_current_task = state
		if state == "bridge_assault":
			xuanhe_phase = "bridge_assault"
		elif state == "main_defense" and xuanhe_bridge_secured:
			xuanhe_phase = "main_defense"
		_sync_stage_objective_hud()
		return
	if objective_label != null:
		objective_label.text = _objective_text(state)


func _xuanhe_objective_text(state: String) -> String:
	return "※守住悬河高桥\n目标控制：%d/4\n回合数 %d/10" % [_east_defense_kingdom_count(), hex_grid.turn_number if hex_grid != null else 1]


func _stage1_victory_config() -> Dictionary:
	var config: Dictionary = scenario.get("stage1_victory", {}) as Dictionary
	return config if not config.is_empty() else {
		"deadline_round": 12,
		"fortress_city_id": "greenwater_outpost",
		"objective_city_ids": ["greenwater_outpost", "jaye_rally_point", "clan_outpost_east"],
		"hud_title": "※守住绿水河要塞"
	}


func _stage2_victory_config() -> Dictionary:
	var config: Dictionary = scenario.get("victory", {}) as Dictionary
	return {
		"deadline_round": int(config.get("deadline_round", 10)),
		"hud_title": "※守住悬河高桥",
	}


func _stage3_victory_config() -> Dictionary:
	var config: Dictionary = scenario.get("victory", {}) as Dictionary
	return {
		"deadline_round": int(config.get("deadline_round", 30)),
		"hud_title": "※密林之战：夺取三处据点",
		"max_objectives": 3,
		"star_rules": config.get("star_thresholds", [
			{"stars": 3, "max_turn": 15},
			{"stars": 2, "max_turn": 20},
			{"stars": 1, "max_turn": 30}
		])
	}


func stage2_objective_controlled_count() -> int:
	return _east_defense_kingdom_count()


func stage2_objective_layout_version() -> int:
	return STAGE2_OBJECTIVE_LAYOUT_VERSION


func stage2_star_count_for_control(controlled_count: int) -> int:
	var count := clampi(controlled_count, 0, 4)
	if count >= 4:
		return 3
	if count >= 2:
		return 2
	if count >= 1:
		return 1
	return 0


func stage1_objective_city_ids() -> Array[String]:
	var result: Array[String] = []
	for value: Variant in _stage1_victory_config().get("objective_city_ids", []):
		result.append(String(value))
	return result


func _stage1_friendly_objective_count() -> int:
	if hex_grid == null:
		return 0
	var count := 0
	for city_id: String in stage1_objective_city_ids():
		var city: Dictionary = hex_grid.city_data_for_id(city_id)
		if not city.is_empty() and String(city.get("owner_faction", city.get("owner", "neutral"))) == "kingdom":
			count += 1
	return count


func _check_stage1_end(round_number: int, allow_round_settlement: bool = false) -> Dictionary:
	if battle_result_locked or hex_grid == null:
		return {"resolved": false}
	var config: Dictionary = _stage1_victory_config()
	var fortress_id := String(config.get("fortress_city_id", "greenwater_outpost"))
	var fortress: Dictionary = hex_grid.city_data_for_id(fortress_id)
	var fortress_owner := String(fortress.get("owner_faction", fortress.get("owner", "neutral")))
	if fortress.is_empty() or fortress_owner != "kingdom":
		print("[Stage1Victory] immediate_defeat round=%d fortress=%s owner=%s" % [round_number, fortress_id, fortress_owner])
		return {"resolved": true, "victory": false, "star_count": 0, "max_stars": 3, "reason": "绿水河要塞已经失守"}
	var deadline := int(config.get("deadline_round", 12))
	if round_number != deadline:
		return {"resolved": false}
	if not allow_round_settlement:
		# Player-end and intermediate combat checks happen before the ally and
		# enemy phases. Stage 1 settles its deadline only after the full round.
		print("[STAGE1_SETTLEMENT_DEFERRED] turn=%d phase=pre_full_round" % round_number)
		return {"resolved": false}
	var stars := _stage1_friendly_objective_count()
	scenario_result_star_count = stars
	var victory := stars > 0
	print("[STAGE1_VICTORY_AUDIT] turn=%d trigger=stage1_deadline victory_reason=objective_control objective_count=%d calculated_stars=%d saved_stars=pending call_path=check_scenario_end>_check_stage1_end" % [round_number, stars, stars])
	print("[Stage1Victory] turn_end=%d objectives=%d/3 stars=%d result=%s" % [round_number, stars, stars, "victory" if victory else "defeat"])
	return {
		"resolved": true,
		"victory": victory,
		"star_count": stars,
		"max_stars": 3,
		"reason": "期限结束时控制 %d / 3 个目标据点" % stars
	}


func _stage3_objective_text(state: String) -> String:
	var objectives: Dictionary = scenario.get("objectives", {}) as Dictionary
	var victory: Dictionary = scenario.get("victory", {}) as Dictionary
	var lines: Array[String] = ["第一章·第三关：密林之战", "30回合内控制全部三处据点"]
	for city_value: Variant in victory.get("target_city_ids", []) as Array:
		var city := hex_grid.city_data_for_id(String(city_value)) if hex_grid != null else {}
		if city.is_empty():
			continue
		var owner := _faction_display_name(String(city.get("owner_faction", city.get("owner", "neutral"))))
		lines.append("%s：%s" % [String(city.get("name", city_value)), owner])
	var captured := _get_stage3_controlled_target_count()
	lines.append("当前控制：%d / 3" % captured)
	var deadline := int(victory.get("deadline_round", 30))
	var remaining := maxi(0, deadline - (hex_grid.turn_number if hex_grid != null else 1) + 1)
	lines.append("剩余回合：%d" % remaining)
	lines.append("当前任务：%s" % String(objectives.get(state, objectives.get("initial", ""))))
	return "\n".join(lines)


func _faction_display_name(faction: String) -> String:
	match faction:
		"kingdom":
			return "王国"
		"clan":
			return "氏族"
		"neutral":
			return "中立"
		_:
			return faction


func _get_stage3_target_city_ids() -> Array:
	if not is_scenario("chapter1_dense_forest_battle"):
		return []
	return (scenario.get("victory", {}) as Dictionary).get("target_city_ids", []) as Array


func stage3_objective_city_ids() -> Array[String]:
	var result: Array[String] = []
	for value: Variant in _get_stage3_target_city_ids():
		result.append(String(value))
	return result


func _get_stage3_controlled_target_count() -> int:
	if hex_grid == null:
		return 0
	var captured := 0
	for city_value: Variant in _get_stage3_target_city_ids():
		var city := hex_grid.city_data_for_id(String(city_value))
		if not city.is_empty() and String(city.get("owner_faction", city.get("owner", "neutral"))) == "kingdom":
			captured += 1
	return captured


func _on_city_owner_changed(city_id: String, old_owner: String, new_owner: String, command_authority: String) -> void:
	if not is_scenario("chapter1_dense_forest_battle"):
		return
	print("[Stage3CityOwnerChanged] city_id=%s owner_before=%s owner_after=%s command_authority=%s" % [city_id, old_owner, new_owner, command_authority])
	_print_stage3_target_audit("city_owner_changed:%s" % city_id)
	evaluate_stage3_objectives("city_owner_changed:%s" % city_id)


func _bridge_controller_text() -> String:
	match xuanhe_bridge_controller:
		"kingdom":
			return "王国"
		"clan":
			return "氏族"
		"contested":
			return "争夺中"
		_:
			return "中立"


func _east_defense_controller_text() -> String:
	return "%d / %d" % [_east_defense_kingdom_count(), control_zone_coords("east_bridge_defense_cells").size()]


func _east_defense_kingdom_count() -> int:
	return int(east_bridge_defense_occupancy().get("kingdom_controlled_cells", 0))


func _east_bridge_cell_key(coord: Vector2i) -> String:
	return "%d,%d" % [coord.x, coord.y]


func _reset_east_bridge_defense_control() -> void:
	east_bridge_defense_control.clear()
	for coord: Vector2i in control_zone_coords("east_bridge_defense_cells"):
		east_bridge_defense_control[_east_bridge_cell_key(coord)] = "clan"


func _ensure_east_bridge_defense_control() -> Array[Vector2i]:
	var coords := control_zone_coords("east_bridge_defense_cells")
	for coord: Vector2i in coords:
		var key := _east_bridge_cell_key(coord)
		if not east_bridge_defense_control.has(key):
			east_bridge_defense_control[key] = "clan"
	return coords


func _update_east_bridge_defense_cell_for_unit(unit: UnitMarker) -> void:
	if unit == null or not is_instance_valid(unit) or unit.hp <= 0:
		return
	var coords := _ensure_east_bridge_defense_control()
	var coord := Vector2i(unit.q, unit.r)
	var index := coords.find(coord)
	if index < 0 or unit.faction not in ["kingdom", "clan"]:
		return
	var key := _east_bridge_cell_key(coord)
	var previous := String(east_bridge_defense_control.get(key, "clan"))
	east_bridge_defense_control[key] = unit.faction
	print("[BridgeDefenseControl] D%d coord=(%d,%d) previous=%s controller=%s unit=%s" % [index + 1, coord.x, coord.y, previous, unit.faction, unit.runtime_id])
	if objective_label != null:
		objective_label.text = _objective_text(xuanhe_current_task)
	if ford_overlay != null:
		ford_overlay.queue_redraw()


func _xuanhe_phase_text() -> String:
	match xuanhe_phase:
		"pursuit":
			return "PHASE_1_PURSUIT"
		"bridge_assault":
			return "PHASE_2_BRIDGE_ASSAULT"
		"bridge_secured":
			return "PHASE_3_BRIDGE_SECURED"
		"main_defense":
			return "PHASE_4_MAIN_DEFENSE"
		_:
			return xuanhe_phase


func is_unit_active(unit: UnitMarker, round_number: int) -> bool:
	if scenario.is_empty() or unit == null:
		return true
	var group_id := String(unit.get_meta("scenario_group", ""))
	if group_id.is_empty():
		return true
	var groups: Dictionary = scenario.get("unit_groups", {}) as Dictionary
	var group: Dictionary = groups.get(group_id, {}) as Dictionary
	var key := "hard_active_round" if difficulty_id == "hard" else "story_active_round"
	return round_number >= int(group.get(key, group.get("active_round", 1)))


func on_round_started(round_number: int) -> void:
	if scenario.is_empty():
		return
	if is_scenario("chapter1_greenwater_outpost"):
		_refresh_stage1_state("round_start")
	if is_scenario("chapter1_xuanhe_high_bridge"):
		_update_xuanhe_bridge_state("round_start")
	for event_value: Variant in scenario.get("events", []):
		if typeof(event_value) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = event_value as Dictionary
		if String(event.get("trigger_type", "")) == "round_start" and _event_round_value(event) == round_number:
			_trigger_event(event)
	_evaluate_state_events()


func _event_round_value(event: Dictionary) -> int:
	var difficulty_key := "hard_trigger_value" if difficulty_id == "hard" else "story_trigger_value"
	if event.has(difficulty_key):
		return int(event.get(difficulty_key, -1))
	return int(event.get("trigger_value", -1))


func notify_city_captured(city_id: String, captor: UnitMarker = null) -> void:
	if is_scenario("chapter1_greenwater_outpost") and city_id == "clan_outpost_east":
		if captor != null and String(captor.get_meta("ai_commander_id", "")) == "jaye_army":
			_activate_stage1_breakthrough()
	if city_id == "clan_outpost_east":
		_update_objective("east_outpost_captured")
		_evaluate_state_events()
	if is_scenario("chapter1_xuanhe_high_bridge"):
		_update_xuanhe_bridge_state("city_captured")
	elif is_scenario("chapter1_dense_forest_battle"):
		_print_stage3_target_audit("city_captured:%s" % city_id)
		evaluate_stage3_objectives("city_captured:%s" % city_id)
		_evaluate_state_events()


func _activate_stage1_breakthrough() -> void:
	if stage1_jaye_breakthrough:
		return
	stage1_jaye_breakthrough = true
	stage1_breakthrough_round = hex_grid.turn_number if hex_grid != null else -1
	stage1_clan_strategy = "RESPOND_TO_JAYE_BREAKTHROUGH"
	stage1_jaye_state = "ESTABLISH_SOUTH_BANK"
	if stage1_production_budget_initial > 0:
		stage1_production_budget = maxi(stage1_production_planned, floori(float(stage1_production_budget_initial) * 0.65))
	stage1_production_budget_reduced = true
	print("[Stage1Breakthrough] round=%d jaye_state=%s clan_strategy=%s production_budget=%d/%d" % [stage1_breakthrough_round, stage1_jaye_state, stage1_clan_strategy, stage1_production_budget, stage1_production_budget_initial])
	if hex_grid != null and hex_grid.has_method("stage1_split_jaye_support"):
		hex_grid.stage1_split_jaye_support()
	stage1_jaye_state = "CONTINUE_OFFENSIVE"
	print("[Stage1JayeState] round=%d state=%s support_split=true" % [stage1_breakthrough_round, stage1_jaye_state])


func _refresh_stage1_state(source: String = "") -> void:
	if not is_scenario("chapter1_greenwater_outpost") or hex_grid == null:
		return
	var jaye_units: Array[UnitMarker] = _stage1_jaye_units()
	var jaye: UnitMarker = hex_grid.scenario_unit_for_general("narr_jaye")
	if jaye != null and is_instance_valid(jaye):
		print("[STAGE1_JAYE] turn=%d unit_id=%s hp=%d cell=(%d,%d) faction=%s ai_group=%s remove_reason=alive source=%s" % [
			hex_grid.turn_number, jaye.runtime_id, jaye.hp, jaye.q, jaye.r, jaye.faction,
			String(jaye.get_meta("scenario_group", "")), source
		])
	else:
		print("[STAGE1_JAYE] turn=%d unit_id=narr_jaye hp=0 cell=(unknown) faction=unknown ai_group=unknown remove_reason=missing source=%s" % [hex_grid.turn_number, source])
	if stage1_jaye_breakthrough:
		return
	if jaye_units.is_empty():
		return
	var crossed := false
	for unit: UnitMarker in jaye_units:
		if unit.q > 0 and unit.r >= 13:
			crossed = true
			break
	var next_state := "ASSEMBLE_CROSSING"
	if crossed:
		next_state = "CAPTURE_FIRST_SOUTH_CITY"
	elif hex_grid.turn_number >= (3 if difficulty_id == "hard" else 2):
		next_state = "CROSS_GREENWATER"
	if next_state != stage1_jaye_state:
		stage1_jaye_state = next_state
		print("[Stage1JayeState] round=%d state=%s source=%s" % [hex_grid.turn_number, stage1_jaye_state, source])


func _stage1_jaye_units() -> Array[UnitMarker]:
	var result: Array[UnitMarker] = []
	if hex_grid == null:
		return result
	for value: Variant in hex_grid.unit_lookup.values():
		var unit := value as UnitMarker
		if unit != null and is_instance_valid(unit) and unit.hp > 0 and String(unit.get_meta("ai_commander_id", "")) == "jaye_army":
			result.append(unit)
	return result


func stage1_jaye_target_coord() -> Vector2i:
	var units := _stage1_jaye_units()
	if units.is_empty():
		return Vector2i(-1, -1)
	var total := Vector2i.ZERO
	for unit: UnitMarker in units:
		total += Vector2i(unit.q, unit.r)
	return Vector2i(roundi(float(total.x) / units.size()), roundi(float(total.y) / units.size()))


func stage1_strategy_assignment(group_id: String) -> String:
	if not stage1_jaye_breakthrough:
		return "PRESS_GREENWATER_OUTPOST"
	match group_id:
		"enemy_bridgehead_upper", "enemy_bridgehead_center", "enemy_outpost6_garrison", "enemy_bridgehead_upper_hard", "enemy_bridgehead_center_hard", "enemy_outpost6_hard":
			return "PRESS_GREENWATER_OUTPOST"
		"enemy_mid_reserve_01":
			return "CONTINUE_CROSSING"
		"enemy_upper_reserve_02", "enemy_mid_reserve_02":
			return "INTERCEPT_JAYE"
		"enemy_upper_reserve_01", "enemy_mid_reserve_03":
			return "DEFEND_SOUTHERN_CITIES"
		_:
			return "INTERCEPT_JAYE"


func stage1_defense_city_coord(group_id: String) -> Vector2i:
	var preferred_id := "clan_outpost_east" if group_id == "enemy_upper_reserve_01" else "clan_outpost_center"
	var preferred: Dictionary = hex_grid.city_data_for_id(preferred_id) if hex_grid != null else {}
	if not preferred.is_empty() and String(preferred.get("owner_faction", preferred.get("owner", "neutral"))) == "clan":
		return Vector2i(int(preferred.get("q", -1)), int(preferred.get("r", -1)))
	# If Jaye has already taken the preferred southern city, defend the nearest
	# remaining Clan-held outpost instead of marching a rear group into enemy
	# territory. This keeps the response defensive without changing city rules.
	for fallback_id: String in ["clan_outpost_center", "clan_outpost_west", "clan_outpost_east"]:
		var fallback: Dictionary = hex_grid.city_data_for_id(fallback_id) if hex_grid != null else {}
		if not fallback.is_empty() and String(fallback.get("owner_faction", fallback.get("owner", "neutral"))) == "clan":
			return Vector2i(int(fallback.get("q", -1)), int(fallback.get("r", -1)))
	return _city_coord(preferred_id)


func stage1_is_defensive_group(group_id: String) -> bool:
	return is_scenario("chapter1_greenwater_outpost") and group_id == "jaye_defensive_garrison"


func stage1_defensive_coord_allowed(coord: Vector2i, movement_data: Dictionary = {}) -> bool:
	if not is_scenario("chapter1_greenwater_outpost"):
		return true
	# Stage 1's new defensive subgroup is intentionally kept on the north bank.
	# The two downstream shore cells are exceptions because they are approach
	# cells, not a crossing itself; movement metadata still forbids embark/disembark.
	var is_north_shore := coord.y <= 11
	if not is_north_shore:
		for ford_value: Variant in (scenario.get("special_tiles", {}) as Dictionary).get("fords", []):
			if typeof(ford_value) != TYPE_DICTIONARY:
				continue
			var ford: Dictionary = ford_value as Dictionary
			var shore := ford.get("north_shore", {}) as Dictionary
			if coord == _coord(shore):
				is_north_shore = true
		if not is_north_shore:
			return false
	return not bool(movement_data.get("embark", false)) and not bool(movement_data.get("disembark", false)) and not bool(movement_data.get("bridge_crossing", false))


func stage1_can_start_production() -> bool:
	return is_scenario("chapter1_greenwater_outpost") and stage1_production_planned < stage1_production_budget


func stage1_record_production_planned(city_id: String, unit_id: String) -> void:
	if not is_scenario("chapter1_greenwater_outpost"):
		return
	stage1_production_planned += 1
	print("[Stage1ProductionBudget] planned=%d produced=%d budget=%d city=%s unit=%s" % [stage1_production_planned, stage1_production_produced, stage1_production_budget, city_id, unit_id])


func stage1_record_production_spawned(unit_id: String) -> void:
	if not is_scenario("chapter1_greenwater_outpost"):
		return
	stage1_production_produced += 1
	print("[Stage1ProductionBudget] spawned=%d planned=%d budget=%d unit=%s" % [stage1_production_produced, stage1_production_planned, stage1_production_budget, unit_id])


func _print_stage3_target_audit(reason: String) -> void:
	if not is_scenario("chapter1_dense_forest_battle") or hex_grid == null:
		return
	for city_value: Variant in _get_stage3_target_city_ids():
		var city_id := String(city_value)
		var audit := hex_grid.scenario_city_target_audit(city_id)
		if audit.is_empty():
			print("[Stage3TargetAudit] reason=%s target_city_id=%s missing=true" % [reason, city_id])
			continue
		print("[Stage3TargetAudit] reason=%s target_city_id=%s city_coord=%s actual_terrain=%s owner_faction=%s command_authority=%s city_hp=%d wall_hp=%d garrison=%s unit_on_city=%s unit_on_city_faction=%s" % [
			reason,
			city_id,
			str(audit.get("city_coord", Vector2i(-1, -1))),
			String(audit.get("actual_terrain", "")),
			String(audit.get("owner_faction", "")),
			String(audit.get("command_authority", "")),
			int(audit.get("city_hp", 0)),
			int(audit.get("wall_hp", 0)),
			str(bool(audit.get("garrison", false))),
			String(audit.get("unit_on_city", "")),
			String(audit.get("unit_on_city_faction", "")),
		])


func _evaluate_state_events() -> void:
	if scenario.is_empty() or hex_grid == null:
		return
	for event_value: Variant in scenario.get("events", []):
		if typeof(event_value) != TYPE_DICTIONARY:
			continue
		var event: Dictionary = event_value as Dictionary
		var trigger_type := String(event.get("trigger_type", ""))
		if trigger_type == "group_eliminated" and _all_groups_eliminated(event.get("trigger_value", [])):
			_update_objective("bridgeheads_cleared")
			_trigger_event(event)
		elif trigger_type == "structure_captured":
			var city: Dictionary = hex_grid.city_data_for_id(String(event.get("trigger_value", "")))
			if not city.is_empty() and String(city.get("owner", "")) == "kingdom":
				_trigger_event(event)
		elif trigger_type == "structure_hp_threshold":
			var condition: Dictionary = event.get("trigger_value", {}) as Dictionary
			var monitored: Dictionary = hex_grid.city_data_for_id(String(condition.get("city_id", "")))
			if not monitored.is_empty() and int(monitored.get("defense_hp", 0)) <= int(float(monitored.get("defense_max_hp", 1)) * float(condition.get("percent", 0.4))):
				_trigger_event(event)
		elif trigger_type == "group_inactive_or_eliminated":
			if not hex_grid.has_living_scenario_group(String(event.get("trigger_value", ""))):
				_trigger_event(event)
		elif trigger_type == "group_enters_zone":
			var group_id := String(event.get("group_id", ""))
			var zone_id := String(event.get("zone_id", ""))
			if _group_has_unit_in_zone(group_id, zone_id):
				_trigger_event(event)
		elif trigger_type == "group_alive_threshold":
			var monitor_group := String(event.get("monitor_group", ""))
			var alive_count := hex_grid.living_scenario_group_count(monitor_group)
			if alive_count <= 0:
				continue
			var total_count := int(event.get("initial_count", 0))
			if total_count <= 0:
				total_count = hex_grid.initial_scenario_group_count(monitor_group)
			var percent_key := "hard_percent" if difficulty_id == "hard" else "story_percent"
			var threshold := ceili(float(total_count) * float(event.get(percent_key, 0.35)))
			if alive_count <= threshold:
				_trigger_event(event)


func _all_groups_eliminated(groups_value: Variant) -> bool:
	if typeof(groups_value) != TYPE_ARRAY:
		return false
	for group_value: Variant in groups_value as Array:
		if hex_grid.has_living_scenario_group(String(group_value)):
			return false
	return true


func _trigger_event(event: Dictionary) -> void:
	var event_id := String(event.get("event_id", ""))
	if event_id.is_empty() or triggered_events.has(event_id):
		return
	triggered_events[event_id] = true
	print("SCENARIO_EVENT_TRIGGERED id=%s difficulty=%s" % [event_id, difficulty_id])
	event_dialogue_locked = true
	if hex_grid != null:
		hex_grid.set_scenario_input_locked(true)
	var city_change: Dictionary = event.get("city_owner_change", {}) as Dictionary
	if not city_change.is_empty() and hex_grid != null:
		hex_grid.set_scenario_city_owner(String(city_change.get("city_id", "")), String(city_change.get("owner", "neutral")))
	if String(event.get("spawn_group", "")) != "" and hex_grid != null:
		western_main_arrived = String(event.get("spawn_group", "")) == "clan_western_main_army"
		hex_grid.spawn_scenario_group(String(event.get("spawn_group", "")))
	var reveal_zone := String(event.get("reveal_zone", ""))
	if not reveal_zone.is_empty() and hex_grid != null:
		hex_grid.reveal_scenario_zone(reveal_zone)
	var objective_state := String(event.get("objective_state", ""))
	if not objective_state.is_empty():
		_update_objective(objective_state)
	var state_changes: Dictionary = event.get("group_state_changes", {}) as Dictionary
	for group_key: Variant in state_changes.keys():
		set_stage3_ai_state(String(group_key), String(state_changes.get(group_key, "")))
	pending_cinematic_action = event.get("cinematic_action", {}) as Dictionary
	if not pending_cinematic_action.is_empty() and hex_grid != null:
		var featured_unit := hex_grid.scenario_unit_for_general(String(pending_cinematic_action.get("general_id", "")))
		var path: Array[Vector2i] = []
		for point_value: Variant in pending_cinematic_action.get("path", []):
			if typeof(point_value) == TYPE_DICTIONARY:
				path.append(_coord(point_value as Dictionary))
		if featured_unit != null:
			pending_cinematic_action["prepared_move"] = hex_grid.prepare_cinematic_unit_move(featured_unit, path, 0.24)
			hex_grid.prime_cinematic_camera_for_unit(featured_unit)
	# A cinematic event must not pan to its destination before its actor starts.
	var focus_target := "" if not pending_cinematic_action.is_empty() else String(event.get("focus_target", ""))
	_show_dialogue_from_speaker(String(event.get("dialogue", "")), focus_target, String(event.get("speaker_general_id", "narr_jaye")))


func controller_for_group(group_id: String, fallback: String) -> String:
	var groups: Dictionary = scenario.get("unit_groups", {}) as Dictionary
	var group: Dictionary = groups.get(group_id, {}) as Dictionary
	var configured := String(group.get("controller", ""))
	return configured if not configured.is_empty() else fallback


func scenario_id() -> String:
	return String(scenario.get("scenario_id", ""))


func is_scenario(target_id: String) -> bool:
	return scenario_id() == target_id


func player_turn_camera_focus_blocked() -> bool:
	return input_locked or event_dialogue_locked or not pending_cinematic_action.is_empty() or scenario_result_active


func ai_turn_order(controller: String) -> Array[String]:
	if is_scenario("chapter1_greenwater_outpost") and controller == "ally_ai":
		return ["greenwater_garrison", "jaye_greenwater_support", "jaye_army"]
	var orders: Dictionary = scenario.get("ai_turn_order", {}) as Dictionary
	var values: Array = orders.get("ally" if controller == "ally_ai" else "enemy", []) as Array
	var result: Array[String] = []
	for value: Variant in values:
		result.append(String(value))
	return result


func stage3_phase_order() -> Array[String]:
	var config: Dictionary = scenario.get("phase_config", {}) as Dictionary
	var result: Array[String] = []
	for value: Variant in config.get("phase_order", []) as Array:
		result.append(String(value))
	return result


func stage3_ai_state(group_id: String) -> String:
	return String(stage3_ai_states.get(group_id, ""))


func set_stage3_ai_state(group_id: String, state: String) -> void:
	if group_id.is_empty() or state.is_empty():
		return
	stage3_ai_states[group_id] = state
	print("STAGE3_AI_STATE group=%s state=%s" % [group_id, state])


func stage3_target_coord(group_id: String, state: String) -> Vector2i:
	if not is_scenario("chapter1_dense_forest_battle"):
		return Vector2i(-1, -1)
	match group_id:
		"jaye_dense_forest_army":
			return _city_coord("city_1_north_river")
		"herman_border_army":
			if state == "BYPASS_AND_SEIZE_CITY_4":
				return _city_coord("city_4_southeast_fortress")
			return movement_zone_focus_coord("feint_zone")
		"clan_river_guard_1": return _city_coord("city_1_north_river")
		"clan_river_guard_2": return Vector2i(14, 10)
		"clan_elite_field_army": return Vector2i(29, 14)
		"clan_southeast_garrison": return movement_zone_focus_coord("north_reinforcement_zone") if state == "REINFORCE_GROUP_3" else _city_coord("city_4_southeast_fortress")
		"clan_southwest_garrison": return _city_coord("city_6_southwest_outpost")
		"clan_cavalry_reinforcement": return _city_coord("city_1_north_river")
	return Vector2i(-1, -1)


func _city_coord(city_id: String) -> Vector2i:
	if hex_grid == null:
		return Vector2i(-1, -1)
	var city := hex_grid.city_data_for_id(city_id)
	return Vector2i(int(city.get("q", -1)), int(city.get("r", -1))) if not city.is_empty() else Vector2i(-1, -1)


func _group_has_unit_in_zone(group_id: String, zone_id: String) -> bool:
	if hex_grid == null:
		return false
	var coords := movement_zone_coords(zone_id)
	for value: Variant in hex_grid.unit_lookup.values():
		var unit := value as UnitMarker
		if unit != null and is_instance_valid(unit) and unit.hp > 0 and String(unit.get_meta("scenario_group", "")) == group_id and coords.has(Vector2i(unit.q, unit.r)):
			return true
	return false


func _validate_stage3_river_network() -> void:
	if hex_grid == null:
		return


func deferred_units_for_group(group_id: String) -> Array:
	var groups: Dictionary = scenario.get("deferred_units", {}) as Dictionary
	return groups.get(group_id, []) as Array


func scenario_ai_limit(profile_id: String, key: String, fallback: int) -> int:
	var profiles: Dictionary = scenario.get("ai_profiles", {}) as Dictionary
	var profile: Dictionary = profiles.get(profile_id, {}) as Dictionary
	return maxi(0, int(profile.get(key, fallback)))


func scenario_damage_context_for_target(coord: Vector2i, profile: Dictionary) -> Dictionary:
	if scenario.is_empty() or String(profile.get("kind", "")) != "ranged":
		return {}
	var effects: Dictionary = scenario.get("special_tile_effects", {}) as Dictionary
	for effect_id_value: Variant in effects.keys():
		var effect_id := String(effect_id_value)
		var effect_value: Variant = effects.get(effect_id, {})
		if typeof(effect_value) != TYPE_DICTIONARY:
			continue
		var effect: Dictionary = effect_value as Dictionary
		for effect_coord: Vector2i in _scenario_effect_coords(effect_id, effect):
			if effect_coord == coord:
				return {
					"scenario_damage_multiplier": clampf(float(effect.get("ranged_damage_taken_multiplier", 1.0)), 0.0, 1.0),
					"scenario_damage_modifier_label": String(effect.get("tooltip", "")),
				}
	return {}


func scenario_tile_effect_for_coord(coord: Vector2i) -> Dictionary:
	var effects: Dictionary = scenario.get("special_tile_effects", {}) as Dictionary
	for effect_id_value: Variant in effects.keys():
		var effect_id := String(effect_id_value)
		var effect_value: Variant = effects.get(effect_id, {})
		if typeof(effect_value) != TYPE_DICTIONARY:
			continue
		var effect: Dictionary = effect_value as Dictionary
		for effect_coord: Vector2i in _scenario_effect_coords(effect_id, effect):
			if effect_coord == coord:
				return effect
	return {}


func _scenario_effect_coords(effect_id: String, effect: Dictionary) -> Array[Vector2i]:
	var control_zone := String(effect.get("control_zone", ""))
	if control_zone != "":
		return control_zone_coords(control_zone)
	var result: Array[Vector2i] = []
	for cell_value: Variant in effect.get("cells", []) as Array:
		if typeof(cell_value) == TYPE_DICTIONARY:
			result.append(_coord(cell_value as Dictionary))
	return result


func scenario_terrain_passable_override(terrain: String, unit: UnitMarker) -> int:
	if not is_scenario("chapter1_xuanhe_high_bridge"):
		return -1
	if unit != null and unit.unit_class == "navy":
		return -1
	var rules: Dictionary = scenario.get("rules", {}) as Dictionary
	var main_river: Array = rules.get("main_river_terrain", []) as Array
	if bool(rules.get("main_river_land_unit_passable", false)) and main_river.has(terrain):
		return 1
	if main_river.has(terrain):
		return 0
	return -1


func control_zone_coords(zone_id: String) -> Array[Vector2i]:
	var root: Dictionary = scenario.get("special_tiles", {}) as Dictionary
	var zones: Dictionary = root.get("control_zones", {}) as Dictionary
	var result: Array[Vector2i] = []
	for value: Variant in zones.get(zone_id, []) as Array:
		if typeof(value) == TYPE_DICTIONARY:
			result.append(_coord(value as Dictionary))
	return result


func stage2_left_neighbor_coord(coord: Vector2i) -> Vector2i:
	if hex_grid == null or not hex_grid.has_method("_neighbors"):
		return Vector2i(-1, -1)
	var candidates: Array = hex_grid.call("_neighbors", coord) as Array
	var best := Vector2i(-1, -1)
	var best_x := INF
	for value: Variant in candidates:
		if not value is Vector2i:
			continue
		var candidate := value as Vector2i
		var pixel := HEX_MATH_SCRIPT.axial_to_pixel(candidate.x, candidate.y, hex_grid.hex_size)
		if pixel.x < best_x:
			best_x = pixel.x
			best = candidate
	return best


func _print_stage2_objective_layout_audit() -> void:
	var legacy: Array[Vector2i] = [Vector2i(21, 8), Vector2i(22, 8), Vector2i(21, 9), Vector2i(22, 9)]
	var expected: Array[Vector2i] = []
	for coord: Vector2i in legacy:
		expected.append(stage2_left_neighbor_coord(coord))
	var configured := control_zone_coords("east_bridge_defense_cells")
	print("[Stage2ObjectiveLayout] method=LEFT_NEIGHBOR legacy=%s expected=%s configured=%s valid=%s" % [str(legacy), str(expected), str(configured), str(expected == configured)])


func _print_bridge_defense_debug_coords() -> void:
	if not is_scenario("chapter1_xuanhe_high_bridge"):
		return
	var coords := control_zone_coords("east_bridge_defense_cells")
	print("[BridgeDefenseSource] zone=east_bridge_defense_cells count=%d" % coords.size())
	for index: int in range(coords.size()):
		print("[BridgeDefenseSource] D%d=(%d,%d)" % [index + 1, coords[index].x, coords[index].y])


func east_bridge_defense_occupancy() -> Dictionary:
	var coords := _ensure_east_bridge_defense_control()
	var cells: Array[Dictionary] = []
	var kingdom_count := 0
	var clan_count := 0
	var kingdom_controlled_cells := 0
	var clan_controlled_cells := 0
	var kingdom_full := coords.size() > 0
	var clan_full := coords.size() > 0
	for index: int in range(coords.size()):
		var coord := coords[index]
		var cell_key := _east_bridge_cell_key(coord)
		var controller := String(east_bridge_defense_control.get(cell_key, "clan"))
		var living := _living_units_at_coord(coord)
		var kingdom_here := 0
		var clan_here := 0
		var occupant_names: Array[String] = []
		for unit: UnitMarker in living:
			occupant_names.append("%s:%s" % [unit.runtime_id, unit.unit_id])
			if unit.faction == "kingdom":
				kingdom_here += 1
				kingdom_count += 1
			elif unit.faction == "clan":
				clan_here += 1
				clan_count += 1
		kingdom_full = kingdom_full and controller == "kingdom"
		clan_full = clan_full and controller == "clan"
		if controller == "kingdom":
			kingdom_controlled_cells += 1
		if controller == "clan":
			clan_controlled_cells += 1
		cells.append({
			"label": "D%d" % (index + 1),
			"coord": coord,
			"living_count": living.size(),
			"kingdom_count": kingdom_here,
			"clan_count": clan_here,
			"controller_faction": controller,
			"occupant": ",".join(occupant_names) if not occupant_names.is_empty() else "none",
		})
	return {
		"cells": cells,
		"kingdom_occupied_count": kingdom_count,
		"clan_occupied_count": clan_count,
		"kingdom_controlled_cells": kingdom_controlled_cells,
		"clan_controlled_cells": clan_controlled_cells,
		"kingdom_full_control": kingdom_full,
		"clan_full_control": clan_full,
	}


func _living_units_at_coord(coord: Vector2i) -> Array[UnitMarker]:
	var result: Array[UnitMarker] = []
	if hex_grid == null:
		return result
	for lookup_value: Variant in [hex_grid.unit_lookup, hex_grid.engineer_lookup]:
		var lookup: Dictionary = lookup_value as Dictionary
		for unit_value: Variant in lookup.values():
			var unit := unit_value as UnitMarker
			if unit != null and is_instance_valid(unit) and unit.hp > 0 and Vector2i(unit.q, unit.r) == coord and not result.has(unit):
				result.append(unit)
	return result


func movement_zone_coords(zone_id: String) -> Array[Vector2i]:
	var zones: Dictionary = scenario.get("movement_zones", {}) as Dictionary
	var result: Array[Vector2i] = []
	for value: Variant in zones.get(zone_id, []) as Array:
		if typeof(value) == TYPE_DICTIONARY:
			result.append(_coord(value as Dictionary))
	return result


func movement_zone_focus_coord(zone_id: String) -> Vector2i:
	var coords := movement_zone_coords(zone_id)
	return coords[0] if not coords.is_empty() else Vector2i(-1, -1)


func special_tile_focus_coord(target_id: String) -> Vector2i:
	var root: Dictionary = scenario.get("special_tiles", {}) as Dictionary
	for value: Variant in root.get("bridges", []) as Array:
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var bridge := value as Dictionary
		if String(bridge.get("bridge_id", "")) != target_id:
			continue
		var cells: Array = bridge.get("cells", []) as Array
		if cells.is_empty():
			continue
		return _coord(cells[cells.size() / 2] as Dictionary)
	return Vector2i(-1, -1)


func reveal_zone_coords(zone_id: String) -> Array[Vector2i]:
	var root: Dictionary = scenario.get("special_tiles", {}) as Dictionary
	var zones: Dictionary = root.get("reveal_zones", {}) as Dictionary
	if zones.is_empty():
		var control_zones: Dictionary = root.get("control_zones", {}) as Dictionary
		zones = control_zones.get("reveal_zones", {}) as Dictionary
	var result: Array[Vector2i] = []
	for value: Variant in zones.get(zone_id, []) as Array:
		if typeof(value) == TYPE_DICTIONARY:
			result.append(_coord(value as Dictionary))
	return result


func notify_unit_moved(unit: UnitMarker) -> void:
	if unit == null:
		return
	if is_scenario("chapter1_greenwater_outpost"):
		_refresh_stage1_state("unit_moved")
		return
	if is_scenario("chapter1_xuanhe_high_bridge"):
		_update_east_bridge_defense_cell_for_unit(unit)
	elif is_scenario("chapter1_dense_forest_battle"):
		_evaluate_state_events()
		return
	else:
		return
	if String(unit.get_meta("scenario_group", "")) == "clan_retreating_force":
		var coord := Vector2i(unit.q, unit.r)
		if control_zone_coords("bridge_garrison_zone").has(coord):
			unit.set_meta("scenario_group", "clan_bridge_garrison")
			unit.set_meta("ai_commander_id", "clan_bridge_garrison")
			print("SCENARIO_GROUP_MERGED unit=%s from=clan_retreating_force into=clan_bridge_garrison coord=(%d,%d)" % [unit.runtime_id, coord.x, coord.y])
	_update_xuanhe_bridge_state("unit_moved")
	_evaluate_state_events()


func notify_clan_phase_finished(round_number: int) -> void:
	if is_scenario("chapter1_greenwater_outpost"):
		_sync_stage_objective_hud()
		check_scenario_end(round_number)
		return
	if is_scenario("chapter1_dense_forest_battle"):
		_sync_stage_objective_hud()
		check_scenario_end(round_number)
		return
	if not is_scenario("chapter1_xuanhe_high_bridge"):
		return
	_update_xuanhe_bridge_state("clan_phase_finished")
	xuanhe_settlement_round = round_number
	print("XUANHE_CLAN_PHASE_SETTLEMENT round=%d phase=%s bridge_secured=%s" % [round_number, xuanhe_phase, str(xuanhe_bridge_secured)])
	check_scenario_end(round_number)


func _update_xuanhe_bridge_state(source: String) -> void:
	if not is_scenario("chapter1_xuanhe_high_bridge") or hex_grid == null:
		return
	var bridge_units := _units_in_control_zone("bridge_core")
	var bridge_has_kingdom := false
	var bridge_has_clan := false
	for unit: UnitMarker in bridge_units:
		if unit.faction == "kingdom":
			bridge_has_kingdom = true
		elif unit.faction == "clan":
			bridge_has_clan = true
	if bridge_has_kingdom and bridge_has_clan:
		xuanhe_bridge_controller = "contested"
	elif bridge_has_kingdom:
		xuanhe_bridge_controller = "kingdom"
	elif bridge_has_clan:
		xuanhe_bridge_controller = "clan"
	else:
		xuanhe_bridge_controller = "neutral"
	var defense_audit := east_bridge_defense_occupancy()
	if bool(defense_audit.get("kingdom_full_control", false)):
		xuanhe_east_defense_controller = "kingdom"
	elif bool(defense_audit.get("clan_full_control", false)):
		xuanhe_east_defense_controller = "clan"
	elif int(defense_audit.get("kingdom_controlled_cells", 0)) > 0:
		xuanhe_east_defense_controller = "contested"
	else:
		xuanhe_east_defense_controller = "clan"
	if not xuanhe_bridge_secured and xuanhe_bridge_controller == "kingdom":
		xuanhe_bridge_secured = true
		xuanhe_phase = "bridge_secured"
		_update_objective("bridge_secured")
		print("XUANHE_BRIDGE_SECURED source=%s" % source)
	elif xuanhe_bridge_secured:
		var western_round := _event_round_value_for_id("western_main_reveal", 999)
		if western_main_arrived or (western_round < 999 and xuanhe_settlement_round >= western_round):
			xuanhe_phase = "main_defense"
	else:
		var retreat_alive := hex_grid.has_living_scenario_group("clan_retreating_force")
		xuanhe_phase = "pursuit" if retreat_alive else "bridge_assault"
	if ford_overlay != null:
		ford_overlay.set_bridge_controller(xuanhe_bridge_controller)
	if stage_objective_hud != null:
		_sync_stage_objective_hud()
	elif objective_label != null:
		objective_label.text = _objective_text(xuanhe_current_task)
	var east_occupancy := _zone_occupancy_text("east_bridge_defense_cells")
	var west_occupancy := _zone_occupancy_text("west_bridgehead")
	var defeat_armed := false
	print("XUANHE_SCENARIO_STATE current_round=%d scenario_phase=%s bridge_core_controller=%s east_bridge_defense_controller=%s east_bridge_defense_occupancy=%s west_bridgehead_occupancy=%s defeat_condition_result=%s defeat_trigger_source=%s" % [
		hex_grid.turn_number, xuanhe_phase, xuanhe_bridge_controller, xuanhe_east_defense_controller, east_occupancy, west_occupancy,
		str(defeat_armed), xuanhe_defeat_trigger_source
	])


func _units_in_control_zone(zone_id: String) -> Array[UnitMarker]:
	var result: Array[UnitMarker] = []
	var coords := control_zone_coords(zone_id)
	for coord: Vector2i in coords:
		result.append_array(_living_units_at_coord(coord))
	return result


func _has_clan_in_zone(zone_id: String) -> bool:
	for unit: UnitMarker in _units_in_control_zone(zone_id):
		if unit.faction == "clan":
			return true
	return false


func _zone_controller(zone_id: String) -> String:
	var zone_rules: Dictionary = scenario.get("control_zone_rules", {}) as Dictionary
	var rule: Dictionary = zone_rules.get(zone_id, {}) as Dictionary
	if bool(rule.get("require_full_cell_control", false)):
		var zone_cells := control_zone_coords(zone_id)
		var kingdom_cells := 0
		var clan_cells := 0
		for coord: Vector2i in zone_cells:
			var living := _living_units_at_coord(coord)
			var kingdom_here := 0
			var clan_here := 0
			for unit: UnitMarker in living:
				if unit.faction == "kingdom":
					kingdom_here += 1
				elif unit.faction == "clan":
					clan_here += 1
			if kingdom_here == 1 and clan_here == 0 and living.size() == 1:
				kingdom_cells += 1
			if clan_here == 1 and kingdom_here == 0 and living.size() == 1:
				clan_cells += 1
		if kingdom_cells == zone_cells.size() and clan_cells == 0:
			return "kingdom"
		if clan_cells == zone_cells.size() and kingdom_cells == 0:
			return "clan"
		if kingdom_cells > 0 and clan_cells > 0:
			return "contested"
		return "neutral"
	var kingdom := 0
	var clan := 0
	for unit: UnitMarker in _units_in_control_zone(zone_id):
		if unit.faction == "kingdom":
			kingdom += 1
		elif unit.faction == "clan":
			clan += 1
	if kingdom > 0 and clan > 0:
		return "contested"
	if kingdom > 0:
		return "kingdom"
	if clan > 0:
		return "clan"
	return "neutral"


func _zone_occupancy_text(zone_id: String) -> String:
	var kingdom := 0
	var clan := 0
	for unit: UnitMarker in _units_in_control_zone(zone_id):
		if unit.faction == "kingdom":
			kingdom += 1
		elif unit.faction == "clan":
			clan += 1
	return "kingdom=%d,clan=%d" % [kingdom, clan]


func _event_round_value_for_id(event_id: String, fallback: int) -> int:
	for event_value: Variant in scenario.get("events", []):
		if typeof(event_value) == TYPE_DICTIONARY and String((event_value as Dictionary).get("event_id", "")) == event_id:
			return _event_round_value(event_value as Dictionary)
	return fallback


func check_scenario_end(round_number: int, allow_round_settlement: bool = false) -> Dictionary:
	if is_scenario("chapter1_greenwater_outpost"):
		return _check_stage1_end(round_number, allow_round_settlement)
	if is_scenario("chapter1_dense_forest_battle"):
		return _check_stage3_end(round_number)
	if not is_scenario("chapter1_xuanhe_high_bridge") or battle_result_locked or hex_grid == null:
		return {"resolved":false}
	_update_xuanhe_bridge_state("scenario_check")
	# Scenario calls this from many intermediate movement/attack points. Only the
	# completed Clan phase is a valid settlement point for breach/deadline checks.
	if xuanhe_settlement_round != round_number:
		return {"resolved":false}
	var defense_audit := east_bridge_defense_occupancy()
	var victory: Dictionary = scenario.get("victory", {}) as Dictionary
	var deadline := int(victory.get("deadline_round", 10))
	if round_number < deadline:
		return {"resolved":false}
	var controlled_count := clampi(int(defense_audit.get("kingdom_controlled_cells", 0)), 0, 4)
	var star_count := stage2_star_count_for_control(controlled_count)
	var objectives_met := controlled_count >= 1
	scenario_result_star_count = star_count
	print("[Stage2Objective] turn=%d settlement=turn_end controlled=%d/4 stars_if_end_now=%d result=%s" % [round_number, controlled_count, star_count, "victory" if objectives_met else "defeat"])
	_print_stage2_victory_audit(round_number, {}, {}, defense_audit, controlled_count >= 4, "victory" if objectives_met else String(victory.get("deadline_failure_reason", "第10回合结束时未控制任何战略目标")))
	return {
		"resolved": true,
		"victory": objectives_met,
		"star_count": star_count,
		"max_stars": 3,
		"controlled_objective_count": controlled_count,
		"result_type": "victory" if objectives_met else "defeat",
		"reason": ("第10回合结束时控制 %d / 4 个战略目标" % controlled_count) if objectives_met else String(victory.get("deadline_failure_reason", "第10回合结束时未控制任何战略目标")),
	}


func stage3_star_count_for_completion_turn(completion_turn: int) -> int:
	var thresholds: Array = (_stage3_victory_config().get("star_rules", []) as Array)
	for rule_value: Variant in thresholds:
		if typeof(rule_value) != TYPE_DICTIONARY:
			continue
		var rule: Dictionary = rule_value as Dictionary
		if completion_turn <= int(rule.get("max_turn", 0)):
			return clampi(int(rule.get("stars", 0)), 0, 3)
	return 0


func evaluate_stage3_objectives(source: String = "objective_update") -> void:
	if not is_scenario("chapter1_dense_forest_battle") or battle_result_locked or hex_grid == null:
		return
	var controlled := _get_stage3_controlled_target_count()
	_sync_stage_objective_hud()
	var deadline := int((_stage3_victory_config()).get("deadline_round", 30))
	print("[Stage3Objective] source=%s turn=%d controlled=%d/3 deadline=%d" % [source, hex_grid.turn_number, controlled, deadline])
	if controlled < 3:
		return
	var completion_turn := maxi(1, hex_grid.turn_number)
	var stars := stage3_star_count_for_completion_turn(completion_turn)
	if stars <= 0:
		return
	scenario_result_star_count = stars
	print("[Stage3Victory] source=%s completion_turn=%d controlled=3/3 stars=%d" % [source, completion_turn, stars])
	hex_grid._set_scenario_game_over(true, "第%d回合控制全部三处战略据点（%d星）" % [completion_turn, stars], "Game Over: Stage3 Objectives Complete")


func _check_stage3_end(round_number: int) -> Dictionary:
	if battle_result_locked or hex_grid == null:
		return {"resolved": false}
	var victory_data: Dictionary = scenario.get("victory", {}) as Dictionary
	var deadline := int(victory_data.get("deadline_round", 30))
	if round_number < deadline:
		return {"resolved": false}
	var captured := _get_stage3_controlled_target_count()
	var reason := "已控制 %d / 3 处氏族据点" % captured
	_print_stage3_target_audit("turn_%d_final" % round_number)
	print("[Stage3StarAudit] round=%d controlled_count=%d required=3 result_type=%s" % [round_number, captured, "defeat" if captured < 3 else "victory"])
	print("STAGE3_RESULT round=%d captured_target_count=%d star_count=0 max_stars=3 result_type=%s" % [round_number, captured, "defeat" if captured < 3 else "victory"])
	if captured < 3:
		return {"resolved": true, "victory": false, "star_count": 0, "max_stars": 3, "result_type": "defeat", "reason": "第30回合结束时未控制全部三处战略据点"}
	var stars := stage3_star_count_for_completion_turn(round_number)
	scenario_result_star_count = stars
	return {"resolved": true, "victory": true, "star_count": stars, "max_stars": 3, "result_type": "victory", "reason": reason}


func _print_stage2_victory_audit(round_number: int, remnant_city: Dictionary, high_bridge_town: Dictionary, defense_audit: Dictionary, bridge_complete: bool, final_result_reason: String) -> void:
	if not is_scenario("chapter1_xuanhe_high_bridge"):
		return
	print("[Stage2VictoryAudit] round=%d remnant_city_owner=%s high_bridge_town_owner=%s kingdom_units=%d clan_units=%d kingdom_controlled_cells=%d clan_controlled_cells=%d bridge_objective_complete=%s final_result_reason=%s" % [
		round_number, String(remnant_city.get("owner", "")), String(high_bridge_town.get("owner", "")),
		int(defense_audit.get("kingdom_occupied_count", 0)), int(defense_audit.get("clan_occupied_count", 0)),
		int(defense_audit.get("kingdom_controlled_cells", 0)), int(defense_audit.get("clan_controlled_cells", 0)),
		str(bridge_complete), final_result_reason
	])
	for cell_value: Variant in defense_audit.get("cells", []) as Array:
		if typeof(cell_value) != TYPE_DICTIONARY:
			continue
		var cell: Dictionary = cell_value as Dictionary
		var coord: Vector2i = cell.get("coord", Vector2i(-1, -1)) as Vector2i
		print("[Stage2VictoryAudit] %s coord=(%d,%d) occupant=%s faction_counts=kingdom:%d,clan:%d living=%d" % [
			String(cell.get("label", "D?")), coord.x, coord.y, String(cell.get("occupant", "none")),
			int(cell.get("kingdom_count", 0)), int(cell.get("clan_count", 0)), int(cell.get("living_count", 0))
		])


func ai_commander_for_group(group_id: String) -> String:
	var groups: Dictionary = scenario.get("unit_groups", {}) as Dictionary
	var group: Dictionary = groups.get(group_id, {}) as Dictionary
	return String(group.get("ai_commander_id", ""))


func ally_target_city_id() -> String:
	if hex_grid == null:
		return ""
	var ally_data: Dictionary = scenario.get("ally_ai", {}) as Dictionary
	for city_id_value: Variant in ally_data.get("route_city_ids", []):
		var city_id := String(city_id_value)
		var city: Dictionary = hex_grid.city_data_for_id(city_id)
		if not city.is_empty() and String(city.get("owner", "")) != "kingdom":
			return city_id
	return ""


func ford_step_type(from_coord: Vector2i, to_coord: Vector2i) -> String:
	if scenario.is_empty():
		return ""
	var tiles_root: Dictionary = scenario.get("special_tiles", {}) as Dictionary
	for ford_value: Variant in tiles_root.get("fords", []):
		if typeof(ford_value) != TYPE_DICTIONARY:
			continue
		var ford: Dictionary = ford_value as Dictionary
		var north: Vector2i = _coord(ford.get("north_shore", {}) as Dictionary)
		var south: Vector2i = _coord(ford.get("south_shore", {}) as Dictionary)
		var water: Array = ford.get("water_path", []) as Array
		if water.is_empty():
			continue
		var first: Vector2i = _coord(water[0] as Dictionary)
		var last: Vector2i = _coord(water[water.size() - 1] as Dictionary)
		if (from_coord == north or from_coord == south) and (to_coord == first or to_coord == last):
			return "enter"
		if (to_coord == north or to_coord == south) and (from_coord == first or from_coord == last):
			return "exit"
	return ""


func ford_focus_coord(ford_id: String) -> Vector2i:
	var tiles_root: Dictionary = scenario.get("special_tiles", {}) as Dictionary
	for ford_value: Variant in tiles_root.get("fords", []):
		if typeof(ford_value) != TYPE_DICTIONARY:
			continue
		var ford: Dictionary = ford_value as Dictionary
		if String(ford.get("ford_id", "")) == ford_id:
			return _coord(ford.get("north_shore", {}) as Dictionary)
	return Vector2i(-1, -1)


func _coord(value: Dictionary) -> Vector2i:
	return Vector2i(int(value.get("q", 0)), int(value.get("r", 0)))
