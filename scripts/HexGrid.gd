extends Node2D
class_name HexGrid

signal resources_changed(faction: String, resources: Dictionary, reason: String)
signal city_owner_changed(city_id: String, old_owner: String, new_owner: String, command_authority: String)

const HexMathScript := preload("res://scripts/HexMath.gd")
const HEX_TILE_SCENE := preload("res://scenes/HexTile.tscn")
const UNIT_MARKER_SCENE := preload("res://scenes/UnitMarker.tscn")

const BATTLE_PREVIEW_PANEL_SCRIPT: Script = preload("res://scripts/BattlePreviewPanel.gd")
const CITY_MARKER_SCRIPT: Script = preload("res://scripts/CityMarker.gd")
const ROAD_OVERLAY_SCRIPT: Script = preload("res://scripts/RoadOverlay.gd")
const RIVER_OVERLAY_SCRIPT: Script = preload("res://scripts/RiverOverlay.gd")
const BRIDGE_OVERLAY_SCRIPT: Script = preload("res://scripts/BridgeOverlay.gd")
const TILE_TOOLTIP_SCRIPT: Script = preload("res://scripts/TileTooltip.gd")
const PROVINCE_MANAGER_SCRIPT: Script = preload("res://scripts/ProvinceManager.gd")
const PROVINCE_OVERLAY_SCRIPT: Script = preload("res://scripts/ProvinceOverlay.gd")
const PROVINCE_INFO_SCENE: PackedScene = preload("res://scenes/ProvinceInfoPanel.tscn")
const PROVINCE_BUILD_SCENE: PackedScene = preload("res://scenes/ProvinceBuildPanel.tscn")
const PROVINCE_BUILD_SHORTCUT_SCENE: PackedScene = preload("res://scenes/ProvinceBuildShortcut.tscn")
const PROVINCE_BUILD_CONFIRM_SCENE: PackedScene = preload("res://scenes/ProvinceBuildConfirmPanel.tscn")
const PROVINCE_BUILD_OVERLAY_SCRIPT: Script = preload("res://scripts/ProvinceBuildOverlay.gd")
const PROVINCE_BUILDING_MARKER_LAYER_SCRIPT: Script = preload("res://scripts/ProvinceBuildingMarkerLayer.gd")
const PROVINCE_BUILDING_ACTION_SCENE: PackedScene = preload("res://scenes/ProvinceBuildingActionPanel.tscn")
const PILLAGE_BUTTON_SCENE: PackedScene = preload("res://scenes/UnitPillageButton.tscn")
const MAP_BORDER_OVERLAY_SCRIPT: Script = preload("res://scripts/MapBorderOverlay.gd")
const STRATEGIC_BORDER_OVERLAY_SCRIPT: Script = preload("res://scripts/StrategicBorderOverlay.gd")
const UNIT_DATABASE_SCRIPT: Script = preload("res://scripts/unit_system/UnitDatabase.gd")
const COMBAT_RESOLVER_SCRIPT: Script = preload("res://scripts/unit_system/CombatResolver.gd")
const PRODUCTION_RULE_SERVICE_SCRIPT: Script = preload("res://scripts/unit_system/ProductionRuleService.gd")
const NITRE_ALLOCATOR_SCRIPT: Script = preload("res://scripts/unit_system/NitreAllocator.gd")
const GENERAL_REGISTRY_SCRIPT: Script = preload("res://scripts/generals/GeneralRegistry.gd")
const CONTEXT_ACTION_BAR_SCRIPT: Script = preload("res://scripts/ContextActionBar.gd")
const GENERAL_ROSTER_PANEL_SCRIPT: Script = preload("res://scripts/GeneralRosterPanel.gd")
const GENERAL_PORTRAIT_RESOLVER_SCRIPT: Script = preload("res://scripts/generals/GeneralPortraitResolver.gd")
const GENERAL_EFFECT_RESOLVER_SCRIPT: Script = preload("res://scripts/generals/GeneralEffectResolver.gd")
const FOG_CONTROLLER_SCRIPT: Script = preload("res://scripts/fog_of_war/FogOfWarController.gd")
const FOG_OVERLAY_SCRIPT: Script = preload("res://scripts/fog_of_war/FogOfWarOverlay.gd")
const STAGE1_OBJECTIVE_MARKER_LAYER_SCRIPT: Script = preload("res://scripts/battle/Stage1ObjectiveMarkerLayer.gd")
const BATTLE_SCENARIO_DIRECTOR_SCRIPT: Script = preload("res://scripts/battle/BattleScenarioDirector.gd")
const RUNTIME_LOAD_TIMING := preload("res://scripts/RuntimeLoadTiming.gd")

const LOCAL_PLAYER_OWNER := "kingdom"
const TERRAIN_PATH := "res://data/terrains.json"
const DEFAULT_MAP_PATH := "res://data/maps/test_map_bonadesk_large_01.json"
const DEFAULT_KINGDOM_RESOURCES: Dictionary = {"gold": 5000, "iron": 2000, "horse": 3000, "crystal": 1500, "science": 1200, "saltpeter": 500}
const DEFAULT_CLAN_RESOURCES: Dictionary = {"gold": 0, "iron": 0, "horse": 0, "crystal": 0, "science": 0, "saltpeter": 0}
const CAMERA_EDGE_INTERACTION_MARGIN_PX := Vector2(96.0, 96.0)
const CAMERA_MAX_OVERSCROLL_PX := Vector2(64.0, 64.0) # legacy screen-space cap; no longer used for pan bounds
const DEFAULT_TRANSPORT_HP: int = 260
const UNITS_PATH := "res://data/units.json"
const BUILDINGS_PATH := "res://data/buildings.json"
const START_MENU_SCENE_PATH := "res://scenes/StartMenu.tscn"
const TILE_TOOLTIP_SHOW_DELAY: float = 0.8
const TILE_TOOLTIP_HIDE_DELAY: float = 1.0
const TURN_LIMIT: int = 999
const RESOURCE_KEYS: Array[String] = ["gold", "iron", "horse", "crystal", "science", "saltpeter"]
const CITY_COST_RESOURCE_KEYS: Array[String] = ["gold", "horse", "iron", "crystal", "saltpeter"]
const RESOURCE_ICON_PATHS: Dictionary = {
	"gold": "res://assets/ui/resource_icons/gold_master.png",
	"horse": "res://assets/ui/resource_icons/horse_master.png",
	"iron": "res://assets/ui/resource_icons/iron_master.png",
	"crystal": "res://assets/ui/resource_icons/magic_stone_master.png",
	"science": "res://assets/ui/resource_icons/technology_books_box_master_v2.png",
	"saltpeter": "res://assets/ui/resource_icons/saltpeter_master.png",
	"housing": "res://assets/ui/resource_icons/housing_master.png",
}
const BUILDING_ART_PATHS: Dictionary = {
	# City buildings intentionally use only City art. Empty paths resolve to the
	# City placeholder until dedicated City art is authored; Province art is not
	# a fallback for a City building.
	"market": "",
	"housing": "",
	"blacksmith": "",
	"stable": "",
	"magic_academy": "",
	"wall": "",
	"barracks": "res://assets/buildings/provincial_barracks/provincial_barracks_idle_00_master.png",
	"pasture": "res://assets/buildings/provincial_pasture/runtime/provincial_pasture_idle_00_runtime.png",
	"iron_mine": "res://assets/buildings/provincial_iron_mine/runtime/provincial_iron_mine_idle_00_runtime.png",
	"academy": "res://assets/buildings/provincial_academy/runtime/provincial_academy_idle_00_runtime.png",
	"crystal_mine": "res://assets/buildings/provincial_crystal_mine/runtime/provincial_crystal_mine_idle_00_runtime.png",
	"saltpeter_mine": "res://assets/buildings/provincial_saltpeter_mine/runtime/provincial_saltpeter_mine_idle_00_runtime.png",
	"province_stable": "res://assets/buildings/provincial_stable/provincial_stable_idle_00_master.png",
	"workshop": "res://assets/buildings/provincial_workshop/provincial_workshop_idle_00_master.png",
	"township": "res://assets/buildings/provincial_township/runtime/provincial_township_idle_00_runtime.png",
	"wooden_fort": "res://assets/buildings/provincial_wooden_fort/runtime/provincial_wooden_fort_idle_00_runtime.png",
	"bastion": "res://assets/buildings/provincial_bastion/runtime/provincial_bastion_idle_00_runtime.png",
}
const RESOURCE_PROVINCE_BUILDING_TYPES: Array[String] = [
	"province_marketplace",
	"farm",
	"pasture",
	"iron_mine",
	"academy",
	"crystal_mine",
	"saltpeter_mine",
	"barracks",
	"province_stable",
	"workshop",
]
const CITY_BUILDING_TYPES: Array[String] = ["market", "housing", "blacksmith", "stable", "magic_academy", "wall"]
const PROVINCE_BUILDING_CATALOG_TYPES: Array[String] = [
	"province_marketplace", "pasture", "iron_mine", "farm", "academy", "barracks", "province_stable", "workshop",
	"crystal_mine", "saltpeter_mine", "township", "wooden_fort", "bastion"
]
const HOUSING_POLICY_CAMPAIGN_STAGE := "CAMPAIGN_STAGE"
const HOUSING_POLICY_CONQUEST := "CONQUEST"
const PRODUCTION_PROVINCE_BUILDING_TYPES: Array[String] = ["barracks", "province_stable", "workshop"]
const PROVINCE_DEFENSE_BUILDING_TYPES: Array[String] = ["wooden_fort", "bastion"]
const PROVINCE_TOWNSHIP_BUILDING_TYPES: Array[String] = ["township"]
const CITY_BASE_PRODUCTION_QUEUE_ID: String = "city_base"
const CITY_PRODUCTION_BUILDING_TYPES: Array[String] = ["barracks", "stable", "workshop", "port"]
const INVALID_PRODUCTION_COORD: Vector2i = Vector2i(-999999, -999999)
const CITY_LEVEL_RULES: Dictionary = {
	1: {"inner_building_slots": 1, "inner_building_max_level": 1},
	2: {"inner_building_slots": 2, "inner_building_max_level": 1},
	3: {"inner_building_slots": 2, "inner_building_max_level": 2},
	4: {"inner_building_slots": 3, "inner_building_max_level": 2},
	5: {"inner_building_slots": 4, "inner_building_max_level": 3},
	6: {"inner_building_slots": 5, "inner_building_max_level": 3}
}
const CITY_BASE_HOUSING_BY_LEVEL: Dictionary = {1: 5, 2: 10, 3: 15, 4: 25, 5: 40, 6: 45}

const MOVE_ANIMATION_SECONDS_PER_TILE: float = 0.14
const DEBUG_REACHABILITY: bool = false
const DEBUG_DUAL_SLOT_MOVEMENT: bool = false
const DEBUG_UNIT_MOVE_ANIMATION: bool = false
const DEBUG_MOVEMENT_VISUAL_TRACE: bool = false
const DEBUG_OCCUPANCY_AUDIT: bool = true
const DEBUG_FOG_MOVE: bool = false
const DEBUG_FOG_PERF: bool = false
const DEBUG_PAN_BOUNDS: bool = false
const DEBUG_HOUSING_CONTROLLER: bool = false
const PAN_SCREEN_EPSILON: float = 0.75

# Encoding-damaged comment removed.
# Encoding-damaged comment removed.
const STRATEGIC_MAP_STYLE := true

# 轻量地形纹理：在战略模式下为各地形增加程序化纹理细节
const STRATEGIC_TERRAIN_TEXTURES := false

# Encoding-damaged comment removed.
const WALL_CONSTRUCTION_TURNS_BY_TARGET_LEVEL := {
	1: 1,
	2: 2,
	3: 4,
}

@export var hex_size: float = 36.0
@export var origin: Vector2 = Vector2(80.0, 70.0)
@export var create_turn_ui: bool = true  # false 时由外部 HUD 接管 UI

var terrain_config: Dictionary = {}
var unit_config: Dictionary = {}
var building_config: Dictionary = {}
var unit_database: UnitDatabase = null
var combat_resolver: CombatResolver = null
var general_registry: GeneralRegistry = null
var fog_of_war: FogOfWarController = null
var fog_overlay: FogOfWarOverlay = null
var battle_scenario_director: BattleScenarioDirector = null
var scenario_input_locked: bool = false
var command_input_locked: bool = false
var inspection_input_locked: bool = false
var _command_lock_requested: bool = false
var _inspection_lock_requested: bool = false
var _last_input_state_signature: String = ""
const AI_PLAYBACK_FAST_SPEED: float = 1.0
const AI_PLAYBACK_WATCH_SPEED: float = 0.625
const AI_PLAYBACK_WATCH_STEP_DELAY: float = 0.20
var ai_playback_mode: String = "WATCH"
var ai_playback_button: Button = null
var fast_forward_button: Button = null
var tile_lookup: Dictionary = {}
var road_lookup: Dictionary = {}
var tile_nodes: Dictionary = {}
var road_overlay: RoadOverlay = null
var river_overlay: RiverOverlay = null
var bridge_overlay = null
var unit_lookup: Dictionary = {}
var engineer_lookup: Dictionary = {}
var environmental_statuses_by_tile: Dictionary = {}
var city_lookup: Dictionary = {}
var city_markers: Dictionary = {}
var stage1_objective_marker_layer: Node2D = null
var stage2_objective_marker_layer: Node2D = null
var stage3_objective_marker_layer: Node2D = null
var river_edge_lookup: Dictionary = {}
var selected_city_key: String = ""
var selected_city_production_queue_id: String = CITY_BASE_PRODUCTION_QUEUE_ID
var selected_city_production_category: String = "basic"
var _city_panel_refresh_queued := false
var _city_panel_refresh_revision: int = 0
var selected_unit: UnitMarker = null
var last_selected_player_unit: UnitMarker = null
var last_operated_player_unit: UnitMarker = null
var selected_unit_id: String = ""
var selected_unit_cell_key: String = ""
var unit_action_revision: int = 0
var _player_turn_camera_focus_pending := false
var _fog_perf_refresh_count: int = 0
var reachable_tiles: Dictionary = {}
var attack_targets: Dictionary = {}
var wall_attack_mode_city_key: String = ""
var wall_attack_targets: Dictionary = {}
var province_defense_attack_source_tile_key: String = ""
var province_defense_attack_targets: Dictionary = {}
var selected_province_defense_building_tile_key: String = ""

# Encoding-damaged comment removed.
var reserved_unit_destination_keys: Dictionary = {} # destination key -> runtime id; shared by AI, slots and cinematics
var greenwater_anchor_unit_id := ""
var greenwater_anchor_last_reported := ""
var greenwater_garrison_roles: Dictionary = {}
const GREENWATER_DEFENSIVE_SLOT_OFFSETS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0)]
var turn_number: int = 1
var turn_label: Label = null
var phase_label: Label = null
var gold_label: Label = null
var resource_hud_row: HBoxContainer = null
var housing_panel: PanelContainer = null
var housing_label: Label = null
var housing_tooltip_panel: PanelContainer = null
var housing_tooltip_label: Label = null
var end_turn_button: Button = null
var undo_button: Button = null
var pause_button: Button = null
var battle_panel: BattlePreviewPanel = null
var turn_income_overlay: Control = null
var turn_income_turn_label: Label = null
var turn_income_resource_list: VBoxContainer = null
var pause_overlay: Control = null
var pause_panel: PanelContainer = null
var pause_turn_label: Label = null
var pause_menu_root: VBoxContainer = null
var pause_main_content: VBoxContainer = null
var pause_settings_content: VBoxContainer = null
var bgm_volume_slider: HSlider = null
var housing_external_layout: bool = false
var context_action_bar: ContextActionBar = null
var general_roster_panel: GeneralRosterPanel = null
var right_dock_external_layout: bool = false
var city_panel: PanelContainer = null
var city_info_title_label: Label = null
var city_building_title_label: Label = null
var city_upgrade_button: Button = null
var city_name_label: Label = null
var city_owner_label: Label = null
var city_command_authority_label: Label = null
var city_capital_label: Label = null
var city_level_label: Label = null
var city_building_slots_label: Label = null
var city_building_max_level_label: Label = null
var city_level_limit_label: Label = null
var city_income_label: Label = null
var city_housing_label: Label = null
var city_defense_hp_label: Label = null
var city_defense_level_label: Label = null
var city_status_label: Label = null
var city_garrison_label: Label = null
var city_garrison_reduction_label: Label = null
var city_garrison_heal_label: Label = null
var city_garrison_protection_label: Label = null
var city_production_label: Label = null
var city_production_remaining_label: Label = null
var city_pending_label: Label = null
var city_pending_hint_label: Label = null
var city_production_list: VBoxContainer = null
var city_building_grid: GridContainer = null
var city_panel_root: VBoxContainer = null
var building_confirm_overlay: Control = null
var building_confirm_title_label: Label = null
var building_confirm_body_label: Label = null
var building_confirm_error_label: Label = null
var building_info_overlay: Control = null
var building_info_title_label: Label = null
var building_info_body_label: Label = null
var city_upgrade_confirm_overlay: Control = null
var city_upgrade_confirm_title_label: Label = null
var city_upgrade_confirm_body_label: Label = null
var pending_city_upgrade_key: String = ""
var pending_upgrade_city_key: String = ""
var pending_upgrade_building_id: String = ""
var is_modal_open: bool = false
var is_pause_menu_open: bool = false
var is_unit_move_animating: bool = false
var _unit_move_animation_token: int = 0
var tile_tooltip: TileTooltip = null
var tooltip_hover_key: String = ""
var tooltip_visible_key: String = ""
var tooltip_hover_elapsed: float = 0.0
var tooltip_hide_elapsed: float = 0.0
var hovered_attack_target: UnitMarker = null
var preview_target_locked_by_ui: bool = false
var preview_context: Dictionary = {}
var last_combat_classify_debug_signature: String = ""
var game_over_label: Label = null
var game_over: bool = false
var last_victory_check_summary: String = ""
var current_phase: String = "Player Turn"
var kingdom_resources: Dictionary = DEFAULT_KINGDOM_RESOURCES.duplicate()
var clan_resources: Dictionary = DEFAULT_CLAN_RESOURCES.duplicate()
var housing_policy: String = HOUSING_POLICY_CAMPAIGN_STAGE
var runtime_resources_ready: bool = false
var runtime_resource_source: String = "fallback_default"
var last_kingdom_income: Dictionary = {"gold": 0, "iron": 0, "horse": 0, "crystal": 0, "science": 0}
var last_move_undo: Dictionary = {}
var province_manager: ProvinceManager = null
var province_overlay: ProvinceOverlay = null
var province_info_panel: PanelContainer = null
var province_build_panel: Control = null
var province_build_shortcut: Control = null
var province_build_confirm_panel: Control = null

# Encoding-damaged comment removed.
var province_build_placement_active := false
var province_build_placement_type := ""
var province_build_placement_province_id := ""
var province_build_valid_tile_keys: Dictionary = {}
var province_build_hovered_tile_key := ""
var province_building_overlay: Node2D = null
var province_building_marker_layer: Node2D = null
var province_building_by_tile_key: Dictionary = {}
var province_build_candidate_tile_key: String = ""
var province_build_commit_lock: bool = false
var pause_button_external_layout: bool = false
var end_turn_button_external_layout: bool = false
var province_building_action_panel: Control = null
var pillage_button: Control = null
var engineer_road_button: Control = null
var engineer_repair_button: Control = null
var _unit_action_button_mode: int = UNIT_ACTION_NONE  # 0=none, 1=pillage, 2=build_road
var unit_action_button_tile_key: String = ""

const UNIT_ACTION_NONE: int = 0
const UNIT_ACTION_PILLAGE: int = 1
const UNIT_ACTION_BUILD_ROAD: int = 2
const UNIT_ACTION_REPAIR_BUILDING: int = 3

# Encoding-damaged comment removed.
const ENGINEER_ROAD_BUTTON_OFFSET := Vector2(-44.0, -48.0)
const ENGINEER_REPAIR_BUTTON_OFFSET := Vector2(2.0, -48.0)

var map_border_overlay: Node2D = null
var strategic_border_overlay: Node2D = null

# Encoding-damaged comment removed.
const NON_REMOVABLE_BUILDING_TYPES := {
	"town": true,
	"township": true,
	"stockade": true,
	"bastion": true
}

# Encoding-damaged comment removed.
const MAP_DRAG_THRESHOLD: float = 6.0
const MAP_CAMERA_MIN_ZOOM: float = 0.4
const MAP_CAMERA_MAX_ZOOM: float = 6.0
const MAP_CAMERA_INITIAL_ZOOM: float = 1.35

var map_drag_candidate := false
var map_drag_active := false
var map_drag_button: int = 0
var map_drag_start_mouse := Vector2.ZERO
var map_drag_start_position := Vector2.ZERO
var suppress_map_click_once := false

# Encoding-damaged comment removed.
var map_bounds: Rect2 = Rect2()
var map_pixel_bounds: Rect2 = Rect2()
var map_pan_canvas_rect: Rect2 = Rect2()
var map_initial_center: Vector2 = Vector2.ZERO
var map_initial_zoom: float = 1.0
var tabletop_camera_viewport_size: Vector2 = Vector2.ZERO
var map_source_path: String = ""
var map_initial_city_count: int = 0
var map_initial_unit_count: int = 0
var victory_check_enabled: bool = true
var victory_check_skip_logged: bool = false
var large_map_view_debug_printed: bool = false
var _tabletop_resize_clamp_queued := false
var map_load_profile: Dictionary = {}
var _map_load_profile_started_usec := 0
var _map_load_profile_last_usec := 0
var unit_spawn_profile: Dictionary = {}
var fog_initial_refresh_done := false


func _begin_map_load_profile() -> void:
	_map_load_profile_started_usec = Time.get_ticks_usec()
	_map_load_profile_last_usec = _map_load_profile_started_usec
	map_load_profile.clear()


func record_load_profile_stage(stage: String) -> void:
	if _map_load_profile_started_usec <= 0:
		return
	var now_usec := Time.get_ticks_usec()
	var elapsed_ms := float(now_usec - _map_load_profile_started_usec) / 1000.0
	var delta_ms := float(now_usec - _map_load_profile_last_usec) / 1000.0
	map_load_profile[stage] = {"elapsed_ms": elapsed_ms, "delta_ms": delta_ms}
	_map_load_profile_last_usec = now_usec
	print("MAP_LOAD_PROFILE stage=%s elapsed_ms=%.3f delta_ms=%.3f" % [stage, elapsed_ms, delta_ms])


func _record_unit_spawn_profile(stage: String, elapsed_usec: int) -> void:
	var entry: Dictionary = unit_spawn_profile.get(stage, {"calls": 0, "total_usec": 0, "max_usec": 0}) as Dictionary
	entry["calls"] = int(entry["calls"]) + 1
	entry["total_usec"] = int(entry["total_usec"]) + elapsed_usec
	entry["max_usec"] = maxi(int(entry["max_usec"]), elapsed_usec)
	unit_spawn_profile[stage] = entry


func _print_unit_spawn_profile() -> void:
	for source_profile: Dictionary in [unit_spawn_profile, UnitMarker.spawn_profile, general_registry.bind_profile if general_registry != null else {}]:
		for stage: String in source_profile.keys():
			var entry: Dictionary = source_profile[stage] as Dictionary
			var calls := maxi(1, int(entry["calls"]))
			var total_ms := float(int(entry["total_usec"])) / 1000.0
			var max_ms := float(int(entry["max_usec"])) / 1000.0
			print("UNIT_SPAWN_PROFILE stage=%s calls=%d total_ms=%.3f mean_ms=%.3f max_ms=%.3f" % [stage, calls, total_ms, total_ms / calls, max_ms])


func _ready() -> void:
	_begin_map_load_profile()
	if not resources_changed.is_connected(_on_resources_changed):
		resources_changed.connect(_on_resources_changed)
	_stage3_resource_trace("T0 Scene _ready")
	_create_turn_ui()

	var loaded_terrains: Variant = _load_json(TERRAIN_PATH)
	if typeof(loaded_terrains) != TYPE_DICTIONARY:
		push_error("Terrain config must be a JSON object: %s" % TERRAIN_PATH)
		return

	terrain_config = loaded_terrains as Dictionary

	unit_database = UNIT_DATABASE_SCRIPT.new() as UnitDatabase
	var unit_data_valid: bool = unit_database.load_database(UNITS_PATH)
	unit_config = unit_database.all_units()
	if unit_config.is_empty():
		push_error("Unit database contains no usable units: %s" % UNITS_PATH)
		return
	if not unit_data_valid:
		for error_value: Dictionary in unit_database.validation_errors:
			push_error("UNIT_DATA_VALIDATION path=%s unit_id=%s field=%s message=%s" % [
				String(error_value.get("path", UNITS_PATH)),
				String(error_value.get("unit_id", "")),
				String(error_value.get("field", "")),
				String(error_value.get("message", "")),
			])
	combat_resolver = COMBAT_RESOLVER_SCRIPT.new() as CombatResolver
	general_registry = GENERAL_REGISTRY_SCRIPT.new() as GeneralRegistry
	general_registry.name = "GeneralRegistry"
	add_child(general_registry)
	general_registry.load_registry()
	if battle_panel != null:
		battle_panel.general_registry = general_registry

	var loaded_buildings: Variant = _load_json(BUILDINGS_PATH)
	if typeof(loaded_buildings) != TYPE_DICTIONARY:
		push_error("Building config must be a JSON object: %s" % BUILDINGS_PATH)
		return

	building_config = loaded_buildings as Dictionary
	_validate_building_catalog()

	# 重注建筑配置：_create_turn_ui 调用时 building_config 尚未加载
	if province_build_panel != null and is_instance_valid(province_build_panel):
		if province_build_panel.has_method("set_config"):
			province_build_panel.set_config(building_config, _province_building_types_for_panel())

	var resolved_map_path := _resolve_map_path()
	_stage3_resource_trace("T3 BattleContext resolved")
	var map_data: Variant = _load_json(resolved_map_path)
	if typeof(map_data) != TYPE_DICTIONARY:
		push_error("Map data must be a JSON object: %s" % resolved_map_path)
		return

	map_source_path = resolved_map_path
	record_load_profile_stage("data_parse")
	_stage3_resource_trace("T1 Map loaded")
	_build_grid(map_data as Dictionary)
	_stage_restart_log("map_loaded", "map=%s tiles=%d" % [map_source_path, tile_lookup.size()])
	_stage_restart_log("cities_initialized", "count=%d" % city_lookup.size())
	_stage_restart_log("units_initialized", "count=%d" % unit_lookup.size())
	var battle_context: Node = get_node_or_null("/root/BattleContext")
	var resume_requested := battle_context != null and battle_context.has_method("has_pending_resume") and bool(battle_context.call("has_pending_resume"))
	if resume_requested:
		if not _restore_pending_battle_resume():
			push_warning("BATTLE_RESUME_FAILED fallback=normal_stage_start")
			if not _check_game_over():
				_start_player_turn()
	else:
		if not _check_game_over():
			_start_player_turn()
		_stage_restart_log("new_game_ready", "phase=%s" % current_phase)
	call_deferred("_ensure_and_audit_gameplay_ui")


func _resolve_map_path() -> String:
	var battle_context: Node = get_node_or_null("/root/BattleContext")
	if battle_context != null:
		var context_map_path: String = String(battle_context.get("battle_map_path"))
		if not context_map_path.is_empty():
			if FileAccess.file_exists(context_map_path):
				return context_map_path
			push_warning("BattleContext map path is invalid; using default: %s" % context_map_path)
	return DEFAULT_MAP_PATH


func _resume_json_safe(value: Variant) -> Variant:
	match typeof(value):
		TYPE_DICTIONARY:
			var result: Dictionary = {}
			for key_value: Variant in (value as Dictionary).keys():
				result[String(key_value)] = _resume_json_safe((value as Dictionary).get(key_value))
			return result
		TYPE_ARRAY:
			var array_result: Array = []
			for item: Variant in value as Array:
				array_result.append(_resume_json_safe(item))
			return array_result
		TYPE_VECTOR2I:
			var vector_i: Vector2i = value as Vector2i
			return {"__resume_type": "Vector2i", "x": vector_i.x, "y": vector_i.y}
		TYPE_VECTOR2:
			var vector: Vector2 = value as Vector2
			return {"__resume_type": "Vector2", "x": vector.x, "y": vector.y}
		TYPE_COLOR:
			var color: Color = value as Color
			return {"__resume_type": "Color", "r": color.r, "g": color.g, "b": color.b, "a": color.a}
		TYPE_STRING, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_NIL:
			return value
		_:
			return String(value)


func _resume_restore_json_value(value: Variant) -> Variant:
	if typeof(value) == TYPE_DICTIONARY:
		var dictionary: Dictionary = value as Dictionary
		var type_name := String(dictionary.get("__resume_type", ""))
		if type_name == "Vector2i":
			return Vector2i(int(dictionary.get("x", 0)), int(dictionary.get("y", 0)))
		if type_name == "Vector2":
			return Vector2(float(dictionary.get("x", 0.0)), float(dictionary.get("y", 0.0)))
		if type_name == "Color":
			return Color(float(dictionary.get("r", 1.0)), float(dictionary.get("g", 1.0)), float(dictionary.get("b", 1.0)), float(dictionary.get("a", 1.0)))
		var result: Dictionary = {}
		for key_value: Variant in dictionary.keys():
			result[String(key_value)] = _resume_restore_json_value(dictionary.get(key_value))
		return result
	if typeof(value) == TYPE_ARRAY:
		var result_array: Array = []
		for item: Variant in value as Array:
			result_array.append(_resume_restore_json_value(item))
		return result_array
	return value


func _capture_battle_resume_snapshot() -> Dictionary:
	var battle_context: Node = get_node_or_null("/root/BattleContext")
	if battle_context == null:
		return {}
	var units: Array = []
	var seen_runtime_ids: Dictionary = {}
	for source: Dictionary in [unit_lookup, engineer_lookup]:
		for unit_value: Variant in source.values():
			var unit: UnitMarker = unit_value as UnitMarker
			if unit == null or not is_instance_valid(unit) or unit.hp <= 0 or seen_runtime_ids.has(unit.runtime_id):
				continue
			seen_runtime_ids[unit.runtime_id] = true
			units.append(_resume_json_safe(unit.battle_resume_snapshot()))
	var scenario_state: Dictionary = {}
	if battle_scenario_director != null and battle_scenario_director.has_method("battle_resume_snapshot"):
		scenario_state = _resume_json_safe(battle_scenario_director.battle_resume_snapshot()) as Dictionary
	var saved_stage_id := String(battle_context.get("stage_id"))
	var stage_title := saved_stage_id
	match saved_stage_id:
		"chapter1_greenwater_outpost":
			stage_title = "绿水河前哨"
		"chapter1_xuanhe_high_bridge":
			stage_title = "悬河高桥"
		"chapter1_dense_forest_battle":
			stage_title = "密林之战"
	var snapshot := {
		"snapshot_version": 2,
		"capture_point": "live_player_phase_exit",
		"saved_at_unix": Time.get_unix_time_from_system(),
		"chapter_id": String(battle_context.get("chapter_id")),
		"stage_id": saved_stage_id,
		"stage_title": stage_title,
		"battle_map_path": map_source_path,
		"return_scene_path": String(battle_context.get("return_scene_path")),
		"difficulty_id": String(battle_context.get("difficulty_id")),
		"scenario_path": String(battle_context.get("scenario_path")),
		"turn_number": turn_number,
		"current_phase": current_phase,
		"kingdom_resources": _resume_json_safe(kingdom_resources),
		"clan_resources": _resume_json_safe(clan_resources),
		"road_lookup": _resume_json_safe(road_lookup),
		"environmental_statuses_by_tile": _resume_json_safe(environmental_statuses_by_tile),
		"cities": _resume_json_safe(city_lookup),
		"province_state": _resume_json_safe({
			"provinces_by_id": province_manager.provinces_by_id if province_manager != null else {},
			"province_id_by_tile_key": province_manager.province_id_by_tile_key if province_manager != null else {},
			"cities_by_id": province_manager.cities_by_id if province_manager != null else {},
			"province_building_by_tile_key": province_building_by_tile_key,
		}),
		"fog_state": _resume_json_safe({
			"current_visible_cells": fog_of_war.current_visible_cells if fog_of_war != null else {},
			"explored_cells": fog_of_war.explored_cells if fog_of_war != null else {},
		}),
		"scenario_state": scenario_state,
		"units": units,
	}
	return snapshot


func save_active_battle_snapshot() -> bool:
	var battle_context: Node = get_node_or_null("/root/BattleContext")
	if battle_context != null and battle_context.has_method("is_debug_stage") and bool(battle_context.call("is_debug_stage")):
		print("BATTLE_SAVE_SKIPPED context=DEBUG_STAGE formal_active_save_untouched=true")
		return true
	if game_over:
		return false
	if current_phase in ["Ally AI Turn", "AI Turn"] or is_unit_move_animating:
		push_warning("BATTLE_SAVE_BLOCKED phase=%s movement_animation=%s" % [current_phase, str(is_unit_move_animating)])
		return false
	var chapter_progress: Node = get_node_or_null("/root/ChapterProgress")
	if chapter_progress == null or not chapter_progress.has_method("save_active_battle_snapshot"):
		push_error("BATTLE_SAVE_UNAVAILABLE")
		return false
	var snapshot := _capture_battle_resume_snapshot()
	if snapshot.is_empty():
		return false
	var saved := bool(chapter_progress.call("save_active_battle_snapshot", snapshot))
	print("[ACTIVE_SAVE] reason=live_player_phase_exit turn=%d phase=%s unit_count=%d snapshot_time=%d success=%s" % [turn_number, current_phase, int((snapshot.get("units", []) as Array).size()), int(snapshot.get("saved_at_unix", 0)), str(saved)])
	return saved


func _restore_pending_battle_resume() -> bool:
	var battle_context: Node = get_node_or_null("/root/BattleContext")
	if battle_context == null or not battle_context.has_method("consume_resume_snapshot"):
		return false
	var snapshot: Dictionary = battle_context.call("consume_resume_snapshot") as Dictionary
	if snapshot.is_empty() or String(snapshot.get("stage_id", "")) != String(battle_context.get("stage_id")):
		return false
	var saved_map_path := String(snapshot.get("battle_map_path", ""))
	if saved_map_path != map_source_path:
		return false

	# Rebuild live unit nodes from the saved roster so killed and produced units
	# are represented instead of merely restoring a turn counter.
	if general_registry != null:
		general_registry.load_registry()
	var existing_units: Array[UnitMarker] = []
	for source: Dictionary in [unit_lookup, engineer_lookup]:
		for unit_value: Variant in source.values():
			var unit: UnitMarker = unit_value as UnitMarker
			if unit != null and is_instance_valid(unit) and not existing_units.has(unit):
				existing_units.append(unit)
	unit_lookup.clear()
	engineer_lookup.clear()
	for unit: UnitMarker in existing_units:
		if unit.get_parent() != null:
			unit.get_parent().remove_child(unit)
		unit.free()

	var saved_units: Array = snapshot.get("units", []) as Array
	for saved_value: Variant in saved_units:
		if typeof(saved_value) != TYPE_DICTIONARY:
			continue
		var saved_unit: Dictionary = _resume_restore_json_value(saved_value) as Dictionary
		var unit_id := String(saved_unit.get("unit_id", ""))
		var created := _create_unit_at(unit_id, int(saved_unit.get("q", 0)), int(saved_unit.get("r", 0)), String(saved_unit.get("faction", "")))
		if created == null:
			push_warning("BATTLE_RESUME_UNIT_RESTORE_FAILED unit_id=%s" % unit_id)
			continue
		created.set_meta("controller", String(saved_unit.get("controller", "player")))
		created.set_meta("scenario_group", String(saved_unit.get("scenario_group", "")))
		created.set_meta("ai_commander_id", String(saved_unit.get("ai_commander_id", "")))
		var general_id := String(saved_unit.get("general_id", ""))
		if not general_id.is_empty() and general_registry != null:
			if not general_registry.bind_unit(general_id, created):
				created.general_id = general_id
		created.apply_battle_resume_snapshot(saved_unit)

	var restored_cities := _resume_restore_json_value(snapshot.get("cities", {})) as Dictionary
	city_lookup = restored_cities.duplicate(true)
	for city_key: String in city_lookup.keys():
		var city_data: Dictionary = city_lookup[city_key] as Dictionary
		var marker := city_markers.get(city_key, null) as CityMarker
		if marker != null and is_instance_valid(marker):
			marker.setup(city_data, origin + HexMathScript.axial_to_pixel(int(city_data.get("q", 0)), int(city_data.get("r", 0)), hex_size))
			_refresh_city_marker_defense(city_key, city_data)

	var province_state := _resume_restore_json_value(snapshot.get("province_state", {})) as Dictionary
	if province_manager != null:
		province_manager.provinces_by_id = (province_state.get("provinces_by_id", {}) as Dictionary).duplicate(true)
		province_manager.province_id_by_tile_key = (province_state.get("province_id_by_tile_key", {}) as Dictionary).duplicate(true)
		province_manager.cities_by_id = (province_state.get("cities_by_id", {}) as Dictionary).duplicate(true)
	province_building_by_tile_key = (province_state.get("province_building_by_tile_key", {}) as Dictionary).duplicate(true)
	road_lookup = (_resume_restore_json_value(snapshot.get("road_lookup", {})) as Dictionary).duplicate(true)
	environmental_statuses_by_tile = (_resume_restore_json_value(snapshot.get("environmental_statuses_by_tile", {})) as Dictionary).duplicate(true)
	_update_road_visuals()
	_refresh_province_building_markers()
	_update_housing_label()

	kingdom_resources = (_resume_restore_json_value(snapshot.get("kingdom_resources", kingdom_resources)) as Dictionary).duplicate(true)
	clan_resources = (_resume_restore_json_value(snapshot.get("clan_resources", clan_resources)) as Dictionary).duplicate(true)
	turn_number = maxi(1, int(snapshot.get("turn_number", 1)))
	current_phase = String(snapshot.get("current_phase", "Player Turn"))
	if current_phase != "Player Turn":
		current_phase = "Player Turn"
	var scenario_state := _resume_restore_json_value(snapshot.get("scenario_state", {})) as Dictionary
	scenario_state = _migrate_stage2_resume_objective_state(scenario_state)
	if battle_scenario_director != null and battle_scenario_director.has_method("apply_battle_resume_snapshot"):
		battle_scenario_director.apply_battle_resume_snapshot(scenario_state)
	if fog_of_war != null:
		var fog_state := _resume_restore_json_value(snapshot.get("fog_state", {})) as Dictionary
		fog_of_war.current_visible_cells = (fog_state.get("current_visible_cells", {}) as Dictionary).duplicate(true)
		fog_of_war.explored_cells = (fog_state.get("explored_cells", {}) as Dictionary).duplicate(true)
		_refresh_fog_of_war()
	for key_value: Variant in city_lookup.keys():
		_refresh_city_marker_defense(String(key_value), city_lookup[String(key_value)] as Dictionary)
	for key_value: Variant in unit_lookup.keys():
		_refresh_tile_unit_layout(String(key_value))
	for key_value: Variant in engineer_lookup.keys():
		_refresh_tile_unit_layout(String(key_value))
	_update_turn_label()
	_update_gold_label()
	_update_undo_button()
	_clear_selection()
	_exit_wall_attack_mode()
	_refresh_input_permissions("battle_resume")
	print("BATTLE_RESUME_APPLIED stage=%s turn=%d units=%d cities=%d" % [String(snapshot.get("stage_id", "")), turn_number, saved_units.size(), city_lookup.size()])
	return true


func _migrate_stage2_resume_objective_state(scenario_state: Dictionary) -> Dictionary:
	if battle_scenario_director == null or not battle_scenario_director.is_scenario("chapter1_xuanhe_high_bridge"):
		return scenario_state
	var saved_version := int(scenario_state.get("stage2_objective_layout_version", 1))
	var current_version := battle_scenario_director.stage2_objective_layout_version()
	if saved_version >= current_version:
		return scenario_state
	# Legacy saves stored the four cells before the left-neighbor migration. Copy
	# controller state by objective index; unit positions remain untouched.
	var legacy_coords: Array[Vector2i] = [Vector2i(21, 8), Vector2i(22, 8), Vector2i(21, 9), Vector2i(22, 9)]
	var current_coords := battle_scenario_director.control_zone_coords("east_bridge_defense_cells")
	var old_control := scenario_state.get("east_bridge_defense_control", {}) as Dictionary
	var migrated_control: Dictionary = {}
	for index: int in range(mini(legacy_coords.size(), current_coords.size())):
		var old_key := "%d,%d" % [legacy_coords[index].x, legacy_coords[index].y]
		var new_key := "%d,%d" % [current_coords[index].x, current_coords[index].y]
		migrated_control[new_key] = old_control.get(old_key, "clan")
	scenario_state["east_bridge_defense_control"] = migrated_control
	scenario_state["stage2_objective_layout_version"] = current_version
	print("[RESTORE] stage2_objective_layout_migrated from_version=%d to_version=%d old_coords=%s new_coords=%s" % [saved_version, current_version, str(legacy_coords), str(current_coords)])
	return scenario_state


func ensure_turn_ui() -> void:
	if not create_turn_ui:
		print("TURN_UI_SKIPPED create_turn_ui=false")
		return
	if is_instance_valid(end_turn_button):
		_restore_end_turn_button(end_turn_button)
		print("TURN_UI_REUSED path=%s" % end_turn_button.get_path())
		return
	var turn_ui := get_node_or_null("TurnUI")
	var existing: Button = null
	if turn_ui != null:
		existing = turn_ui.get_node_or_null("EndTurnButton") as Button
	if existing != null:
		end_turn_button = existing
		_restore_end_turn_button(existing)
		print("TURN_UI_REUSED path=%s" % existing.get_path())
		return
	push_error("TURN_UI_CREATION_FAILED EndTurnButton not found")


func _restore_end_turn_button(button: BaseButton) -> void:
	button.show()
	button.disabled = false
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.process_mode = Node.PROCESS_MODE_INHERIT
	button.add_to_group("end_turn_button")
	_apply_end_turn_button_theme(button)


func _apply_end_turn_button_theme(button: BaseButton) -> void:
	button.custom_minimum_size = Vector2(132.0, 44.0)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color(0.88, 0.93, 0.98, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(0.78, 0.86, 0.94, 1.0))
	button.add_theme_color_override("font_disabled_color", Color(0.46, 0.53, 0.61, 1.0))
	button.add_theme_stylebox_override("normal", _make_end_turn_button_style(Color(0.105, 0.155, 0.215, 0.98), Color(0.40, 0.53, 0.66, 0.90)))
	button.add_theme_stylebox_override("hover", _make_end_turn_button_style(Color(0.135, 0.205, 0.275, 0.99), Color(0.55, 0.70, 0.84, 0.96)))
	button.add_theme_stylebox_override("pressed", _make_end_turn_button_style(Color(0.070, 0.105, 0.150, 0.99), Color(0.32, 0.45, 0.58, 0.92)))
	button.add_theme_stylebox_override("disabled", _make_end_turn_button_style(Color(0.065, 0.085, 0.110, 0.82), Color(0.20, 0.27, 0.34, 0.72)))


func _make_end_turn_button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(14)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _ensure_and_audit_gameplay_ui() -> void:
	ensure_turn_ui()
	call_deferred("_debug_gameplay_ui_state")


func _debug_gameplay_ui_state() -> void:
	print("=== GAMEPLAY_RUNTIME_AUDIT ===")
	var current_scene := get_tree().current_scene
	print("current_scene=", current_scene.scene_file_path if current_scene != null else "null")
	print("hex_grid_path=", get_path())
	print("hex_grid_scene=", scene_file_path)
	print("create_turn_ui=", create_turn_ui)
	print("tree_paused=", get_tree().paused)

	var candidates: Array[Node] = []
	for candidate: Node in get_tree().get_nodes_in_group("end_turn_button"):
		if not candidates.has(candidate):
			candidates.append(candidate)
	if is_instance_valid(end_turn_button) and not candidates.has(end_turn_button):
		candidates.append(end_turn_button)
	print("end_turn_candidate_count=", candidates.size())
	if candidates.is_empty():
		print("END_TURN_NOT_IN_RUNTIME_TREE")
	for candidate: Node in candidates:
		var button := candidate as BaseButton
		if button == null:
			continue
		var control: Control = button
		var parent := control.get_parent()
		var parent_visible := parent is CanvasItem and (parent as CanvasItem).is_visible_in_tree()
		print("END_TURN_AUDIT path=%s visible=%s visible_in_tree=%s disabled=%s position=%s size=%s global_rect=%s parent=%s parent_visible=%s process_mode=%s mouse_filter=%s" % [
			control.get_path(), control.visible, control.is_visible_in_tree(),
			button.disabled, control.position, control.size, control.get_global_rect(),
			parent.get_path() if parent != null else "null", parent_visible,
			control.process_mode, control.mouse_filter
		])

	var pause_menu: Control = pause_menu_root if is_instance_valid(pause_menu_root) else pause_main_content
	if pause_menu == null:
		print("PAUSE_MENU_NOT_FOUND")
	else:
		print("PAUSE_MENU_AUDIT path=%s visible=%s visible_in_tree=%s process_mode=%s parent=%s" % [
			pause_menu.get_path(), pause_menu.visible, pause_menu.is_visible_in_tree(),
			pause_menu.process_mode, pause_menu.get_parent().get_path() if pause_menu.get_parent() != null else "null"
		])
	if pause_overlay == null:
		print("PAUSE_OVERLAY_NOT_FOUND")
	else:
		print("PAUSE_OVERLAY_AUDIT path=%s visible=%s visible_in_tree=%s process_mode=%s filter=%s" % [
			pause_overlay.get_path(), pause_overlay.visible, pause_overlay.is_visible_in_tree(),
			pause_overlay.process_mode, pause_overlay.mouse_filter
		])


func _process(delta: float) -> void:
	_update_hover_attack_preview()
	_update_tile_tooltip(delta)
	_update_engineer_button_positions_on_drag_zoom()

func _create_minimal_ui() -> void:
	var ui_layer_node: Node = get_node_or_null("TurnUI")
	if ui_layer_node == null or not (ui_layer_node is CanvasLayer):
		return
	var ui_layer: CanvasLayer = ui_layer_node as CanvasLayer
	var viewport_size: Vector2 = get_viewport_rect().size
	_create_city_panel(ui_layer, viewport_size)
	_create_province_info_panel(ui_layer, viewport_size)
	_create_province_build_shortcut(ui_layer)
	_create_province_build_panel(ui_layer)
	_create_province_build_confirm_panel(ui_layer)
	_create_province_building_action_panel(ui_layer)
	_create_pillage_button(ui_layer)
	_create_province_build_overlay()
	_create_pause_overlay(ui_layer, viewport_size)
	_create_turn_income_overlay(ui_layer, viewport_size)
	_create_building_confirm_overlay(ui_layer, viewport_size)
	_create_building_info_overlay(ui_layer, viewport_size)
	_create_city_upgrade_confirm_overlay(ui_layer, viewport_size)
	_create_context_action_ui(ui_layer)


func _create_turn_ui() -> void:
	if not create_turn_ui:
		var stub_layer: CanvasLayer = CanvasLayer.new()
		stub_layer.name = "TurnUI"
		add_child(stub_layer)
		call_deferred("_create_minimal_ui")
		return

	var ui_layer: CanvasLayer = CanvasLayer.new()
	ui_layer.name = "TurnUI"
	add_child(ui_layer)

	var viewport_size: Vector2 = get_viewport_rect().size

	var label: Label = Label.new()
	label.name = "TurnLabel"
	label.position = Vector2(16.0, 12.0)
	label.size = Vector2(96.0, 24.0)
	label.add_theme_font_size_override("font_size", 16)
	label.visible = false
	ui_layer.add_child(label)
	turn_label = label

	var phase: Label = Label.new()
	phase.name = "PhaseLabel"
	phase.position = Vector2(144.0, 12.0)
	phase.size = Vector2(180.0, 28.0)
	phase.add_theme_font_size_override("font_size", 18)
	phase.visible = false
	ui_layer.add_child(phase)
	phase_label = phase

	var gold: Label = Label.new()
	gold.name = "GoldLabel"
	gold.position = Vector2(16.0, 12.0)
	gold.size = Vector2(viewport_size.x - 96.0, 24.0)
	gold.add_theme_font_size_override("font_size", 14)
	gold.add_theme_color_override("font_color", Color.WHITE)
	gold.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gold.visible = false
	ui_layer.add_child(gold)
	gold_label = gold
	resource_hud_row = _make_resource_hud_row()
	ui_layer.add_child(resource_hud_row)

	var housing_box: PanelContainer = PanelContainer.new()
	housing_box.name = "HousingBox"
	housing_box.size = Vector2(86.0, 28.0)
	housing_box.mouse_filter = Control.MOUSE_FILTER_STOP
	var housing_style: StyleBoxFlat = StyleBoxFlat.new()
	housing_style.bg_color = Color(0.0, 0.0, 0.0, 0.58)
	housing_style.border_color = Color(1.0, 1.0, 1.0, 0.18)
	housing_style.set_border_width_all(1)
	housing_style.set_corner_radius_all(4)
	housing_box.add_theme_stylebox_override("panel", housing_style)
	ui_layer.add_child(housing_box)
	housing_panel = housing_box
	housing_box.mouse_entered.connect(_show_housing_tooltip)
	housing_box.mouse_exited.connect(_hide_housing_tooltip)

	var housing_margin: MarginContainer = MarginContainer.new()
	housing_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	housing_margin.add_theme_constant_override("margin_left", 8)
	housing_margin.add_theme_constant_override("margin_right", 8)
	housing_margin.add_theme_constant_override("margin_top", 4)
	housing_margin.add_theme_constant_override("margin_bottom", 4)
	housing_box.add_child(housing_margin)

	var housing_text: Label = Label.new()
	housing_text.name = "HousingLabel"
	housing_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	housing_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	housing_text.add_theme_font_size_override("font_size", 14)
	housing_text.add_theme_color_override("font_color", Color.WHITE)
	var housing_content := HBoxContainer.new()
	housing_content.name = "HousingContent"
	housing_content.alignment = BoxContainer.ALIGNMENT_CENTER
	housing_content.add_theme_constant_override("separation", 4)
	housing_margin.add_child(housing_content)
	var housing_icon := TextureRect.new()
	housing_icon.name = "HousingIcon"
	housing_icon.custom_minimum_size = Vector2(18.0, 18.0)
	housing_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	housing_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	housing_icon.texture = load(String(RESOURCE_ICON_PATHS.get("housing", ""))) as Texture2D
	housing_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	housing_content.add_child(housing_icon)
	housing_content.add_child(housing_text)
	housing_label = housing_text
	_position_housing_panel(viewport_size)

	var housing_tip: PanelContainer = PanelContainer.new()
	housing_tip.name = "HousingTooltip"
	housing_tip.visible = false
	housing_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	housing_tip.z_index = 1300
	var housing_tip_style: StyleBoxFlat = StyleBoxFlat.new()
	housing_tip_style.bg_color = Color(0.0, 0.0, 0.0, 0.65)
	housing_tip_style.border_color = Color(1.0, 1.0, 1.0, 0.18)
	housing_tip_style.set_border_width_all(1)
	housing_tip_style.set_corner_radius_all(4)
	housing_tip.add_theme_stylebox_override("panel", housing_tip_style)
	ui_layer.add_child(housing_tip)
	housing_tooltip_panel = housing_tip

	var housing_tip_margin: MarginContainer = MarginContainer.new()
	housing_tip_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	housing_tip_margin.add_theme_constant_override("margin_left", 8)
	housing_tip_margin.add_theme_constant_override("margin_right", 8)
	housing_tip_margin.add_theme_constant_override("margin_top", 6)
	housing_tip_margin.add_theme_constant_override("margin_bottom", 6)
	housing_tip.add_child(housing_tip_margin)

	var housing_tip_text: Label = Label.new()
	housing_tip_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	housing_tip_text.add_theme_font_size_override("font_size", 13)
	housing_tip_text.add_theme_color_override("font_color", Color.WHITE)
	housing_tip_margin.add_child(housing_tip_text)
	housing_tooltip_label = housing_tip_text

	var panel_height: float = 158.0
	var preview_panel: BattlePreviewPanel = BATTLE_PREVIEW_PANEL_SCRIPT.new() as BattlePreviewPanel
	preview_panel.name = "BattlePreviewPanel"
	preview_panel.general_registry = general_registry
	preview_panel.custom_minimum_size = Vector2(0.0, panel_height)
	ui_layer.add_child(preview_panel)
	battle_panel = preview_panel
	battle_panel.preview_cleared.connect(_on_battle_preview_cleared)
	battle_panel.details_opened.connect(_on_battle_details_opened)
	battle_panel.clear_state()

	var result_label: Label = Label.new()
	result_label.name = "GameOverLabel"
	result_label.visible = false
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_label.add_theme_font_size_override("font_size", 42)
	ui_layer.add_child(result_label)
	game_over_label = result_label

	var button: Button = Button.new()
	button.name = "EndTurnButton"
	button.visible = true
	button.disabled = false
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.process_mode = Node.PROCESS_MODE_INHERIT
	button.text = "结束回合"
	button.size = Vector2(132.0, 44.0)
	button.position = Vector2(16.0, viewport_size.y - button.size.y - 16.0)
	_apply_end_turn_button_theme(button)
	button.pressed.connect(_on_end_turn_pressed)
	ui_layer.add_child(button)
	end_turn_button = button

	var fast_forward: Button = Button.new()
	fast_forward.name = "FastForwardButton"
	fast_forward.text = "⏩"
	fast_forward.size = Vector2(132.0, 44.0)
	fast_forward.visible = true
	fast_forward.mouse_filter = Control.MOUSE_FILTER_STOP
	fast_forward.focus_mode = Control.FOCUS_NONE
	fast_forward.tooltip_text = "快进其他军团回合"
	_apply_end_turn_button_theme(fast_forward)
	fast_forward.add_theme_font_size_override("font_size", 24)
	fast_forward.pressed.connect(_on_fast_forward_pressed)
	ui_layer.add_child(fast_forward)
	fast_forward_button = fast_forward
	_update_ai_playback_button()

	var ai_playback: Button = Button.new()
	ai_playback.name = "AIPlaybackButton"
	ai_playback.text = "» 加速"
	ai_playback.size = Vector2(112.0, 36.0)
	ai_playback.position = Vector2(viewport_size.x - ai_playback.size.x - 18.0, 16.0)
	ai_playback.visible = false
	ai_playback.mouse_filter = Control.MOUSE_FILTER_STOP
	ai_playback.focus_mode = Control.FOCUS_NONE
	ai_playback.pressed.connect(_toggle_ai_playback)
	ui_layer.add_child(ai_playback)
	ai_playback_button = ai_playback

	var pause: Button = Button.new()
	pause.name = "PauseButton"
	pause.text = "||"
	pause.size = Vector2(44.0, 44.0)
	pause.position = Vector2((viewport_size.x - pause.size.x) * 0.5, 8.0)
	pause.add_theme_font_size_override("font_size", 17)
	var pause_style: StyleBoxFlat = StyleBoxFlat.new()
	pause_style.bg_color = Color(0.14, 0.18, 0.24, 0.92)
	pause_style.border_color = Color(1.0, 1.0, 1.0, 0.28)
	pause_style.set_border_width_all(1)
	pause_style.set_corner_radius_all(22)
	pause.add_theme_stylebox_override("normal", pause_style)
	pause.add_theme_stylebox_override("hover", pause_style)
	pause.add_theme_stylebox_override("pressed", pause_style)
	pause.pressed.connect(_on_pause_button_pressed)
	ui_layer.add_child(pause)
	pause_button = pause
	get_viewport().size_changed.connect(_on_viewport_size_changed)

	var undo: Button = Button.new()
	undo.name = "UndoMoveButton"
	undo.text = "撤回移动"
	undo.position = Vector2((viewport_size.x - 96.0) * 0.5, viewport_size.y - panel_height - 42.0)
	undo.size = Vector2(96.0, 30.0)
	undo.add_theme_font_size_override("font_size", 14)
	undo.pressed.connect(_on_undo_move_pressed)
	undo.visible = false
	ui_layer.add_child(undo)
	undo_button = undo

	var tooltip: TileTooltip = TILE_TOOLTIP_SCRIPT.new() as TileTooltip
	tooltip.name = "TileTooltip"
	ui_layer.add_child(tooltip)
	tile_tooltip = tooltip

	_create_city_panel(ui_layer, viewport_size)
	_create_province_info_panel(ui_layer, viewport_size)
	_create_province_build_shortcut(ui_layer)
	_create_province_build_panel(ui_layer)
	_create_province_build_confirm_panel(ui_layer)
	_create_province_building_action_panel(ui_layer)
	_create_pillage_button(ui_layer)
	_create_province_build_overlay()
	_create_context_action_ui(ui_layer)

	# Encoding-damaged comment removed.
	if province_build_panel != null and is_instance_valid(province_build_panel):
		if province_build_panel.has_signal("building_placement_requested") and not province_build_panel.building_placement_requested.is_connected(_on_province_building_placement_requested):
			province_build_panel.building_placement_requested.connect(_on_province_building_placement_requested)

	_create_pause_overlay(ui_layer, viewport_size)
	_create_turn_income_overlay(ui_layer, viewport_size)
	_create_building_confirm_overlay(ui_layer, viewport_size)
	_create_building_info_overlay(ui_layer, viewport_size)
	_create_city_upgrade_confirm_overlay(ui_layer, viewport_size)

	_stage3_resource_trace("T7 HUD created")
	_update_turn_label()
	_update_gold_label()
	_stage3_resource_trace("T8 HUD first refresh")


func _create_province_info_panel(ui_layer: CanvasLayer, viewport_size: Vector2) -> void:
	var panel: PanelContainer = PROVINCE_INFO_SCENE.instantiate() as PanelContainer
	if panel == null:
		return
	panel.name = "ProvinceInfoPanel"
	panel.size = Vector2(320.0, 0.0)
	panel.visible = false
	ui_layer.add_child(panel)
	province_info_panel = panel

	# Preserve the current selected province panel state.
	if panel.has_signal("close_requested"):
		panel.close_requested.connect(_on_province_panel_close_requested)


func _on_province_panel_close_requested() -> void:
	_clear_province_selection()


func _on_province_build_requested(province_id: String) -> void:
	_hide_province_build_shortcut()
	_show_province_build_panel(province_id)


func _on_province_building_placement_requested(province_id: String, building_type: String) -> void:
	if province_manager == null:
		return
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	if province_data.is_empty():
		return
	# 确认属于己方行省
	var province_owner: String = str(province_data.get("owner", "neutral"))
	if province_owner != LOCAL_PLAYER_OWNER or not _province_player_can_operate(province_id):
		print("PROVINCE_BUILD_PLACEMENT_DENIED id=%s owner=%s" % [province_id, province_owner])
		return
	# 确认建筑数量小于容量
	var buildings_arr: Array = province_data.get("buildings", []) as Array
	var building_cap: int = int(province_data.get("building_capacity", 0))
	var capacity_used: int = _ordinary_province_building_count(buildings_arr)
	if building_type in PROVINCE_TOWNSHIP_BUILDING_TYPES:
		var city_data: Dictionary = province_manager.get_city_by_id(String(province_data.get("city_key", "")))
		if _count_townships_for_province(province_id) >= _township_capacity_for_city_level(_city_level(city_data)):
			print("PROVINCE_TOWNSHIP_CAPACITY_FULL id=%s" % province_id)
			return
	elif building_type not in PROVINCE_DEFENSE_BUILDING_TYPES and capacity_used >= building_cap:
		print("PROVINCE_BUILD_PLACEMENT_FULL id=%s buildings=%d capacity=%d" % [province_id, buildings_arr.size(), building_cap])
		return

	_enter_province_build_placement_mode(province_id, building_type)


func _on_province_build_panel_close_requested() -> void:
	_hide_province_build_panel()
	# Encoding-damaged comment removed.
	_restore_province_build_shortcut()


func _show_province_info_panel(province_data: Dictionary, income_desc: String = "") -> void:
	if province_info_panel == null or not is_instance_valid(province_info_panel):
		return

	var city_key: String = str(province_data.get("city_key", ""))
	var city_data: Dictionary = {}
	if province_manager != null:
		city_data = province_manager.get_city_by_id(city_key)

	# Encoding-damaged comment removed.
	if income_desc == "":
		income_desc = _province_building_income_desc_for_province(province_data)

	# 璋冪敤闈㈡澘鐨?show_province 鏂规硶
	if province_info_panel.has_method("show_province"):
		var display_province_data: Dictionary = province_data.duplicate(true)
		var capacity_buildings: Array = []
		var township_buildings: Array = []
		for entry_value: Variant in province_data.get("buildings", []):
			if typeof(entry_value) == TYPE_DICTIONARY and String((entry_value as Dictionary).get("building_type", "")) in PROVINCE_TOWNSHIP_BUILDING_TYPES:
				township_buildings.append(entry_value)
			elif typeof(entry_value) != TYPE_DICTIONARY or String((entry_value as Dictionary).get("building_type", "")) not in PROVINCE_DEFENSE_BUILDING_TYPES:
				capacity_buildings.append(entry_value)
		display_province_data["buildings"] = capacity_buildings
		display_province_data["towns"] = township_buildings
		display_province_data["town_capacity"] = _township_capacity_for_city_level(_city_level(city_data))
		province_info_panel.show_province(display_province_data, city_data, LOCAL_PLAYER_OWNER, income_desc)
	_request_tabletop_ui_layout_refresh()

	# 己方行省显示快捷建设按钮
	var province_owner: String = str(province_data.get("owner", "neutral"))
	if province_owner == LOCAL_PLAYER_OWNER and _province_player_can_operate(String(province_data.get("province_id", ""))):
		_show_province_build_shortcut(str(province_data.get("province_id", "")))
	else:
		_hide_province_build_shortcut()


func _hide_province_info_panel() -> void:
	if province_info_panel != null and is_instance_valid(province_info_panel):
		if province_info_panel.has_method("hide_panel"):
			province_info_panel.hide_panel()


func _create_province_build_panel(ui_layer: CanvasLayer) -> void:
	var panel: Control = PROVINCE_BUILD_SCENE.instantiate() as Control
	if panel == null:
		return
	panel.name = "ProvinceBuildPanel"
	panel.visible = false
	ui_layer.add_child(panel)
	province_build_panel = panel

	# 注入建筑配置和建筑类型列表
	if panel.has_method("set_config"):
		panel.set_config(building_config, _province_building_types_for_panel())
	if panel.has_signal("close_requested"):
		panel.close_requested.connect(_on_province_build_panel_close_requested)
	if panel.has_signal("building_placement_requested") and not panel.building_placement_requested.is_connected(_on_province_building_placement_requested):
		panel.building_placement_requested.connect(_on_province_building_placement_requested)


func _province_building_types_for_panel() -> Array[String]:
	var result: Array[String] = []
	result.append_array(RESOURCE_PROVINCE_BUILDING_TYPES)
	result.append_array(PROVINCE_DEFENSE_BUILDING_TYPES)
	result.append_array(PROVINCE_TOWNSHIP_BUILDING_TYPES)
	return result


func _ordinary_province_building_count(buildings: Array) -> int:
	var count: int = 0
	for entry_value: Variant in buildings:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var building_type: String = String((entry_value as Dictionary).get("building_type", ""))
		if building_type not in PROVINCE_DEFENSE_BUILDING_TYPES and building_type not in PROVINCE_TOWNSHIP_BUILDING_TYPES:
			count += 1
	return count


func _township_capacity_for_city_level(level: int) -> int:
	match level:
		2, 3:
			return 1
		4, 5:
			return 2
		6:
			return 3
		_:
			return 0


func _count_townships_for_province(province_id: String) -> int:
	if province_manager == null:
		return 0
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	var count: int = 0
	for entry_value: Variant in province_data.get("buildings", []):
		if typeof(entry_value) == TYPE_DICTIONARY and String((entry_value as Dictionary).get("building_type", "")) == "township":
			count += 1
	return count

func _show_province_build_panel(province_id: String) -> void:
	if province_build_panel == null or not is_instance_valid(province_build_panel):
		return
	if province_manager == null:
		return

	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	if province_data.is_empty():
		return

	# 二次权限校验
	var province_owner: String = str(province_data.get("owner", "neutral"))
	if province_owner != LOCAL_PLAYER_OWNER or not _province_player_can_operate(province_id):
		print("PROVINCE_BUILD_DENIED id=%s owner=%s viewer=%s" % [
			province_id, province_owner, LOCAL_PLAYER_OWNER
		])
		return

	if province_build_panel.has_method("show_for_province"):
		var panel_province_data: Dictionary = province_data.duplicate(true)
		var center_city: Dictionary = province_manager.get_city_by_id(String(province_data.get("city_key", "")))
		panel_province_data["center_city_level"] = _city_level(center_city) if not center_city.is_empty() else 1
		panel_province_data["ordinary_building_count"] = _ordinary_province_building_count(province_data.get("buildings", []) as Array)
		panel_province_data["township_count"] = _count_townships_for_province(province_id)
		panel_province_data["township_capacity"] = _township_capacity_for_city_level(int(panel_province_data["center_city_level"]))
		province_build_panel.show_for_province(panel_province_data, LOCAL_PLAYER_OWNER)


func _hide_province_build_panel() -> void:
	if province_build_panel != null and is_instance_valid(province_build_panel):
		if province_build_panel.has_method("hide_panel"):
			province_build_panel.hide_panel()


func _create_province_build_shortcut(ui_layer: CanvasLayer) -> void:
	var shortcut: Control = PROVINCE_BUILD_SHORTCUT_SCENE.instantiate() as Control
	if shortcut == null:
		return
	shortcut.name = "ProvinceBuildShortcut"
	shortcut.visible = false
	ui_layer.add_child(shortcut)
	province_build_shortcut = shortcut

	if shortcut.has_signal("build_pressed"):
		shortcut.build_pressed.connect(_on_province_build_requested)


func _create_context_action_ui(ui_layer: CanvasLayer) -> void:
	if context_action_bar != null and is_instance_valid(context_action_bar):
		return
	context_action_bar = CONTEXT_ACTION_BAR_SCRIPT.new() as ContextActionBar
	context_action_bar.name = "ContextActionBar"
	ui_layer.add_child(context_action_bar)
	context_action_bar.province_build_requested.connect(_on_province_build_requested)
	context_action_bar.general_requested.connect(_on_general_badge_requested)
	general_roster_panel = GENERAL_ROSTER_PANEL_SCRIPT.new() as GeneralRosterPanel
	general_roster_panel.name = "GeneralRosterPanel"
	ui_layer.add_child(general_roster_panel)
	general_roster_panel.assign_requested.connect(_on_general_assign_requested)
	general_roster_panel.info_requested.connect(_on_general_info_requested)
	general_roster_panel.roster_closed.connect(_on_general_roster_closed)
	_refresh_context_action_bar()


func _refresh_context_action_bar() -> void:
	if context_action_bar == null or not is_instance_valid(context_action_bar):
		return
	var province_id := ""
	var show_province := false
	if province_overlay != null and is_instance_valid(province_overlay):
		province_id = province_overlay.get_selected_province_id()
		if province_id != "" and province_manager != null:
			var pd := province_manager.get_province_by_id(province_id)
			show_province = not pd.is_empty() and String(pd.get("owner", "neutral")) == LOCAL_PLAYER_OWNER and _province_player_can_operate(province_id)
	context_action_bar.set_province_context(province_id, show_province)
	var show_general := selected_unit != null and is_instance_valid(selected_unit) and _is_player_controlled(selected_unit) and selected_unit.hp > 0
	context_action_bar.set_general_context(show_general)


func _on_general_badge_requested() -> void:
	if selected_unit == null or not is_instance_valid(selected_unit) or not _is_player_controlled(selected_unit):
		return
	if general_roster_panel == null or not is_instance_valid(general_roster_panel) or general_registry == null:
		return
	var cards: Array = []
	for general_id: String in ["player_commander", "donald_iv"]:
		var data := general_registry.general_for_id(general_id)
		if data.is_empty():
			continue
		var portrait: Texture2D = GENERAL_PORTRAIT_RESOLVER_SCRIPT.texture_for(data)
		var assigned_to := String(data.get("assigned_unit_runtime_id", ""))
		cards.append({"general_id": general_id, "display_name": String(data.get("display_name", general_id)), "portrait": portrait, "assigned": not assigned_to.is_empty()})
	context_action_bar.hide()
	general_roster_panel.show_roster(cards, selected_unit.general_id != "")


func _on_general_roster_closed() -> void:
	_refresh_context_action_bar()


func _on_general_info_requested(general_id: String) -> void:
	if general_registry == null or battle_panel == null or general_id.is_empty():
		return
	var general := general_registry.general_for_id(general_id)
	if not general.is_empty() and battle_panel.has_method("show_general_info"):
		battle_panel.call("show_general_info", general)


func _on_general_assign_requested(general_id: String) -> void:
	if selected_unit == null or not is_instance_valid(selected_unit) or not _is_player_controlled(selected_unit):
		return
	if selected_unit.general_id != "" or general_registry == null:
		return
	if general_registry.bind_unit(general_id, selected_unit):
		if general_roster_panel != null:
			general_roster_panel.hide_roster()
		_update_unit_info_panel(selected_unit)
		_refresh_context_action_bar()
		print("GENERAL_ASSIGNMENT_UI committed general_id=%s unit_runtime_id=%s controller=%s" % [general_id, selected_unit.runtime_id, String(selected_unit.get_meta("controller", ""))])


func _show_province_build_shortcut(province_id: String) -> void:
	if province_build_shortcut == null or not is_instance_valid(province_build_shortcut):
		if context_action_bar != null:
			context_action_bar.set_province_context(province_id, true)
		return
	if province_build_shortcut.has_method("hide_shortcut"):
		province_build_shortcut.hide_shortcut()
	if context_action_bar != null:
		context_action_bar.set_province_context(province_id, true)


func _hide_province_build_shortcut() -> void:
	if province_build_shortcut != null and is_instance_valid(province_build_shortcut):
		if province_build_shortcut.has_method("hide_shortcut"):
			province_build_shortcut.hide_shortcut()
	if context_action_bar != null and is_instance_valid(context_action_bar):
		context_action_bar.set_province_context("", false)


func _restore_province_build_shortcut() -> void:
	# Encoding-damaged comment removed.
	if province_overlay == null:
		return
	var pid: String = province_overlay.get_selected_province_id()
	if pid == "":
		return
	if province_manager == null:
		return
	var province_data: Dictionary = province_manager.get_province_by_id(pid)
	if province_data.is_empty():
		return
	var province_owner: String = str(province_data.get("owner", "neutral"))
	if province_owner == LOCAL_PLAYER_OWNER:
		_show_province_build_shortcut(pid)


# Encoding-damaged comment removed.

func _enter_province_build_placement_mode(province_id: String, building_type: String) -> void:
	if province_manager == null:
		return
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	if province_data.is_empty():
		return

	# 关闭建设面板
	_hide_province_build_panel()

	# 璁剧疆鏀剧疆妯″紡鐘舵€?
	province_build_placement_active = true
	province_build_placement_type = building_type
	province_build_placement_province_id = province_id

	# 计算合法地块
	province_build_valid_tile_keys = _compute_province_build_valid_tiles(province_data, building_type)

	# 隐藏底部快捷按钮
	_hide_province_build_shortcut()

	# 鏇存柊瑕嗙洊灞?
	if province_building_overlay != null and is_instance_valid(province_building_overlay):
		var overlay: ProvinceBuildOverlay = province_building_overlay as ProvinceBuildOverlay
		overlay.set_valid_tiles(province_build_valid_tile_keys)

	print("PROVINCE_BUILD_PLACEMENT_ENTERED province_id=%s type=%s valid_tiles=%d" % [
		province_id, building_type, province_build_valid_tile_keys.size()
	])


func _exit_province_build_placement_mode(reason: String) -> void:
	if not province_build_placement_active:
		return

	print("PROVINCE_BUILD_PLACEMENT_CANCELLED reason=%s" % reason)

	# 关闭确认面板
	_hide_province_build_confirm_panel()

	province_build_placement_active = false
	province_build_placement_type = ""
	province_build_placement_province_id = ""
	province_build_valid_tile_keys.clear()

	# 娓呯┖瑕嗙洊灞?
	if province_building_overlay != null and is_instance_valid(province_building_overlay):
		var overlay: ProvinceBuildOverlay = province_building_overlay as ProvinceBuildOverlay
		overlay.clear_all()

	# Encoding-damaged comment removed.
	_restore_province_build_shortcut()


func _is_province_build_confirm_visible() -> bool:
	return province_build_confirm_panel != null \
		and is_instance_valid(province_build_confirm_panel) \
		and province_build_confirm_panel.visible


# Encoding-damaged comment removed.
const MARKET_ALLOWED_TERRAIN_IDS := {
	"plain": true,
	"sand": true,
	"oasis": true
}

# Encoding-damaged comment removed.
# Encoding-damaged comment removed.
const MARKET_CLEAR_TERRAIN_TARGETS := {
	"forest": "plain",
	"rainforest": "plain"
}

const FARM_ALLOWED_TERRAIN_IDS := {
	"plain": true,
	"hill": true,
	"forest": true,
	"rainforest": true,
	"forest_hill": true,
	"rainforest_hill": true
}

const HILL_MINE_ALLOWED_TERRAIN_IDS := {
	"hill": true,
	"forest_hill": true,
	"rainforest_hill": true
}

const SALTPETER_MINE_BLOCKED_TERRAIN_IDS := {
	"water": true,
	"high_mountain": true
}

const SAND_DUNE_MOUNTAIN_TERRAIN_IDS := {
	"hill": true,
	"dune": true,
	"mountain": true
}

const MINE_ALLOWED_TERRAIN_IDS := {
	"hill": true,
	"forest_hill": true,
	"rainforest_hill": true,
	"dune": true,
	"mountain": true
}

const BUILDING_CLEAR_TERRAIN_TARGETS := {
	"province_marketplace": {
		"forest": "plain",
		"rainforest": "plain"
	},
	"farm": {
		"forest": "plain",
		"rainforest": "plain",
		"forest_hill": "hill",
		"rainforest_hill": "hill"
	},
	"academy": {
		"forest": "plain",
		"rainforest": "plain",
		"forest_hill": "hill",
		"rainforest_hill": "hill"
	},
	"saltpeter_mine": {
		"forest": "plain",
		"rainforest": "plain",
		"forest_hill": "hill",
		"rainforest_hill": "hill"
	},
	"township": {
		"forest": "plain",
		"rainforest": "plain",
		"forest_hill": "hill",
		"rainforest_hill": "hill"
	}
}

const TOWNSHIP_ALLOWED_TERRAIN_IDS := {
	"plain": true,
	"forest": true,
	"rainforest": true,
	"oasis": true,
	"hill": true,
	"forest_hill": true,
	"rainforest_hill": true
}


# Encoding-damaged comment removed.
# 杩斿洖 "clear_vegetation" / "preserve_vegetation" / "none"
func _get_province_building_terrain_behavior(building_type: String) -> String:
	match building_type:
		"province_marketplace":
			return "clear_vegetation"
		"farm":
			return "clear_vegetation"
		"pasture":
			return "none"
		"iron_mine":
			return "preserve_vegetation"
		"academy":
			return "clear_vegetation"
		"crystal_mine":
			return "none"
		"saltpeter_mine":
			return "clear_vegetation"
		_:
			return "none"


# ── 市集造价计算 ──────────────────────────────────────────────────────────
func _get_market_build_cost_info(terrain: String) -> Dictionary:
	var base_cost: int = 100
	var clear_cost: int = 0
	var clears_vegetation: bool = false
	var target_terrain: String = ""

	if MARKET_CLEAR_TERRAIN_TARGETS.has(terrain):
		clears_vegetation = true
		target_terrain = String(MARKET_CLEAR_TERRAIN_TARGETS[terrain])
		if terrain == "forest":
			clear_cost = 10
		elif terrain == "rainforest":
			clear_cost = 20

	var result: Dictionary = {
		"base_cost": base_cost,
		"clear_cost": clear_cost,
		"total_cost": base_cost + clear_cost,
		"clears_vegetation": clears_vegetation,
		"target_terrain": target_terrain
	}
	return result


func _get_resource_building_cost_info(building_type: String, terrain: String) -> Dictionary:
	var cost_info: Dictionary = _get_market_build_cost_info(terrain)
	var level_data: Dictionary = _province_building_level_data(building_type, 1)
	if not level_data.is_empty() and building_type != "province_marketplace":
		var cost: Dictionary = _building_cost(level_data)
		cost_info["base_cost"] = int(cost.get("gold", cost_info.get("base_cost", 0)))
		cost_info["total_cost"] = int(cost_info["base_cost"]) + int(cost_info["clear_cost"])
	var clear_targets: Dictionary = BUILDING_CLEAR_TERRAIN_TARGETS.get(building_type, {}) as Dictionary
	if clear_targets.has(terrain):
		cost_info["clears_vegetation"] = true
		cost_info["target_terrain"] = String(clear_targets[terrain])
		if building_type != "province_marketplace":
			cost_info["clear_cost"] = 0
			cost_info["total_cost"] = int(cost_info.get("base_cost", 0))
	return cost_info


# Encoding-damaged comment removed.
# Encoding-damaged comment removed.
func _get_market_build_tile_validation(province_id: String, tile_key: String) -> Dictionary:
	return _get_resource_building_tile_validation(province_id, tile_key, "province_marketplace")


func _get_resource_building_tile_validation(province_id: String, tile_key: String, building_type: String) -> Dictionary:
	var result: Dictionary = {"valid": false, "reason": "unknown"}

	if building_type not in RESOURCE_PROVINCE_BUILDING_TYPES:
		result["reason"] = "unsupported_building_type"
		return result

	if not tile_lookup.has(tile_key):
		result["reason"] = "not_in_lookup"
		return result

	if province_manager != null:
		var tile_pid: String = province_manager.get_province_id_at_tile_key(tile_key)
		if tile_pid != province_id:
			if tile_pid == "":
				result["reason"] = "not_in_province"
			else:
				result["reason"] = "foreign_province"
			return result

	if _province_building_type_limit_reached(province_id, building_type):
		result["reason"] = "building_type_limit_reached"
		return result

	if city_lookup.has(tile_key):
		result["reason"] = "city_tile"
		return result

	var terrain: String = String(tile_lookup.get(tile_key, ""))
	if _is_water_terrain(terrain):
		result["reason"] = "water"
		return result

	if _is_terrain_impassable(terrain):
		result["reason"] = "impassable"
		return result

	if not _is_resource_building_terrain_allowed(building_type, terrain):
		result["reason"] = "terrain_not_allowed"
		return result

	if _resource_building_requires_transport(building_type):
		var has_road: bool = bool(road_lookup.get(tile_key, false))
		var river_tags: Dictionary = _tile_adjacent_river_tags(tile_key)
		var has_river: bool = river_tags.get("has_river", false)
		if not has_road and not has_river:
			result["reason"] = "no_road_or_river"
			return result

	var unit_value: Variant = unit_lookup.get(tile_key, null)
	if unit_value != null:
		var unit: UnitMarker = unit_value as UnitMarker
		if unit != null and is_instance_valid(unit) and unit.hp > 0:
			if unit.faction != LOCAL_PLAYER_OWNER:
				result["reason"] = "enemy_unit_occupied"
				return result

	if _is_province_building_tile_occupied(tile_key):
		result["reason"] = "province_building_occupied"
		return result
	var cost_info: Dictionary = _get_resource_building_cost_info(building_type, terrain)

	result["valid"] = true
	result["reason"] = "ok"
	result["base_cost"] = cost_info["base_cost"]
	result["clear_cost"] = cost_info["clear_cost"]
	result["total_cost"] = cost_info["total_cost"]
	result["clears_vegetation"] = cost_info["clears_vegetation"]
	result["target_terrain"] = cost_info["target_terrain"]
	return result


func _get_province_defense_build_tile_validation(building_type: String, province_id: String, tile_key: String) -> Dictionary:
	var level_data: Dictionary = _province_building_level_data(building_type, 1)
	var result: Dictionary = {
		"valid": false,
		"reason": "unknown",
		"cost": _building_cost(level_data),
		"building_type": building_type,
		"province_id": province_id,
		"tile_key": tile_key
	}
	if building_type not in PROVINCE_DEFENSE_BUILDING_TYPES:
		result["reason"] = "unsupported_building_type"
		return result
	if province_manager == null or not tile_lookup.has(tile_key):
		result["reason"] = "not_in_lookup"
		return result
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	if province_data.is_empty() or String(province_data.get("owner", "neutral")) != LOCAL_PLAYER_OWNER:
		result["reason"] = "foreign_province"
		return result
	if province_manager.get_province_id_at_tile_key(tile_key) != province_id:
		result["reason"] = "not_in_province"
		return result
	if city_lookup.has(tile_key):
		result["reason"] = "city_tile"
		return result
	var terrain: String = String(tile_lookup.get(tile_key, ""))
	if _is_water_terrain(terrain):
		result["reason"] = "water"
		return result
	if terrain == "high_mountain":
		result["reason"] = "impassable"
		return result
	if _is_province_building_tile_occupied(tile_key):
		result["reason"] = "province_building_occupied"
		return result
	var combat_unit: UnitMarker = _get_combat_unit_at(tile_key)
	var engineer: UnitMarker = _get_engineer_at(tile_key)
	if (combat_unit != null and combat_unit.hp > 0) or (engineer != null and engineer.hp > 0):
		result["reason"] = "unit_occupied"
		return result
	var required_city_level: int = int(level_data.get("city_level_required", 0))
	if required_city_level > 0:
		var city_data: Dictionary = province_manager.get_city_by_id(String(province_data.get("city_key", "")))
		if city_data.is_empty() or _city_level(city_data) < required_city_level:
			result["reason"] = "city_level_too_low"
			return result
	if not _faction_has_resources(LOCAL_PLAYER_OWNER, result["cost"] as Dictionary):
		result["reason"] = "insufficient_resources"
		return result
	result["valid"] = true
	result["reason"] = "ok"
	return result


func _get_province_build_tile_validation(province_id: String, tile_key: String, building_type: String) -> Dictionary:
	if building_type in PROVINCE_DEFENSE_BUILDING_TYPES:
		return _get_province_defense_build_tile_validation(building_type, province_id, tile_key)
	if building_type in PROVINCE_TOWNSHIP_BUILDING_TYPES:
		return _get_township_build_tile_validation(province_id, tile_key)
	return _get_resource_building_tile_validation(province_id, tile_key, building_type)


func _get_township_build_tile_validation(province_id: String, tile_key: String) -> Dictionary:
	var level_data: Dictionary = _building_level_data("township", 1)
	var result: Dictionary = {"valid": false, "reason": "unknown", "cost": _building_cost(level_data)}
	if province_manager == null or not tile_lookup.has(tile_key):
		result["reason"] = "not_in_lookup"
		return result
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	if province_data.is_empty() or String(province_data.get("owner", "neutral")) != LOCAL_PLAYER_OWNER:
		result["reason"] = "foreign_province"
		return result
	if province_manager.get_province_id_at_tile_key(tile_key) != province_id:
		result["reason"] = "not_in_province"
		return result
	if city_lookup.has(tile_key):
		result["reason"] = "city_tile"
		return result
	if _is_province_building_tile_occupied(tile_key):
		result["reason"] = "province_building_occupied"
		return result
	var terrain: String = String(tile_lookup.get(tile_key, ""))
	if not TOWNSHIP_ALLOWED_TERRAIN_IDS.has(terrain):
		result["reason"] = "terrain_not_allowed"
		return result
	var unit_value: Variant = unit_lookup.get(tile_key, null)
	if unit_value is UnitMarker and is_instance_valid(unit_value) and (unit_value as UnitMarker).hp > 0 and (unit_value as UnitMarker).faction != LOCAL_PLAYER_OWNER:
		result["reason"] = "enemy_unit_occupied"
		return result
	var engineer_value: Variant = engineer_lookup.get(tile_key, null)
	if engineer_value is UnitMarker and is_instance_valid(engineer_value) and (engineer_value as UnitMarker).hp > 0 and (engineer_value as UnitMarker).faction != LOCAL_PLAYER_OWNER:
		result["reason"] = "enemy_unit_occupied"
		return result
	var city_data: Dictionary = province_manager.get_city_by_id(String(province_data.get("city_key", "")))
	if _count_townships_for_province(province_id) >= _township_capacity_for_city_level(_city_level(city_data)):
		result["reason"] = "township_capacity_full"
		return result
	if not _faction_has_resources(LOCAL_PLAYER_OWNER, result["cost"] as Dictionary):
		result["reason"] = "insufficient_resources"
		return result
	var cost_info: Dictionary = _get_resource_building_cost_info("township", terrain)
	result.merge(cost_info, true)
	result["valid"] = true
	result["reason"] = "ok"
	return result


func _is_resource_building_terrain_allowed(building_type: String, terrain: String) -> bool:
	match building_type:
		"province_marketplace":
			return MARKET_ALLOWED_TERRAIN_IDS.has(terrain)
		"farm":
			return FARM_ALLOWED_TERRAIN_IDS.has(terrain)
		"pasture":
			return FARM_ALLOWED_TERRAIN_IDS.has(terrain)
		"iron_mine", "crystal_mine", "saltpeter_mine":
			return MINE_ALLOWED_TERRAIN_IDS.has(terrain)
		"academy":
			return not SALTPETER_MINE_BLOCKED_TERRAIN_IDS.has(terrain)
		"barracks", "province_stable", "workshop":
			return terrain != "mountain" and terrain != "high_mountain" and not _is_water_terrain(terrain)
		_:
			return false


func _province_building_type_limit_reached(province_id: String, building_type: String) -> bool:
	var building_data: Dictionary = _building_data_for_id(building_type)
	var max_per_city: int = int(building_data.get("max_per_city", 0))
	if max_per_city <= 0 or province_manager == null:
		return false
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	var count: int = 0
	for entry_value: Variant in province_data.get("buildings", []):
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value as Dictionary
		if String(entry.get("building_type", "")) == building_type:
			count += 1
	return count >= max_per_city


func _resource_building_requires_transport(building_type: String) -> bool:
	match building_type:
		"province_marketplace":
			return true
		_:
			return false

func _build_confirm_error_text(reason: String) -> String:
	match reason:
		"not_in_lookup":
			return "\u8be5\u5730\u5757\u5df2\u4e0d\u518d\u53ef\u7528"
		"not_in_province", "foreign_province":
			return "\u8be5\u5730\u5757\u4e0d\u5c5e\u4e8e\u5f53\u524d\u884c\u7701"
		"terrain_not_allowed":
			return "\u8be5\u5730\u5f62\u4e0d\u9002\u5408\u5efa\u9020\u6b64\u5efa\u7b51"
		"forest":
			return "\u68ee\u6797\u5730\u5f62\u4e0d\u9002\u5408\u5efa\u9020\u6b64\u5efa\u7b51"
		"rainforest":
			return "\u96e8\u6797\u5730\u5f62\u4e0d\u9002\u5408\u5efa\u9020\u6b64\u5efa\u7b51"
		"water":
			return "\u8be5\u5730\u5757\u662f\u6c34\u57df"
		"impassable":
			return "\u8be5\u5730\u5757\u65e0\u6cd5\u901a\u884c"
		"no_road_or_river":
			return "\u8be5\u5730\u5757\u9700\u7d27\u90bb\u9053\u8def\u6216\u6cb3\u6d41"
		"city_tile":
			return "\u8be5\u5730\u5757\u5df2\u88ab\u57ce\u5e02\u5360\u7528"
		"province_building_occupied":
			return "\u8be5\u5730\u5757\u5df2\u88ab\u5efa\u7b51\u5360\u7528"
		"enemy_unit_occupied":
			return "\u8be5\u5730\u5757\u88ab\u654c\u65b9\u5355\u4f4d\u5360\u636e"
		"unit_occupied":
			return "\u8be5\u5730\u5757\u5df2\u88ab\u5355\u4f4d\u5360\u636e"
		"building_type_limit_reached":
			return "\u8be5\u884c\u7701\u5df2\u5b58\u5728\u540c\u7c7b\u5efa\u7b51"
		"township_capacity_full":
			return "\u4e2d\u5fc3\u57ce\u5e02\u5f53\u524d\u4e61\u9547\u5bb9\u91cf\u5df2\u6ee1"
		"city_level_too_low":
			return "\u4e2d\u5fc3\u57ce\u5e02\u7b49\u7ea7\u4e0d\u8db3"
		"insufficient_resources":
			return "\u8d44\u6e90\u4e0d\u8db3"
		_:
			return "\u8be5\u5730\u5757\u4e0d\u53ef\u5efa\u9020"


func _compute_province_build_valid_tiles(province_data: Dictionary, building_type: String) -> Dictionary:
	var result: Dictionary = {}
	var tiles_value: Variant = province_data.get("tiles", [])
	if typeof(tiles_value) != TYPE_ARRAY:
		return result
	var tiles: Array = tiles_value as Array

	var province_id: String = str(province_data.get("province_id", ""))
	var buildings_arr: Array = province_data.get("buildings", []) as Array
	var building_cap: int = int(province_data.get("building_capacity", 0))

	# 瀹归噺宸叉弧鏃朵笉璁＄畻浠讳綍鍚堟硶鏍?
	if building_type in PROVINCE_TOWNSHIP_BUILDING_TYPES:
		var city_data: Dictionary = province_manager.get_city_by_id(String(province_data.get("city_key", "")))
		if _count_townships_for_province(province_id) >= _township_capacity_for_city_level(_city_level(city_data)):
			return result
	elif building_type not in PROVINCE_DEFENSE_BUILDING_TYPES and _ordinary_province_building_count(buildings_arr) >= building_cap:
		print("MARKET_BUILD_VALIDATION_SUMMARY province_id=%s province_tiles=%d valid_tiles=0 capacity_full=true" % [province_id, tiles.size()])
		return result

	# 统计用于诊断日志
	var stat_terrain_rejected: int = 0
	var stat_transport_rejected: int = 0
	var stat_city_rejected: int = 0
	var stat_building_rejected: int = 0
	var stat_enemy_unit_rejected: int = 0
	var stat_direct_valid: int = 0
	var stat_forest_clear_valid: int = 0
	var stat_rainforest_clear_valid: int = 0

	for tile_entry: Variant in tiles:
		if typeof(tile_entry) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = tile_entry as Dictionary
		var q: int = int(entry.get("q", 0))
		var r: int = int(entry.get("r", 0))
		var key: String = _tile_key(q, r)

		var validation: Dictionary = _get_province_build_tile_validation(province_id, key, building_type)

		if validation.get("valid", false):
			result[key] = true
			var terrain: String = String(tile_lookup.get(key, ""))
			if terrain == "forest":
				stat_forest_clear_valid += 1
			elif terrain == "rainforest":
				stat_rainforest_clear_valid += 1
			else:
				stat_direct_valid += 1
		else:
			var reason: String = validation.get("reason", "unknown")
			match reason:
				"terrain_not_allowed", "water", "impassable":
					stat_terrain_rejected += 1
				"no_road_or_river":
					stat_transport_rejected += 1
				"city_tile":
					stat_city_rejected += 1
				"province_building_occupied":
					stat_building_rejected += 1
				"enemy_unit_occupied":
					stat_enemy_unit_rejected += 1

	print("MARKET_BUILD_VALIDATION_SUMMARY province_id=%s province_tiles=%d direct_valid=%d forest_clear_valid=%d rainforest_clear_valid=%d terrain_rejected=%d transport_rejected=%d city_rejected=%d building_rejected=%d enemy_unit_rejected=%d" % [
		province_id, tiles.size(), stat_direct_valid, stat_forest_clear_valid, stat_rainforest_clear_valid,
		stat_terrain_rejected, stat_transport_rejected, stat_city_rejected,
		stat_building_rejected, stat_enemy_unit_rejected
	])

	return result


func get_housing_tooltip_label() -> Label:
	return housing_tooltip_label


func _convert_market_tile_terrain(tile_key: String, from_terrain: String, to_terrain: String) -> void:
	# 修改 tile_lookup 中的地形 ID
	tile_lookup[tile_key] = to_terrain

	# 修改 tile_node 的地形并刷新颜色
	var tile_node: HexTile = tile_nodes.get(tile_key, null) as HexTile
	if tile_node != null and is_instance_valid(tile_node):
		tile_node.terrain = to_terrain
		tile_node.queue_redraw()

	print("MARKET_TERRAIN_CONVERTED key=%s from=%s to=%s" % [tile_key, from_terrain, to_terrain])


func _is_terrain_impassable(terrain: String) -> bool:
	if _is_water_terrain(terrain):
		return false  # water is excluded separately
	var terrain_value: Variant = terrain_config.get(terrain, {})
	if typeof(terrain_value) != TYPE_DICTIONARY:
		return false
	var terrain_data: Dictionary = terrain_value as Dictionary
	# Encoding-damaged comment removed.
	return not bool(terrain_data.get("passable", true)) or not bool(terrain_data.get("land_passable", true))


func _is_province_building_tile_occupied(tile_key: String) -> bool:
	return province_building_by_tile_key.has(tile_key)


func _is_tile_blocked_by_province_defense_building(tile_key: String) -> bool:
	var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
	if typeof(building_value) != TYPE_DICTIONARY:
		return false
	var building_data: Dictionary = building_value as Dictionary
	if String(building_data.get("building_type", "")) not in PROVINCE_DEFENSE_BUILDING_TYPES:
		return false
	return not bool(building_data.get("destroyed", false)) and int(building_data.get("hp", 0)) > 0


func _create_map_border_overlay() -> void:
	# 鏀挎不鏌撹壊灞傦細浣嶄簬閬撹矾/娌虫祦涔嬩笅锛坺 = -1锛夛紝涓嶉伄鎸″湴褰㈢粏鑺?
	if map_border_overlay != null and is_instance_valid(map_border_overlay):
		map_border_overlay.queue_free()
	map_border_overlay = MAP_BORDER_OVERLAY_SCRIPT.new()
	if map_border_overlay == null:
		return
	map_border_overlay.name = "MapBorderOverlay"
	map_border_overlay.z_index = -1
	add_child(map_border_overlay)

	# Encoding-damaged comment removed.
	if strategic_border_overlay != null and is_instance_valid(strategic_border_overlay):
		strategic_border_overlay.queue_free()
	strategic_border_overlay = STRATEGIC_BORDER_OVERLAY_SCRIPT.new()
	if strategic_border_overlay == null:
		return
	strategic_border_overlay.name = "StrategicBorderOverlay"
	strategic_border_overlay.z_index = 2
	add_child(strategic_border_overlay)


func _create_province_build_overlay() -> void:
	if province_building_overlay != null and is_instance_valid(province_building_overlay):
		province_building_overlay.queue_free()

	province_building_overlay = PROVINCE_BUILD_OVERLAY_SCRIPT.new() as ProvinceBuildOverlay
	if province_building_overlay == null:
		return
	province_building_overlay.name = "ProvinceBuildOverlay"
	province_building_overlay.z_index = 1
	add_child(province_building_overlay)


func _create_province_building_marker_layer() -> void:
	if province_building_marker_layer != null and is_instance_valid(province_building_marker_layer):
		province_building_marker_layer.queue_free()

	province_building_marker_layer = PROVINCE_BUILDING_MARKER_LAYER_SCRIPT.new() as ProvinceBuildingMarkerLayer
	if province_building_marker_layer == null:
		return
	province_building_marker_layer.name = "ProvinceBuildingMarkerLayer"
	province_building_marker_layer.z_index = 0  # 与行省边界同级，位于单位之下
	add_child(province_building_marker_layer)


func _refresh_province_building_markers() -> void:
	if province_building_marker_layer != null and is_instance_valid(province_building_marker_layer):
		var layer: ProvinceBuildingMarkerLayer = province_building_marker_layer as ProvinceBuildingMarkerLayer
		layer.refresh_buildings(province_building_by_tile_key, turn_number)
		layer.set_defense_selection(selected_province_defense_building_tile_key, _selected_province_defense_can_attack())
		_refresh_province_defense_attack_buttons()
	print("PROVINCE_BUILDING_MARKERS_REFRESHED count=%d" % province_building_by_tile_key.size())


func _refresh_province_defense_attack_buttons() -> void:
	if province_building_marker_layer == null or not is_instance_valid(province_building_marker_layer):
		return
	var attack_ready_tile_keys: Dictionary = {}
	for tile_key_value: Variant in province_building_by_tile_key.keys():
		var tile_key: String = String(tile_key_value)
		if _province_defense_building_can_attack(tile_key):
			attack_ready_tile_keys[tile_key] = true
	(province_building_marker_layer as ProvinceBuildingMarkerLayer).set_attack_ready_defense_tiles(attack_ready_tile_keys)


func _province_defense_construction_state(building_data: Dictionary) -> String:
	var building_type: String = String(building_data.get("building_type", ""))
	if building_type == "bastion" and turn_number < int(building_data.get("visible_turn", 0)):
		return "reserved"
	if turn_number < int(building_data.get("ready_turn", 0)):
		return "under_construction"
	return "ready"


func _update_province_defense_construction_states() -> bool:
	var changed: bool = false
	for tile_key_value: Variant in province_building_by_tile_key.keys():
		var tile_key: String = String(tile_key_value)
		var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
		if typeof(building_value) != TYPE_DICTIONARY:
			continue
		var building_data: Dictionary = building_value as Dictionary
		if String(building_data.get("building_type", "")) not in PROVINCE_DEFENSE_BUILDING_TYPES:
			continue
		var state: String = _province_defense_construction_state(building_data)
		if String(building_data.get("construction_state", "")) == state:
			continue
		building_data["construction_state"] = state
		_sync_province_defense_building_record(tile_key)
		changed = true
	return changed


func _selected_province_defense_can_attack() -> bool:
	if selected_province_defense_building_tile_key == "":
		return false
	return _province_defense_building_can_attack(selected_province_defense_building_tile_key)


func _province_defense_building_can_attack(tile_key: String) -> bool:
	var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
	if typeof(building_value) != TYPE_DICTIONARY:
		return false
	var building_data: Dictionary = building_value as Dictionary
	var building_type: String = String(building_data.get("building_type", ""))
	if building_type not in PROVINCE_DEFENSE_BUILDING_TYPES:
		return false
	if int(building_data.get("hp", 0)) <= 0 or bool(building_data.get("destroyed", false)):
		return false
	if current_phase != "Player Turn" or String(building_data.get("faction_id", "neutral")) != LOCAL_PLAYER_OWNER:
		return false
	if turn_number < int(building_data.get("ready_turn", 0)):
		return false
	if int(building_data.get("last_attack_turn", -1)) == turn_number:
		return false
	return not _province_defense_attackable_units(tile_key).is_empty()


func _province_defense_attackable_units(tile_key: String) -> Dictionary:
	var result: Dictionary = {}
	var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
	if typeof(building_value) != TYPE_DICTIONARY:
		return result
	var building_data: Dictionary = building_value as Dictionary
	var level_data: Dictionary = _province_building_level_data(String(building_data.get("building_type", "")), 1)
	var attack_range: int = int(level_data.get("range", 0))
	var owner: String = String(building_data.get("faction_id", "neutral"))
	var source_coord: Vector2i = _coord_from_key(tile_key)
	for target_key_value: Variant in unit_lookup.keys():
		var target_key: String = String(target_key_value)
		var unit_value: Variant = unit_lookup.get(target_key, null)
		if not (unit_value is UnitMarker):
			continue
		var unit: UnitMarker = unit_value as UnitMarker
		if not is_instance_valid(unit) or unit.hp <= 0 or not _is_enemy_faction(owner, unit.faction):
			continue
		var distance: int = _hex_distance(source_coord, Vector2i(unit.q, unit.r))
		if distance >= 1 and distance <= attack_range:
			result[target_key] = unit
	return result


func _clear_province_defense_selection() -> void:
	selected_province_defense_building_tile_key = ""
	if province_building_marker_layer != null and is_instance_valid(province_building_marker_layer):
		(province_building_marker_layer as ProvinceBuildingMarkerLayer).set_defense_selection("", false)


func _init_province_buildings_from_provinces() -> void:
	if province_manager == null:
		return
	province_building_by_tile_key.clear()
	var provinces: Array = province_manager.get_all_provinces()
	for province_data: Variant in provinces:
		if typeof(province_data) != TYPE_DICTIONARY:
			continue
		var pd: Dictionary = province_data as Dictionary
		var pid: String = str(pd.get("province_id", ""))
		var province_city := _city_data_by_id(String(pd.get("city_key", "")))
		var province_controller := _city_controller(province_city) if not province_city.is_empty() else _normalize_controller_id(String(pd.get("controller", "")))
		if province_controller.is_empty():
			province_controller = "enemy_ai" if String(pd.get("owner", "neutral")) == "clan" else "player"
		var buildings_arr: Array = pd.get("buildings", []) as Array
		for b: Variant in buildings_arr:
			if typeof(b) != TYPE_DICTIONARY:
				continue
			var bd: Dictionary = b as Dictionary
			var tile_key: String = str(bd.get("tile_key", ""))
			if tile_key == "":
				continue
			var entry: Dictionary = bd.duplicate(true)
			entry["province_id"] = pid
			entry["tile_key"] = tile_key
			entry["building_type"] = _normalize_province_building_type(str(bd.get("building_type", "")))
			entry["level"] = int(bd.get("level", 1))
			entry["controller"] = province_controller
			entry["economic_owner"] = province_controller
			entry["administrative_owner"] = province_controller
			if entry["building_type"] in PROVINCE_TOWNSHIP_BUILDING_TYPES:
				var township_level_data: Dictionary = _province_building_level_data("township", int(entry["level"]))
				var township_owner: String = String(entry.get("owner_faction", pd.get("owner", "neutral")))
				entry["city_id"] = String(entry.get("city_id", pd.get("city_key", "")))
				entry["owner_faction"] = township_owner
				entry["controller_faction"] = String(entry.get("controller_faction", township_owner))
				entry["occupied_by_faction"] = String(entry.get("occupied_by_faction", ""))
				entry["max_level"] = int(entry.get("max_level", 2))
				entry["max_hp"] = int(entry.get("max_hp", township_level_data.get("hp", 80)))
				entry["hp"] = int(entry.get("hp", entry["max_hp"]))
				entry["destroyed"] = bool(entry.get("destroyed", false))
				entry["occupied"] = bool(entry.get("occupied", entry["controller_faction"] != township_owner))
			if entry["building_type"] in PROVINCE_DEFENSE_BUILDING_TYPES:
				var level_data: Dictionary = _province_building_level_data(String(entry["building_type"]), 1)
				var configured_hp: int = int(level_data.get("hp", 1))
				entry["max_hp"] = int(entry.get("max_hp", configured_hp))
				entry["hp"] = int(entry.get("hp", entry["max_hp"]))
				entry["faction_id"] = String(entry.get("faction_id", pd.get("owner", "neutral")))
				entry["built_turn"] = int(entry.get("built_turn", 0))
				entry["visible_turn"] = int(entry.get("visible_turn", entry["built_turn"]))
				entry["ready_turn"] = int(entry.get("ready_turn", 0))
				if entry["building_type"] == "bastion" and turn_number < int(entry["visible_turn"]):
					entry["construction_state"] = "reserved"
				elif turn_number < int(entry["ready_turn"]):
					entry["construction_state"] = "under_construction"
				else:
					entry["construction_state"] = "ready"
				entry["last_attack_turn"] = int(entry.get("last_attack_turn", -1))
				entry["destroyed"] = bool(entry.get("destroyed", false))
				if entry["destroyed"]:
					continue
			province_building_by_tile_key[tile_key] = entry
			print("PROVINCE_BUILDING_LOADED province_id=%s tile=%s type=%s" % [pid, tile_key, str(bd.get("building_type", ""))])
	# Print test province setup diagnostics.
	for province_data: Variant in provinces:
		if typeof(province_data) != TYPE_DICTIONARY:
			continue
		var pd: Dictionary = province_data as Dictionary
		var pid: String = str(pd.get("province_id", ""))
		var buildings_arr: Array = pd.get("buildings", []) as Array
		for b: Variant in buildings_arr:
			if typeof(b) != TYPE_DICTIONARY:
				continue
			var bd: Dictionary = b as Dictionary
			var tile_key: String = str(bd.get("tile_key", ""))
			if tile_key == "":
				continue
			var unit_value: Variant = unit_lookup.get(tile_key, null)
			if unit_value != null:
				var unit: UnitMarker = unit_value as UnitMarker
				if unit != null and is_instance_valid(unit):
					print("TEST_PROVINCE_SETUP city_id=%s province_id=%s province_tiles=%d market_tile=%s enemy_unit_id=%s" % [
						pd.get("city_key", ""), pid, (pd.get("tiles", []) as Array).size(),
						tile_key, unit.unit_id
					])


func _normalize_province_building_type(building_type: String) -> String:
	# Legacy maps used the city-market ID for provincial markets. Normalize only
	# in province scope so city `market` remains a distinct catalog entry.
	return "province_marketplace" if building_type == "market" else building_type


func _create_province_build_confirm_panel(ui_layer: CanvasLayer) -> void:
	if province_build_confirm_panel != null and is_instance_valid(province_build_confirm_panel):
		province_build_confirm_panel.queue_free()

	var panel: Control = PROVINCE_BUILD_CONFIRM_SCENE.instantiate() as Control
	if panel == null:
		return
	panel.name = "ProvinceBuildConfirmPanel"
	panel.visible = false
	ui_layer.add_child(panel)
	province_build_confirm_panel = panel

	if panel.has_signal("cancel_build"):
		panel.cancel_build.connect(_on_province_build_confirm_cancel)

	if panel.has_signal("confirm_build"):
		panel.confirm_build.connect(_on_province_build_confirm_build)


func _on_province_build_confirm_cancel() -> void:
	# 取消确认：关闭确认面板，保持选址模式
	var tile_key: String = province_build_candidate_tile_key
	if province_build_confirm_panel != null and is_instance_valid(province_build_confirm_panel):
		if province_build_confirm_panel.has_method("hide_panel"):
			province_build_confirm_panel.hide_panel()
	province_build_candidate_tile_key = ""
	if province_build_placement_active:
		print("PROVINCE_BUILD_CONFIRM_CANCELLED province_id=%s tile=%s" % [
			province_build_placement_province_id,
			tile_key
		])


func _on_province_build_confirm_build(province_id: String, tile_key: String) -> void:
	if province_build_commit_lock:
		return
	province_build_commit_lock = true

	var success: bool = _commit_province_building(province_id, tile_key)

	if success:
		# Encoding-damaged comment removed.
		print("PROVINCE_BUILD_COMMITTED province_id=%s type=%s tile=%s" % [
			province_id, province_build_placement_type, tile_key
		])
		_exit_province_build_placement_mode("build_committed")
	else:
		# Encoding-damaged comment removed.
		province_build_commit_lock = false


func _refresh_province_info_panel() -> void:
	# Encoding-damaged comment removed.
	if province_overlay == null or province_manager == null:
		return
	var pid: String = province_overlay.get_selected_province_id()
	if pid == "":
		return
	var province_data: Dictionary = province_manager.get_province_by_id(pid)
	if province_data.is_empty():
		return
	var income_desc: String = _province_building_income_desc_for_province(province_data)
	_show_province_info_panel(province_data, income_desc)


func _show_province_build_confirm_panel(province_id: String, tile_key: String, building_type: String, q: int, r: int) -> void:
	if province_build_confirm_panel == null or not is_instance_valid(province_build_confirm_panel):
		return
	if province_manager == null:
		return
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	if province_data.is_empty():
		return

	var province_name: String = str(province_data.get("name", ""))

	# Encoding-damaged comment removed.
	var terrain: String = String(tile_lookup.get(tile_key, ""))
	var level_data: Dictionary = _building_level_data(building_type, 1)
	if building_type in PROVINCE_DEFENSE_BUILDING_TYPES:
		var defense_cost: Dictionary = _building_cost(level_data)
		var maintenance: Dictionary = level_data.get("maintenance", {}) as Dictionary
		var cost_desc: String = "\u5efa\u9020\u8d39\u7528\uff1a" + _resource_amount_summary(defense_cost, true)
		var effect_desc: String = "\u7ef4\u62a4\u8d39\uff1a" + _resource_amount_summary(maintenance, true)
		effect_desc += "\nHP\uff1a%d  \u5c04\u7a0b\uff1a%d" % [int(level_data.get("hp", 0)), int(level_data.get("range", 0))]
		effect_desc += "\n\u4e0b\u4e00\u4e2a\u672c\u65b9\u56de\u5408\u53ef\u653b\u51fb"
		if province_build_confirm_panel.has_method("show_confirm"):
			province_build_confirm_panel.show_confirm(
				province_id, tile_key, province_name, building_type, q, r,
				cost_desc, effect_desc, _province_building_display_name(building_type)
			)
		return
	if building_type in PROVINCE_TOWNSHIP_BUILDING_TYPES:
		var township_cost: Dictionary = _building_cost(level_data)
		var cost_desc: String = "\u5efa\u9020\u8d39\u7528\uff1a" + _resource_amount_summary(township_cost, true)
		var effect_desc: String = "\u6bcf\u56de\u5408\uff1a\u91d1\u5e01 +15\uff0c\u4f4f\u623f +8\uff08\u4e34\u6cb3/\u6e56 +10\uff09\n\u4e2d\u5fc3\u57ce\u5e02\u57ce\u9632 +10%\uff0c\u57ce\u5185\u5efa\u7b51\u5bb9\u91cf +2\nHP\uff1a80"
		if province_build_confirm_panel.has_method("show_confirm"):
			province_build_confirm_panel.show_confirm(province_id, tile_key, province_name, building_type, q, r, cost_desc, effect_desc, _province_building_display_name(building_type))
		return
	var cost_info: Dictionary = _get_resource_building_cost_info(building_type, terrain)
	var income: Dictionary = _building_income(level_data)

	var cost_desc: String = ""
	if cost_info["clears_vegetation"]:
		# 闇€瑕佹竻鏋?
		var terrain_name: String = ""
		if terrain == "forest":
			terrain_name = "\u68ee\u6797"
		elif terrain == "rainforest":
			terrain_name = "\u96e8\u6797"
		elif terrain == "forest_hill":
			terrain_name = "\u4e18\u9675\u68ee\u6797"
		elif terrain == "rainforest_hill":
			terrain_name = "\u4e18\u9675\u96e8\u6797"
		cost_desc = "\u57fa\u7840\u9020\u4ef7\uff1a" + str(cost_info["base_cost"]) + "\u91d1\u5e01" + "\n"
		if cost_info["clear_cost"] > 0:
			cost_desc += "\u6e05\u7406" + terrain_name + "\uff1a" + str(cost_info["clear_cost"]) + "\u91d1\u5e01" + "\n"
		else:
			cost_desc += "\u6e05\u7406" + terrain_name + "\uff1a\u65e0\u989d\u5916\u8d39\u7528\n"
		cost_desc += "\u603b\u8ba1\uff1a" + str(cost_info["total_cost"]) + "\u91d1\u5e01" + "\n\n"
		cost_desc += "\u5efa\u9020\u5b8c\u6210\u540e\uff1a\n"
		cost_desc += terrain_name + "\u5c06\u6c38\u4e45\u8f6c\u53d8\u4e3a" + String(cost_info["target_terrain"])
	else:
		cost_desc = "\u5efa\u9020\u8d39\u7528\uff1a" + str(cost_info["total_cost"]) + "\u91d1\u5e01"

	var income_gold: int = int(income.get("gold", 0))
	var income_desc: String = "\u6548\u679c\uff1a\u6bcf\u56de\u5408 +" + str(income_gold) + "\u91d1\u5e01"
	if building_type in PRODUCTION_PROVINCE_BUILDING_TYPES:
		cost_desc = "\u5efa\u9020\u8d39\u7528\uff1a" + _resource_amount_summary(_building_cost(level_data), true)
		if terrain in ["forest", "rainforest", "forest_hill", "rainforest_hill"]:
			cost_desc += "\n\u63d0\u793a\uff1a\u5efa\u9020\u540e\u4fdd\u7559\u5f53\u524d\u690d\u88ab\u5730\u5f62"
		income_desc = _province_production_building_effect_desc(level_data, true)

	if province_build_confirm_panel.has_method("show_confirm"):
		province_build_confirm_panel.show_confirm(
			province_id, tile_key, province_name, building_type, q, r,
			cost_desc, income_desc, _province_building_display_name(building_type)
		)


func _hide_province_build_confirm_panel() -> void:
	if province_build_confirm_panel != null and is_instance_valid(province_build_confirm_panel):
		if province_build_confirm_panel.has_method("hide_panel"):
			province_build_confirm_panel.hide_panel()
	province_build_candidate_tile_key = ""
	province_build_commit_lock = false


func _commit_province_building(province_id: String, tile_key: String) -> bool:
	# 再次验证
	if province_manager == null:
		return false
	if not _province_player_can_operate(province_id):
		print("PROVINCE_BUILD_COMMIT_DENIED province_id=%s" % province_id)
		return false
	if not province_build_placement_active:
		if province_build_confirm_panel != null and is_instance_valid(province_build_confirm_panel):
			if province_build_confirm_panel.has_method("show_error"):
				province_build_confirm_panel.show_error("\u5efa\u8bbe\u6a21\u5f0f\u5df2\u7ed3\u675f")
		print("PROVINCE_BUILD_CONFIRM_FAILED reason=placement_not_active province_id=%s tile=%s" % [province_id, tile_key])
		return false
	var building_type: String = province_build_placement_type if province_build_placement_type != "" else "province_marketplace"

	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	if province_data.is_empty():
		if province_build_confirm_panel != null and is_instance_valid(province_build_confirm_panel):
			if province_build_confirm_panel.has_method("show_error"):
				province_build_confirm_panel.show_error("\u884c\u7701\u6570\u636e\u4e0d\u5b58\u5728")
		print("PROVINCE_BUILD_CONFIRM_FAILED reason=province_not_found province_id=%s tile=%s" % [province_id, tile_key])
		return false
	if building_type in PROVINCE_DEFENSE_BUILDING_TYPES:
		return _commit_province_defense_building(province_data, province_id, tile_key, building_type)
	if building_type in PROVINCE_TOWNSHIP_BUILDING_TYPES:
		return _commit_township(province_data, province_id, tile_key)

	# 使用统一地块校验函数
	var validation: Dictionary = _get_resource_building_tile_validation(province_id, tile_key, building_type)
	if not validation.get("valid", false):
		var reason: String = validation.get("reason", "unknown")
		var error_text: String = _build_confirm_error_text(reason)
		if province_build_confirm_panel != null and is_instance_valid(province_build_confirm_panel):
			if province_build_confirm_panel.has_method("show_error"):
				province_build_confirm_panel.show_error(error_text)
		print("PROVINCE_BUILD_CONFIRM_FAILED reason=%s province_id=%s tile=%s" % [reason, province_id, tile_key])
		return false

	# 使用市集造价（基于地形计算总价）
	var terrain: String = String(tile_lookup.get(tile_key, ""))
	var cost_info: Dictionary = _get_resource_building_cost_info(building_type, terrain)
	var level_data: Dictionary = _building_level_data(building_type, 1)
	var cost_from_data: Dictionary = _building_cost(level_data)
	var total_cost: Dictionary = {
		"gold": cost_info["total_cost"],
		"iron": int(cost_from_data.get("iron", 0)),
		"horse": int(cost_from_data.get("horse", 0)),
		"crystal": int(cost_from_data.get("crystal", 0)),
		"science": int(cost_from_data.get("science", 0)),
		"saltpeter": int(cost_from_data.get("saltpeter", 0))
	}
	if not _faction_has_resources(LOCAL_PLAYER_OWNER, total_cost):
		if province_build_confirm_panel != null and is_instance_valid(province_build_confirm_panel):
			if province_build_confirm_panel.has_method("show_error"):
				province_build_confirm_panel.show_error(_missing_resource_cost_text(LOCAL_PLAYER_OWNER, total_cost))
		print("PROVINCE_BUILD_CONFIRM_FAILED reason=insufficient_resources province_id=%s tile=%s" % [province_id, tile_key])
		return false

	# Encoding-damaged comment removed.

	# Encoding-damaged comment removed.
	_spend_faction_resources(LOCAL_PLAYER_OWNER, total_cost)
	_update_gold_label()
	_update_housing_label()

	# Encoding-damaged comment removed.
	var building_record: Dictionary = {
		"province_id": province_id,
		"building_type": building_type,
		"tile_key": tile_key,
		"level": 1,
		"pillaged": false
	}
	province_building_by_tile_key[tile_key] = building_record

	# Encoding-damaged comment removed.
	var buildings_arr: Array = province_data.get("buildings", []) as Array
	buildings_arr.append(building_record)
	province_data["buildings"] = buildings_arr
	# 鍐欏洖 ProvinceManager 缂撳瓨
	province_manager.provinces_by_id[province_id] = province_data
	_sync_production_queues_for_province(province_id)

	# 4. 地形转换（森林/雨林 → 平原）
	if cost_info["clears_vegetation"] and cost_info["target_terrain"] != "":
		_convert_market_tile_terrain(tile_key, terrain, cost_info["target_terrain"])

	# Encoding-damaged comment removed.
	_refresh_province_building_markers()
	print("PROVINCE_BUILDING_MARKER_ADDED tile=%s type=%s" % [tile_key, building_type])

	# 6. 刷新行省信息面板
	_refresh_province_info_panel()

	# 6b. 刷新中心城市城防上限
	_refresh_city_defense_for_province(province_id)

	# 7. 关闭确认面板
	_hide_province_build_confirm_panel()

	# 鏃ュ織
	var market_income: int = int(_building_income(_building_level_data("province_marketplace", 1)).get("gold", 0))
	print("MARKET_BUILT province_id=%s key=%s original_terrain=%s new_terrain=%s base_cost=%d clear_cost=%d total_cost=%d income_per_turn=%d" % [
		province_id, tile_key, terrain, cost_info["target_terrain"] if cost_info["clears_vegetation"] else terrain,
		cost_info["base_cost"], cost_info["clear_cost"], cost_info["total_cost"], market_income
	])

	return true


func _commit_township(province_data: Dictionary, province_id: String, tile_key: String) -> bool:
	var validation: Dictionary = _get_township_build_tile_validation(province_id, tile_key)
	if not bool(validation.get("valid", false)):
		if province_build_confirm_panel != null and is_instance_valid(province_build_confirm_panel) and province_build_confirm_panel.has_method("show_error"):
			province_build_confirm_panel.show_error(_build_confirm_error_text(String(validation.get("reason", "unknown"))))
		return false
	var level_data: Dictionary = _building_level_data("township", 1)
	_spend_faction_resources(LOCAL_PLAYER_OWNER, validation.get("cost", {}) as Dictionary)
	var owner: String = String(province_data.get("owner", LOCAL_PLAYER_OWNER))
	var max_hp: int = int(level_data.get("hp", 80))
	var building_record: Dictionary = {
		"province_id": province_id,
		"city_id": String(province_data.get("city_key", "")),
		"building_type": "township",
		"tile_key": tile_key,
		"owner_faction": owner,
		"controller_faction": owner,
		"occupied_by_faction": "",
		"level": 1,
		"max_level": 2,
		"hp": max_hp,
		"max_hp": max_hp,
		"destroyed": false,
		"occupied": false
	}
	province_building_by_tile_key[tile_key] = building_record
	var buildings: Array = province_data.get("buildings", []) as Array
	buildings.append(building_record.duplicate(true))
	province_data["buildings"] = buildings
	province_manager.provinces_by_id[province_id] = province_data
	_sync_production_queues_for_province(province_id)
	var terrain: String = String(tile_lookup.get(tile_key, ""))
	var cost_info: Dictionary = _get_resource_building_cost_info("township", terrain)
	if bool(cost_info.get("clears_vegetation", false)) and String(cost_info.get("target_terrain", "")) != "":
		_convert_market_tile_terrain(tile_key, terrain, String(cost_info["target_terrain"]))
	_update_gold_label()
	_update_housing_label()
	_refresh_province_building_markers()
	_refresh_province_info_panel()
	_refresh_city_defense_for_province(province_id)
	_hide_province_build_confirm_panel()
	return true


func _commit_province_defense_building(province_data: Dictionary, province_id: String, tile_key: String, building_type: String) -> bool:
	var validation: Dictionary = _get_province_defense_build_tile_validation(building_type, province_id, tile_key)
	if not bool(validation.get("valid", false)):
		var reason: String = String(validation.get("reason", "unknown"))
		if province_build_confirm_panel != null and is_instance_valid(province_build_confirm_panel) and province_build_confirm_panel.has_method("show_error"):
			province_build_confirm_panel.show_error(_build_confirm_error_text(reason))
		return false
	var level_data: Dictionary = _building_level_data(building_type, 1)
	var cost: Dictionary = validation.get("cost", {}) as Dictionary
	_spend_faction_resources(LOCAL_PLAYER_OWNER, cost)
	var max_hp: int = int(level_data.get("hp", 1))
	var visible_turn: int = turn_number + int(level_data.get("visible_turn_delay", 0))
	var ready_turn: int = turn_number + int(level_data.get("ready_turn_delay", 1))
	var building_record: Dictionary = {
		"province_id": province_id,
		"faction_id": String(province_data.get("owner", LOCAL_PLAYER_OWNER)),
		"building_type": building_type,
		"tile_key": tile_key,
		"level": 1,
		"hp": max_hp,
		"max_hp": max_hp,
		"built_turn": turn_number,
		"visible_turn": visible_turn,
		"ready_turn": ready_turn,
		"construction_state": "reserved" if building_type == "bastion" and turn_number < visible_turn else "under_construction",
		"last_attack_turn": -1,
		"destroyed": false
	}
	province_building_by_tile_key[tile_key] = building_record
	var buildings_arr: Array = province_data.get("buildings", []) as Array
	buildings_arr.append(building_record)
	province_data["buildings"] = buildings_arr
	province_manager.provinces_by_id[province_id] = province_data
	_refresh_province_building_markers()
	_refresh_province_info_panel()
	_update_gold_label()
	_update_housing_label()
	_hide_province_build_confirm_panel()
	print("PROVINCE_DEFENSE_BUILT type=%s province_id=%s tile=%s hp=%d visible_turn=%d ready_turn=%d" % [
		building_type, province_id, tile_key, max_hp, int(building_record["visible_turn"]), int(building_record["ready_turn"])
	])
	return true


func _create_province_building_action_panel(ui_layer: CanvasLayer) -> void:
	if province_building_action_panel != null and is_instance_valid(province_building_action_panel):
		province_building_action_panel.queue_free()

	var panel: Control = PROVINCE_BUILDING_ACTION_SCENE.instantiate() as Control
	if panel == null:
		return
	panel.name = "ProvinceBuildingActionPanel"
	panel.visible = false
	ui_layer.add_child(panel)
	province_building_action_panel = panel

	if panel.has_signal("building_action_requested"):
		panel.building_action_requested.connect(_on_province_building_action_requested)
	if panel.has_signal("panel_closed"):
		panel.panel_closed.connect(_on_province_building_action_panel_closed)


func _on_province_building_action_requested(action: String, province_id: String, tile_key: String) -> void:
	if action == "remove":
		_perform_province_building_removal(province_id, tile_key)


func _on_province_building_action_panel_closed() -> void:
	# Encoding-damaged comment removed.
	pass


func _get_province_building_removal_validation(province_id: String, tile_key: String) -> Dictionary:
	var result: Dictionary = {"valid": false, "reason": "unknown", "building_type": "", "owner": ""}

	# Province ownership check.
	if province_manager == null:
		result["reason"] = "province_not_found"
		return result
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	if province_data.is_empty():
		result["reason"] = "province_not_found"
		return result

	# Encoding-damaged comment removed.
	if not province_building_by_tile_key.has(tile_key):
		result["reason"] = "building_not_found"
		return result
	var building_record: Dictionary = province_building_by_tile_key[tile_key] as Dictionary
	if building_record.is_empty():
		result["reason"] = "building_not_found"
		return result

	# 建筑记录中的 province_id 匹配
	var record_pid: String = str(building_record.get("province_id", ""))
	if record_pid != province_id:
		result["reason"] = "building_record_mismatch"
		return result

	var building_type: String = str(building_record.get("building_type", ""))

	# 行省 buildings 数组中定位该记录
	var buildings_arr: Array = province_data.get("buildings", []) as Array
	var found_in_province: bool = false
	for b: Variant in buildings_arr:
		if typeof(b) != TYPE_DICTIONARY:
			continue
		var bd: Dictionary = b as Dictionary
		if str(bd.get("tile_key", "")) == tile_key and str(bd.get("building_type", "")) == building_type:
			found_in_province = true
			break
	if not found_in_province:
		result["reason"] = "building_record_mismatch"
		return result

	# Encoding-damaged comment removed.
	var province_owner: String = str(province_data.get("owner", "neutral"))
	if province_owner != LOCAL_PLAYER_OWNER or not _province_player_can_operate(province_id):
		result["reason"] = "not_owner"
		result["owner"] = province_owner
		return result
	result["owner"] = province_owner

	# 不可拆除类型
	if NON_REMOVABLE_BUILDING_TYPES.has(building_type):
		result["reason"] = "protected_building_type"
		result["building_type"] = building_type
		return result

	# Encoding-damaged comment removed.
	var occ_state: Dictionary = _get_province_building_operational_state(province_id, tile_key, building_type)
	if not occ_state.get("active", true):
		result["reason"] = "enemy_unit_occupied"
		result["building_type"] = building_type
		return result

	result["valid"] = true
	result["reason"] = "ok"
	result["building_type"] = building_type
	return result


func _perform_province_building_removal(province_id: String, tile_key: String) -> void:
	# 再次校验
	var validation: Dictionary = _get_province_building_removal_validation(province_id, tile_key)
	if not validation.get("valid", false):
		var reason: String = validation.get("reason", "unknown")
		print("PROVINCE_BUILDING_REMOVE_REJECTED province_id=%s tile_key=%s building_type=%s reason=%s" % [
			province_id, tile_key, validation.get("building_type", ""), reason
		])
		return

	var building_type: String = validation.get("building_type", "")

	# Encoding-damaged comment removed.
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	var buildings_arr: Array = province_data.get("buildings", []) as Array
	var remove_index: int = -1
	for i: int in range(buildings_arr.size()):
		var b: Variant = buildings_arr[i]
		if typeof(b) != TYPE_DICTIONARY:
			continue
		var bd: Dictionary = b as Dictionary
		if str(bd.get("tile_key", "")) == tile_key and str(bd.get("building_type", "")) == building_type:
			remove_index = i
			break
	if remove_index >= 0:
		buildings_arr.remove_at(remove_index)
		province_data["buildings"] = buildings_arr
		province_manager.provinces_by_id[province_id] = province_data

	# 2. 浠?province_building_by_tile_key 鍒犻櫎
	province_building_by_tile_key.erase(tile_key)
	_sync_production_queues_for_province(province_id)

	# Encoding-damaged comment removed.
	_refresh_province_building_markers()

	# 4. 刷新行省信息面板
	_refresh_province_info_panel()

	# Encoding-damaged comment removed.
	_restore_province_build_shortcut()

	# 6. 刷新中心城市城防上限
	_refresh_city_defense_for_province(province_id)

	# Encoding-damaged comment removed.
	_update_gold_label()
	_update_housing_label()

	var removed_income: int = int(_building_income(_building_level_data(building_type, 1)).get("gold", 0))
	print("PROVINCE_BUILDING_REMOVED province_id=%s tile_key=%s building_type=%s refund=0 income_removed=%d terrain_changed=false" % [
		province_id, tile_key, building_type, removed_income
	])


func _create_pillage_button(ui_layer: CanvasLayer) -> void:
	if pillage_button != null and is_instance_valid(pillage_button):
		pillage_button.queue_free()

	var btn: Control = PILLAGE_BUTTON_SCENE.instantiate() as Control
	if btn == null:
		return
	btn.name = "UnitPillageButton"
	btn.visible = false
	btn.set_meta("blocks_tabletop_map_input", true)
	btn.add_to_group("ui_blocks_map")
	ui_layer.add_child(btn)
	pillage_button = btn

	# Encoding-damaged comment removed.
	if btn.has_signal("pillage_requested"):
		btn.pillage_requested.connect(_on_unit_action_button_pressed)

	# 鍒涘缓宸ョ▼甯堜笓灞炴寜閽?
	_create_engineer_action_buttons(ui_layer)


func _create_engineer_action_buttons(ui_layer: CanvasLayer) -> void:
	# Clean up existing buttons
	if engineer_road_button != null and is_instance_valid(engineer_road_button):
		engineer_road_button.queue_free()
	if engineer_repair_button != null and is_instance_valid(engineer_repair_button):
		engineer_repair_button.queue_free()

	# Road build button
	var road_btn: Control = PILLAGE_BUTTON_SCENE.instantiate() as Control
	if road_btn != null:
		road_btn.name = "EngineerRoadButton"
		road_btn.visible = false
		road_btn.set_meta("blocks_tabletop_map_input", true)
		road_btn.add_to_group("ui_blocks_map")
		ui_layer.add_child(road_btn)
		engineer_road_button = road_btn
		if road_btn.has_signal("pillage_requested"):
			road_btn.pillage_requested.connect(_on_engineer_road_pressed)

	# Repair building button
	var repair_btn: Control = PILLAGE_BUTTON_SCENE.instantiate() as Control
	if repair_btn != null:
		repair_btn.name = "EngineerRepairButton"
		repair_btn.visible = false
		repair_btn.set_meta("blocks_tabletop_map_input", true)
		repair_btn.add_to_group("ui_blocks_map")
		ui_layer.add_child(repair_btn)
		engineer_repair_button = repair_btn
		if repair_btn.has_signal("pillage_requested"):
			repair_btn.pillage_requested.connect(_on_engineer_repair_pressed)


func _on_engineer_road_pressed() -> void:
	if selected_unit == null or not is_instance_valid(selected_unit):
		return
	if not selected_unit.is_engineer:
		return
	_hide_engineer_action_buttons()
	var tile_key: String = _tile_key(selected_unit.q, selected_unit.r)
	_perform_engineer_build_road(selected_unit, tile_key)


func _on_engineer_repair_pressed() -> void:
	if selected_unit == null or not is_instance_valid(selected_unit):
		return
	if not selected_unit.is_engineer:
		return
	_hide_engineer_action_buttons()
	var tile_key: String = _tile_key(selected_unit.q, selected_unit.r)
	_perform_engineer_repair_building(selected_unit, tile_key)


func _on_pillage_button_pressed() -> void:
	if selected_unit == null or not is_instance_valid(selected_unit):
		_hide_pillage_button()
		return

	var tile_key: String = _tile_key(selected_unit.q, selected_unit.r)
	var validation: Dictionary = _get_province_building_pillage_validation(selected_unit, tile_key)
	if not validation.get("valid", false):
		print("PROVINCE_BUILDING_PILLAGE_REJECTED province_id=%s tile_key=%s unit_id=%s reason=%s" % [
			validation.get("province_id", ""), tile_key,
			selected_unit.unit_id if selected_unit.unit_id != "" else selected_unit.unit_name,
			validation.get("reason", "unknown")
		])
		_hide_pillage_button()
		return

	_perform_pillage(tile_key, validation)


func _get_province_building_pillage_validation(unit: UnitMarker, tile_key: String) -> Dictionary:
	var result: Dictionary = {
		"valid": false, "reason": "unknown",
		"building_type": "", "building_owner": "",
		"province_id": "", "pillaged": false
	}

	if unit == null or not is_instance_valid(unit):
		result["reason"] = "unit_not_found"
		return result
	if unit.hp <= 0:
		result["reason"] = "unit_not_alive"
		return result

	# Encoding-damaged comment removed.
	if unit.move_points_remaining < 1:
		result["reason"] = "no_move_points"
		return result

	var unit_key: String = _tile_key(unit.q, unit.r)
	if unit_key != tile_key:
		result["reason"] = "unit_tile_mismatch"
		return result

	if not province_building_by_tile_key.has(tile_key):
		result["reason"] = "building_not_found"
		return result
	var bdata: Variant = province_building_by_tile_key.get(tile_key, {})
	if typeof(bdata) != TYPE_DICTIONARY or (bdata as Dictionary).is_empty():
		result["reason"] = "building_not_found"
		return result
	var building_data: Dictionary = bdata as Dictionary
	var building_type: String = str(building_data.get("building_type", ""))
	var province_id: String = str(building_data.get("province_id", ""))
	result["building_type"] = building_type
	result["province_id"] = province_id

	# 只支持行省建筑
	if building_type not in RESOURCE_PROVINCE_BUILDING_TYPES:
		result["reason"] = "unsupported_building_type"
		return result

	# Province ownership check.
	if province_manager == null:
		result["reason"] = "province_not_found"
		return result
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	if province_data.is_empty():
		result["reason"] = "province_not_found"
		return result
	var building_owner: String = str(province_data.get("owner", "neutral"))
	result["building_owner"] = building_owner

	# 涓嶆帬澶哄弸鏂?
	if building_owner == unit.faction:
		result["reason"] = "friendly_building"
		return result

	# Encoding-damaged comment removed.
	var pillaged: bool = bool(building_data.get("pillaged", false))
	result["pillaged"] = pillaged
	if pillaged:
		result["reason"] = "already_pillaged"
		return result

	# Encoding-damaged comment removed.
	if unit.faction == LOCAL_PLAYER_OWNER:
		if province_build_placement_active or wall_attack_mode_city_key != "" or province_defense_attack_source_tile_key != "":
			result["reason"] = "other_action_mode_active"
			return result

	result["valid"] = true
	result["reason"] = "ok"
	return result


func _get_engineer_building_repair_validation(engineer: UnitMarker) -> Dictionary:
	"""Check if an engineer can repair a pillaged province building at their current tile."""
	var result: Dictionary = {
		"valid": false, "reason": "unknown",
		"tile_key": "",
		"province_id": "",
		"building_data": {}
	}

	if engineer == null or not is_instance_valid(engineer):
		result["reason"] = "invalid_engineer"
		return result
	if not engineer.is_engineer:
		result["reason"] = "invalid_engineer"
		return result
	if engineer.hp <= 0:
		result["reason"] = "invalid_engineer"
		return result

	if engineer.move_points_remaining < 1:
		result["reason"] = "no_action_points"
		return result

	var tile_key: String = _tile_key(engineer.q, engineer.r)
	result["tile_key"] = tile_key

	# 当前格必须有行省建筑
	if not province_building_by_tile_key.has(tile_key):
		result["reason"] = "no_building"
		return result
	var bdata: Variant = province_building_by_tile_key.get(tile_key, {})
	if typeof(bdata) != TYPE_DICTIONARY or (bdata as Dictionary).is_empty():
		result["reason"] = "no_building"
		return result
	var building_data: Dictionary = bdata as Dictionary
	var province_id: String = str(building_data.get("province_id", ""))
	var building_type: String = str(building_data.get("building_type", ""))
	result["province_id"] = province_id
	result["building_data"] = building_data

	# Province ownership check.
	if province_manager == null:
		result["reason"] = "no_building"
		return result
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	if province_data.is_empty():
		result["reason"] = "no_building"
		return result

	# 建筑阵营与工程师阵营相同（己方建筑）
	var building_owner: String = str(province_data.get("owner", "neutral"))
	if building_owner != engineer.faction:
		result["reason"] = "enemy_building"
		return result

	# 建筑必须已被掠夺
	var pillaged: bool = bool(building_data.get("pillaged", false))
	if not pillaged:
		result["reason"] = "not_pillaged"
		return result

	# Encoding-damaged comment removed.
	if unit_lookup.has(tile_key):
		var unit_val: Variant = unit_lookup.get(tile_key, null)
		if unit_val != null and unit_val is UnitMarker and is_instance_valid(unit_val):
			var occupying_unit: UnitMarker = unit_val as UnitMarker
			if occupying_unit.hp > 0 and occupying_unit.faction != engineer.faction:
				result["reason"] = "enemy_occupied"
				return result

	# Encoding-damaged comment removed.
	if engineer_lookup.has(tile_key):
		var eng_val: Variant = engineer_lookup.get(tile_key, null)
		if eng_val != null and eng_val is UnitMarker and is_instance_valid(eng_val):
			var occupying_eng: UnitMarker = eng_val as UnitMarker
			if occupying_eng.hp > 0 and occupying_eng.faction != engineer.faction:
				result["reason"] = "enemy_occupied"
				return result

	# Encoding-damaged comment removed.
	if engineer.faction == LOCAL_PLAYER_OWNER:
		if province_build_placement_active or wall_attack_mode_city_key != "" or province_defense_attack_source_tile_key != "":
			result["reason"] = "incompatible_mode"
			return result

	result["valid"] = true
	result["reason"] = "ok"
	return result


func _apply_province_building_pillage_reward(building_type: String, pillager: UnitMarker, pillager_faction: String) -> Dictionary:
	var result: Dictionary = {
		"resources": _empty_resource_dict(),
		"heal_requested": 0,
		"heal_applied": 0
	}

	if building_type == "farm":
		var heal_hp: int = 30
		var level_data: Dictionary = _building_level_data("farm", 1)
		var reward_value: Variant = level_data.get("pillage_reward", {})
		if typeof(reward_value) == TYPE_DICTIONARY:
			heal_hp = int((reward_value as Dictionary).get("heal_hp", heal_hp))
		result["heal_requested"] = heal_hp
		if pillager != null and is_instance_valid(pillager) and pillager.max_hp > 0:
			var old_hp: int = pillager.hp
			pillager.hp = mini(pillager.max_hp, pillager.hp + heal_hp)
			result["heal_applied"] = pillager.hp - old_hp
			pillager.queue_redraw()
		return result

	var resource_gain: Dictionary = {"gold": 30, "iron": 10, "horse": 0, "crystal": 0, "science": 0, "saltpeter": 0}
	if building_type == "province_marketplace":
		resource_gain = {"gold": 60, "iron": 0, "horse": 0, "crystal": 0, "science": 0, "saltpeter": 0}
	elif building_type == "pasture":
		resource_gain = {"gold": 20, "iron": 0, "horse": 30, "crystal": 0, "science": 0, "saltpeter": 0}
	elif building_type == "iron_mine":
		resource_gain = {"gold": 20, "iron": 25, "horse": 0, "crystal": 0, "science": 0, "saltpeter": 0}
	elif building_type == "academy":
		resource_gain = {"gold": 20, "iron": 0, "horse": 0, "crystal": 0, "science": 20, "saltpeter": 0}
	elif building_type == "crystal_mine":
		resource_gain = {"gold": 20, "iron": 0, "horse": 0, "crystal": 20, "science": 0, "saltpeter": 0}
	elif building_type == "saltpeter_mine":
		resource_gain = {"gold": 20, "iron": 0, "horse": 0, "crystal": 0, "science": 0, "saltpeter": 15}
	elif building_type == "barracks":
		resource_gain = {"gold": 50, "iron": 5, "horse": 0, "crystal": 5, "science": 0, "saltpeter": 0}
	elif building_type == "province_stable":
		resource_gain = {"gold": 30, "iron": 5, "horse": 6, "crystal": 0, "science": 0, "saltpeter": 0}
	elif building_type == "workshop":
		resource_gain = {"gold": 23, "iron": 7, "horse": 0, "crystal": 0, "science": 0, "saltpeter": 0}
	_add_resources_to_faction(pillager_faction, resource_gain)
	result["resources"] = resource_gain
	return result


func _perform_pillage(tile_key: String, validation: Dictionary) -> void:
	var province_id: String = validation.get("province_id", "")
	var building_type: String = validation.get("building_type", "")
	var pillager_faction: String = selected_unit.faction if selected_unit != null and is_instance_valid(selected_unit) else LOCAL_PLAYER_OWNER
	var unit_id: String = selected_unit.unit_id if selected_unit != null and is_instance_valid(selected_unit) and selected_unit.unit_id != "" else (selected_unit.unit_name if selected_unit != null else "unknown")

	# Encoding-damaged comment removed.
	var bdata: Variant = province_building_by_tile_key.get(tile_key, {})
	if typeof(bdata) == TYPE_DICTIONARY:
		var building_data: Dictionary = bdata as Dictionary
		building_data["pillaged"] = true
		building_data["pillaged_by"] = pillager_faction
		province_building_by_tile_key[tile_key] = building_data
	_sync_production_queues_for_province(province_id)

	var reward_result: Dictionary = _apply_province_building_pillage_reward(building_type, selected_unit, pillager_faction)
	_update_gold_label()
	_update_housing_label()

	# Encoding-damaged comment removed.
	selected_unit.move_points_remaining = 0
	selected_unit.moved = true
	selected_unit.has_attacked = false

	# 4. 清除撤回移动记录
	last_move_undo = {}

	# Encoding-damaged comment removed.
	_refresh_province_building_markers()

	# 6. 刷新行省信息面板
	_refresh_province_info_panel()

	# 6b. 刷新中心城市城防上限
	_refresh_city_defense_for_province(province_id)

	# 7. Refresh action buttons.
	_hide_pillage_button()

	# 8. 刷新单位信息面板
	_update_unit_info_panel(selected_unit)

	# 9. 鏃ュ織
	print("PROVINCE_BUILDING_PILLAGED province_id=%s tile_key=%s building_type=%s building_owner=%s pillager_faction=%s pillager_unit_id=%s resources=%s heal_requested=%d heal_applied=%d pillaged=true" % [
		province_id, tile_key, building_type,
		validation.get("building_owner", ""),
		pillager_faction, unit_id,
		str(reward_result.get("resources", {})),
		int(reward_result.get("heal_requested", 0)),
		int(reward_result.get("heal_applied", 0))
	])


func _can_build_road_at(unit: UnitMarker, tile_key: String) -> Dictionary:
	"""Check if an engineer can build a road at the given tile."""
	var result: Dictionary = {"valid": false, "reason": "unknown"}
	if unit == null or not is_instance_valid(unit):
		result["reason"] = "unit_not_found"
		return result
	if not unit.is_engineer:
		result["reason"] = "not_engineer"
		return result
	if unit.move_points_remaining < 1:
		result["reason"] = "no_move_points"
		return result
	if unit.road_build_charges_remaining < 1:
		result["reason"] = "no_charges"
		return result
	if not tile_lookup.has(tile_key):
		result["reason"] = "tile_not_found"
		return result
	if bool(road_lookup.get(tile_key, false)):
		result["reason"] = "already_has_road"
		return result
	var terrain: String = String(tile_lookup.get(tile_key, ""))
	var terrain_value: Variant = terrain_config.get(terrain, {})
	if typeof(terrain_value) == TYPE_DICTIONARY:
		var td: Dictionary = terrain_value as Dictionary
		if not bool(td.get("land_passable", false)):
			result["reason"] = "terrain_impassable"
			return result
	result["valid"] = true
	result["reason"] = "ok"
	return result


func _remove_exhausted_engineer(engineer: UnitMarker) -> void:
	"""Safely remove an engineer that has exhausted all road build charges."""
	if engineer == null or not is_instance_valid(engineer):
		return

	var tile_key: String = _tile_key(engineer.q, engineer.r)

	# 1. Clean up engineer_lookup (only if this exact engineer is at that key)
	if engineer_lookup.get(tile_key) == engineer:
		engineer_lookup.erase(tile_key)

	# 2. Clear selection if this engineer is currently selected
	if selected_unit == engineer:
		_clear_selection(true)
		_hide_pillage_button()
		selected_unit = null

	# 3. Clear undo move data if it references this engineer
	if not last_move_undo.is_empty():
		var undo_unit: Variant = last_move_undo.get("unit", null)
		if undo_unit == engineer:
			last_move_undo = {}
			_update_undo_button()

	# 4. Refresh dual-slot layout at the tile (in case combat unit is present)
	_refresh_tile_unit_layout(tile_key)

	# 5. Remove the node
	engineer.queue_free()


func _perform_engineer_build_road(engineer: UnitMarker, tile_key: String) -> bool:
	"""Engineer builds a road at the given tile. Returns true on success."""
	if engineer == null or not is_instance_valid(engineer):
		return false

	var charges_before: int = engineer.road_build_charges_remaining
	var move_points_before: int = engineer.move_points_remaining
	var road_before: bool = bool(road_lookup.get(tile_key, false))

	# 1. 楠岃瘉
	var validation: Dictionary = _can_build_road_at(engineer, tile_key)
	if not bool(validation.get("valid", false)):
		print("ENGINEER_ROAD_RESULT handler_received=true mode=BUILD_ROAD tile_key=%s validation_valid=false reason=%s road_before=%s charges_before=%d move_points_before=%d" % [
			tile_key, validation.get("reason", "unknown"),
			str(road_before), charges_before, move_points_before
		])
		return false

	# Encoding-damaged comment removed.
	engineer.play_engineer_construct()

	# 2. 执行施工
	road_lookup[tile_key] = true
	engineer.road_build_charges_remaining = maxi(charges_before - 1, 0)

	# 3. 视觉刷新
	if tile_nodes.has(tile_key):
		var tile: HexTile = tile_nodes[tile_key] as HexTile
		if tile != null:
			tile.set_road_data(true, _road_neighbor_directions(tile.q, tile.r))
	_update_road_visuals()

	# Encoding-damaged comment removed.
	var charges_now: int = engineer.road_build_charges_remaining
	if charges_before > 0 and charges_now == 0:
		print("ENGINEER_ROAD_EXHAUSTED tile_key=%s unit=%s charges=%d" % [
			tile_key, engineer.unit_name, charges_now
		])
		_remove_exhausted_engineer(engineer)
		return true

	# Encoding-damaged comment removed.
	_finish_engineer_action(engineer)

	# 6. 璇婃柇鏃ュ織
	var road_after: bool = bool(road_lookup.get(tile_key, false))
	print("ENGINEER_ROAD_RESULT handler_received=true mode=BUILD_ROAD tile_key=%s validation_valid=true road_before=%s road_after=%s charges_before=%d charges_after=%d move_points_before=%d move_points_after=0 moved_after=true undo_cleared=true" % [
		tile_key, str(road_before), str(road_after),
		charges_before, charges_now,
		move_points_before
	])
	print("ROAD_BUILT tile=%s unit=%s charges_remaining=%d" % [
		tile_key, engineer.unit_name, charges_now
	])

	# Encoding-damaged comment removed.
	_refresh_engineer_action_buttons()

	return true


func _finish_engineer_action(engineer: UnitMarker) -> void:
	"""End engineer's turn: zero move points, clear undo, hide action button."""
	if engineer == null or not is_instance_valid(engineer):
		return
	engineer.move_points_remaining = 0
	engineer.moved = true
	last_move_undo = {}
	_hide_pillage_button()
	_update_unit_info_panel(engineer)


func _perform_engineer_repair_building(engineer: UnitMarker, tile_key: String) -> bool:
	"""Engineer repairs a pillaged province building. Returns true on success."""
	if engineer == null or not is_instance_valid(engineer):
		return false

	var charges_before: int = engineer.road_build_charges_remaining
	var move_points_before: int = engineer.move_points_remaining
	var city_defense_before: int = 0
	var validation: Dictionary = _get_engineer_building_repair_validation(engineer)
	if not bool(validation.get("valid", false)):
		print("ENGINEER_REPAIR_RESULT handler_received=true mode=REPAIR_BUILDING tile_key=%s validation_valid=false reason=%s charges_before=%d move_points_before=%d" % [
			tile_key, validation.get("reason", "unknown"),
			charges_before, move_points_before
		])
		return false

	# Encoding-damaged comment removed.
	engineer.play_engineer_construct()

	var building_data: Dictionary = validation.get("building_data", {}) as Dictionary
	var province_id: String = str(building_data.get("province_id", ""))
	var building_type: String = str(building_data.get("building_type", ""))
	var pillaged_before: bool = bool(building_data.get("pillaged", false))

	# Encoding-damaged comment removed.
	var province_data: Dictionary = {}
	if province_manager != null and province_id != "":
		province_data = province_manager.get_province_by_id(province_id)
	var same_reference: bool = false
	var province_array_record_found: bool = false
	if not province_data.is_empty():
		var build_arr: Array = province_data.get("buildings", []) as Array
		for b: Variant in build_arr:
			if typeof(b) != TYPE_DICTIONARY:
				continue
			var bd: Dictionary = b as Dictionary
			if str(bd.get("tile_key", "")) == tile_key:
				province_array_record_found = true
				same_reference = (bd == building_data)
				break
	print("ENGINEER_REPAIR_RECORD_AUDIT tile_key=%s province_id=%s tile_record_found=true province_array_record_found=%s same_reference=%s pillaged_before=%s" % [
		tile_key, province_id,
		str(province_array_record_found), str(same_reference),
		str(pillaged_before)
	])

	# 1. 设置权威建筑记录
	building_data["pillaged"] = false

	# 2. 如果行省数组中有单独记录（旧存档格式），同步更新
	if not province_data.is_empty() and not same_reference:
		var build_arr: Array = province_data.get("buildings", []) as Array
		for i: int in build_arr.size():
			var b: Variant = build_arr[i]
			if typeof(b) != TYPE_DICTIONARY:
				continue
			var bd: Dictionary = b as Dictionary
			if str(bd.get("tile_key", "")) == tile_key:
				bd["pillaged"] = false
				build_arr[i] = bd
				break
		province_data["buildings"] = build_arr
		if province_manager != null:
			province_manager.provinces_by_id[province_id] = province_data
	_sync_production_queues_for_province(province_id)

	# Encoding-damaged comment removed.
	_refresh_province_building_markers()

	# 4. 刷新行省信息面板
	_refresh_province_info_panel()
	_update_housing_label()

	# 5. 刷新行省建筑操作面板（如果可见）
	_refresh_province_info_if_needed_for_tile(tile_key)

	# 6. 刷新中心城市城防上限
	_refresh_city_defense_for_province(province_id)

	# Encoding-damaged comment removed.
	var city_key: String = str(province_data.get("city_key", ""))
	var city_defense_after: int = 0
	if city_key != "" and city_lookup.has(city_key):
		var cv: Variant = city_lookup.get(city_key, {})
		if typeof(cv) == TYPE_DICTIONARY:
			var cd: Dictionary = cv as Dictionary
			city_defense_before = int(cd.get("defense_max_hp", 0))
			_update_city_panel(cd)
			city_defense_after = int(cd.get("defense_max_hp", 0))

	# 8. 结束工程师本回合行动
	_finish_engineer_action(engineer)

	# 9. 璇婃柇鏃ュ織
	print("ENGINEER_REPAIR_RESULT handler_received=true mode=REPAIR_BUILDING tile_key=%s province_id=%s building_type=%s pillaged_before=%s pillaged_after=false charges_before=%d charges_after=%d move_points_before=%d move_points_after=0 undo_cleared=true city_defense_before=%d city_defense_after=%d" % [
		tile_key, province_id, building_type,
		str(pillaged_before),
		charges_before, engineer.road_build_charges_remaining,
		move_points_before, city_defense_before, city_defense_after
	])

	# Encoding-damaged comment removed.
	_refresh_engineer_action_buttons()

	return true


func _update_pillage_button_position() -> void:
	if pillage_button == null or not is_instance_valid(pillage_button):
		return
	if selected_unit == null or not is_instance_valid(selected_unit):
		_hide_pillage_button()
		return

	var tile_key: String = _tile_key(selected_unit.q, selected_unit.r)
	var cam := get_node_or_null("../MapCamera") as Camera2D
	var unit_screen_pos: Vector2 = selected_unit.global_position
	if cam != null:
		unit_screen_pos = cam.get_canvas_transform() * unit_screen_pos

	if selected_unit.is_engineer:
		# Handle engineer-specific buttons independently
		_update_engineer_buttons(unit_screen_pos, tile_key)
		# Hide pillage button for engineers
		pillage_button.visible = false
		return

	# Normal pillage check (non-engineer)
	_unit_action_button_mode = UNIT_ACTION_PILLAGE
	unit_action_button_tile_key = tile_key
	pillage_button.set_road_build_mode(false)
	_hide_engineer_buttons()

	var button_size: Vector2 = pillage_button.size
	var button_pos: Vector2 = Vector2(
		unit_screen_pos.x - button_size.x * 0.5 - 8.0,
		unit_screen_pos.y + 16.0
	)
	var validation: Dictionary = _get_province_building_pillage_validation(selected_unit, tile_key)

	# 杈撳嚭涓€娆℃€ц瘖鏂?
	var lookup_unit: Variant = unit_lookup.get(tile_key, null)
	var has_building: bool = province_building_by_tile_key.has(tile_key)
	var btype: String = ""
	var bowner: String = ""
	var pillaged: bool = false
	if has_building:
		var bd: Variant = province_building_by_tile_key.get(tile_key, {})
		if typeof(bd) == TYPE_DICTIONARY:
			btype = str((bd as Dictionary).get("building_type", ""))
			var pid: String = str((bd as Dictionary).get("province_id", ""))
			if province_manager != null:
				var pd: Dictionary = province_manager.get_province_by_id(pid)
				if not pd.is_empty():
					bowner = str(pd.get("owner", ""))
			pillaged = bool((bd as Dictionary).get("pillaged", false))
	print("PILLAGE_BUTTON_CHECK unit_id=%s faction=%s tile=%s lookup_match=%s has_building=%s type=%s owner=%s pillaged=%s other_mode=%s valid=%s reason=%s exists=%s" % [
		selected_unit.unit_id if selected_unit.unit_id != "" else selected_unit.unit_name,
		selected_unit.faction,
		tile_key,
		str(lookup_unit != null and is_instance_valid(lookup_unit)),
		str(has_building), btype, bowner, str(pillaged),
		str(province_build_placement_active or wall_attack_mode_city_key != "" or province_defense_attack_source_tile_key != ""),
		str(validation.get("valid", false)),
		validation.get("reason", ""),
		str(pillage_button != null and is_instance_valid(pillage_button))
	])

	if not validation.get("valid", false):
		_hide_pillage_button()
		return

	pillage_button.show_at(button_pos + button_size * 0.5)

	# 杈撳嚭浣嶇疆璇婃柇
	print("PILLAGE_BUTTON_POSITION unit_world=%.1f,%.1f unit_screen=%.1f,%.1f button=%.1f,%.1f" % [
		selected_unit.global_position.x, selected_unit.global_position.y,
		unit_screen_pos.x, unit_screen_pos.y,
	button_pos.x, button_pos.y
	])


func _update_engineer_buttons(unit_screen_pos: Vector2, tile_key: String) -> void:
	if engineer_road_button == null or not is_instance_valid(engineer_road_button):
		return
	if engineer_repair_button == null or not is_instance_valid(engineer_repair_button):
		return

	var button_size: Vector2 = engineer_road_button.size

	# Road button: upper-left of unit
	var road_pos: Vector2 = Vector2(
		unit_screen_pos.x + ENGINEER_ROAD_BUTTON_OFFSET.x,
		unit_screen_pos.y + ENGINEER_ROAD_BUTTON_OFFSET.y
	)
	# Repair button: upper-right of unit
	var repair_pos: Vector2 = Vector2(
		unit_screen_pos.x + ENGINEER_REPAIR_BUTTON_OFFSET.x,
		unit_screen_pos.y + ENGINEER_REPAIR_BUTTON_OFFSET.y
	)

	# Independent checks for each button
	var road_valid: Dictionary = _can_build_road_at(selected_unit, tile_key)
	var repair_valid: Dictionary = _get_engineer_building_repair_validation(selected_unit)

	# Update road button
	if road_valid.get("valid", false):
		engineer_road_button.set_road_build_mode(true)
		engineer_road_button.show_at(road_pos + button_size * 0.5)
	else:
		engineer_road_button.visible = false

	# Update repair button
	if repair_valid.get("valid", false):
		engineer_repair_button.set_repair_build_mode(true)
		engineer_repair_button.show_at(repair_pos + button_size * 0.5)
	else:
		engineer_repair_button.visible = false


func _hide_engineer_buttons() -> void:
	if engineer_road_button != null and is_instance_valid(engineer_road_button):
		if engineer_road_button.has_method("hide_button"):
			engineer_road_button.hide_button()
		else:
			engineer_road_button.visible = false
	if engineer_repair_button != null and is_instance_valid(engineer_repair_button):
		if engineer_repair_button.has_method("hide_button"):
			engineer_repair_button.hide_button()
		else:
			engineer_repair_button.visible = false


func _hide_engineer_action_buttons() -> void:
	"""Hide both engineer action buttons without affecting selection state."""
	_hide_engineer_buttons()


func _engineer_screen_position(engineer: UnitMarker) -> Vector2:
	"""Convert engineer's visual center (tile center + _visual_offset) to screen coordinates.
	This correctly accounts for Camera2D zoom/drag, parent transforms, and dual-slot offset."""
	if engineer == null or not is_instance_valid(engineer):
		return Vector2.ZERO
	# The engineer lives in the map SubViewport while the button lives in the
	# full-screen FloatingTooltipRoot. Reuse the same map-canvas -> screen
	# projection as ScreenFacingUnitLayer, then convert to that root's local
	# coordinates. Mixing these spaces caused lower-right button drift.
	# Do not statically reference TabletopViewPrototype here.  That scene
	# preloads GameWorld2D, which owns HexGrid; the type reference would make
	# Godot re-enter the still-loading PackedScene and report it as Busy.
	var tabletop: Node = get_tree().current_scene
	var floating_tooltip_root := tabletop.get("floating_tooltip_root") as Control if tabletop != null else null
	if tabletop != null and floating_tooltip_root != null and is_instance_valid(floating_tooltip_root):
		var world_position := engineer.global_position + engineer._visual_offset
		var map_canvas_position: Vector2 = tabletop.call("map_world_to_viewport_pixel", world_position)
		var projection: Dictionary = tabletop.call("project_map_canvas_to_screen", map_canvas_position) as Dictionary
		if bool(projection.get("valid", true)):
			var screen_position: Vector2 = projection.get("screen_position", Vector2.ZERO)
			return floating_tooltip_root.get_global_transform_with_canvas().affine_inverse() * screen_position
	# Legacy fallback for non-tabletop previews.
	return engineer.get_global_transform_with_canvas() * engineer._visual_offset


func _update_engineer_action_button_positions(engineer: UnitMarker) -> void:
	"""Position engineer action buttons relative to the engineer's visual screen position."""
	if engineer == null or not is_instance_valid(engineer):
		return
	if engineer_road_button == null or not is_instance_valid(engineer_road_button):
		return
	if engineer_repair_button == null or not is_instance_valid(engineer_repair_button):
		return

	var eng_screen_pos: Vector2 = _engineer_screen_position(engineer)
	var button_size: Vector2 = engineer_road_button.size

	# Road button: upper-left
	var road_pos: Vector2 = eng_screen_pos + ENGINEER_ROAD_BUTTON_OFFSET
	if engineer_road_button.visible:
		engineer_road_button.show_at(road_pos + button_size * 0.5)

	# Repair button: upper-right
	var repair_pos: Vector2 = eng_screen_pos + ENGINEER_REPAIR_BUTTON_OFFSET
	if engineer_repair_button.visible:
		engineer_repair_button.show_at(repair_pos + button_size * 0.5)


func _refresh_engineer_action_buttons() -> void:
	"""Evaluate current selection and show/hide engineer action buttons accordingly.
	Hides both first, then conditionally shows each based on validation."""
	_hide_engineer_action_buttons()

	if selected_unit == null or not is_instance_valid(selected_unit):
		return
	if not selected_unit.is_engineer:
		return
	if is_unit_move_animating:
		return
	if _unit_action_button_mode != UNIT_ACTION_NONE:
		return

	var engineer: UnitMarker = selected_unit
	var tile_key: String = _tile_key(engineer.q, engineer.r)
	if tile_key == "":
		return

	var eng_screen_pos: Vector2 = _engineer_screen_position(engineer)
	var button_size: Vector2 = engineer_road_button.size if engineer_road_button != null and is_instance_valid(engineer_road_button) else Vector2(36, 36)

	# Road button
	if engineer_road_button != null and is_instance_valid(engineer_road_button):
		var road_valid: Dictionary = _can_build_road_at(engineer, tile_key)
		if road_valid.get("valid", false):
			var road_pos: Vector2 = eng_screen_pos + ENGINEER_ROAD_BUTTON_OFFSET
			engineer_road_button.set_road_build_mode(true)
			engineer_road_button.show_at(road_pos + button_size * 0.5)
		else:
			engineer_road_button.visible = false

	# Repair button
	if engineer_repair_button != null and is_instance_valid(engineer_repair_button):
		var repair_valid: Dictionary = _get_engineer_building_repair_validation(engineer)
		if repair_valid.get("valid", false):
			var repair_pos: Vector2 = eng_screen_pos + ENGINEER_REPAIR_BUTTON_OFFSET
			engineer_repair_button.set_repair_build_mode(true)
			engineer_repair_button.show_at(repair_pos + button_size * 0.5)
		else:
			engineer_repair_button.visible = false


func _update_engineer_button_positions_on_drag_zoom() -> void:
	"""Called every frame from _process to keep buttons positioned correctly
	during camera drag and zoom. Only acts when at least one button is visible."""
	if engineer_road_button == null or engineer_repair_button == null:
		return
	if not is_instance_valid(engineer_road_button) or not is_instance_valid(engineer_repair_button):
		return
	if selected_unit == null or not is_instance_valid(selected_unit):
		return
	if not selected_unit.is_engineer:
		return

	# Only update positions, don't re-validate (validation is event-driven)
	var road_visible: bool = engineer_road_button.visible
	var repair_visible: bool = engineer_repair_button.visible
	if not road_visible and not repair_visible:
		return

	var eng_screen_pos: Vector2 = _engineer_screen_position(selected_unit)
	if road_visible:
		var road_pos: Vector2 = eng_screen_pos + ENGINEER_ROAD_BUTTON_OFFSET
		engineer_road_button.show_at(road_pos + engineer_road_button.size * 0.5)
	if repair_visible:
		var repair_pos: Vector2 = eng_screen_pos + ENGINEER_REPAIR_BUTTON_OFFSET
		engineer_repair_button.show_at(repair_pos + engineer_repair_button.size * 0.5)


func _on_unit_action_button_pressed() -> void:
	if selected_unit == null or not is_instance_valid(selected_unit):
		return

	var current_tile_key: String = _tile_key(
		selected_unit.q,
		selected_unit.r
	)

	match _unit_action_button_mode:
		UNIT_ACTION_REPAIR_BUILDING:
			var v: Dictionary = _get_engineer_building_repair_validation(selected_unit)
			print("ENGINEER_REPAIR_BUTTON_AUDIT button_pressed_received=true button_visible=true button_mode=REPAIR_BUILDING selected_unit_id=%s selected_is_engineer=true selected_tile_key=%s stored_action_tile_key=%s validation_valid=%s validation_reason=%s charges_before=%d move_points_before=%d" % [
				selected_unit.unit_id if selected_unit.unit_id != "" else selected_unit.unit_name,
				current_tile_key, unit_action_button_tile_key,
				str(v.get("valid", false)), v.get("reason", "unknown"),
				selected_unit.road_build_charges_remaining,
				selected_unit.move_points_remaining
			])
			_perform_engineer_repair_building(
				selected_unit,
				current_tile_key
			)

		UNIT_ACTION_BUILD_ROAD:
			var road_before: bool = bool(road_lookup.get(current_tile_key, false))
			var charges_before: int = selected_unit.road_build_charges_remaining
			var move_points_before: int = selected_unit.move_points_remaining
			var v_road: Dictionary = _can_build_road_at(selected_unit, current_tile_key)
			print("ENGINEER_ROAD_BUTTON_AUDIT button_pressed_received=true button_visible=true button_mode=BUILD_ROAD selected_unit_id=%s selected_is_engineer=true selected_tile_key=%s stored_action_tile_key=%s validation_valid=%s validation_reason=%s road_before=%s charges_before=%d move_points_before=%d" % [
				selected_unit.unit_id if selected_unit.unit_id != "" else selected_unit.unit_name,
				current_tile_key, unit_action_button_tile_key,
				str(v_road.get("valid", false)), v_road.get("reason", "unknown"),
				str(road_before), charges_before, move_points_before
			])
			_perform_engineer_build_road(
				selected_unit,
				current_tile_key
			)

		UNIT_ACTION_PILLAGE:
			_on_pillage_button_pressed()

		_:
			return


func _hide_pillage_button() -> void:
	_unit_action_button_mode = UNIT_ACTION_NONE
	unit_action_button_tile_key = ""
	if pillage_button != null and is_instance_valid(pillage_button):
		if pillage_button.has_method("hide_button"):
			pillage_button.hide_button()
	_hide_engineer_buttons()


func _create_city_panel(ui_layer: CanvasLayer, viewport_size: Vector2) -> void:
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "CityPanel"
	panel.visible = false
	panel.size = Vector2(320.0, 620.0)
	panel.custom_minimum_size = Vector2.ZERO
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.clip_contents = true
	panel.z_index = 1200
	panel.add_to_group("ui_blocks_map")
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color.html("#16191D")
	panel_style.border_color = Color(0.80, 0.80, 0.76, 0.35)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", panel_style)
	ui_layer.add_child(panel)
	city_panel = panel

	var margin: MarginContainer = MarginContainer.new()
	margin.name = "CityPanelMargin"
	margin.mouse_filter = Control.MOUSE_FILTER_STOP
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.custom_minimum_size = Vector2.ZERO
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var root: VBoxContainer = VBoxContainer.new()
	root.name = "CityPanelSections"
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_theme_constant_override("separation", 8)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.custom_minimum_size = Vector2.ZERO
	margin.add_child(root)
	city_panel_root = root

	var info_root: VBoxContainer = _make_city_section(root, "ResourceSection", "\u57ce\u5e02\u6982\u51b5", 1.0, 0) as VBoxContainer

	city_name_label = _make_city_panel_label(18)

	city_owner_label = _make_city_panel_label(13)
	info_root.add_child(city_owner_label)
	city_command_authority_label = _make_city_panel_label(12)
	info_root.add_child(city_command_authority_label)
	city_capital_label = _make_city_panel_label(13)
	info_root.add_child(city_capital_label)
	city_level_label = _make_city_panel_label(13)
	info_root.add_child(city_level_label)
	city_building_slots_label = _make_city_panel_label(13)
	info_root.add_child(city_building_slots_label)
	city_building_max_level_label = _make_city_panel_label(13)
	info_root.add_child(city_building_max_level_label)
	city_level_limit_label = _make_city_panel_label(12)
	info_root.add_child(city_level_limit_label)
	city_income_label = _make_city_panel_label(13)
	info_root.add_child(city_income_label)
	city_housing_label = _make_city_panel_label(13)
	info_root.add_child(city_housing_label)
	city_defense_hp_label = _make_city_panel_label(13)
	info_root.add_child(city_defense_hp_label)
	city_defense_level_label = _make_city_panel_label(13)
	city_defense_level_label.visible = false
	info_root.add_child(city_defense_level_label)
	city_status_label = _make_city_panel_label(13)
	info_root.add_child(city_status_label)
	city_garrison_label = _make_city_panel_label(13)
	info_root.add_child(city_garrison_label)
	city_garrison_reduction_label = _make_city_panel_label(13)
	info_root.add_child(city_garrison_reduction_label)
	city_garrison_heal_label = _make_city_panel_label(13)
	info_root.add_child(city_garrison_heal_label)
	city_garrison_protection_label = _make_city_panel_label(13)
	info_root.add_child(city_garrison_protection_label)
	city_production_label = _make_city_panel_label(13)
	info_root.add_child(city_production_label)
	city_production_remaining_label = _make_city_panel_label(13)
	info_root.add_child(city_production_remaining_label)
	city_pending_label = _make_city_panel_label(13)
	info_root.add_child(city_pending_label)
	city_pending_hint_label = _make_city_panel_label(12)
	info_root.add_child(city_pending_hint_label)

	city_building_grid = _make_city_section(root, "BuildingsSubPanel", "\u57ce\u5185\u5efa\u7b51", 1.0, 2) as GridContainer
	city_building_grid.mouse_filter = Control.MOUSE_FILTER_STOP
	city_building_grid.columns = 2
	city_building_grid.add_theme_constant_override("h_separation", 6)
	city_building_grid.add_theme_constant_override("v_separation", 6)

	city_production_list = _make_city_section(root, "ProductionSection", "\u5236\u9020\u5355\u4f4d", 2.0, 1) as VBoxContainer
	city_production_list.mouse_filter = Control.MOUSE_FILTER_STOP
	city_production_list.add_theme_constant_override("separation", 5)


func _make_city_section(parent: VBoxContainer, section_name: String, title: String, stretch_ratio: float, content_type: int) -> Control:
	var section: PanelContainer = PanelContainer.new()
	section.name = section_name
	section.mouse_filter = Control.MOUSE_FILTER_STOP
	section.size_flags_vertical = Control.SIZE_EXPAND_FILL
	section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	section.size_flags_stretch_ratio = stretch_ratio
	var section_style: StyleBoxFlat = StyleBoxFlat.new()
	section_style.bg_color = Color(0.09, 0.10, 0.12, 1.0)
	section_style.border_color = Color(0.80, 0.80, 0.76, 0.24)
	section_style.set_border_width_all(1)
	section_style.set_corner_radius_all(5)
	section.add_theme_stylebox_override("panel", section_style)
	parent.add_child(section)

	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_STOP
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.custom_minimum_size = Vector2.ZERO
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 7)
	section.add_child(margin)

	var section_root: VBoxContainer = VBoxContainer.new()
	section_root.mouse_filter = Control.MOUSE_FILTER_STOP
	section_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	section_root.custom_minimum_size = Vector2.ZERO
	section_root.add_theme_constant_override("separation", 5)
	margin.add_child(section_root)

	var title_label: Label = _make_city_panel_label(13)
	title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	title_label.text = title
	if section_name == "ResourceSection":
		var title_row: HBoxContainer = HBoxContainer.new()
		title_row.mouse_filter = Control.MOUSE_FILTER_STOP
		section_root.add_child(title_row)
		city_info_title_label = title_label
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_label.add_theme_font_size_override("font_size", 15)
		title_label.add_theme_constant_override("outline_size", 1)
		title_label.add_theme_color_override("font_outline_color", Color(1.0, 1.0, 1.0, 0.25))
		title_row.add_child(title_label)
		var upgrade_button: Button = Button.new()
		upgrade_button.text = "\u5347\u7ea7"
		upgrade_button.custom_minimum_size = Vector2(52.0, 24.0)
		upgrade_button.focus_mode = Control.FOCUS_NONE
		upgrade_button.add_theme_font_size_override("font_size", 13)
		upgrade_button.pressed.connect(_on_city_upgrade_pressed)
		title_row.add_child(upgrade_button)
		city_upgrade_button = upgrade_button
		var close_button: Button = Button.new()
		close_button.text = "\u00d7"
		close_button.custom_minimum_size = Vector2(24.0, 24.0)
		close_button.focus_mode = Control.FOCUS_NONE
		close_button.add_theme_font_size_override("font_size", 18)
		close_button.pressed.connect(_on_city_panel_close_pressed)
		title_row.add_child(close_button)
	elif section_name == "BuildingsSubPanel":
		city_building_title_label = title_label
		section_root.add_child(title_label)
	else:
		section_root.add_child(title_label)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "%sScroll" % section_name
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	section_root.add_child(scroll)

	var content: Control = null
	if content_type == 2:
		var grid: GridContainer = GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content = grid
	else:
		var box: VBoxContainer = VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content = box
	content.name = "%sContent" % section_name
	content.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.add_child(content)
	return content


func _make_city_panel_label(font_size: int) -> Label:
	var label: Label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _apply_city_panel_border(is_capital: bool) -> void:
	if city_panel == null:
		return

	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color.html("#16191D")
	if is_capital:
		panel_style.border_color = Color(1.0, 0.72, 0.18, 1.0)
		panel_style.set_border_width_all(3)
	else:
		panel_style.border_color = Color(0.80, 0.80, 0.76, 0.35)
		panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(6)
	city_panel.add_theme_stylebox_override("panel", panel_style)


func _create_pause_overlay(ui_layer: CanvasLayer, viewport_size: Vector2) -> void:
	var overlay: Control = Control.new()
	overlay.name = "PauseOverlay"
	overlay.visible = false
	overlay.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 1900
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.offset_left = 0.0
	overlay.offset_top = 0.0
	overlay.offset_right = 0.0
	overlay.offset_bottom = 0.0
	overlay.gui_input.connect(_on_pause_overlay_gui_input)
	ui_layer.add_child(overlay)
	pause_overlay = overlay

	var mask: ColorRect = ColorRect.new()
	mask.name = "PauseMask"
	mask.color = Color(0.0, 0.0, 0.0, 0.45)
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	mask.offset_left = 0.0
	mask.offset_top = 0.0
	mask.offset_right = 0.0
	mask.offset_bottom = 0.0
	overlay.add_child(mask)

	var panel_size: Vector2 = Vector2(340.0, 350.0)
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "PausePanel"
	panel.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	panel.size = panel_size
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -panel_size.x * 0.5
	panel.offset_top = -panel_size.y * 0.5
	panel.offset_right = panel_size.x * 0.5
	panel.offset_bottom = panel_size.y * 0.5
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.92, 0.92, 0.90, 0.98)
	panel_style.border_color = Color(0.32, 0.32, 0.30, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", panel_style)
	overlay.add_child(panel)
	pause_panel = panel

	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)

	var root: VBoxContainer = VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)
	pause_menu_root = root

	var header: HBoxContainer = HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(header)

	var title: Label = _make_pause_label("\u6682\u505c", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	pause_turn_label = _make_pause_label("1/%d" % TURN_LIMIT, 16)
	pause_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(pause_turn_label)

	pause_main_content = VBoxContainer.new()
	pause_main_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_main_content.add_theme_constant_override("separation", 10)
	root.add_child(pause_main_content)

	pause_main_content.add_child(_make_pause_menu_button("\u7ee7\u7eed\u6e38\u620f", Callable(self, "_hide_pause_menu")))
	pause_main_content.add_child(_make_pause_menu_button("\u8bbe\u7f6e", Callable(self, "_show_pause_settings")))
	pause_main_content.add_child(_make_pause_menu_button("返回地图", Callable(self, "_on_return_to_chapter_map_pressed")))
	pause_main_content.add_child(_make_pause_menu_button("\u8fd4\u56de\u4e3b\u83dc\u5355", Callable(self, "_on_return_to_main_menu_pressed")))

	pause_settings_content = VBoxContainer.new()
	pause_settings_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_settings_content.add_theme_constant_override("separation", 12)
	pause_settings_content.visible = false
	root.add_child(pause_settings_content)

	var volume_label: Label = _make_pause_label("\u97f3\u4e50\u97f3\u91cf", 16)
	pause_settings_content.add_child(volume_label)

	bgm_volume_slider = HSlider.new()
	bgm_volume_slider.min_value = 0.0
	bgm_volume_slider.max_value = 100.0
	bgm_volume_slider.step = 1.0
	var bgm_manager := get_node_or_null("/root/BGMManager")
	bgm_volume_slider.value = float(bgm_manager.call("get_music_volume_percent")) if bgm_manager != null and bgm_manager.has_method("get_music_volume_percent") else 70.0
	bgm_volume_slider.custom_minimum_size = Vector2(260.0, 28.0)
	bgm_volume_slider.value_changed.connect(_on_bgm_volume_changed)
	pause_settings_content.add_child(bgm_volume_slider)

	pause_settings_content.add_child(_make_pause_menu_button("\u8fd4\u56de", Callable(self, "_show_pause_main_menu")))


func _make_pause_label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.08, 0.08, 0.08))
	return label


func _make_pause_menu_button(text: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.process_mode = Node.PROCESS_MODE_ALWAYS
	button.text = text
	button.custom_minimum_size = Vector2(0.0, 42.0)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(callback)
	return button


func _create_turn_income_overlay(ui_layer: CanvasLayer, viewport_size: Vector2) -> void:
	var overlay: Control = Control.new()
	overlay.name = "TurnIncomeOverlay"
	overlay.visible = false
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 2000
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.offset_left = 0.0
	overlay.offset_top = 0.0
	overlay.offset_right = 0.0
	overlay.offset_bottom = 0.0
	overlay.gui_input.connect(_on_turn_income_overlay_gui_input)
	ui_layer.add_child(overlay)
	turn_income_overlay = overlay

	var mask: ColorRect = ColorRect.new()
	mask.name = "ModalMask"
	mask.color = Color(0.0, 0.0, 0.0, 0.45)
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	mask.offset_left = 0.0
	mask.offset_top = 0.0
	mask.offset_right = 0.0
	mask.offset_bottom = 0.0
	overlay.add_child(mask)

	var panel_size: Vector2 = Vector2(300.0, 260.0)
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "TurnIncomePanel"
	panel.size = panel_size
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -panel_size.x * 0.5
	panel.offset_top = -panel_size.y * 0.5
	panel.offset_right = panel_size.x * 0.5
	panel.offset_bottom = panel_size.y * 0.5
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.92, 0.92, 0.90, 0.98)
	panel_style.border_color = Color(0.42, 0.42, 0.40, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", panel_style)
	overlay.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var root: VBoxContainer = VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(header)

	var title: Label = Label.new()
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.text = "回合"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.08, 0.08, 0.08))
	header.add_child(title)

	var turn_count: Label = Label.new()
	turn_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	turn_count.text = "1/%d" % TURN_LIMIT
	turn_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	turn_count.add_theme_font_size_override("font_size", 16)
	turn_count.add_theme_color_override("font_color", Color(0.08, 0.08, 0.08))
	header.add_child(turn_count)
	turn_income_turn_label = turn_count

	var close_button: Button = Button.new()
	close_button.text = "\u00d7"
	close_button.custom_minimum_size = Vector2(24.0, 24.0)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.add_theme_font_size_override("font_size", 18)
	close_button.add_theme_color_override("font_color", Color(0.08, 0.08, 0.08))
	close_button.pressed.connect(_hide_turn_income_overlay)
	header.add_child(close_button)

	var spacer: Control = Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.custom_minimum_size = Vector2(1.0, 44.0)
	root.add_child(spacer)

	var income_panel: PanelContainer = PanelContainer.new()
	income_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	income_panel.custom_minimum_size = Vector2(0.0, 118.0)
	var income_style: StyleBoxFlat = StyleBoxFlat.new()
	income_style.bg_color = Color(0.82, 0.82, 0.80, 1.0)
	income_style.border_color = Color(0.62, 0.62, 0.60, 1.0)
	income_style.set_border_width_all(1)
	income_style.set_corner_radius_all(4)
	income_panel.add_theme_stylebox_override("panel", income_style)
	root.add_child(income_panel)

	var income_margin: MarginContainer = MarginContainer.new()
	income_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	income_margin.add_theme_constant_override("margin_left", 12)
	income_margin.add_theme_constant_override("margin_top", 8)
	income_margin.add_theme_constant_override("margin_right", 12)
	income_margin.add_theme_constant_override("margin_bottom", 8)
	income_panel.add_child(income_margin)

	var income_box: VBoxContainer = VBoxContainer.new()
	income_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	income_box.add_theme_constant_override("separation", 4)
	income_margin.add_child(income_box)

	var income_title: Label = Label.new()
	income_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	income_title.text = "回合收入"
	income_title.add_theme_font_size_override("font_size", 14)
	income_title.add_theme_color_override("font_color", Color(0.10, 0.10, 0.10))
	income_box.add_child(income_title)

	var resource_list: VBoxContainer = VBoxContainer.new()
	resource_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resource_list.add_theme_constant_override("separation", 2)
	income_box.add_child(resource_list)
	turn_income_resource_list = resource_list


func _on_turn_income_overlay_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		turn_income_overlay.accept_event()


func _create_building_confirm_overlay(ui_layer: CanvasLayer, viewport_size: Vector2) -> void:
	var overlay: Control = Control.new()
	overlay.name = "BuildingUpgradeOverlay"
	overlay.visible = false
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 1800
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.offset_left = 0.0
	overlay.offset_top = 0.0
	overlay.offset_right = 0.0
	overlay.offset_bottom = 0.0
	overlay.gui_input.connect(_on_building_confirm_overlay_gui_input)
	ui_layer.add_child(overlay)
	building_confirm_overlay = overlay

	var mask: ColorRect = ColorRect.new()
	mask.color = Color(0.0, 0.0, 0.0, 0.45)
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	mask.offset_left = 0.0
	mask.offset_top = 0.0
	mask.offset_right = 0.0
	mask.offset_bottom = 0.0
	overlay.add_child(mask)

	var panel_size: Vector2 = Vector2(320.0, 260.0)
	var panel: PanelContainer = PanelContainer.new()
	panel.size = panel_size
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -panel_size.x * 0.5
	panel.offset_top = -panel_size.y * 0.5
	panel.offset_right = panel_size.x * 0.5
	panel.offset_bottom = panel_size.y * 0.5
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.92, 0.92, 0.90, 0.98)
	panel_style.border_color = Color(0.34, 0.34, 0.32, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", panel_style)
	overlay.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	building_confirm_title_label = _make_dark_label("升级建筑", 18)
	root.add_child(building_confirm_title_label)

	building_confirm_body_label = _make_dark_label("", 14)
	building_confirm_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	building_confirm_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(building_confirm_body_label)

	building_confirm_error_label = _make_dark_label("", 14)
	building_confirm_error_label.visible = false
	root.add_child(building_confirm_error_label)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 8)
	root.add_child(buttons)

	var cancel_button: Button = Button.new()
	cancel_button.text = "取消"
	cancel_button.pressed.connect(_hide_building_upgrade_confirm)
	buttons.add_child(cancel_button)

	var confirm_button: Button = Button.new()
	confirm_button.text = "确定"
	confirm_button.pressed.connect(_on_building_upgrade_confirmed)
	buttons.add_child(confirm_button)


func _create_building_info_overlay(ui_layer: CanvasLayer, viewport_size: Vector2) -> void:
	var overlay: Control = Control.new()
	overlay.name = "BuildingInfoOverlay"
	overlay.visible = false
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 1790
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.offset_left = 0.0
	overlay.offset_top = 0.0
	overlay.offset_right = 0.0
	overlay.offset_bottom = 0.0
	overlay.gui_input.connect(_on_building_info_overlay_gui_input)
	ui_layer.add_child(overlay)
	building_info_overlay = overlay

	var mask: ColorRect = ColorRect.new()
	mask.color = Color(0.0, 0.0, 0.0, 0.30)
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	mask.offset_left = 0.0
	mask.offset_top = 0.0
	mask.offset_right = 0.0
	mask.offset_bottom = 0.0
	overlay.add_child(mask)

	var panel_size: Vector2 = Vector2(280.0, 220.0)
	var panel: PanelContainer = PanelContainer.new()
	panel.size = panel_size
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -panel_size.x * 0.5
	panel.offset_top = -panel_size.y * 0.5
	panel.offset_right = panel_size.x * 0.5
	panel.offset_bottom = panel_size.y * 0.5
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.92, 0.92, 0.90, 0.98)
	panel_style.border_color = Color(0.34, 0.34, 0.32, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", panel_style)
	overlay.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	root.add_child(title_row)

	building_info_title_label = _make_dark_label("", 18)
	building_info_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(building_info_title_label)

	var close_button: Button = Button.new()
	close_button.text = "\u00d7"
	close_button.custom_minimum_size = Vector2(28.0, 24.0)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(_hide_building_info_popup)
	title_row.add_child(close_button)

	building_info_body_label = _make_dark_label("", 14)
	building_info_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	building_info_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(building_info_body_label)


func _create_city_upgrade_confirm_overlay(ui_layer: CanvasLayer, viewport_size: Vector2) -> void:
	var overlay: Control = Control.new()
	overlay.name = "CityUpgradeOverlay"
	overlay.visible = false
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.z_index = 1810
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.offset_left = 0.0
	overlay.offset_top = 0.0
	overlay.offset_right = 0.0
	overlay.offset_bottom = 0.0
	overlay.gui_input.connect(_on_city_upgrade_confirm_overlay_gui_input)
	ui_layer.add_child(overlay)
	city_upgrade_confirm_overlay = overlay

	var mask: ColorRect = ColorRect.new()
	mask.color = Color(0.0, 0.0, 0.0, 0.45)
	mask.mouse_filter = Control.MOUSE_FILTER_STOP
	mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	mask.offset_left = 0.0
	mask.offset_top = 0.0
	mask.offset_right = 0.0
	mask.offset_bottom = 0.0
	overlay.add_child(mask)

	var panel_size: Vector2 = Vector2(320.0, 220.0)
	var panel: PanelContainer = PanelContainer.new()
	panel.size = panel_size
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -panel_size.x * 0.5
	panel.offset_top = -panel_size.y * 0.5
	panel.offset_right = panel_size.x * 0.5
	panel.offset_bottom = panel_size.y * 0.5
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.92, 0.92, 0.90, 0.98)
	panel_style.border_color = Color(0.34, 0.34, 0.32, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", panel_style)
	overlay.add_child(panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	city_upgrade_confirm_title_label = _make_dark_label("\u5347\u7ea7\u57ce\u5e02", 18)
	root.add_child(city_upgrade_confirm_title_label)

	city_upgrade_confirm_body_label = _make_dark_label("", 14)
	city_upgrade_confirm_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	city_upgrade_confirm_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(city_upgrade_confirm_body_label)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 8)
	root.add_child(buttons)

	var cancel_button: Button = Button.new()
	cancel_button.text = "\u53d6\u6d88"
	cancel_button.pressed.connect(_hide_city_upgrade_confirm)
	buttons.add_child(cancel_button)

	var confirm_button: Button = Button.new()
	confirm_button.text = "\u786e\u5b9a"
	confirm_button.pressed.connect(_on_city_upgrade_confirmed)
	buttons.add_child(confirm_button)


func _make_dark_label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(0.08, 0.08, 0.08))
	return label


func _on_building_confirm_overlay_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		building_confirm_overlay.accept_event()


func _on_building_info_overlay_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		building_info_overlay.accept_event()


func _on_city_upgrade_confirm_overlay_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		city_upgrade_confirm_overlay.accept_event()


func _show_turn_income_overlay(income: Dictionary) -> void:
	if turn_income_overlay == null:
		return

	if turn_income_turn_label != null:
		turn_income_turn_label.text = "%d/%d" % [turn_number, TURN_LIMIT]
	_rebuild_turn_income_resource_list(income)

	is_modal_open = true
	_hide_tile_tooltip_immediately()
	turn_income_overlay.visible = true
	turn_income_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_update_undo_button()


func _hide_turn_income_overlay() -> void:
	if turn_income_overlay != null:
		turn_income_overlay.visible = false
		turn_income_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_modal_open = false
	_update_undo_button()


func _on_pause_overlay_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		pause_overlay.accept_event()


func _on_pause_button_pressed() -> void:
	print("PAUSE_BUTTON_PRESSED")
	print("PAUSE_STATE_BEFORE_OPEN paused=%s current_scene=%s" % [
		get_tree().paused,
		get_tree().current_scene.scene_file_path if get_tree().current_scene != null else "null"
	])
	if is_modal_open or is_pause_menu_open:
		return
	_show_pause_menu()
	print("PAUSE_STATE_AFTER_OPEN paused=%s menu_visible=%s" % [
		get_tree().paused,
		pause_menu_root.is_visible_in_tree() if is_instance_valid(pause_menu_root) else false
	])


func _show_pause_menu() -> void:
	if pause_overlay == null:
		return

	is_pause_menu_open = true
	if pause_turn_label != null:
		pause_turn_label.text = "%d/%d" % [turn_number, TURN_LIMIT]
	_show_pause_main_menu()
	_hide_tile_tooltip_immediately()
	pause_overlay.visible = true
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_update_undo_button()
	get_tree().paused = true


func _hide_pause_menu() -> void:
	print("RESUME_BUTTON_PRESSED")
	get_tree().paused = false
	if pause_overlay != null:
		pause_overlay.visible = false
		pause_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_pause_menu_open = false
	_update_undo_button()
	print("PAUSE_STATE_AFTER_RESUME paused=%s" % get_tree().paused)


func _show_pause_main_menu() -> void:
	if pause_main_content != null:
		pause_main_content.visible = true
	if pause_settings_content != null:
		pause_settings_content.visible = false


func _show_pause_settings() -> void:
	if pause_main_content != null:
		pause_main_content.visible = false
	if pause_settings_content != null:
		pause_settings_content.visible = true
	if bgm_volume_slider != null:
		var bgm_manager := get_node_or_null("/root/BGMManager")
		bgm_volume_slider.value = float(bgm_manager.call("get_music_volume_percent")) if bgm_manager != null and bgm_manager.has_method("get_music_volume_percent") else 70.0


func _on_return_to_main_menu_pressed() -> void:
	if not save_active_battle_snapshot():
		push_warning("BATTLE_NAVIGATION_ABORTED destination=main_menu reason=save_failed")
		return
	print("Return to main menu pressed; active battle saved")
	get_tree().paused = false
	is_pause_menu_open = false
	if pause_overlay != null:
		pause_overlay.visible = false
		pause_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var target_scene_path := START_MENU_SCENE_PATH
	if ResourceLoader.exists(target_scene_path):
		var err: Error = get_tree().change_scene_to_file(target_scene_path)
		if err != OK:
			push_error("Failed to change scene: %s error=%d" % [target_scene_path, err])
	else:
		push_error("Return scene missing: " + target_scene_path)


func _on_return_to_chapter_map_pressed() -> void:
	if not save_active_battle_snapshot():
		push_warning("BATTLE_NAVIGATION_ABORTED destination=chapter_map reason=save_failed")
		return
	get_tree().paused = false
	is_pause_menu_open = false
	if pause_overlay != null:
		pause_overlay.visible = false
		pause_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var target_scene_path := "res://scenes/Chapter1Map.tscn"
	var battle_context: Node = get_node_or_null("/root/BattleContext")
	if battle_context != null:
		var context_return_path := String(battle_context.get("return_scene_path"))
		if not context_return_path.is_empty() and ResourceLoader.exists(context_return_path):
			target_scene_path = context_return_path
	print("Return to chapter map pressed; active battle saved target=%s" % target_scene_path)
	get_tree().change_scene_to_file(target_scene_path)


func _on_bgm_volume_changed(value: float) -> void:
	var bgm_manager := get_node_or_null("/root/BGMManager")
	if bgm_manager != null and bgm_manager.has_method("set_music_volume"):
		bgm_manager.call("set_music_volume", clampi(int(round(value)), 0, 100))


func _is_input_blocked() -> bool:
	return _is_command_input_blocked()


func _is_command_input_blocked() -> bool:
	return scenario_input_locked or command_input_locked or is_modal_open or is_pause_menu_open or is_unit_move_animating


func _is_inspection_input_blocked() -> bool:
	return scenario_input_locked or inspection_input_locked or is_modal_open or is_pause_menu_open


func _current_input_controller() -> String:
	if current_phase == "Player Turn":
		return "player"
	if current_phase == "Ally AI Turn":
		return "ally_ai"
	if current_phase == "AI Turn":
		return "enemy_ai"
	return "none"


func _dialogue_is_visible() -> bool:
	if battle_scenario_director == null:
		return false
	var panel_value: Variant = battle_scenario_director.get("dialogue_panel")
	return panel_value is Control and (panel_value as Control).is_visible_in_tree()


func _refresh_input_permissions(reason: String = "") -> void:
	# These two public flags are derived from the current phase plus explicit
	# transition sources. A cinematic lock must not be able to overwrite the
	# player/AI phase state permanently.
	var ai_phase := current_phase in ["Ally AI Turn", "AI Turn"]
	command_input_locked = scenario_input_locked or _command_lock_requested or ai_phase or current_phase == "Game Over"
	inspection_input_locked = scenario_input_locked or _inspection_lock_requested
	var signature := "%s|%s|%s|%s|%s|%s|%s" % [
		current_phase, str(scenario_input_locked), str(command_input_locked),
		str(inspection_input_locked), str(_command_lock_requested),
		str(_inspection_lock_requested), str(_dialogue_is_visible())
	]
	if signature != _last_input_state_signature:
		_last_input_state_signature = signature
		print("[InputState] reason=%s turn=%d current_phase=%s current_controller=%s player_turn=%s ai_phase_running=%s scenario_lock=%s command_lock=%s inspection_lock=%s dialogue_visible=%s" % [
			reason, turn_number, current_phase, _current_input_controller(),
			str(current_phase == "Player Turn"), str(ai_phase),
			str(scenario_input_locked), str(command_input_locked),
			str(inspection_input_locked), str(_dialogue_is_visible())
		])
	if end_turn_button != null:
		end_turn_button.disabled = _is_command_input_blocked()
	_update_ai_playback_button()


func set_scenario_input_locked(value: bool) -> void:
	scenario_input_locked = value
	_refresh_input_permissions("scenario_lock=%s" % str(value))


func set_command_input_locked(value: bool) -> void:
	_command_lock_requested = value
	_refresh_input_permissions("command_request=%s" % str(value))


func set_inspection_input_locked(value: bool) -> void:
	_inspection_lock_requested = value
	_refresh_input_permissions("inspection_request=%s" % str(value))


func restore_phase_input_state() -> void:
	# Called after intro/event dialogue. It intentionally clears only the
	# dialogue-owned source and then derives the final state from the phase.
	_inspection_lock_requested = false
	_command_lock_requested = current_phase in ["Ally AI Turn", "AI Turn", "Game Over"]
	_refresh_input_permissions("restore_phase_input_state")


func _toggle_ai_playback() -> void:
	if ai_playback_mode == "WATCH":
		ai_playback_mode = "FAST"
	else:
		ai_playback_mode = "WATCH"
	print("[AIPlayback] mode=%s speed=%.3f phase=%s" % [ai_playback_mode, _ai_playback_speed(), current_phase])
	_update_ai_playback_button()


func _on_fast_forward_pressed() -> void:
	if current_phase not in ["Ally AI Turn", "AI Turn"]:
		return
	if battle_scenario_director != null and battle_scenario_director.battle_result_locked:
		return
	ai_playback_mode = "FAST"
	print("[AIPlayback] fast_forward_button mode=FAST phase=%s" % current_phase)
	_update_ai_playback_button()


func _ai_playback_speed() -> float:
	return AI_PLAYBACK_FAST_SPEED if ai_playback_mode == "FAST" else AI_PLAYBACK_WATCH_SPEED


func _ai_playback_delay_seconds() -> float:
	# FAST preserves the existing immediate AI action cadence. WATCH inserts a
	# 0.20 s observation gap, which is 0.625x the existing visual cadence.
	return 0.0 if ai_playback_mode == "FAST" else AI_PLAYBACK_WATCH_STEP_DELAY


func _await_ai_playback_step() -> void:
	var delay_seconds := _ai_playback_delay_seconds()
	print("[AIPlayback] next_action mode=%s speed=%.3f delay_s=%.3f phase=%s" % [ai_playback_mode, _ai_playback_speed(), delay_seconds, current_phase])
	if delay_seconds <= 0.0:
		return
	await get_tree().create_timer(delay_seconds).timeout


func _update_ai_playback_button() -> void:
	var ai_phase := current_phase in ["Ally AI Turn", "AI Turn"]
	# The old top-right WATCH/FAST debug entry is hidden so the bottom-left
	# control is the single player-facing entry point.
	if ai_playback_button != null:
		ai_playback_button.visible = false
		ai_playback_button.disabled = true
		ai_playback_button.text = "» 加速" if ai_playback_mode == "WATCH" else "« 观察速度"
	if fast_forward_button != null:
		fast_forward_button.visible = true
		fast_forward_button.disabled = not ai_phase or current_phase == "Game Over"
		fast_forward_button.modulate = Color(1.0, 0.86, 0.46) if ai_playback_mode == "FAST" and ai_phase else Color.WHITE


func _battle_difficulty_id() -> String:
	var battle_context: Node = get_node_or_null("/root/BattleContext")
	if battle_context != null:
		var value: String = String(battle_context.get("difficulty_id"))
		if value in ["story", "hard"]:
			return value
	return "story"


func _is_player_controlled(unit: UnitMarker) -> bool:
	if unit == null or not is_instance_valid(unit):
		return false
	return String(unit.get_meta("controller", "player")) == "player"


func _is_friendly_ai_unit(unit: UnitMarker) -> bool:
	if unit == null or not is_instance_valid(unit):
		return false
	return unit.faction == "kingdom" and String(unit.get_meta("controller", "player")) == "ally_ai"


func _units_for_controller(controller: String) -> Array[UnitMarker]:
	var result: Array[UnitMarker] = []
	for unit: UnitMarker in _units_for_faction("kingdom") + _units_for_faction("clan"):
		if String(unit.get_meta("controller", "player")) == controller:
			result.append(unit)
	return result


func _ai_commander_id_for(unit: UnitMarker) -> String:
	return String(unit.get_meta("ai_commander_id", "")) if unit != null else ""


func scenario_unit_for_general(general_id: String) -> UnitMarker:
	if general_id.is_empty():
		return null
	for unit_value: Variant in unit_lookup.values():
		var unit := unit_value as UnitMarker
		if unit != null and is_instance_valid(unit) and String(unit.general_id) == general_id:
			return unit
	return null


func prepare_cinematic_unit_move(unit: UnitMarker, path_coords: Array[Vector2i], step_duration: float = 0.24) -> Dictionary:
	if unit == null or not is_instance_valid(unit) or path_coords.is_empty():
		return {}
	var path: Array[String] = []
	for cell: Vector2i in path_coords:
		var key := _tile_key(cell.x, cell.y)
		if not tile_lookup.has(key) or unit_lookup.has(key) or _is_reserved_by_other_unit(key, unit):
			push_warning("CINEMATIC_MOVE_INVALID_DESTINATION unit=%s cell=%s" % [unit.unit_name, key])
			return {}
		path.append(key)
	var destination := path[path.size() - 1]
	_reserve_unit_destination(destination, unit)
	print("[CinematicTrace] path_ready usec=%d unit=%s path=%s" % [Time.get_ticks_usec(), unit.runtime_id, str(path)])
	return {"unit": unit, "path": path, "duration": step_duration, "destination": destination}


func play_prepared_cinematic_unit_move(prepared: Dictionary) -> void:
	var unit := prepared.get("unit", null) as UnitMarker
	var path_value: Variant = prepared.get("path", [])
	if unit == null or not is_instance_valid(unit) or typeof(path_value) != TYPE_ARRAY:
		return
	var path: Array[String] = []
	for key_value: Variant in path_value as Array:
		path.append(String(key_value))
	if path.is_empty():
		return
	var request_usec := Time.get_ticks_usec()
	unit.set_meta("cinematic_trace_request_usec", request_usec)
	unit.set_meta("cinematic_trace_logical_pending", true)
	unit.set_meta("cinematic_trace_proxy_pending", true)
	print("[CinematicTrace] unit_move_request usec=%d unit=%s" % [request_usec, unit.runtime_id])
	await _animate_unit_along_path(unit, path, float(prepared.get("duration", 0.24)))
	unit.moved = true
	unit.move_points_remaining = 0
	unit.set_meta("cinematic_acted_round", turn_number)
	_release_unit_destination(String(prepared.get("destination", "")), unit)
	_occupancy_audit("cinematic_finished")
	if battle_scenario_director != null and battle_scenario_director.has_method("notify_unit_moved"):
		battle_scenario_director.notify_unit_moved(unit)


func run_cinematic_unit_move(unit: UnitMarker, path_coords: Array[Vector2i], step_duration: float = 0.24) -> void:
	var prepared := prepare_cinematic_unit_move(unit, path_coords, step_duration)
	if not prepared.is_empty():
		await play_prepared_cinematic_unit_move(prepared)


func begin_cinematic_screen_audit(moving_unit: UnitMarker) -> void:
	var layer: Variant = get_tree().get_first_node_in_group("screen_facing_unit_layer")
	if layer == null or moving_unit == null:
		return
	var stationary: UnitMarker = null
	var nearest_distance := INF
	for value: Variant in unit_lookup.values():
		var candidate := value as UnitMarker
		if candidate != null and is_instance_valid(candidate) and candidate != moving_unit and candidate.hp > 0:
			var distance := candidate.global_position.distance_to(moving_unit.global_position)
			if distance >= nearest_distance:
				continue
			stationary = candidate
			nearest_distance = distance
	layer.begin_screen_space_audit(moving_unit, stationary)


func end_cinematic_screen_audit() -> Dictionary:
	var layer: Variant = get_tree().get_first_node_in_group("screen_facing_unit_layer")
	return layer.end_screen_space_audit() if layer != null else {}


func _is_reserved_by_other_unit(cell_key: String, unit: UnitMarker) -> bool:
	return reserved_unit_destination_keys.has(cell_key) and String(reserved_unit_destination_keys.get(cell_key, "")) != unit.runtime_id


func _reserve_unit_destination(cell_key: String, unit: UnitMarker) -> void:
	if not cell_key.is_empty() and unit != null:
		reserved_unit_destination_keys[cell_key] = unit.runtime_id


func _release_unit_destination(cell_key: String, unit: UnitMarker) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	_release_unit_destination_by_runtime_id(cell_key, unit.runtime_id)


func _release_unit_destination_by_runtime_id(cell_key: String, runtime_id: String) -> void:
	if not cell_key.is_empty() and not runtime_id.is_empty() and String(reserved_unit_destination_keys.get(cell_key, "")) == runtime_id:
		reserved_unit_destination_keys.erase(cell_key)


func _scenario_unit_is_active(unit: UnitMarker) -> bool:
	if battle_scenario_director == null:
		return true
	return battle_scenario_director.is_unit_active(unit, turn_number)


func living_scenario_group_count(group_id: String) -> int:
	var count := 0
	for value: Variant in unit_lookup.values():
		var unit := value as UnitMarker
		if unit != null and is_instance_valid(unit) and unit.hp > 0 and String(unit.get_meta("scenario_group", "")) == group_id:
			count += 1
	return count


func initial_scenario_group_count(group_id: String) -> int:
	if battle_scenario_director != null:
		var configured: Dictionary = battle_scenario_director.scenario.get("group_initial_counts", {}) as Dictionary
		if configured.has(group_id):
			return int(configured.get(group_id, 0))
	return living_scenario_group_count(group_id)


func city_data_for_id(city_id: String) -> Dictionary:
	for city_value: Variant in city_lookup.values():
		if typeof(city_value) == TYPE_DICTIONARY:
			var city: Dictionary = city_value as Dictionary
			if String(city.get("id", "")) == city_id:
				return city
	return {}


func has_living_scenario_group(group_id: String) -> bool:
	for unit_value: Variant in unit_lookup.values():
		var unit: UnitMarker = unit_value as UnitMarker
		if unit != null and is_instance_valid(unit) and unit.hp > 0 and String(unit.get_meta("scenario_group", "")) == group_id:
			return true
	return false


func focus_scenario_target(target_id: String) -> void:
	var target_position := Vector2.ZERO
	var found := false
	var city: Dictionary = city_data_for_id(target_id)
	if not city.is_empty():
		target_position = origin + HexMathScript.axial_to_pixel(int(city.get("q", 0)), int(city.get("r", 0)), hex_size)
		found = true
	if not found:
		for unit_value: Variant in unit_lookup.values():
			var unit: UnitMarker = unit_value as UnitMarker
			if unit != null and String(unit.get_meta("scenario_group", "")) == target_id:
				target_position = unit.position
				found = true
				break
	if not found and battle_scenario_director != null and target_id.begins_with("greenwater_ford_"):
		var ford_position: Vector2i = _scenario_ford_focus_position(target_id)
		if ford_position != Vector2i(-1, -1):
			target_position = origin + HexMathScript.axial_to_pixel(ford_position.x, ford_position.y, hex_size)
			found = true
	if not found and battle_scenario_director != null and battle_scenario_director.has_method("special_tile_focus_coord"):
		var special_position: Vector2i = battle_scenario_director.special_tile_focus_coord(target_id)
		if special_position != Vector2i(-1, -1):
			target_position = origin + HexMathScript.axial_to_pixel(special_position.x, special_position.y, hex_size)
			found = true
	if found:
		var camera: MapCamera = get_node_or_null("../MapCamera") as MapCamera
		if camera != null:
			focus_world_position_clamped(target_position)


func prime_cinematic_camera_for_unit(unit: UnitMarker) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	var camera := get_node_or_null("../MapCamera") as MapCamera
	if camera == null:
		return
	# The dialogue obscures this placement.  It prevents a scripted actor from
	# beginning outside the map SubViewport and only becoming drawable after a
	# long camera catch-up on the player's continue click.
	camera.position = clamp_camera_world_position(unit.global_position)
	var screen_layer: Variant = get_tree().get_first_node_in_group("screen_facing_unit_layer")
	if screen_layer != null:
		screen_layer.refresh_positions()


func _scenario_ford_focus_position(ford_id: String) -> Vector2i:
	if battle_scenario_director == null:
		return Vector2i(-1, -1)
	return battle_scenario_director.ford_focus_coord(ford_id)


func is_mouse_over_blocking_ui() -> bool:
	var hovered_control: Control = get_viewport().gui_get_hovered_control()
	if hovered_control != null:
		return true

	var mouse_position: Vector2 = get_viewport().get_mouse_position()
	for node: Node in get_tree().get_nodes_in_group("ui_blocks_map"):
		var control: Control = node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		if control.get_global_rect().has_point(mouse_position):
			return true

	if city_panel == null or not city_panel.is_visible_in_tree():
		return false
	return city_panel.get_global_rect().has_point(mouse_position)


func _is_pointer_over_city_panel() -> bool:
	return is_mouse_over_blocking_ui()


func _update_turn_label() -> void:
	if turn_label == null:
		return

	turn_label.visible = false
	if phase_label != null:
		phase_label.visible = false


func _on_viewport_size_changed() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	_position_pause_button(viewport_size)
	_position_ai_playback_button(viewport_size)
	_position_housing_panel(viewport_size)
	_position_end_turn_button(viewport_size)
	if city_panel != null and not right_dock_external_layout:
		city_panel.position = Vector2(viewport_size.x - city_panel.size.x - 14.0, 76.0)
	notify_tabletop_viewport_resized()


func notify_tabletop_viewport_resized() -> void:
	if _tabletop_resize_clamp_queued:
		return
	_tabletop_resize_clamp_queued = true
	call_deferred("_apply_tabletop_viewport_resize")


func _apply_tabletop_viewport_resize() -> void:
	_tabletop_resize_clamp_queued = false
	_clamp_camera_position()
	var cam := get_node_or_null("../MapCamera") as Camera2D
	if cam == null:
		return
	var viewport_size: Vector2 = get_viewport_rect().size
	var visible_world_size: Vector2 = viewport_size / cam.zoom
	print("MAP_DISPLAY_SIZE viewport=(%.0f,%.0f) zoom=%.2f visible_world=(%.1f,%.1f)" % [
		viewport_size.x, viewport_size.y, cam.zoom.x, visible_world_size.x, visible_world_size.y
	])
	print("CAMERA_POSITION position=(%.1f,%.1f) zoom=%.2f" % [
		cam.position.x, cam.position.y, cam.zoom.x
	])


func set_pause_button_external_layout(enabled: bool) -> void:
	pause_button_external_layout = enabled


func set_end_turn_button_external_layout(enabled: bool) -> void:
	end_turn_button_external_layout = enabled


func set_housing_external_layout(enabled: bool) -> void:
	housing_external_layout = enabled


func set_right_dock_external_layout(enabled: bool) -> void:
	right_dock_external_layout = enabled


func _request_tabletop_ui_layout_refresh() -> void:
	var scene: Node = get_tree().current_scene
	if scene != null and scene.has_method("_refresh_runtime_ui_layout"):
		scene.call_deferred("_refresh_runtime_ui_layout")


func _position_pause_button(viewport_size: Vector2) -> void:
	if pause_button == null:
		return
	if pause_button_external_layout:
		return
	pause_button.position = Vector2((viewport_size.x - pause_button.size.x) * 0.5, 8.0)


func _position_ai_playback_button(viewport_size: Vector2) -> void:
	if ai_playback_button == null:
		return
	ai_playback_button.position = Vector2(viewport_size.x - ai_playback_button.size.x - 18.0, 16.0)


func _position_housing_panel(viewport_size: Vector2) -> void:
	if housing_panel == null:
		return
	if housing_external_layout:
		return
	var pause_left: float = (viewport_size.x - 56.0) * 0.5
	housing_panel.position = Vector2(maxf(16.0, pause_left - housing_panel.size.x - 14.0), 10.0)
	if housing_tooltip_panel != null:
		housing_tooltip_panel.position = housing_panel.position + Vector2(0.0, housing_panel.size.y + 6.0)


func _position_end_turn_button(viewport_size: Vector2) -> void:
	if end_turn_button == null:
		return
	if end_turn_button_external_layout:
		return
	end_turn_button.position = Vector2(16.0, viewport_size.y - end_turn_button.size.y - 16.0)


func _update_gold_label() -> void:
	if gold_label == null:
		return
	if not runtime_resources_ready:
		gold_label.text = ""
		if resource_hud_row != null and is_instance_valid(resource_hud_row):
			for resource_key: String in RESOURCE_KEYS:
				_set_resource_hud_amount(resource_key, 0, false)
		return

	gold_label.text = "金币：%d   铁：%d   马：%d   魔晶：%d   硝石：%d   科技：%d" % [
		_resource_amount("kingdom", "gold"),
		_resource_amount("kingdom", "iron"),
		_resource_amount("kingdom", "horse"),
		_resource_amount("kingdom", "crystal"),
		_resource_amount("kingdom", "saltpeter"),
		_resource_amount("kingdom", "science")
	]
	if resource_hud_row != null and is_instance_valid(resource_hud_row):
		_set_resource_hud_amount("gold", _resource_amount("kingdom", "gold"))
		_set_resource_hud_amount("horse", _resource_amount("kingdom", "horse"))
		_set_resource_hud_amount("iron", _resource_amount("kingdom", "iron"))
		_set_resource_hud_amount("crystal", _resource_amount("kingdom", "crystal"))
		_set_resource_hud_amount("saltpeter", _resource_amount("kingdom", "saltpeter"))
		_set_resource_hud_amount("science", _resource_amount("kingdom", "science"))
	_update_housing_label()


func _make_resource_hud_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "ResourceHUDRow"
	row.custom_minimum_size = Vector2(0.0, 26.0)
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for resource_key: String in ["gold", "horse", "iron", "crystal", "saltpeter", "science"]:
		var item := HBoxContainer.new()
		item.name = "Resource_%s" % resource_key
		item.custom_minimum_size = Vector2(0.0, 22.0)
		item.add_theme_constant_override("separation", 3)
		item.alignment = BoxContainer.ALIGNMENT_CENTER
		item.tooltip_text = _resource_display_name(resource_key)
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.custom_minimum_size = Vector2(18.0, 18.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = load(String(RESOURCE_ICON_PATHS.get(resource_key, ""))) as Texture2D
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(icon)
		var amount := Label.new()
		amount.name = "Amount"
		amount.custom_minimum_size = Vector2(0.0, 20.0)
		amount.add_theme_font_size_override("font_size", 12)
		amount.add_theme_color_override("font_color", Color.WHITE)
		amount.autowrap_mode = TextServer.AUTOWRAP_OFF
		amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item.add_child(amount)
		row.add_child(item)
	return row


func _set_resource_hud_amount(resource_key: String, amount: int, show_zero: bool = true) -> void:
	if resource_hud_row == null or not is_instance_valid(resource_hud_row):
		return
	var item := resource_hud_row.get_node_or_null("Resource_%s" % resource_key)
	var label := item.get_node_or_null("Amount") as Label if item != null else null
	if label != null:
		label.text = str(amount) if show_zero or runtime_resources_ready else ""


func _update_housing_label() -> void:
	if housing_label == null:
		return

	var used: int = get_used_housing("player")
	var max_housing: int = get_max_housing("player")
	housing_label.text = "%d/%d" % [used, max_housing]
	housing_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.35) if used > max_housing else Color.WHITE)


func refresh_housing_hud() -> void:
	# Public post-spawn refresh used by TabletopViewPrototype after it migrates
	# TurnUI out of the SubViewport.
	_update_housing_label()
	if housing_tooltip_panel != null and housing_tooltip_panel.visible:
		_update_housing_tooltip_text()


func _show_housing_tooltip() -> void:
	if housing_tooltip_panel == null:
		return
	_update_housing_tooltip_text()
	housing_tooltip_panel.visible = true


func _hide_housing_tooltip() -> void:
	if housing_tooltip_panel != null:
		housing_tooltip_panel.visible = false


func _update_housing_tooltip_text() -> void:
	if housing_tooltip_label == null:
		return

	var status: Dictionary = get_housing_status("player")
	var modifier_percent: int = int(round(float(status.get("output_modifier", 0.0)) * 100.0))
	var modifier_text: String = "税收修正：0%"
	if modifier_percent > 0:
		modifier_text = "税收上升：%d%%" % modifier_percent
	elif modifier_percent < 0:
		modifier_text = "税收降低：%d%%" % abs(modifier_percent)
	housing_tooltip_label.text = modifier_text


func _update_undo_button() -> void:
	if undo_button == null:
		return

	var can_undo: bool = _can_show_undo_button()
	undo_button.visible = can_undo
	undo_button.disabled = not can_undo


func _can_show_undo_button() -> bool:
	if _is_input_blocked() or game_over or current_phase != "Player Turn":
		return false
	if selected_unit == null or not is_instance_valid(selected_unit):
		return false
	if selected_unit.faction != "kingdom" or selected_unit.has_attacked:
		return false
	if last_move_undo.is_empty():
		return false

	var undo_unit_value: Variant = last_move_undo.get("unit", null)
	var undo_unit: UnitMarker = undo_unit_value as UnitMarker
	if undo_unit == null or not is_instance_valid(undo_unit):
		return false
	if undo_unit != selected_unit:
		return false

	return true


func _update_unit_info_panel(unit: UnitMarker) -> void:
	if battle_panel == null:
		return

	if unit != null and not is_instance_valid(unit):
		unit = null

	if selected_unit != null and is_instance_valid(selected_unit):
		if unit != null and unit != selected_unit and attack_targets.has(_tile_key(unit.q, unit.r)):
			_show_attack_preview(unit)
			return

		battle_panel.set_state(selected_unit, null, {}, {}, false)
		return

	if unit == null:
		battle_panel.clear_state()
		return

	if unit.faction == "kingdom" and (_is_player_controlled(unit) or _is_friendly_ai_unit(unit)):
		if _is_friendly_ai_unit(unit) and battle_panel.has_method("set_state"):
			battle_panel.set_state(unit, null, {}, {}, false, {}, true)
		else:
			battle_panel.set_state(unit, null, {}, {}, false)
	else:
		battle_panel.clear_state()


func _update_hover_attack_preview() -> void:
	if battle_panel == null:
		return
	if _is_inspection_input_blocked():
		return
	var detail_drawer := battle_panel.get_node_or_null("CombatDetailPanel") as Control
	if detail_drawer != null and detail_drawer.visible:
		_hide_tile_tooltip_immediately()
		return

	# Wall attack mode hover preview
	if wall_attack_mode_city_key != "":
		var city_value: Variant = city_lookup.get(wall_attack_mode_city_key, {})
		var city_data: Dictionary = {}
		if typeof(city_value) == TYPE_DICTIONARY:
			city_data = city_value as Dictionary
			# Check wall_attack_targets directly using hex coordinate under mouse
			var mouse_hex_key: String = _tile_key_under_mouse()
			if mouse_hex_key != "" and wall_attack_targets.has(mouse_hex_key):
				var target: UnitMarker = wall_attack_targets[mouse_hex_key] as UnitMarker
				_show_wall_attack_preview(city_data, target)
				return
		_show_wall_attack_preview(city_data, null)
		return

	if hovered_attack_target != null and not is_instance_valid(hovered_attack_target):
		hovered_attack_target = null
		preview_target_locked_by_ui = false
		preview_context.clear()

	if game_over or selected_unit == null or not is_instance_valid(selected_unit):
		if hovered_attack_target != null:
			hovered_attack_target = null
			battle_panel.clear_state()
		return

	if selected_unit.faction != "kingdom" or selected_unit.has_attacked:
		if hovered_attack_target != null:
			hovered_attack_target = null
			_update_unit_info_panel(selected_unit)
		return

	var target: UnitMarker = _attack_target_under_mouse()
	if target != hovered_attack_target:
		hovered_attack_target = target
	if target != null:
		if preview_context.get("defender", null) != target:
			preview_target_locked_by_ui = false
			preview_context.clear()
		_show_attack_preview(hovered_attack_target)
	else:
		# Hover is transient. Leaving an enemy tile must not clear the formal
		# combat focus; only an explicit cancel/action may clear preview_context.
		if _preview_context_is_valid():
			preview_target_locked_by_ui = _is_pointer_over_battle_preview_hud()
			_hide_tile_tooltip_immediately()
			return
		preview_target_locked_by_ui = false
		var city_key: String = _attack_city_target_key_under_mouse()
		if city_key != "":
			_show_city_defense_attack_preview(city_key)
		else:
			_update_unit_info_panel(selected_unit)


func _attack_city_target_key_under_mouse() -> String:
	var key: String = _tile_key_under_mouse()
	if key == "":
		return ""
	var target_value: Variant = attack_targets.get(key, null)
	if typeof(target_value) != TYPE_DICTIONARY:
		return ""
	var target_data: Dictionary = target_value as Dictionary
	if String(target_data.get("type", "")) != "city_defense":
		return ""
	return key


func _update_tile_tooltip(delta: float) -> void:
	if tile_tooltip == null:
		return
	if _is_pointer_over_battle_preview_hud():
		_hide_tile_tooltip_immediately()
		return
	if _is_pointer_in_terrain_hover_exclusion_zone():
		_hide_tile_tooltip_immediately()
		return
	if _is_inspection_input_blocked() or (turn_income_overlay != null and turn_income_overlay.visible):
		_hide_tile_tooltip_immediately()
		return

	if tile_tooltip.is_pointer_over_tooltip():
		tooltip_hide_elapsed = 0.0
		return

	if _is_pointer_over_city_panel():
		_hide_tile_tooltip_immediately()
		return

	if _unit_under_mouse() != null:
		_hide_tile_tooltip_immediately()
		return

	var key: String = _tile_key_under_mouse()
	if key == "":
		tooltip_hover_key = ""
		if province_building_marker_layer != null and is_instance_valid(province_building_marker_layer):
			(province_building_marker_layer as ProvinceBuildingMarkerLayer).set_hovered_tile("")
		tooltip_hover_elapsed = 0.0
		_update_tile_tooltip_hide_timer(delta)
		return

	if key != tooltip_hover_key:
		tooltip_hover_key = key
		if province_building_marker_layer != null and is_instance_valid(province_building_marker_layer):
			(province_building_marker_layer as ProvinceBuildingMarkerLayer).set_hovered_tile(key)
		tooltip_hover_elapsed = 0.0
		tooltip_hide_elapsed = 0.0
		return

	if tile_tooltip.visible and tooltip_visible_key == key:
		tooltip_hide_elapsed = 0.0
		tile_tooltip.update_screen_position()
		return

	tooltip_hover_elapsed += delta
	if tooltip_hover_elapsed >= TILE_TOOLTIP_SHOW_DELAY:
		tooltip_visible_key = key
		tooltip_hide_elapsed = 0.0
		tile_tooltip.show_tile_info(_tile_tooltip_info(key))


func _is_pointer_in_terrain_hover_exclusion_zone() -> bool:
	var scene: Node = get_tree().current_scene
	if scene != null and scene.has_method("is_pointer_over_top_hud"):
		return bool(scene.call("is_pointer_over_top_hud"))
	return false


func _hide_tile_tooltip_immediately() -> void:
	tooltip_hover_key = ""
	tooltip_visible_key = ""
	tooltip_hover_elapsed = 0.0
	tooltip_hide_elapsed = 0.0
	if province_building_marker_layer != null and is_instance_valid(province_building_marker_layer):
		(province_building_marker_layer as ProvinceBuildingMarkerLayer).set_hovered_tile("")
	if tile_tooltip != null:
		tile_tooltip.hide_tooltip()


func _update_tile_tooltip_hide_timer(delta: float) -> void:
	if tile_tooltip == null or not tile_tooltip.visible:
		tooltip_hide_elapsed = 0.0
		tooltip_visible_key = ""
		return

	tooltip_hide_elapsed += delta
	if tooltip_hide_elapsed >= TILE_TOOLTIP_HIDE_DELAY:
		tile_tooltip.hide_tooltip()
		tooltip_visible_key = ""
		tooltip_hide_elapsed = 0.0


func _tile_key_under_mouse() -> String:
	var local_position: Vector2 = to_local(get_global_mouse_position()) - origin
	var axial: Vector2i = HexMathScript.pixel_to_axial_round(local_position, hex_size)
	var key: String = _tile_key(axial.x, axial.y)
	if not tile_lookup.has(key):
		return ""
	return key


func _tile_tooltip_info(key: String) -> Dictionary:
	var terrain: String = String(tile_lookup.get(key, ""))
	var terrain_data: Dictionary = _tooltip_terrain_data(terrain)
	var has_road: bool = bool(road_lookup.get(key, false))
	var edge_tags: Dictionary = _tile_adjacent_river_tags(key)
	var terrain_name: String = String(terrain_data.get("name", "未知地形"))
	if battle_scenario_director != null and battle_scenario_director.has_method("scenario_tile_effect_for_coord"):
		var scenario_effect: Dictionary = battle_scenario_director.scenario_tile_effect_for_coord(_coord_from_key(key))
		var effect_tooltip := String(scenario_effect.get("tooltip", ""))
		if not effect_tooltip.is_empty():
			terrain_name += "\n" + effect_tooltip
	var building_value: Variant = province_building_by_tile_key.get(key, {})
	if typeof(building_value) == TYPE_DICTIONARY:
		var building_data: Dictionary = building_value as Dictionary
		var building_type: String = String(building_data.get("building_type", ""))
		if building_type in PROVINCE_DEFENSE_BUILDING_TYPES:
			var hp: int = int(building_data.get("hp", 0))
			var max_hp: int = int(building_data.get("max_hp", 0))
			var attack_range: int = int(_building_level_data(building_type, 1).get("range", 0))
			var status_text: String = "\u53ef\u653b\u51fb"
			if bool(building_data.get("destroyed", false)) or hp <= 0:
				status_text = "\u5df2\u6467\u6bc1"
			elif building_type == "bastion" and turn_number < int(building_data.get("visible_turn", 0)):
				status_text = "\u5efa\u8bbe\u4e2d\uff0c\u5269\u4f59 %d \u56de\u5408\u51fa\u73b0" % [int(building_data.get("visible_turn", 0)) - turn_number]
			elif turn_number < int(building_data.get("ready_turn", 0)):
				var turns_remaining: int = int(building_data.get("ready_turn", 0)) - turn_number
				status_text = ("\u5efa\u8bbe\u4e2d" if building_type == "wooden_fort" else "\u51c6\u5907\u4e2d") + "\uff0c\u5269\u4f59 %d \u56de\u5408\u53ef\u653b\u51fb" % [turns_remaining]
			elif int(building_data.get("last_attack_turn", -1)) == turn_number:
				status_text = "\u672c\u56de\u5408\u5df2\u653b\u51fb"
			terrain_name += "\n\u5efa\u7b51\uff1a%s\n\u751f\u547d\u503c\uff1a%d/%d\n\u5c04\u7a0b\uff1a%d\n\u72b6\u6001\uff1a%s" % [
				_province_building_display_name(building_type), hp, max_hp, attack_range, status_text
			]
		elif building_type == "township":
			var hp: int = int(building_data.get("hp", 0))
			var max_hp: int = int(building_data.get("max_hp", 80))
			var housing: int = 10 if _is_tile_adjacent_to_river_or_lake(key) else 8
			var status_text: String = "\u6b63\u5e38"
			if bool(building_data.get("occupied", false)):
				status_text = "\u5df2\u88ab %s \u5360\u9886\uff0c\u539f\u57ce\u5e02\u52a0\u6210\u5931\u6548" % _faction_display_name(String(building_data.get("occupied_by_faction", "neutral")))
			elif hp <= 0:
				status_text = "\u53ef\u88ab\u5360\u9886"
			elif hp < max_hp:
				status_text = "\u53d7\u635f"
			elif not _is_township_effective(building_data):
				status_text = "\u539f\u4e2d\u5fc3\u57ce\u5e02\u52a0\u6210\u5931\u6548"
			terrain_name += "\n\u5efa\u7b51\uff1a\u4e61\u9547\nHP\uff1a%d/%d\n\u72b6\u6001\uff1a%s\n\u6536\u76ca\uff1a\u91d1\u5e01 +15\uff0c\u4f4f\u623f +%d\n\u57ce\u9632\u52a0\u6210\uff1a\u4e2d\u5fc3\u57ce\u5e02\u57ce\u9632 +10%%" % [hp, max_hp, status_text, housing]
		elif building_type in PRODUCTION_PROVINCE_BUILDING_TYPES:
			terrain_name += "\n" + _province_building_display_name(building_type)

	return {
		"key": key,
		"terrain_name": terrain_name,
		"has_road": has_road,
		"has_river": bool(edge_tags.get("has_river", false)),
		"has_bridge": bool(edge_tags.get("has_bridge", false)),
		"move_text": _tooltip_move_text(terrain, terrain_data, has_road),
		"cavalry_move_text": _tooltip_move_text_for_class(terrain, terrain_data, has_road, "cavalry"),
		"attack_bonus": _tooltip_bonus_map(terrain_data, "attack_bonus"),
		"defense_bonus": _tooltip_bonus_map(terrain_data, "defense_bonus"),
		"city_effect": _tooltip_city_effect_data(key)
	}


func _tooltip_city_effect_data(key: String) -> Dictionary:
	var city_value: Variant = city_lookup.get(key, null)
	if typeof(city_value) != TYPE_DICTIONARY:
		return {}

	var city_data: Dictionary = city_value as Dictionary
	var level: int = int(city_data.get("defense_level", 1))
	return {
		"level": level,
		"defense_hp": int(city_data.get("defense_hp", 0)),
		"defense_max_hp": int(city_data.get("defense_max_hp", _city_defense_max_hp(level))),
		"garrison_damage_reduction": _city_garrison_damage_reduction(level),
		"garrison_heal_percent": _city_garrison_heal_percent(level),
		"is_besieged": bool(city_data.get("is_besieged", false))
	}


func _tooltip_terrain_data(terrain: String) -> Dictionary:
	var terrain_value: Variant = terrain_config.get(terrain, {})
	if typeof(terrain_value) == TYPE_DICTIONARY:
		return terrain_value as Dictionary
	return {}


func _tooltip_move_text(terrain: String, terrain_data: Dictionary, has_road: bool) -> String:
	return _tooltip_move_text_for_class(terrain, terrain_data, has_road, "")


func _tooltip_move_text_for_class(terrain: String, terrain_data: Dictionary, has_road: bool, unit_class: String) -> String:
	if _tooltip_is_impassable(terrain, terrain_data):
		return "不可通行"

	if _tooltip_road_applies(terrain, terrain_data, has_road):
		if terrain == "mountain":
			return "2"
		return "1"

	if unit_class == "cavalry" and terrain_data.has("cavalry_move_cost"):
		return "%d" % int(terrain_data.get("cavalry_move_cost", terrain_data.get("move_cost", 0)))

	return "%d" % int(terrain_data.get("move_cost", 0))


func _tooltip_is_impassable(terrain: String, terrain_data: Dictionary) -> bool:
	if battle_scenario_director != null:
		var scenario_override := battle_scenario_director.scenario_terrain_passable_override(terrain, null)
		if scenario_override >= 0:
			return scenario_override == 0
	if not bool(terrain_data.get("passable", true)):
		return true
	if _is_water_terrain(terrain):
		return false
	return not bool(terrain_data.get("land_passable", true))


func _tooltip_road_applies(terrain: String, terrain_data: Dictionary, has_road: bool) -> bool:
	if not has_road:
		return false
	if _is_water_terrain(terrain):
		return false
	if _tooltip_is_impassable(terrain, terrain_data):
		return false
	return true


func _tooltip_bonus_map(terrain_data: Dictionary, field_name: String) -> Dictionary:
	var result: Dictionary = {
		"infantry": 0.0,
		"cavalry": 0.0,
		"ranged": 0.0
	}
	var bonus_value: Variant = terrain_data.get(field_name, {})
	if typeof(bonus_value) == TYPE_DICTIONARY:
		var bonus_data: Dictionary = bonus_value as Dictionary
		result["infantry"] = float(bonus_data.get("infantry", 0.0))
		result["cavalry"] = float(bonus_data.get("cavalry", 0.0))
		result["ranged"] = float(bonus_data.get("ranged", 0.0))
	elif typeof(bonus_value) == TYPE_FLOAT or typeof(bonus_value) == TYPE_INT:
		var bonus: float = float(bonus_value)
		result["infantry"] = bonus
		result["cavalry"] = bonus
		result["ranged"] = bonus

	return result


func _tile_adjacent_river_tags(key: String) -> Dictionary:
	var result: Dictionary = {
		"has_river": false,
		"has_bridge": false
	}

	var parts: PackedStringArray = key.split(",")
	if parts.size() < 2:
		return result

	var q: int = int(parts[0])
	var r: int = int(parts[1])
	for neighbor: Vector2i in _neighbors(Vector2i(q, r)):
		var neighbor_key: String = _tile_key(neighbor.x, neighbor.y)
		if not tile_lookup.has(neighbor_key):
			continue

		var edge_data: Dictionary = _river_edge_data_between(q, r, neighbor.x, neighbor.y)
		if edge_data.is_empty():
			continue

		result["has_river"] = true
		if bool(edge_data.get("bridge", false)):
			result["has_bridge"] = true

	return result


func _is_tile_adjacent_to_river_or_lake(tile_key: String) -> bool:
	var river_tags: Dictionary = _tile_adjacent_river_tags(tile_key)
	if bool(river_tags.get("has_river", false)):
		return true

	var parts: PackedStringArray = tile_key.split(",")
	if parts.size() < 2:
		return false

	var q: int = int(parts[0])
	var r: int = int(parts[1])
	for neighbor: Vector2i in _neighbors(Vector2i(q, r)):
		var neighbor_key: String = _tile_key(neighbor.x, neighbor.y)
		if _is_water_terrain(String(tile_lookup.get(neighbor_key, ""))):
			return true
	return false


func _attack_target_under_mouse() -> UnitMarker:
	var mouse_position: Vector2 = get_global_mouse_position()

	for target_value: Variant in attack_targets.values():
		if not (target_value is UnitMarker):
			continue

		var target: UnitMarker = target_value as UnitMarker
		if target == null or not is_instance_valid(target):
			continue

		if fog_of_war != null and not fog_of_war.is_entity_visible_to_player(target):
			continue
		if target.global_position.distance_to(mouse_position) <= target.marker_radius:
			return target

	return null


func _unit_under_mouse() -> UnitMarker:
	var mouse_position: Vector2 = get_global_mouse_position()

	for unit_value: Variant in unit_lookup.values():
		var unit: UnitMarker = unit_value as UnitMarker
		if unit == null or not is_instance_valid(unit):
			continue

		if unit.global_position.distance_to(mouse_position) <= unit.marker_radius:
			return unit

	return null


func _show_attack_preview(target: UnitMarker) -> void:
	if battle_panel == null or selected_unit == null:
		return
	if target == null or not is_instance_valid(target):
		return

	var origin_hex: Vector2i = Vector2i(selected_unit.q, selected_unit.r)
	var target_hex: Vector2i = Vector2i(target.q, target.r)
	var can_target_counter: bool = _can_counterattack(target, selected_unit)
	var classification: Dictionary = _classify_combat_target(selected_unit, target, origin_hex, target_hex, can_target_counter)
	_print_combat_classification_debug(classification)

	var attack_preview_data: Dictionary = _calculate_damage_range(selected_unit, target)
	attack_preview_data["target_type"] = String(classification.get("target_type", "unit"))
	var target_city_info: Dictionary = {}
	if bool(classification.get("attack_hits_city", false)) and String(classification.get("target_type", "unit")) == "garrisoned_city":
		var target_city_key: String = String(classification.get("target_city_key", ""))
		var target_city_data: Dictionary = classification.get("target_city", {}) as Dictionary
		if target_city_key != "" and not target_city_data.is_empty():
			attack_preview_data["city_range"] = _calculate_city_defense_damage_range(selected_unit, target_city_key, target_city_data)
			target_city_info = _battle_city_info(target_city_key, target_city_data)

	var counter_preview_data: Dictionary = {}
	if can_target_counter:
		counter_preview_data = _calculate_damage_range(target, selected_unit, true)
		counter_preview_data["target_type"] = "unit"
		if bool(classification.get("counter_hits_city", false)):
			var origin_city_key: String = String(classification.get("origin_city_key", ""))
			var origin_city_data: Dictionary = classification.get("origin_city", {}) as Dictionary
			if origin_city_key != "" and not origin_city_data.is_empty() and int(origin_city_data.get("defense_hp", 0)) > 0:
				counter_preview_data["city_range"] = _calculate_city_defense_damage_range(target, origin_city_key, origin_city_data)

	# A live target/attack preview is a higher-priority facing request than the
	# previous movement direction, so both textured units visibly face each other.
	_face_units_towards_each_other(selected_unit, target)
	battle_panel.set_state(selected_unit, target, attack_preview_data, counter_preview_data, can_target_counter, target_city_info)
	preview_context = {
		"attacker": selected_unit,
		"defender": target,
		"source_tile": _tile_key(selected_unit.q, selected_unit.r),
		"target_tile": _tile_key(target.q, target.r)
	}
	preview_context = {
		"attacker": selected_unit,
		"defender": target,
		"source_tile": _tile_key(selected_unit.q, selected_unit.r),
		"target_tile": _tile_key(target.q, target.r)
	}


func _is_pointer_over_battle_preview_hud() -> bool:
	if battle_panel == null or not battle_panel.is_visible_in_tree():
		return false
	var mouse_position := get_viewport().get_mouse_position()
	if battle_panel.get_global_rect().has_point(mouse_position):
		return true
	var drawer := battle_panel.get_node_or_null("CombatDetailPanel") as Control
	return drawer != null and drawer.visible and drawer.get_global_rect().has_point(mouse_position)


func _preview_context_is_valid() -> bool:
	var context_attacker: UnitMarker = preview_context.get("attacker", null) as UnitMarker
	var context_defender: UnitMarker = preview_context.get("defender", null) as UnitMarker
	return context_attacker != null and is_instance_valid(context_attacker) and context_attacker.hp > 0 and context_defender != null and is_instance_valid(context_defender) and context_defender.hp > 0


func _on_battle_preview_cleared() -> void:
	preview_target_locked_by_ui = false
	preview_context.clear()


func _on_battle_details_opened() -> void:
	if _preview_context_is_valid():
		preview_target_locked_by_ui = true
		_hide_tile_tooltip_immediately()


func _show_city_defense_attack_preview(city_key: String) -> void:
	if battle_panel == null or selected_unit == null:
		return

	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return

	var city_data: Dictionary = city_value as Dictionary
	var origin_hex: Vector2i = Vector2i(selected_unit.q, selected_unit.r)
	var target_hex: Vector2i = _coord_from_key(city_key)
	var classification: Dictionary = _classify_combat_target(selected_unit, null, origin_hex, target_hex, false)
	_print_combat_classification_debug(classification)
	if not bool(classification.get("attack_hits_city", false)):
		return

	var attack_preview_data: Dictionary = _calculate_city_defense_damage_range(selected_unit, city_key, city_data)
	attack_preview_data["target_type"] = "city_defense"

	# 计算城墙反击预览
	var wall_counter: Dictionary = _get_city_wall_counterattack_damage_range(selected_unit, city_key, city_data)
	var counter_preview_data: Dictionary = {}
	var can_wall_counter: bool = wall_counter.get("can_counter", false)
	if can_wall_counter:
		counter_preview_data = {
			"min": wall_counter.get("min", 0),
			"max": wall_counter.get("max", 0),
			"target_type": "city_wall",
			"base_attack": int(city_data.get("defense_level", 1)),
			"attack_bonus": 0.0,
			"defense_bonus": 0.0
		}

	battle_panel.set_state(selected_unit, null, attack_preview_data, counter_preview_data, can_wall_counter, _battle_city_info(city_key, city_data))


func _battle_city_info(city_key: String, city_data: Dictionary) -> Dictionary:
	return {
		"name": String(city_data.get("name", "")),
		"owner": String(city_data.get("owner", "neutral")),
		"level": int(city_data.get("defense_level", 1)),
		"defense_hp": int(city_data.get("defense_hp", 0)),
		"defense_max_hp": int(city_data.get("defense_max_hp", _city_defense_max_hp(int(city_data.get("defense_level", 1))))),
		"city_key": city_key
	}


func _get_city_at_hex_exact(hex: Vector2i) -> Dictionary:
	var city_key: String = _tile_key(hex.x, hex.y)
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return {}
	return {
		"city_key": city_key,
		"city_data": city_value as Dictionary
	}


func _classify_combat_target(attacker: UnitMarker, defender: UnitMarker, origin_hex: Vector2i, target_hex: Vector2i, counter_will_happen: bool) -> Dictionary:
	var origin_city_lookup: Dictionary = _get_city_at_hex_exact(origin_hex)
	var target_city_lookup: Dictionary = _get_city_at_hex_exact(target_hex)
	var origin_city_data: Dictionary = {}
	var target_city_data: Dictionary = {}
	var origin_city_key: String = ""
	var target_city_key: String = ""

	if not origin_city_lookup.is_empty():
		origin_city_key = String(origin_city_lookup.get("city_key", ""))
		origin_city_data = origin_city_lookup.get("city_data", {}) as Dictionary
	if not target_city_lookup.is_empty():
		target_city_key = String(target_city_lookup.get("city_key", ""))
		target_city_data = target_city_lookup.get("city_data", {}) as Dictionary

	var target_has_enemy_unit: bool = false
	if defender != null and is_instance_valid(defender):
		target_has_enemy_unit = defender.q == target_hex.x and defender.r == target_hex.y and _is_enemy_faction(attacker.faction, defender.faction)

	var attack_hits_city: bool = not target_city_data.is_empty() and _is_city_owned_by_other_faction(target_city_data, attacker.faction)
	var counter_hits_city: bool = counter_will_happen and not origin_city_data.is_empty() and String(origin_city_data.get("owner", "neutral")) == attacker.faction
	var target_type: String = "none"
	if attack_hits_city and target_has_enemy_unit:
		target_type = "garrisoned_city"
	elif attack_hits_city:
		target_type = "city_defense"
	elif target_has_enemy_unit:
		target_type = "unit"

	return {
		"origin_hex": origin_hex,
		"target_hex": target_hex,
		"origin_city_key": origin_city_key,
		"origin_city": origin_city_data,
		"target_city_key": target_city_key,
		"target_city": target_city_data,
		"target_type": target_type,
		"attack_hits_city": attack_hits_city,
		"counter_hits_city": counter_hits_city
	}


func _print_combat_classification_debug(classification: Dictionary) -> void:
	var origin_hex: Vector2i = classification.get("origin_hex", Vector2i(-999999, -999999)) as Vector2i
	var target_hex: Vector2i = classification.get("target_hex", Vector2i(-999999, -999999)) as Vector2i
	var origin_city: Dictionary = classification.get("origin_city", {}) as Dictionary
	var target_city: Dictionary = classification.get("target_city", {}) as Dictionary
	var origin_city_name: String = String(origin_city.get("name", "null")) if not origin_city.is_empty() else "null"
	var target_city_name: String = String(target_city.get("name", "null")) if not target_city.is_empty() else "null"
	var signature: String = "%s,%s|%s,%s|%s|%s|%s|%s" % [
		origin_hex.x,
		origin_hex.y,
		target_hex.x,
		target_hex.y,
		String(classification.get("target_type", "none")),
		origin_city_name,
		target_city_name,
		str(bool(classification.get("attack_hits_city", false))) + "/" + str(bool(classification.get("counter_hits_city", false)))
	]
	if signature == last_combat_classify_debug_signature:
		return
	last_combat_classify_debug_signature = signature
	print(
		"COMBAT_CLASSIFY origin=%s target=%s origin_city=%s target_city=%s target_type=%s attack_hits_city=%s counter_hits_city=%s"
		% [
			str(origin_hex),
			str(target_hex),
			origin_city_name,
			target_city_name,
			String(classification.get("target_type", "none")),
			str(bool(classification.get("attack_hits_city", false))),
			str(bool(classification.get("counter_hits_city", false)))
		]
	)


func _faction_display_name(faction: String) -> String:
	if faction == "kingdom":
		return "王国"
	if faction == "clan":
		return "氏族"
	if faction == "neutral":
		return "中立"
	return faction


func _on_end_turn_pressed() -> void:
	print("END_TURN_BUTTON_PRESSED")
	preview_target_locked_by_ui = false
	preview_context.clear()
	if game_over or _is_command_input_blocked():
		return
	set_command_input_locked(true)

	_hide_city_panel()
	_clear_undo_move()
	_clear_selection()
	_update_unit_info_panel(null)
	_update_all_city_siege_status()
	_process_environmental_statuses()
	_process_status_turn_end_for_faction("kingdom")
	_recover_all_city_defenses()
	last_kingdom_income = _collect_city_income("kingdom")
	print("Income collected for player at end of turn %d" % turn_number)
	print("End Turn. Current turn = %d" % turn_number)
	if battle_scenario_director != null and battle_scenario_director.is_scenario("chapter1_dense_forest_battle"):
		await _run_stage3_interleaved_ai_turn()
	else:
		await _run_ally_ai_turn()
		if game_over:
			return
		await _run_ai_turn()
	if game_over:
		return

	# Stage 1's deadline is a complete-round settlement point. All calls made
	# during the player, ally, or enemy phase keep the deadline unresolved;
	# this final check runs after both AI phases and before the next player turn.
	if _settle_stage1_after_full_round():
		return
	if game_over:
		return

	turn_number += 1
	_start_player_turn()


func _on_undo_move_pressed() -> void:
	if _is_input_blocked() or game_over or current_phase != "Player Turn" or last_move_undo.is_empty():
		print("No move to undo.")
		return

	var unit_value: Variant = last_move_undo.get("unit", null)
	var unit: UnitMarker = unit_value as UnitMarker
	if unit == null or not is_instance_valid(unit):
		_clear_undo_move()
		print("No move to undo.")
		return
	if not _is_player_controlled(unit) or unit.has_attacked:
		_clear_undo_move()
		print("No move to undo.")
		return

	var from_q: int = int(last_move_undo.get("from_q", unit.q))
	var from_r: int = int(last_move_undo.get("from_r", unit.r))
	var to_q: int = int(last_move_undo.get("to_q", unit.q))
	var to_r: int = int(last_move_undo.get("to_r", unit.r))
	if unit.q != to_q or unit.r != to_r:
		_clear_undo_move()
		print("No move to undo.")
		return

	var current_key: String = _tile_key(unit.q, unit.r)
	var original_key: String = _tile_key(from_q, from_r)
	if _is_tile_blocked_by_province_defense_building(original_key):
		_clear_undo_move()
		print("UNDO_MOVE_BLOCKED_BY_PROVINCE_DEFENSE_BUILDING tile=%s" % original_key)
		return
	_clear_highlights()
	if selected_unit != null and selected_unit != unit:
		selected_unit.set_selected(false)

	# Remove from current lookup (check both slots)
	if unit.uses_auxiliary_slot:
		if engineer_lookup.get(current_key) == unit:
			engineer_lookup.erase(current_key)
	else:
		if unit_lookup.get(current_key) == unit:
			unit_lookup.erase(current_key)

	unit.set_axial_position(from_q, from_r, origin + HexMathScript.axial_to_pixel(from_q, from_r, hex_size))
	unit.move_points_remaining = int(last_move_undo.get("previous_move_points_remaining", unit.move_points_remaining))
	unit.tiles_moved_this_turn = int(last_move_undo.get("previous_tiles_moved_this_turn", unit.tiles_moved_this_turn))
	unit.moved = unit.move_points_remaining <= 0

	# Write to correct lookup
	if unit.uses_auxiliary_slot:
		engineer_lookup[original_key] = unit
	else:
		unit_lookup[original_key] = unit

	# 鍒锋柊鍙屾Ы鍚屾牸甯冨眬
	_refresh_tile_unit_layout(current_key)
	_refresh_tile_unit_layout(original_key)

	var captured_city_key: String = String(last_move_undo.get("captured_city_key", ""))
	var previous_city_owner: String = String(last_move_undo.get("previous_city_owner", ""))
	if captured_city_key != "" and previous_city_owner != "":
		_set_city_owner_for_key(captured_city_key, previous_city_owner)

	selected_unit = unit
	selected_unit.set_selected(true)
	print(
		"Undo move: %s from=(%d,%d) back_to=(%d,%d)"
		% [unit.unit_name, to_q, to_r, from_q, from_r]
	)

	last_move_undo.clear()
	_update_undo_button()
	_update_unit_info_panel(selected_unit)

	if selected_unit.move_points_remaining > 0:
		reachable_tiles = _calculate_movement_range(selected_unit)
		_show_reachable_tiles()

	if not selected_unit.has_attacked and selected_unit.can_take_active_action():
		attack_targets = _calculate_attack_targets(selected_unit)
		_show_attack_targets()
	_refresh_province_defense_attack_buttons()


func _start_player_turn() -> void:
	ai_playback_mode = "WATCH"
	current_phase = "Player Turn"
	_request_player_turn_camera_return("phase_start")
	set_command_input_locked(false)
	set_inspection_input_locked(false)
	_clear_undo_move()
	_exit_wall_attack_mode()
	_exit_province_defense_attack_mode()
	_update_all_city_siege_status()
	_heal_garrisons_for_faction("kingdom")
	_process_city_production_for_faction("kingdom")
	_process_wall_construction_for_faction("kingdom")

	for unit in _units_for_faction("kingdom"):
		unit.move_points_remaining = unit.move
		unit.moved = unit.move_points_remaining <= 0
		unit.has_attacked = false
		unit.has_counterattacked = false
		unit.tiles_moved_this_turn = 0
		unit.extra_ranged_attacks_used = 0
	if general_registry != null:
		general_registry.apply_turn_start_effects(turn_number, _units_for_faction("kingdom"))

	for unit in _units_for_faction("clan"):
		unit.has_attacked = false
		unit.has_counterattacked = false
		unit.tiles_moved_this_turn = 0
		unit.extra_ranged_attacks_used = 0
	if general_registry != null:
		general_registry.apply_turn_start_effects(turn_number, _units_for_faction("clan"))
	_apply_turn_start_abilities("kingdom")
	_allocate_nitre_for_faction("kingdom")

	# Refresh all city markers to update wall attack button visibility
	for key_value: Variant in city_lookup.keys():
		var city_key: String = String(key_value)
		var city_value: Variant = city_lookup.get(city_key, {})
		if typeof(city_value) == TYPE_DICTIONARY:
			_refresh_city_marker_defense(city_key, city_value as Dictionary)
	if _update_province_defense_construction_states():
		_refresh_province_building_markers()
	else:
		_refresh_province_defense_attack_buttons()

	_update_turn_label()
	_update_undo_button()
	if battle_scenario_director != null:
		battle_scenario_director.on_round_started(turn_number)
	print("Player Turn Start: turn=%d" % turn_number)
	_stage3_resource_trace("T9 Player Turn starts")
	if turn_number > 1:
		_show_turn_income_overlay(last_kingdom_income)


func _run_stage3_interleaved_ai_turn() -> void:
	if battle_scenario_director == null or game_over:
		return
	reserved_unit_destination_keys.clear()
	_ai_try_wall_attacks()
	current_phase = "AI Turn"
	set_command_input_locked(true)
	set_inspection_input_locked(false)
	_update_ai_playback_button()
	_update_turn_label()
	print("STAGE3_INTERLEAVED_AI_START round=%d" % turn_number)
	for commander_id: String in battle_scenario_director.stage3_phase_order():
		if commander_id in ["PLAYER", "NEXT ROUND"]:
			continue
		var controller := "ally_ai" if commander_id in ["jaye_dense_forest_army", "herman_border_army"] else "enemy_ai"
		print("STAGE3_PHASE_START round=%d commander=%s controller=%s" % [turn_number, commander_id, controller])
		for unit: UnitMarker in _units_for_controller(controller).duplicate():
			if unit == null or not is_instance_valid(unit) or unit.hp <= 0:
				continue
			if _ai_commander_id_for(unit) != commander_id or not _scenario_unit_is_active(unit):
				continue
			unit.move_points_remaining = unit.move
			unit.moved = false
			unit.has_attacked = false
			unit.tiles_moved_this_turn = 0
			unit.extra_ranged_attacks_used = 0
			_run_stage3_ai_for_unit(unit, commander_id)
			await _await_ai_playback_step()
		if game_over:
			return
	print("STAGE3_INTERLEAVED_AI_END round=%d" % turn_number)
	_process_status_turn_end_for_faction("clan")
	_update_all_city_siege_status()
	battle_scenario_director.notify_clan_phase_finished(turn_number)
	_check_game_over()
	if not game_over:
		set_command_input_locked(false)


func _run_stage3_ai_for_unit(unit: UnitMarker, _commander_id: String) -> void:
	var group_id := String(unit.get_meta("scenario_group", ""))
	var state := battle_scenario_director.stage3_ai_state(group_id)
	var target := battle_scenario_director.stage3_target_coord(group_id, state)
	if group_id in ["clan_river_guard_1", "clan_river_guard_2", "clan_southwest_garrison"]:
		_ai_try_attack(unit)
		return
	if group_id == "clan_elite_field_army" and state in ["HOLD_AND_COUNTER_HERMAN", "DEMORALIZED_HOLD"]:
		_ai_try_attack(unit)
		return
	if group_id == "clan_southeast_garrison" and state in ["HOLD_CITY_4", "DEMORALIZED_HOLD"]:
		_ai_try_attack(unit)
		return
	if target == Vector2i(-1, -1):
		_ai_try_attack(unit)
		return
	var bypass := group_id == "herman_border_army" and state == "BYPASS_AND_SEIZE_CITY_4"
	if not bypass:
		_ai_try_attack(unit)
	_move_ai_unit_toward_coordinate(unit, target, target, 99)
	if bypass:
		_ai_try_attack(unit)


func _run_ai_turn() -> void:
	if game_over:
		return

	# Encoding-damaged comment removed.
	reserved_unit_destination_keys.clear()

	current_phase = "AI Turn"
	set_command_input_locked(true)
	set_inspection_input_locked(false)
	_update_ai_playback_button()
	_refresh_province_defense_attack_buttons()
	_update_turn_label()
	_update_undo_button()
	print("AI Turn Start")
	_update_all_city_siege_status()
	_heal_garrisons_for_faction("clan")
	_process_city_production_for_faction("clan")
	_process_wall_construction_for_faction("clan")
	_ai_start_city_production()
	_apply_turn_start_abilities("clan")
	_allocate_nitre_for_faction("clan")
	_ai_try_wall_attacks()

	var enemy_order: Array[String] = battle_scenario_director.ai_turn_order("enemy_ai") if battle_scenario_director != null else []
	if enemy_order.is_empty():
		enemy_order = [""]
	for commander_id: String in enemy_order:
		for unit in _units_for_controller("enemy_ai"):
			if game_over:
				break
			if unit == null or unit.hp <= 0:
				continue
			if not commander_id.is_empty() and _ai_commander_id_for(unit) != commander_id:
				continue
			if not _scenario_unit_is_active(unit):
				if commander_id == "clan_southern_reinforcement":
					print("[XuanheAI] group=clan_southern_reinforcement state=HOLD_HIGH_BRIDGE_TOWN active=false round=%d unit=%s coord=(%d,%d)" % [turn_number, unit.runtime_id, unit.q, unit.r])
				continue

			print("AI unit acting: %s commander=%s" % [unit.unit_name, _ai_commander_id_for(unit)])
			unit.move_points_remaining = unit.move
			unit.moved = false
			unit.has_attacked = false
			unit.tiles_moved_this_turn = 0
			unit.extra_ranged_attacks_used = 0
			if battle_scenario_director != null and battle_scenario_director.is_scenario("chapter1_greenwater_outpost"):
				_run_stage1_enemy_ai(unit, commander_id)
				await _await_ai_playback_step()
				continue

			if battle_scenario_director != null and battle_scenario_director.is_scenario("chapter1_xuanhe_high_bridge") and not commander_id.is_empty():
				_run_xuanhe_enemy_ai(unit, commander_id)
				await _await_ai_playback_step()
				continue
			if _ai_try_attack(unit):
				await _await_ai_playback_step()
				continue

			if _ai_try_pillage(unit):
				await _await_ai_playback_step()
				continue

			_ai_move_toward_city_objective(unit)
			if game_over:
				break
			_ai_try_attack(unit)
			await _await_ai_playback_step()

	_process_status_turn_end_for_faction("clan")
	_advance_boss_turns_for_faction("clan")
	_update_all_city_siege_status()
	_collect_city_income("clan")
	print("Income collected for clan at end of turn %d" % turn_number)
	print("AI Turn End")
	if battle_scenario_director != null:
		battle_scenario_director.notify_clan_phase_finished(turn_number)
	_check_game_over()
	if not game_over:
		set_command_input_locked(false)


func _run_ally_ai_turn() -> void:
	var allied_units: Array[UnitMarker] = _units_for_controller("ally_ai")
	if allied_units.is_empty() or game_over:
		return
	current_phase = "Ally AI Turn"
	set_command_input_locked(true)
	set_inspection_input_locked(false)
	_update_ai_playback_button()
	_update_turn_label()
	print("ALLY_AI_TURN_START units=%d" % allied_units.size())
	if battle_scenario_director != null and battle_scenario_director.is_scenario("chapter1_greenwater_outpost"):
		_stage1_ai2_repair_wall_if_needed()
	# Controllers share the Kingdom faction but not a strategic objective.
	var ally_order: Array[String] = battle_scenario_director.ai_turn_order("ally_ai") if battle_scenario_director != null else []
	if ally_order.is_empty():
		ally_order = ["greenwater_garrison", "jaye_army", ""]
	for commander_id: String in ally_order:
		for unit: UnitMarker in allied_units:
			if _ai_commander_id_for(unit) != commander_id:
				continue
			if unit == null or not is_instance_valid(unit) or unit.hp <= 0 or not _scenario_unit_is_active(unit):
				continue
			if int(unit.get_meta("cinematic_acted_round", -1)) == turn_number:
				continue
			unit.move_points_remaining = unit.move
			unit.moved = false
			unit.has_attacked = false
			unit.tiles_moved_this_turn = 0
			unit.extra_ranged_attacks_used = 0
			if commander_id == "greenwater_garrison":
				_run_greenwater_garrison_ai(unit)
				await _await_ai_playback_step()
				continue
			if commander_id == "jaye_greenwater_support":
				_run_stage1_jaye_support_ai(unit)
				await _await_ai_playback_step()
				continue
			if battle_scenario_director != null and battle_scenario_director.is_scenario("chapter1_greenwater_outpost") and commander_id == "jaye_defensive_garrison":
				_run_stage1_defensive_garrison_ai(unit)
				await _await_ai_playback_step()
				continue
			if battle_scenario_director != null and battle_scenario_director.is_scenario("chapter1_greenwater_outpost") and commander_id == "jaye_army":
				_run_stage1_jaye_ai(unit)
				await _await_ai_playback_step()
				continue
			if battle_scenario_director != null and battle_scenario_director.is_scenario("chapter1_xuanhe_high_bridge") and commander_id in ["jaye_bridge_army", "herman_border_army"]:
				_run_xuanhe_ally_ai(unit, commander_id)
				await _await_ai_playback_step()
				continue
			if _ai_try_attack(unit):
				await _await_ai_playback_step()
				continue
			_ai_move_toward_city_objective(unit)
			_ai_try_attack(unit)
			await _await_ai_playback_step()
	print("ALLY_AI_TURN_END")
	_occupancy_audit("ally_ai_phase_finished")


func stage1_split_jaye_support() -> void:
	if battle_scenario_director == null or not battle_scenario_director.is_scenario("chapter1_greenwater_outpost"):
		return
	var candidates: Array[UnitMarker] = []
	for unit: UnitMarker in _units_for_controller("ally_ai"):
		if unit == null or not is_instance_valid(unit) or unit.hp <= 0 or _ai_commander_id_for(unit) != "jaye_army":
			continue
		if unit.general_id == "narr_jaye":
			continue
		candidates.append(unit)
	candidates.sort_custom(func(a: UnitMarker, b: UnitMarker) -> bool:
			var ar := 0 if a.range_max <= 1 else (1 if a.unit_class == "ranged" else 2)
			var br := 0 if b.range_max <= 1 else (1 if b.unit_class == "ranged" else 2)
			return ar < br if ar != br else a.runtime_id < b.runtime_id
	)
	var support_count := mini(3, maxi(2, candidates.size() / 4))
	var selected: Array[String] = []
	for i in range(mini(support_count, candidates.size())):
		var unit := candidates[i]
		unit.set_meta("ai_commander_id", "jaye_greenwater_support")
		unit.set_meta("scenario_group", "jaye_greenwater_support")
		unit.set_meta("controller", "ally_ai")
		selected.append(unit.runtime_id)
	print("[Stage1JayeSupport] split_count=%d unit_ids=%s target=greenwater_outpost" % [selected.size(), str(selected)])


func _run_stage1_jaye_support_ai(unit: UnitMarker) -> void:
	var outpost := city_data_for_id("greenwater_outpost")
	if outpost.is_empty():
		return
	var target := Vector2i(int(outpost.get("q", 0)), int(outpost.get("r", 0)))
	if _hex_distance(Vector2i(unit.q, unit.r), target) <= 1:
		unit.set_meta("ai_commander_id", "greenwater_garrison")
		print("[Stage1JayeSupport] merged_to_greenwater_garrison unit=%s coord=(%d,%d)" % [unit.runtime_id, unit.q, unit.r])
		return
	if _ai_try_attack(unit):
		return
	_move_ai_unit_toward_coordinate(unit, target, target, 99)
	_ai_try_attack(unit)


func _run_stage1_jaye_ai(unit: UnitMarker) -> void:
	var jaye := city_data_for_id("jaye_rally_point")
	var target_city := city_data_for_id("clan_outpost_east")
	if jaye.is_empty() or target_city.is_empty():
		return
	var rally_coord := Vector2i(int(jaye.get("q", unit.q)), int(jaye.get("r", unit.r)))
	var target := Vector2i(int(target_city.get("q", unit.q)), int(target_city.get("r", unit.r)))
	var hp_ratio := float(unit.hp) / maxf(1.0, float(unit.max_hp))
	if unit.general_id == "narr_jaye" and hp_ratio < 0.50:
		# A wounded featured general withdraws toward his rally point and does not
		# spend the turn seeking a suicidal attack.
		print("[STAGE1_AI] group=jaye_army strategic_target=jaye_rally_point current_cell=(%d,%d) chosen_destination=(%d,%d) reason=jaye_low_hp" % [unit.q, unit.r, rally_coord.x, rally_coord.y])
		_move_ai_unit_toward_coordinate(unit, rally_coord, rally_coord, 4)
		return
	if _ai_try_attack(unit):
		return
	print("[STAGE1_AI] group=jaye_army strategic_target=clan_outpost_east current_cell=(%d,%d) chosen_destination=(%d,%d) reason=controlled_crossing" % [unit.q, unit.r, target.x, target.y])
	_move_ai_unit_toward_coordinate(unit, target, target, 99)
	_ai_try_attack(unit)


func _run_stage1_defensive_garrison_ai(unit: UnitMarker) -> void:
	var outpost := city_data_for_id("greenwater_outpost")
	if outpost.is_empty():
		return
	var target := Vector2i(int(outpost.get("q", unit.q)), int(outpost.get("r", unit.r)))
	if _stage1_defensive_try_attack(unit):
		return
	print("[STAGE1_AI] group=jaye_defensive_garrison strategic_target=greenwater_outpost current_cell=(%d,%d) chosen_destination=(%d,%d) reason=north_bank_defense" % [unit.q, unit.r, target.x, target.y])
	_move_ai_unit_toward_coordinate(unit, target, target, 99)
	_stage1_defensive_try_attack(unit)


func _stage1_defensive_try_attack(unit: UnitMarker) -> bool:
	if unit == null or unit.has_attacked or not unit.can_take_active_action():
		return false
	var best: UnitMarker = null
	var best_score := -999999
	for target_value: Variant in _calculate_attack_targets(unit).values():
		var target := target_value as UnitMarker
		if target == null or target.faction != "clan":
			continue
		if battle_scenario_director != null and not battle_scenario_director.stage1_defensive_coord_allowed(Vector2i(target.q, target.r)):
			continue
		var score := _ai_unit_attack_target_score(unit, target)
		if score > best_score:
			best = target
			best_score = score
	if best == null:
		return false
	_perform_attack(unit, best, "Stage1 Defensive Garrison Attack", "Unit defeated")
	return true


func _stage1_ai2_repair_wall_if_needed() -> void:
	var fortress := city_data_for_id("greenwater_outpost")
	if fortress.is_empty() or String(fortress.get("command_authority", "")) != "greenwater_garrison":
		return
	var wall_level := _city_wall_level(fortress)
	var wall_max_hp := int(fortress.get("wall_max_hp", 0))
	var wall_hp := int(fortress.get("wall_hp", 0))
	if wall_level <= 0 or wall_max_hp <= 0 or wall_hp >= wall_max_hp:
		return
	if int(fortress.get("stage1_last_wall_repair_turn", -1)) == turn_number:
		return
	var wall_data := _building_level_data("wall", wall_level)
	var repair_cost: Dictionary = wall_data.get("repair_cost", {}) as Dictionary
	if repair_cost.is_empty() or not _faction_has_resources("kingdom", repair_cost):
		print("[Stage1AI2] wall_repair_blocked city=greenwater_outpost wall_hp=%d/%d reason=resources" % [wall_hp, wall_max_hp])
		return
	_spend_faction_resources("kingdom", repair_cost)
	var repair_amount := maxi(1, floori(float(wall_max_hp) * 0.25))
	fortress["wall_hp"] = mini(wall_max_hp, wall_hp + repair_amount)
	fortress["stage1_last_wall_repair_turn"] = turn_number
	_refresh_city_marker_defense(_tile_key(int(fortress.get("q", 0)), int(fortress.get("r", 0))), fortress)
	print("[Stage1AI2] wall_repair city=greenwater_outpost wall_level=%d hp_before=%d hp_after=%d cost=%s" % [wall_level, wall_hp, int(fortress.get("wall_hp", 0)), str(repair_cost)])


func _run_stage1_enemy_ai(unit: UnitMarker, commander_id: String) -> void:
	var assignment := battle_scenario_director.stage1_strategy_assignment(String(unit.get_meta("scenario_group", commander_id)))
	if assignment == "PRESS_GREENWATER_OUTPOST":
		var outpost := city_data_for_id("greenwater_outpost")
		var target := Vector2i(int(outpost.get("q", unit.q)), int(outpost.get("r", unit.r)))
		if _ai_try_attack(unit):
			return
		_move_ai_unit_toward_coordinate(unit, target, target, 99)
		_ai_try_attack(unit)
		return
	if assignment == "INTERCEPT_JAYE":
		var jaye_target := battle_scenario_director.stage1_jaye_target_coord()
		if jaye_target == Vector2i(-1, -1):
			jaye_target = Vector2i(unit.q, unit.r)
		if _ai_try_attack(unit):
			return
		_move_ai_unit_toward_coordinate(unit, jaye_target, jaye_target, 99)
		_ai_try_attack(unit)
		return
	if assignment == "DEFEND_SOUTHERN_CITIES":
		var defense_target := battle_scenario_director.stage1_defense_city_coord(String(unit.get_meta("scenario_group", commander_id)))
		if _ai_try_attack(unit):
			return
		_move_ai_unit_toward_coordinate(unit, defense_target, defense_target, 99)
		_ai_try_attack(unit)
		return
	# Keep one rear group pressing the river so the breakthrough reduces pressure
	# without turning the response into an all-or-nothing switch.
	if _ai_try_attack(unit):
		return
	_ai_move_toward_city_objective(unit)
	_ai_try_attack(unit)


func _run_xuanhe_ally_ai(unit: UnitMarker, commander_id: String) -> void:
	if commander_id == "jaye_bridge_army":
		var retreat_coord := _xuanhe_group_target_coord("clan_retreating_force")
		var target := retreat_coord if retreat_coord != Vector2i(-1, -1) and turn_number < 3 else Vector2i(18, 9)
		if _ai_try_attack(unit):
			return
		_move_ai_unit_toward_coordinate(unit, target, target, 99)
		_ai_try_attack(unit)
		return
	# Herman holds his initial area for two rounds, then screens the southern
	# reinforcement. Once that force is mostly gone he can help capture the
	# eastern town, and only after that moves into bridge fire support.
	if turn_number <= 2:
		print("[XuanheAI] group=herman_border_army state=HOLD_INITIAL_AREA round=%d unit=%s coord=(%d,%d)" % [turn_number, unit.runtime_id, unit.q, unit.r])
		return
	if _ai_try_attack(unit):
		return
	var southern := _xuanhe_group_target_coord("clan_southern_reinforcement")
	var southern_count := _xuanhe_group_living_count("clan_southern_reinforcement")
	var high_bridge := battle_scenario_director.movement_zone_focus_coord("southern_intercept_zone")
	var town: Dictionary = city_data_for_id("high_bridge_town")
	var target := high_bridge
	var state := "INTERCEPT_SOUTHERN_FORCE"
	if southern == Vector2i(-1, -1) or southern_count <= 2:
		if not town.is_empty() and String(town.get("owner", "")) != "kingdom":
			target = Vector2i(int(town.get("q", 0)), int(town.get("r", 0)))
			state = "SUPPORT_CAPTURE_HIGH_BRIDGE_TOWN"
		else:
			target = battle_scenario_director.movement_zone_focus_coord("east_bridge_fire_support_zone")
			state = "BRIDGE_FIRE_SUPPORT"
	print("[XuanheAI] group=herman_border_army state=%s round=%d southern_count=%d target=(%d,%d) unit=%s" % [state, turn_number, southern_count, target.x, target.y, unit.runtime_id])
	_move_ai_unit_toward_coordinate(unit, target, target, 99)
	_ai_try_attack(unit)


func _xuanhe_group_living_count(group_id: String) -> int:
	var count := 0
	for value: Variant in unit_lookup.values():
		var unit := value as UnitMarker
		if unit != null and is_instance_valid(unit) and unit.hp > 0 and String(unit.get_meta("scenario_group", "")) == group_id:
			count += 1
	return count


func _run_xuanhe_enemy_ai(unit: UnitMarker, commander_id: String) -> void:
	if commander_id == "clan_retreating_force":
		if _ai_try_attack(unit):
			return
		_move_ai_unit_toward_coordinate(unit, Vector2i(18, 9), Vector2i(18, 9), 99)
		_ai_try_attack(unit)
		return
	if commander_id == "clan_bridge_garrison":
		if _ai_try_attack(unit):
			return
		_move_ai_unit_toward_coordinate(unit, Vector2i(18, 9), Vector2i(18, 9), 4)
		_ai_try_attack(unit)
		return
	if commander_id == "clan_southern_reinforcement":
		if _ai_try_attack(unit):
			return
		var bridge_approach := battle_scenario_director.movement_zone_focus_coord("east_bridge_fire_support_zone") if battle_scenario_director != null else Vector2i(23, 10)
		print("[XuanheAI] group=clan_southern_reinforcement state=ADVANCE_TO_BRIDGE_EAST_APPROACH round=%d unit=%s from=(%d,%d) target=(%d,%d)" % [turn_number, unit.runtime_id, unit.q, unit.r, bridge_approach.x, bridge_approach.y])
		# The old radius=7 rejected every candidate while this group was farther
		# than seven hexes from the target, so the group never moved after activation.
		_move_ai_unit_toward_coordinate(unit, bridge_approach, bridge_approach, 99)
		_ai_try_attack(unit)
		return
	# Western main force: ranged units stay on the west bank and pressure the
	# bridge; only a small number of melee units are allowed near the crossing.
	if _ai_try_attack(unit):
		return
	var ranged := unit.unit_class == "ranged" or unit.categories.has("ranged")
	var target := Vector2i(16, 9) if ranged else Vector2i(17, 9)
	var radius := 7 if ranged else 4
	if battle_scenario_director != null and battle_scenario_director.has_method("scenario_ai_limit"):
		radius = mini(radius, battle_scenario_director.scenario_ai_limit("clan_western_main_army", "bridge_assault_cap", radius))
	_move_ai_unit_toward_coordinate(unit, target, target, radius)
	_ai_try_attack(unit)


func _xuanhe_group_target_coord(group_id: String) -> Vector2i:
	var total := Vector2i.ZERO
	var count := 0
	for value: Variant in unit_lookup.values():
		var unit := value as UnitMarker
		if unit == null or not is_instance_valid(unit) or unit.hp <= 0:
			continue
		if String(unit.get_meta("scenario_group", "")) != group_id:
			continue
		total += Vector2i(unit.q, unit.r)
		count += 1
	return Vector2i(-1, -1) if count == 0 else Vector2i(roundi(float(total.x) / count), roundi(float(total.y) / count))


func _run_greenwater_garrison_ai(unit: UnitMarker) -> void:
	var outpost: Dictionary = city_data_for_id("greenwater_outpost")
	if outpost.is_empty():
		_ai_move_toward_nearest_enemy(unit)
		return
	var outpost_coord := Vector2i(int(outpost.get("q", 0)), int(outpost.get("r", 0)))
	var anchor := _ensure_greenwater_anchor(outpost_coord)
	if anchor == null:
		return
	if greenwater_garrison_roles.get(anchor.runtime_id, "") != "anchor" or greenwater_garrison_roles.size() != _greenwater_garrison_units().size():
		_assign_greenwater_garrison_roles(outpost_coord, anchor)
	var role := String(greenwater_garrison_roles.get(unit.runtime_id, "screen"))
	var threat := _greenwater_garrison_threat(outpost_coord, 3)
	var outpost_empty := not _greenwater_outpost_occupied_by_garrison(outpost_coord)
	var current_distance := _hex_distance(Vector2i(unit.q, unit.r), outpost_coord)
	if role == "anchor":
		if Vector2i(unit.q, unit.r) != outpost_coord:
			_move_ai_unit_toward_coordinate(unit, outpost_coord, outpost_coord, 0)
			print("[GarrisonAI] unit=%s role=anchor chosen_action=return_to_outpost reason=anchor_must_hold_city" % unit.runtime_id)
		else:
			var attacked := _greenwater_garrison_try_attack(unit, outpost_coord, 0)
			print("[GarrisonAI] unit=%s role=anchor chosen_action=%s reason=hold_outpost" % [unit.runtime_id, "attack" if attacked else "hold"])
		return
	var role_limit := 1 if role == "reserve" else 3
	if outpost_empty and role == "reserve":
		_move_ai_unit_toward_coordinate(unit, outpost_coord, outpost_coord, 1)
		print("[GarrisonAI] unit=%s role=reserve chosen_action=enter_outpost reason=outpost_empty" % unit.runtime_id)
		return
	if threat != null and _hex_distance(Vector2i(threat.q, threat.r), outpost_coord) <= role_limit:
		var attacked := _greenwater_garrison_try_attack(unit, outpost_coord, role_limit)
		if not attacked:
			_move_ai_unit_toward_coordinate(unit, Vector2i(threat.q, threat.r), outpost_coord, role_limit)
		print("[GarrisonAI] unit=%s role=%s chosen_action=%s reason=threat_to_outpost distance=%d" % [unit.runtime_id, role, "attack" if attacked else "intercept", _hex_distance(Vector2i(threat.q, threat.r), outpost_coord)])
		return
	if current_distance > role_limit:
		var slot := _greenwater_defensive_slot_for(unit, outpost_coord, role_limit)
		_move_ai_unit_toward_coordinate(unit, slot, outpost_coord, role_limit)
		print("[GarrisonAI] unit=%s role=%s chosen_action=return_to_defensive_slot reason=outside_role_radius target=(%d,%d)" % [unit.runtime_id, role, slot.x, slot.y])
		return
	var defensive_slot := _greenwater_defensive_slot_for(unit, outpost_coord, role_limit)
	_move_ai_unit_toward_coordinate(unit, defensive_slot, outpost_coord, role_limit)
	var supported_attack := _greenwater_garrison_try_attack(unit, outpost_coord, role_limit)
	print("[GarrisonAI] unit=%s role=%s chosen_action=%s reason=maintain_defensive_ring target=(%d,%d)" % [unit.runtime_id, role, "attack" if supported_attack else "hold_or_slot", defensive_slot.x, defensive_slot.y])


func _greenwater_garrison_units() -> Array[UnitMarker]:
	var result: Array[UnitMarker] = []
	for unit_value: Variant in unit_lookup.values():
		var candidate := unit_value as UnitMarker
		if candidate != null and is_instance_valid(candidate) and candidate.hp > 0 and String(candidate.get_meta("ai_commander_id", "")) == "greenwater_garrison":
			result.append(candidate)
	return result


func _ensure_greenwater_anchor(outpost_coord: Vector2i) -> UnitMarker:
	for unit: UnitMarker in _greenwater_garrison_units():
		if unit.runtime_id == greenwater_anchor_unit_id:
			return unit
	var best: UnitMarker = null
	var best_score := -999999
	for candidate: UnitMarker in _greenwater_garrison_units():
		var distance := _hex_distance(Vector2i(candidate.q, candidate.r), outpost_coord)
		var score := -distance * 1000 + candidate.hp
		if distance == 0:
			score += 100000
		if candidate.range_max <= 1:
			score += 1000
		if score > best_score:
			best = candidate
			best_score = score
	greenwater_anchor_unit_id = best.runtime_id if best != null else ""
	if best != null and greenwater_anchor_last_reported != greenwater_anchor_unit_id:
		greenwater_anchor_last_reported = greenwater_anchor_unit_id
		print("GREENWATER_ANCHOR_SELECTED unit=%s id=%s outpost=(%d,%d)" % [best.unit_name, best.runtime_id, outpost_coord.x, outpost_coord.y])
	return best


func _assign_greenwater_garrison_roles(outpost_coord: Vector2i, anchor: UnitMarker) -> void:
	greenwater_garrison_roles.clear()
	var living := _greenwater_garrison_units()
	living.sort_custom(func(a: UnitMarker, b: UnitMarker) -> bool:
		var ad := _hex_distance(Vector2i(a.q, a.r), outpost_coord)
		var bd := _hex_distance(Vector2i(b.q, b.r), outpost_coord)
		return ad < bd if ad != bd else a.runtime_id < b.runtime_id
	)
	if anchor != null:
		greenwater_garrison_roles[anchor.runtime_id] = "anchor"
	var reserve_assigned := false
	for candidate: UnitMarker in living:
		if candidate == anchor:
			continue
		if not reserve_assigned:
			greenwater_garrison_roles[candidate.runtime_id] = "reserve"
			reserve_assigned = true
		else:
			greenwater_garrison_roles[candidate.runtime_id] = "screen"
	print("[GarrisonAI] roles=%s outpost=(%d,%d)" % [str(greenwater_garrison_roles), outpost_coord.x, outpost_coord.y])


func _greenwater_outpost_occupied_by_garrison(outpost_coord: Vector2i) -> bool:
	var occupant := unit_lookup.get(_tile_key(outpost_coord.x, outpost_coord.y), null) as UnitMarker
	return occupant != null and is_instance_valid(occupant) and String(occupant.get_meta("ai_commander_id", "")) == "greenwater_garrison"


func _nearest_greenwater_garrison(outpost_coord: Vector2i, excluded: UnitMarker = null) -> UnitMarker:
	var nearest: UnitMarker = null
	var best_distance := 999999
	for candidate: UnitMarker in _greenwater_garrison_units():
		if candidate == excluded:
			continue
		var distance := _hex_distance(Vector2i(candidate.q, candidate.r), outpost_coord)
		if distance < best_distance:
			nearest = candidate
			best_distance = distance
	return nearest


func _greenwater_defensive_slot_for(unit: UnitMarker, outpost_coord: Vector2i, max_distance: int = 3) -> Vector2i:
	var best := outpost_coord
	var best_score := 999999
	for offset: Vector2i in GREENWATER_DEFENSIVE_SLOT_OFFSETS:
		var candidate := outpost_coord + offset
		if _hex_distance(candidate, outpost_coord) > max_distance:
			continue
		var key := _tile_key(candidate.x, candidate.y)
		if not tile_lookup.has(key) or unit_lookup.has(key) or _is_reserved_by_other_unit(key, unit):
			continue
		var score := _hex_distance(Vector2i(unit.q, unit.r), candidate) + _hex_distance(candidate, outpost_coord) * 0.1
		if score < best_score:
			best = candidate
			best_score = score
	return best


func _greenwater_garrison_threat(outpost_coord: Vector2i, radius: int) -> UnitMarker:
	var best: UnitMarker = null
	var best_score := -999999
	for unit_value: Variant in unit_lookup.values():
		var candidate := unit_value as UnitMarker
		if candidate == null or not is_instance_valid(candidate) or candidate.faction == "kingdom":
			continue
		var distance := _hex_distance(Vector2i(candidate.q, candidate.r), outpost_coord)
		if distance > radius:
			continue
		var score := 3000 - distance * 500 + maxi(0, 100 - candidate.hp)
		if distance <= 1:
			score += 500
		if score > best_score:
			best_score = score
			best = candidate
	return best


func _greenwater_garrison_try_attack(unit: UnitMarker, outpost_coord: Vector2i, radius: int) -> bool:
	if unit.has_attacked or not unit.can_take_active_action():
		return false
	var best: UnitMarker = null
	var best_score := -999999
	for target_value: Variant in _calculate_attack_targets(unit).values():
		var target := target_value as UnitMarker
		if target == null or target.faction == "kingdom":
			continue
		var distance := _hex_distance(Vector2i(target.q, target.r), outpost_coord)
		if distance > radius:
			continue
		var score := 1000 - distance * 150 + maxi(0, 100 - target.hp)
		if distance <= 1:
			score += 500
		if score > best_score:
			best_score = score
			best = target
	if best == null:
		return false
	_perform_attack(unit, best, "Greenwater Garrison Attack", "Unit defeated")
	return true


func _move_ai_unit_toward_coordinate(unit: UnitMarker, target: Vector2i, outpost_coord: Vector2i, radius: int) -> void:
	if unit.moved or unit.move_points_remaining <= 0:
		return
	var movement_range := _calculate_ai_movement_range(unit)
	var best_key := ""
	var best_coord := Vector2i(unit.q, unit.r)
	var best_data: Dictionary = {}
	var best_score := 999999
	for key_value: Variant in movement_range.keys():
		var key := String(key_value)
		if _is_reserved_by_other_unit(key, unit) or (unit_lookup.has(key) and unit_lookup.get(key) != unit):
			continue
		var data := movement_range[key] as Dictionary
		var candidate := Vector2i(int(data.get("q", unit.q)), int(data.get("r", unit.r)))
		if battle_scenario_director != null and battle_scenario_director.stage1_is_defensive_group(String(unit.get_meta("scenario_group", ""))) and not battle_scenario_director.stage1_defensive_coord_allowed(candidate, data):
			continue
		if _hex_distance(candidate, outpost_coord) > radius:
			continue
		var score := _hex_distance(candidate, target) * 100 + _hex_distance(candidate, outpost_coord) * 5 + int(data.get("cost", 0))
		if score < best_score:
			best_score = score
			best_key = key
			best_coord = candidate
			best_data = data
	if best_key.is_empty():
		return
	_reserve_unit_destination(best_key, unit)
	_ai_execute_move(unit, best_key, best_coord, int(best_data.get("cost", 0)), bool(best_data.get("movement_end", false)), bool(best_data.get("embark", false)), bool(best_data.get("disembark", false)), int(best_data.get("river_extra", 0)), bool(best_data.get("bridge_crossing", false)))


func _allocate_nitre_for_faction(faction: String) -> void:
	var runtime_units: Array[UnitMarker] = _units_for_faction(faction)
	var snapshots: Array = []
	var units_by_instance_id: Dictionary = {}
	for unit: UnitMarker in runtime_units:
		var snapshot: Dictionary = unit.combat_snapshot()
		var instance_id: String = str(unit.get_instance_id())
		snapshot["instance_id"] = instance_id
		snapshot["requires_nitre_upkeep"] = unit.requires_nitre_upkeep
		snapshot["nitre_priority"] = unit.nitre_priority
		snapshot["can_attack_enemy_now"] = not _calculate_attack_targets(unit).is_empty()
		snapshots.append(snapshot)
		units_by_instance_id[instance_id] = unit
	var resources: Dictionary = _resources_for_faction(faction)
	var available: int = maxi(0, int(resources.get("saltpeter", 0)))
	var allocation: Dictionary = NitreAllocator.allocate(snapshots, available)
	var allocated: Dictionary = {}
	for id_value: Variant in allocation.get("allocated_ids", []):
		allocated[String(id_value)] = true
	for instance_id: String in units_by_instance_id.keys():
		var unit: UnitMarker = units_by_instance_id[instance_id] as UnitMarker
		if not unit.requires_nitre_upkeep:
			unit.nitre_ready = true
			continue
		unit.nitre_ready = allocated.has(instance_id)
		unit.statuses = StatusEffectManager.sync_environmental_status(unit.statuses, "nitre_shortage", not unit.nitre_ready)
		unit.queue_redraw()
	resources["saltpeter"] = int(allocation.get("remaining_nitre", available))
	_emit_resources_changed(faction, "nitre_allocation")
	print("NITRE_ALLOCATION faction=%s pool_before=%d allocated=%s shortage=%s pool_after=%d" % [
		faction,
		available,
		str(allocation.get("allocated_ids", [])),
		str(allocation.get("shortage_ids", [])),
		int(resources.get("saltpeter", 0)),
	])


func _process_status_turn_end_for_faction(faction: String) -> void:
	for unit: UnitMarker in _units_for_faction(faction).duplicate():
		if unit == null or not is_instance_valid(unit) or unit.hp <= 0:
			continue
		var events: Array = unit.process_status_turn_end()
		for event_value: Variant in events:
			if typeof(event_value) != TYPE_DICTIONARY:
				continue
			var event: Dictionary = event_value as Dictionary
			print("STATUS_TICK unit=%s status=%s damage=%d hp=%d" % [
				unit.unit_id,
				String(event.get("status_id", "")),
				int(event.get("damage", 0)),
				unit.hp,
			])
		if unit.hp <= 0:
			_begin_unit_death(unit, _tile_key(unit.q, unit.r), "Unit defeated by status: %s" % unit.unit_name)
		else:
			_try_begin_boss_transition(unit)


func _advance_boss_turns_for_faction(faction: String) -> void:
	if general_registry == null:
		return
	for boss: UnitMarker in general_registry.advance_boss_turn_for_faction(faction):
		_resolve_boss_transformation(boss)
		if battle_panel != null:
			battle_panel.refresh_general_info_for_unit(boss)


func _resolve_boss_transformation(boss: UnitMarker) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	var profile := {"kind": "special", "fixed_damage": 150, "damage_type": "true", "fixed": true, "can_crit": false, "uses_random": false}
	for target: UnitMarker in _units_for_faction("kingdom").duplicate():
		if target == null or not is_instance_valid(target) or target.hp <= 0:
			continue
		if _hex_distance(Vector2i(boss.q, boss.r), Vector2i(target.q, target.r)) > 2:
			continue
		var result: Dictionary = combat_resolver.resolve(boss.combat_snapshot(), target.combat_snapshot(), profile, {"legal_target": true}, {"crit": false, "random_multiplier": 1.0})
		_apply_damage_result_to_unit(target, result)
		if target.hp <= 0:
			_begin_unit_death(target, _tile_key(target.q, target.r), "Unit defeated by Seskale transformation: %s" % target.unit_name)
	print("SESKALE_TRANSFORMED unit=%s phase=SUN_GUARD" % boss.runtime_id)


func _apply_turn_start_abilities(faction: String) -> void:
	var faction_units: Array[UnitMarker] = _units_for_faction(faction)
	for unit: UnitMarker in faction_units:
		if unit == null or not is_instance_valid(unit) or unit.hp <= 0:
			continue
		_sync_surround_status(unit)
		var heal_aura: Dictionary = AbilityRegistry.find_ability(unit.abilities, "passive_heal_aura")
		if not heal_aura.is_empty():
			var heal_amount: int = int(heal_aura.get("amount", 15))
			var radius: int = int(heal_aura.get("radius", 1))
			for ally: UnitMarker in faction_units:
				if ally != unit and _hex_distance(Vector2i(unit.q, unit.r), Vector2i(ally.q, ally.r)) <= radius:
					ally.hp = mini(ally.max_hp, ally.hp + heal_amount)
					ally.queue_redraw()
		var shield_ability: Dictionary = AbilityRegistry.find_ability(unit.abilities, "periodic_shield")
		if not shield_ability.is_empty():
			var cooldown: int = int(shield_ability.get("cooldown", 10))
			if cooldown > 0 and turn_number % cooldown == 0:
				var candidates: Array[UnitMarker] = []
				var radius: int = int(shield_ability.get("radius", 2))
				for ally: UnitMarker in faction_units:
					if _hex_distance(Vector2i(unit.q, unit.r), Vector2i(ally.q, ally.r)) <= radius:
						candidates.append(ally)
				candidates.sort_custom(func(a: UnitMarker, b: UnitMarker) -> bool:
					return float(a.hp) / maxf(1.0, float(a.max_hp)) < float(b.hp) / maxf(1.0, float(b.max_hp))
				)
				for index: int in range(mini(int(shield_ability.get("targets", 3)), candidates.size())):
					candidates[index].shield += int(shield_ability.get("amount", 50))
					candidates[index].apply_status("shield", unit.unit_id, unit.faction, {
						"duration": cooldown,
						"amount": int(shield_ability.get("amount", 50)),
					})
		if _unit_has_status(unit, "storm_barrier"):
			for coord: Vector2i in _neighbors(Vector2i(unit.q, unit.r)):
				var enemy_value: Variant = unit_lookup.get(_tile_key(coord.x, coord.y), null)
				var enemy: UnitMarker = enemy_value as UnitMarker
				if enemy != null and is_instance_valid(enemy) and _is_enemy_faction(unit.faction, enemy.faction):
					enemy.apply_hp_damage(10)
					_try_begin_boss_transition(enemy)
					enemy.queue_redraw()
					if enemy.hp <= 0:
						_begin_unit_death(enemy, _tile_key(enemy.q, enemy.r), "Unit defeated by storm barrier: %s" % enemy.unit_name)


func _sync_surround_status(unit: UnitMarker) -> void:
	var enemy_count: int = 0
	for coord: Vector2i in _neighbors(Vector2i(unit.q, unit.r)):
		var value: Variant = unit_lookup.get(_tile_key(coord.x, coord.y), null)
		var neighbor: UnitMarker = value as UnitMarker
		if neighbor != null and is_instance_valid(neighbor) and _is_enemy_faction(unit.faction, neighbor.faction):
			enemy_count += 1
	unit.statuses = StatusEffectManager.sync_environmental_status(unit.statuses, "fully_surrounded", enemy_count >= 6)
	unit.statuses = StatusEffectManager.sync_environmental_status(unit.statuses, "surrounded", enemy_count >= 3 and enemy_count < 6)
	unit._sync_legacy_status_flags()


func _process_environmental_statuses() -> void:
	for tile_key_value: Variant in environmental_statuses_by_tile.keys().duplicate():
		var tile_key: String = String(tile_key_value)
		if _is_water_terrain(String(tile_lookup.get(tile_key, ""))):
			environmental_statuses_by_tile.erase(tile_key)
			continue
		var statuses_value: Variant = environmental_statuses_by_tile.get(tile_key, [])
		var statuses: Array = statuses_value as Array if typeof(statuses_value) == TYPE_ARRAY else []
		var target_value: Variant = unit_lookup.get(tile_key, null)
		var target: UnitMarker = target_value as UnitMarker
		var synthetic: Dictionary = {"hp": 1, "max_hp": 1}
		if target != null and is_instance_valid(target):
			synthetic = target.combat_snapshot()
		var result: Dictionary = StatusEffectManager.process_turn_end(synthetic, statuses)
		if target != null and is_instance_valid(target):
			target.hp = int(result.get("hp", target.hp))
			target.queue_redraw()
		var retained: Array = result.get("statuses", []) as Array
		if retained.is_empty():
			environmental_statuses_by_tile.erase(tile_key)
		else:
			environmental_statuses_by_tile[tile_key] = retained


func _get_combat_unit_at(tile_key: String) -> UnitMarker:
	var value: Variant = unit_lookup.get(tile_key, null)
	if value != null and value is UnitMarker and is_instance_valid(value):
		return value as UnitMarker
	return null


func get_selectable_entities_at(tile_key: String) -> Array[UnitMarker]:
	# A tile can legally contain one combat unit and one auxiliary-slot
	# engineer. Return a deterministic action priority instead of collapsing
	# the stack to whichever lookup was queried first.
	var candidates: Array[UnitMarker] = []
	for unit: UnitMarker in [_get_combat_unit_at(tile_key), _get_engineer_at(tile_key)]:
		if unit == null or not is_instance_valid(unit) or unit.hp <= 0 or unit.is_logic_dead:
			continue
		if not _is_player_controlled(unit):
			continue
		candidates.append(unit)
	candidates.sort_custom(func(a: UnitMarker, b: UnitMarker) -> bool:
			var a_priority := 1 if a.is_engineer else 0
			var b_priority := 1 if b.is_engineer else 0
			var a_spent := int(bool(a.moved)) + int(bool(a.has_attacked))
			var b_spent := int(bool(b.moved)) + int(bool(b.has_attacked))
			if a_spent != b_spent:
				return a_spent < b_spent
			return a_priority < b_priority
	)
	return candidates


func _handle_entity_stack_click(unit: UnitMarker) -> bool:
	if unit == null or not is_instance_valid(unit):
		return false
	var tile_key := _tile_key(unit.q, unit.r)
	var stack := get_selectable_entities_at(tile_key)
	if stack.size() <= 1:
		return false
	var current_index := stack.find(selected_unit)
	if current_index < 0:
		_clear_selection(false)
		_select_kingdom_unit(stack[0])
		return true
	var next_index := current_index + 1
	_clear_selection(false)
	if next_index < stack.size():
		_select_kingdom_unit(stack[next_index])
	elif city_lookup.has(tile_key):
		_show_city_info_for_key(tile_key)
	return true


func _find_visible_unit_at(world_point: Vector2) -> UnitMarker:
	"""Find a unit whose visual hit area contains the given world point.
	Searches the clicked tile and its neighbors to catch units whose visual
	overlaps tile boundaries (e.g. map edge, dual-slot offset).
	world_point must be in global/world coordinates (same as unit.global_position).
	Returns the closest visually hit unit, or null."""
	var local_point: Vector2 = to_local(world_point) - origin
	var axial: Vector2i = HexMathScript.pixel_to_axial_round(local_point, hex_size)
	var search_tiles: Array[Vector2i] = [axial]
	search_tiles.append_array(_neighbors(axial))

	var best: UnitMarker = null
	var best_dist: float = INF

	for coord: Vector2i in search_tiles:
		var sk: String = _tile_key(coord.x, coord.y)
		if sk == "":
			continue

		var combat: UnitMarker = _get_combat_unit_at(sk)
		var eng: UnitMarker = _get_engineer_at(sk)

		for unit: UnitMarker in [combat, eng]:
			if unit == null or not is_instance_valid(unit):
				continue
			if unit.is_logic_dead or unit.is_death_visual_playing:
				continue
			if not unit.visible:
				continue

			var click_center: Vector2 = unit.global_position + unit._visual_offset
			var click_radius: float = maxf(10.0, unit.marker_radius * unit._visual_scale)
			var dist: float = click_center.distance_to(world_point)

			if dist <= click_radius and dist < best_dist:
				best = unit
				best_dist = dist

	return best


func _get_tile_occupancy_for_unit(unit: UnitMarker, tile_key: String) -> Dictionary:
	"""Unified dual-slot occupancy check. Returns whether the unit can enter/stop at the tile."""
	var result: Dictionary = {
		"can_enter": false,
		"reason": "unknown",
		"combat_unit": null,
		"engineer": null
	}
	if unit == null or not is_instance_valid(unit):
		result["reason"] = "invalid_unit"
		return result
	if _is_tile_blocked_by_province_defense_building(tile_key):
		result["reason"] = "province_defense_building_occupied"
		return result

	var combat: UnitMarker = _get_combat_unit_at(tile_key)
	var eng: UnitMarker = _get_engineer_at(tile_key)
	result["combat_unit"] = combat
	result["engineer"] = eng

	var is_eng: bool = unit.uses_auxiliary_slot

	if is_eng:
		# Engineer rules
		if eng != null:
			# Blocked by another engineer
			if eng == unit:
				result["can_enter"] = true
				result["reason"] = "self_occupied"
			else:
				result["reason"] = "engineer_occupied"
			return result
		if combat != null:
			if _is_zoc_opposing_faction(unit.faction, combat.faction):
				result["reason"] = "enemy_occupied"
				return result
			# Friendly combat unit: allowed
			result["can_enter"] = true
			result["reason"] = "friendly_combat_present"
			return result
		# Empty tile
		result["can_enter"] = true
		result["reason"] = "empty"
		return result
	else:
		# Combat unit rules
		if combat != null:
			if combat == unit:
				result["can_enter"] = true
				result["reason"] = "self_occupied"
			else:
				result["reason"] = "combat_occupied"
			return result
		if eng != null:
			if _is_zoc_opposing_faction(unit.faction, eng.faction):
				result["reason"] = "enemy_occupied"
				return result
			# Friendly engineer: allowed
			result["can_enter"] = true
			result["reason"] = "friendly_engineer_present"
			return result
		# Empty tile
		result["can_enter"] = true
		result["reason"] = "empty"
		return result


func _refresh_tile_unit_layout(tile_key: String) -> void:
	"""Position unit visuals on a tile for dual-slot display.
	Symmetrical: always resets both units first, then re-applies based on current lookup.
	Root position stays at tile_center; visual offset via draw transform.
	"""
	var combat: UnitMarker = _get_combat_unit_at(tile_key)
	var eng: UnitMarker = _get_engineer_at(tile_key)
	var tile_center: Vector2 = origin + HexMathScript.axial_to_pixel(
		int(tile_key.split(",")[0]),
		int(tile_key.split(",")[1]),
		hex_size
	)

	# First: reset both units to default (center, full size, normal z_index)
	if is_instance_valid(combat):
		combat.position = tile_center
		combat.apply_visual_layout(Vector2.ZERO, 1.0, 1.0, 0)
	if is_instance_valid(eng):
		eng.position = tile_center
		eng.apply_visual_layout(Vector2.ZERO, 1.0, 1.0, 0)

	# Second: if both exist, apply dual-slot layout
	if is_instance_valid(combat) and is_instance_valid(eng):
		combat.position = tile_center
		combat.apply_visual_layout(Vector2.ZERO, 1.0, 1.0, 0)
		eng.position = tile_center
		eng.apply_visual_layout(
			UnitMarker.ENGINEER_OVERLAP_OFFSET,
			UnitMarker.ENGINEER_OVERLAP_BODY_SCALE,
			UnitMarker.ENGINEER_OVERLAP_TEXT_SCALE,
			1
		)


func _get_engineer_at(tile_key: String) -> UnitMarker:
	var value: Variant = engineer_lookup.get(tile_key, null)
	if value != null and value is UnitMarker and is_instance_valid(value):
		return value as UnitMarker
	return null


func _get_units_at(tile_key: String) -> Array[UnitMarker]:
	var result: Array[UnitMarker] = []
	var combat: UnitMarker = _get_combat_unit_at(tile_key)
	if combat != null:
		result.append(combat)
	var eng: UnitMarker = _get_engineer_at(tile_key)
	if eng != null:
		result.append(eng)
	return result


func _tile_has_enemy_unit(tile_key: String, faction: String) -> bool:
	var combat: UnitMarker = _get_combat_unit_at(tile_key)
	if combat != null and combat.faction != faction:
		return true
	var eng: UnitMarker = _get_engineer_at(tile_key)
	if eng != null and eng.faction != faction:
		return true
	return false


func _units_for_faction(faction: String) -> Array[UnitMarker]:
	var result: Array[UnitMarker] = []

	for unit_value: Variant in unit_lookup.values():
		var unit: UnitMarker = unit_value as UnitMarker
		if unit == null:
			continue
		if unit.faction == faction:
			result.append(unit)

	for unit_value: Variant in engineer_lookup.values():
		var unit: UnitMarker = unit_value as UnitMarker
		if unit == null:
			continue
		if unit.faction == faction:
			result.append(unit)

	return result


func _collect_city_income(faction: String) -> Dictionary:
	var income := _empty_resource_dict()
	var controller_ids: Array[String] = []
	for city_value: Variant in city_lookup.values():
		if typeof(city_value) != TYPE_DICTIONARY:
			continue
		var city_data := city_value as Dictionary
		if String(city_data.get("owner_faction", city_data.get("owner", "neutral"))) != faction:
			continue
		var controller := _city_controller(city_data)
		if not controller_ids.has(controller):
			controller_ids.append(controller)
	if controller_ids.is_empty():
		controller_ids.append("enemy_ai" if faction == "clan" else "player")
	for controller: String in controller_ids:
		var controller_income := _add_resource_dicts(_city_income_for_controller(faction, controller), _province_building_income_for_faction(faction, controller))
		income = _add_resource_dicts(income, _apply_housing_output_modifier_to_income(controller, controller_income))
	income = _add_resource_dicts(income, _province_defense_building_maintenance_for_faction(faction))
	_add_resources_to_faction(faction, income)
	if faction == "kingdom":
		print("Kingdom income: %s, total gold=%d" % [_resource_delta_summary(income), _resource_amount("kingdom", "gold")])
	elif faction == "clan":
		print("Clan income: %s, total gold=%d" % [_resource_delta_summary(income), _resource_amount("clan", "gold")])

	var province_count: int = province_building_by_tile_key.size()
	var province_income_total: int = int(income.get("gold", 0))
	print("PROVINCE_BUILDING_INCOME_COLLECTED faction=%s buildings=%d gold=%d" % [
		faction, province_count, province_income_total
	])

	_update_gold_label()
	return income


func _apply_housing_output_modifier_to_income(faction: String, income: Dictionary) -> Dictionary:
	var result: Dictionary = _empty_resource_dict()
	var multiplier: float = maxf(0.0, 1.0 + get_housing_output_modifier(faction))
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(income.get(resource_key, 0))
		if resource_key == "science":
			result[resource_key] = amount
		else:
			result[resource_key] = maxi(0, int(round(float(amount) * multiplier)))
	return result


func _city_income_for_faction(faction: String) -> Dictionary:
	var total: Dictionary = _empty_resource_dict()

	for city_value: Variant in city_lookup.values():
		if typeof(city_value) != TYPE_DICTIONARY:
			continue

		var city_data: Dictionary = city_value as Dictionary
		var owner: String = String(city_data.get("owner", "neutral"))
		if owner != faction:
			continue

		var income: Dictionary = _city_income_data(city_data)
		for resource_key: String in RESOURCE_KEYS:
			total[resource_key] = int(total.get(resource_key, 0)) + int(income.get(resource_key, 0))

	return total


func _city_income_for_controller(faction: String, controller_id: String) -> Dictionary:
	var total := _empty_resource_dict()
	for city_value: Variant in city_lookup.values():
		if typeof(city_value) != TYPE_DICTIONARY:
			continue
		var city_data := city_value as Dictionary
		if String(city_data.get("owner_faction", city_data.get("owner", "neutral"))) != faction or _city_controller(city_data) != controller_id:
			continue
		total = _add_resource_dicts(total, _city_income_data(city_data))
	return total


func _get_wall_max_hp_for_level(level: int) -> int:
	if level <= 0:
		return 0
	var wall_level_data: Dictionary = _city_building_level_data("wall", level)
	if wall_level_data.is_empty():
		return 0
	return int(wall_level_data.get("hp", 0))


func _apply_city_wall_defaults(city_data: Dictionary) -> void:
	var buildings: Dictionary = _city_buildings_data(city_data)
	var wall_level: int = int(buildings.get("wall", 0))
	var wall_max_hp: int = _get_wall_max_hp_for_level(wall_level)
	var wall_level_data := _city_building_level_data("wall", wall_level)
	var owner := String(city_data.get("owner_faction", city_data.get("owner", "neutral")))
	city_data["wall_owner"] = owner
	city_data["wall_controller"] = String(city_data.get("command_authority", owner))
	city_data["wall_attack"] = int(wall_level_data.get("attack", 0))
	city_data["wall_repair_state"] = String(city_data.get("wall_repair_state", "ready"))
	city_data["wall_repair_turns_remaining"] = int(city_data.get("wall_repair_turns_remaining", 0))

	if not city_data.has("wall_max_hp"):
		city_data["wall_max_hp"] = wall_max_hp
	else:
		city_data["wall_max_hp"] = wall_max_hp

	if not city_data.has("wall_hp"):
		city_data["wall_hp"] = wall_max_hp
	else:
		var existing_hp: int = int(city_data.get("wall_hp", 0))
		city_data["wall_hp"] = clampi(existing_hp, 0, wall_max_hp)


func _update_city_effective_defense(city_data: Dictionary) -> void:
	"""Update city effective wall max HP based on province market count.
	Adjusts current defense_hp when max changes preserving damage taken.
	"""
	var level: int = int(city_data.get("defense_level", 1))
	var old_max: int = int(city_data.get("defense_max_hp", _city_defense_max_hp(level)))
	var new_max: int = _get_city_effective_wall_max_hp(city_data)
	if new_max == old_max:
		return

	# Preserve damage taken
	var damage: int = maxi(0, old_max - int(city_data.get("defense_hp", old_max)))
	var new_hp: int = clampi(new_max - damage, 0, new_max)

	city_data["defense_max_hp"] = new_max
	city_data["defense_hp"] = new_hp


func _refresh_city_defense_for_province(province_id: String) -> void:
	"""Recalculate effective wall HP for the capital city of the given province."""
	if province_manager == null:
		return
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	if province_data.is_empty():
		return
	var city_id: String = str(province_data.get("city_key", ""))
	if city_id == "":
		return
	# Find city_data in city_lookup by city id field
	for key_value: Variant in city_lookup.keys():
		var key: String = String(key_value)
		var cv: Variant = city_lookup.get(key, {})
		if typeof(cv) != TYPE_DICTIONARY:
			continue
		var cd: Dictionary = cv as Dictionary
		if str(cd.get("id", "")) == city_id:
			_update_city_effective_defense(cd)
			_update_city_panel(cd)
			return


func _apply_city_defense_defaults(city_data: Dictionary) -> void:
	var level: int = int(city_data.get("defense_level", 1))
	if level < 1:
		level = 1
	if level > 6:
		level = 6
	city_data["defense_level"] = level

	city_data["defense_max_hp"] = _city_defense_max_hp(level)
	if not city_data.has("defense_hp"):
		city_data["defense_hp"] = int(city_data.get("defense_max_hp", _city_defense_max_hp(level)))
	if not city_data.has("is_besieged"):
		city_data["is_besieged"] = false

	var max_hp: int = int(city_data.get("defense_max_hp", _city_defense_max_hp(level)))
	var hp: int = clampi(int(city_data.get("defense_hp", max_hp)), 0, max_hp)
	city_data["defense_max_hp"] = max_hp
	city_data["defense_hp"] = hp

	# Apply market bonus after base is set
	_update_city_effective_defense(city_data)


func _city_defense_max_hp(level: int) -> int:
	match level:
		2:
			return 110
		3:
			return 160
		4:
			return 240
		5:
			return 300
		6:
			return 400
		_:
			return 60


func _count_operational_markets_for_province(province_id: String) -> int:
	"""Count markets that are producing gold income (not pillaged AND not enemy-occupied)."""
	var count: int = 0
	for tile_key: String in province_building_by_tile_key.keys():
		var bdata: Variant = province_building_by_tile_key.get(tile_key, {})
		if typeof(bdata) != TYPE_DICTIONARY:
			continue
		var building_data: Dictionary = bdata as Dictionary
		if str(building_data.get("province_id", "")) != province_id:
			continue
		if str(building_data.get("building_type", "")) != "province_marketplace":
			continue
		var state: Dictionary = _get_province_building_operational_state(province_id, tile_key, "province_marketplace")
		if state.get("active", false):
			count += 1
	return count


func _get_province_building_defense_bonus_ratio(province_id: String) -> float:
	var total: float = 0.0
	for tile_key: String in province_building_by_tile_key.keys():
		var bdata: Variant = province_building_by_tile_key.get(tile_key, {})
		if typeof(bdata) != TYPE_DICTIONARY:
			continue
		var building_data: Dictionary = bdata as Dictionary
		if str(building_data.get("province_id", "")) != province_id:
			continue
		var building_type: String = str(building_data.get("building_type", ""))
		if building_type in PROVINCE_TOWNSHIP_BUILDING_TYPES:
			if _is_township_effective(building_data):
				total += 0.10
			continue
		if building_type not in RESOURCE_PROVINCE_BUILDING_TYPES:
			continue
		if bool(building_data.get("pillaged", false)):
			continue
		var state: Dictionary = _get_province_building_operational_state(province_id, tile_key, building_type)
		if not bool(state.get("active", true)):
			continue
		var level: int = int(building_data.get("level", 1))
		var level_data: Dictionary = _building_level_data(building_type, level)
		var ratio: float = float(level_data.get("defense_bonus_ratio", 0.0))
		total += ratio
	return total


func _is_township_effective(building_data: Dictionary) -> bool:
	if String(building_data.get("building_type", "")) != "township":
		return false
	if bool(building_data.get("destroyed", false)) or bool(building_data.get("occupied", false)) or int(building_data.get("hp", 0)) <= 0:
		return false
	var owner: String = String(building_data.get("owner_faction", "neutral"))
	if String(building_data.get("controller_faction", owner)) != owner:
		return false
	var city_id: String = String(building_data.get("city_id", ""))
	if province_manager == null or city_id == "":
		return false
	var city_data: Dictionary = province_manager.get_city_by_id(city_id)
	return not city_data.is_empty() and String(city_data.get("owner", "neutral")) == owner


func _active_townships_for_city(city_data: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var city_id: String = String(city_data.get("id", city_data.get("city_key", "")))
	for building_value: Variant in province_building_by_tile_key.values():
		if typeof(building_value) != TYPE_DICTIONARY:
			continue
		var building_data: Dictionary = building_value as Dictionary
		if String(building_data.get("city_id", "")) == city_id and _is_township_effective(building_data):
			result.append(building_data)
	return result


func _active_township_housing_for_city(city_data: Dictionary) -> int:
	var total: int = 0
	for township: Dictionary in _active_townships_for_city(city_data):
		total += 8
		if _is_tile_adjacent_to_river_or_lake(String(township.get("tile_key", ""))):
			total += 2
	return total


func _active_township_engineer_slot_count(city_id: String) -> int:
	var city_data: Dictionary = province_manager.get_city_by_id(city_id) if province_manager != null else {}
	return _active_townships_for_city(city_data).size()


func _active_township_inner_building_production_slot_count(city_id: String) -> int:
	var city_data: Dictionary = province_manager.get_city_by_id(city_id) if province_manager != null else {}
	return _active_townships_for_city(city_data).size()


func _active_township_facility_land_capacity(city_id: String) -> int:
	var city_data: Dictionary = province_manager.get_city_by_id(city_id) if province_manager != null else {}
	var total: int = 0
	for township: Dictionary in _active_townships_for_city(city_data):
		if not _is_tile_adjacent_to_river_or_lake(String(township.get("tile_key", ""))):
			total += 1
	return total


func _active_township_facility_mixed_capacity(city_id: String) -> int:
	var city_data: Dictionary = province_manager.get_city_by_id(city_id) if province_manager != null else {}
	var total: int = 0
	for township: Dictionary in _active_townships_for_city(city_data):
		if _is_tile_adjacent_to_river_or_lake(String(township.get("tile_key", ""))):
			total += 1
	return total


func _get_city_effective_wall_max_hp(city_data: Dictionary) -> int:
	"""Return effective wall max HP including province building defense bonus."""
	var level: int = int(city_data.get("defense_level", 1))
	var base_max: int = _city_defense_max_hp(level)
	var city_id: String = String(city_data.get("id", ""))
	if city_id == "":
		return base_max
	# Find province that owns this city
	var province_id: String = ""
	if province_manager != null:
		var city_info: Dictionary = province_manager.get_city_by_id(city_id)
		province_id = str(city_info.get("_province_id", ""))
	if province_id == "":
		return base_max
	var total_bonus_ratio: float = _get_province_building_defense_bonus_ratio(province_id)
	if total_bonus_ratio <= 0.0:
		return base_max
	return roundi(float(base_max) * (1.0 + total_bonus_ratio))


func _city_garrison_damage_reduction(level: int) -> float:
	match level:
		2:
			return 0.06
		3:
			return 0.08
		4:
			return 0.10
		5:
			return 0.15
		6:
			return 0.20
		_:
			return 0.05


func _city_garrison_heal_percent(level: int) -> float:
	match level:
		2:
			return 0.02
		3:
			return 0.03
		4:
			return 0.03
		5:
			return 0.04
		6:
			return 0.06
		_:
			return 0.01


func _update_all_city_siege_status() -> void:
	for key_value: Variant in city_lookup.keys():
		var key: String = String(key_value)
		var city_value: Variant = city_lookup.get(key, {})
		if typeof(city_value) != TYPE_DICTIONARY:
			continue

		var city_data: Dictionary = city_value as Dictionary
		var city_name: String = String(city_data.get("name", ""))
		var besieged: bool = _is_city_besieged(key, city_data)
		city_data["is_besieged"] = besieged
		if besieged:
			print("City besieged: %s" % city_name)
		else:
			print("City not besieged: %s" % city_name)

	if selected_city_key != "":
		var selected_city_value: Variant = city_lookup.get(selected_city_key, {})
		if typeof(selected_city_value) == TYPE_DICTIONARY:
			var selected_city_data: Dictionary = selected_city_value as Dictionary
			_update_city_panel(selected_city_data)


func _is_city_besieged(city_key: String, city_data: Dictionary) -> bool:
	var owner: String = String(city_data.get("owner", "neutral"))
	if owner == "neutral":
		return false

	var parts: PackedStringArray = city_key.split(",")
	if parts.size() < 2:
		return false

	var q: int = int(parts[0])
	var r: int = int(parts[1])

	for neighbor: Vector2i in _neighbors(Vector2i(q, r)):
		var neighbor_key: String = _tile_key(neighbor.x, neighbor.y)
		var occupant_value: Variant = unit_lookup.get(neighbor_key, null)
		if occupant_value == null:
			continue

		var occupant: UnitMarker = occupant_value as UnitMarker
		if occupant != null and is_instance_valid(occupant) and _is_enemy_faction(owner, occupant.faction):
			return true

	return false


func _recover_all_city_defenses() -> void:
	for key_value: Variant in city_lookup.keys():
		var city_key: String = String(key_value)
		var city_value: Variant = city_lookup.get(city_key, {})
		if typeof(city_value) != TYPE_DICTIONARY:
			continue

		var city_data: Dictionary = city_value as Dictionary
		if int(city_data.get("last_defense_regen_turn", -1)) == turn_number:
			continue
		city_data["last_defense_regen_turn"] = turn_number

		var city_name: String = String(city_data.get("name", ""))
		if bool(city_data.get("is_besieged", false)):
			print("City besieged, defense not recovered: %s" % city_name)
			continue

		var max_hp: int = int(city_data.get("defense_max_hp", _city_defense_max_hp(int(city_data.get("defense_level", 1)))))
		var current_hp: int = int(city_data.get("defense_hp", max_hp))
		if current_hp >= max_hp:
			continue

		var has_garrison: bool = _city_has_friendly_garrison(city_key, city_data)
		var recover_rate: float = 0.10 if has_garrison else 0.05
		var recovered: int = maxi(1, int(float(max_hp) * recover_rate))
		var new_hp: int = mini(max_hp, current_hp + recovered)
		city_data["defense_hp"] = new_hp
		_refresh_city_marker_defense(city_key, city_data)
		print(
			"City defense regen: %s +%d -> %d/%d garrison=%s"
			% [city_name, new_hp - current_hp, new_hp, max_hp, "true" if has_garrison else "false"]
		)

	if selected_city_key != "":
		var selected_city_value: Variant = city_lookup.get(selected_city_key, {})
		if typeof(selected_city_value) == TYPE_DICTIONARY:
			var selected_city_data: Dictionary = selected_city_value as Dictionary
			_update_city_panel(selected_city_data)


func _heal_garrisons_for_faction(faction: String) -> void:
	for unit in _units_for_faction(faction):
		var city_data: Dictionary = _friendly_city_data_for_unit(unit)
		if city_data.is_empty():
			continue
		if unit.hp >= unit.max_hp:
			continue

		var level: int = int(city_data.get("defense_level", 1))
		var heal_percent: float = _city_garrison_heal_percent(level)
		var healed: int = maxi(1, int(round(float(unit.max_hp) * heal_percent)))
		var old_hp: int = unit.hp
		var new_hp: int = mini(unit.max_hp, old_hp + healed)
		unit.hp = new_hp
		unit.queue_redraw()
		print("Garrison healed: %s +%d hp=%d" % [unit.unit_name, new_hp - old_hp, unit.hp])

	if selected_unit != null and is_instance_valid(selected_unit):
		_update_unit_info_panel(selected_unit)
	if selected_city_key != "":
		var selected_city_value: Variant = city_lookup.get(selected_city_key, {})
		if typeof(selected_city_value) == TYPE_DICTIONARY:
			var selected_city_data: Dictionary = selected_city_value as Dictionary
			_update_city_panel(selected_city_data)


func _friendly_city_data_for_unit(unit: UnitMarker) -> Dictionary:
	if unit == null or not is_instance_valid(unit):
		return {}

	var key: String = _friendly_city_key_for_unit(unit)
	if key == "":
		return {}

	var city_value: Variant = city_lookup.get(key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return {}

	return city_value as Dictionary


func _friendly_city_key_for_unit(unit: UnitMarker) -> String:
	if unit == null or not is_instance_valid(unit):
		return ""

	var key: String = _tile_key(unit.q, unit.r)
	var city_value: Variant = city_lookup.get(key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return ""

	var city_data: Dictionary = city_value as Dictionary
	if String(city_data.get("owner", "neutral")) != unit.faction:
		return ""
	return key


func _city_garrison_name(city_key: String, city_owner: String) -> String:
	var unit_value: Variant = unit_lookup.get(city_key, null)
	if unit_value == null:
		return "\u65e0"

	var unit: UnitMarker = unit_value as UnitMarker
	if unit == null or not is_instance_valid(unit):
		return "\u65e0"
	if unit.faction != city_owner:
		return "\u65e0"
	return unit.unit_name


func _new_unit_production_queue(queue_id: String, source_type: String, building_type: String, tile_key: String, allowed_role: String) -> Dictionary:
	return {
		"queue_id": queue_id,
		"source_type": source_type,
		"source_building_type": building_type,
		"source_tile_key": tile_key,
		"allowed_unit_role": allowed_role,
		"current_unit_type": "",
		"remaining_turns": 0,
		"blocked_reason": "",
		"completed_pending_deploy": false,
	}


func _production_role_for_building(building_type: String) -> String:
	match building_type:
		"township":
			return "engineer"
		"barracks":
			return "infantry"
		"province_stable":
			return "cavalry"
		"stable":
			return "cavalry"
		"workshop":
			return "ranged"
	return "any"


func _city_province_id(city_data: Dictionary) -> String:
	var province_id: String = String(city_data.get("_province_id", ""))
	if province_id == "" and province_manager != null:
		var managed_city: Dictionary = province_manager.get_city_by_id(String(city_data.get("id", "")))
		province_id = String(managed_city.get("_province_id", ""))
	return province_id


func _ensure_city_unit_production_queues(city_key: String, city_data: Dictionary) -> Dictionary:
	var queues_value: Variant = city_data.get("unit_production_queues", {})
	var queues: Dictionary = queues_value as Dictionary if typeof(queues_value) == TYPE_DICTIONARY else {}
	var valid_queue_ids: Dictionary = {CITY_BASE_PRODUCTION_QUEUE_ID: true}

	var base_queue_value: Variant = queues.get(CITY_BASE_PRODUCTION_QUEUE_ID, {})
	var base_queue: Dictionary = base_queue_value as Dictionary if typeof(base_queue_value) == TYPE_DICTIONARY else {}
	if base_queue.is_empty():
		base_queue = _new_unit_production_queue(CITY_BASE_PRODUCTION_QUEUE_ID, "city", "", city_key, "any")
	base_queue["source_tile_key"] = city_key
	if String(base_queue.get("current_unit_type", "")) == "":
		var legacy_current: String = String(city_data.get("current_production", ""))
		var legacy_pending: String = String(city_data.get("pending_unit_id", ""))
		if legacy_current != "":
			base_queue["current_unit_type"] = legacy_current
			base_queue["remaining_turns"] = int(city_data.get("production_turns_remaining", 0))
		elif legacy_pending != "":
			base_queue["current_unit_type"] = legacy_pending
			base_queue["remaining_turns"] = 0
			base_queue["completed_pending_deploy"] = true
	queues[CITY_BASE_PRODUCTION_QUEUE_ID] = base_queue

	var city_buildings: Dictionary = _city_buildings_data(city_data)
	for city_building_type: String in CITY_PRODUCTION_BUILDING_TYPES:
		var building_level := int(city_buildings.get(city_building_type, 0))
		if building_level <= 0:
			continue
		var city_queue_id := "city_building:%s" % city_building_type
		valid_queue_ids[city_queue_id] = true
		var city_queue_value: Variant = queues.get(city_queue_id, {})
		var city_queue: Dictionary = city_queue_value as Dictionary if typeof(city_queue_value) == TYPE_DICTIONARY else {}
		if city_queue.is_empty():
			city_queue = _new_unit_production_queue(city_queue_id, "city_building", city_building_type, city_key, _production_role_for_building(city_building_type))
		city_queue["source_tile_key"] = city_key
		city_queue["source_building_type"] = city_building_type
		city_queue["allowed_unit_role"] = _production_role_for_building(city_building_type)
		queues[city_queue_id] = city_queue

	var province_id: String = _city_province_id(city_data)
	if province_id != "":
		for source_tile_key: String in province_building_by_tile_key.keys():
			var building_value: Variant = province_building_by_tile_key.get(source_tile_key, {})
			if typeof(building_value) != TYPE_DICTIONARY:
				continue
			var building_data: Dictionary = building_value as Dictionary
			var building_type: String = String(building_data.get("building_type", ""))
			if String(building_data.get("province_id", "")) != province_id or (building_type not in PRODUCTION_PROVINCE_BUILDING_TYPES and building_type not in PROVINCE_TOWNSHIP_BUILDING_TYPES):
				continue
			var queue_id: String = "%s:%s" % [building_type, source_tile_key]
			valid_queue_ids[queue_id] = true
			var queue_value: Variant = queues.get(queue_id, {})
			var queue: Dictionary = queue_value as Dictionary if typeof(queue_value) == TYPE_DICTIONARY else {}
			if queue.is_empty():
				queue = _new_unit_production_queue(queue_id, "province_building", building_type, source_tile_key, _production_role_for_building(building_type))
			if building_type in PROVINCE_TOWNSHIP_BUILDING_TYPES:
				queue["blocked_reason"] = "" if _is_township_effective(building_data) else "inactive"
			else:
				var operational: Dictionary = _get_province_building_operational_state(province_id, source_tile_key, building_type)
				queue["blocked_reason"] = "" if bool(operational.get("active", false)) else String(operational.get("reason", "inactive"))
			queue["source_tile_key"] = source_tile_key
			queue["source_building_type"] = building_type
			queue["allowed_unit_role"] = _production_role_for_building(building_type)
			queues[queue_id] = queue

	for queue_id_value: Variant in queues.keys().duplicate():
		var queue_id: String = String(queue_id_value)
		if valid_queue_ids.has(queue_id):
			continue
		var removed_queue_value: Variant = queues.get(queue_id, {})
		if typeof(removed_queue_value) == TYPE_DICTIONARY:
			var removed_queue: Dictionary = removed_queue_value as Dictionary
			if String(removed_queue.get("current_unit_type", "")) != "":
				print("Province production queue cancelled after source removal: city=%s queue=%s unit=%s" % [String(city_data.get("name", city_key)), queue_id, String(removed_queue.get("current_unit_type", ""))])
		queues.erase(queue_id)

	city_data["unit_production_queues"] = queues
	_sync_legacy_city_production_fields(city_data)
	return queues


func _sync_legacy_city_production_fields(city_data: Dictionary) -> void:
	var queues_value: Variant = city_data.get("unit_production_queues", {})
	if typeof(queues_value) != TYPE_DICTIONARY:
		return
	var base_value: Variant = (queues_value as Dictionary).get(CITY_BASE_PRODUCTION_QUEUE_ID, {})
	if typeof(base_value) != TYPE_DICTIONARY:
		return
	var base_queue: Dictionary = base_value as Dictionary
	var unit_id: String = String(base_queue.get("current_unit_type", ""))
	var pending: bool = bool(base_queue.get("completed_pending_deploy", false))
	city_data["current_production"] = "" if pending else unit_id
	city_data["production_turns_remaining"] = 0 if pending else int(base_queue.get("remaining_turns", 0))
	city_data["pending_unit_id"] = unit_id if pending else ""
	city_data["pending_unit_name"] = _unit_name_for_id(unit_id) if pending and unit_id != "" else ""


func _sync_production_queues_for_province(province_id: String) -> void:
	if province_manager == null:
		return
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	var city_id: String = String(province_data.get("city_key", ""))
	for city_key_value: Variant in city_lookup.keys():
		var city_key: String = String(city_key_value)
		var city_value: Variant = city_lookup.get(city_key, {})
		if typeof(city_value) != TYPE_DICTIONARY:
			continue
		var city_data: Dictionary = city_value as Dictionary
		if String(city_data.get("id", "")) == city_id:
			_ensure_city_unit_production_queues(city_key, city_data)
			if selected_city_key == city_key:
				_update_city_panel(city_data)
			return


func _process_city_production_for_faction(faction: String) -> void:
	for key_value: Variant in city_lookup.keys():
		var key: String = String(key_value)
		var city_value: Variant = city_lookup.get(key, {})
		if typeof(city_value) != TYPE_DICTIONARY:
			continue

		var city_data: Dictionary = city_value as Dictionary
		if String(city_data.get("owner", "neutral")) != faction:
			continue
		var queues: Dictionary = _ensure_city_unit_production_queues(key, city_data)
		for queue_id_value: Variant in queues.keys():
			var queue_id: String = String(queue_id_value)
			var queue_value: Variant = queues.get(queue_id, {})
			if typeof(queue_value) != TYPE_DICTIONARY:
				continue
			var queue: Dictionary = queue_value as Dictionary
			if String(queue.get("blocked_reason", "")) != "":
				continue
			if bool(queue.get("completed_pending_deploy", false)):
				_try_deploy_pending_production_queue(key, city_data, queue_id)
				continue
			if String(queue.get("current_unit_type", "")) == "":
				continue
			var remaining: int = int(queue.get("remaining_turns", 0))
			if remaining > 0:
				remaining -= 1
				queue["remaining_turns"] = remaining
				queues[queue_id] = queue
			if remaining <= 0:
				_try_complete_city_production_queue(key, city_data, queue_id)
		_sync_legacy_city_production_fields(city_data)

	if selected_city_key != "":
		var selected_city_value: Variant = city_lookup.get(selected_city_key, {})
		if typeof(selected_city_value) == TYPE_DICTIONARY:
			var selected_city_data: Dictionary = selected_city_value as Dictionary
			_update_city_panel(selected_city_data)


func _try_complete_city_production(city_key: String, city_data: Dictionary) -> bool:
	_ensure_city_unit_production_queues(city_key, city_data)
	return _try_complete_city_production_queue(city_key, city_data, CITY_BASE_PRODUCTION_QUEUE_ID)


func _try_complete_city_production_queue(city_key: String, city_data: Dictionary, queue_id: String) -> bool:
	var queues: Dictionary = _ensure_city_unit_production_queues(city_key, city_data)
	var queue_value: Variant = queues.get(queue_id, {})
	if typeof(queue_value) != TYPE_DICTIONARY:
		return false
	var queue: Dictionary = queue_value as Dictionary
	var production_id: String = String(queue.get("current_unit_type", ""))
	if production_id == "" or String(queue.get("blocked_reason", "")) != "":
		return false
	var spawn_coord: Vector2i = _find_production_queue_spawn(city_data, queue, production_id)
	if spawn_coord != INVALID_PRODUCTION_COORD:
		var unit: UnitMarker = _create_unit_at(production_id, spawn_coord.x, spawn_coord.y, String(city_data.get("owner", "neutral")))
		if unit != null:
			unit.set_meta("controller", _city_controller(city_data))
			queue["current_unit_type"] = ""
			queue["remaining_turns"] = 0
			queue["completed_pending_deploy"] = false
			queues[queue_id] = queue
			city_data["unit_production_queues"] = queues
			_sync_legacy_city_production_fields(city_data)
			_update_housing_label()
			if battle_scenario_director != null and battle_scenario_director.is_scenario("chapter1_greenwater_outpost") and String(city_data.get("owner", "")) == "clan":
				battle_scenario_director.stage1_record_production_spawned(production_id)
			print("Unit produced: %s queue=%s at=(%d,%d)" % [unit.unit_name, queue_id, spawn_coord.x, spawn_coord.y])
			return true
	queue["remaining_turns"] = 0
	queue["completed_pending_deploy"] = true
	queues[queue_id] = queue
	city_data["unit_production_queues"] = queues
	_sync_legacy_city_production_fields(city_data)
	_update_housing_label()
	print("Production completed pending deploy: city=%s queue=%s unit=%s" % [String(city_data.get("name", city_key)), queue_id, _unit_name_for_id(production_id)])
	return true


func _production_queue_origin(city_data: Dictionary, queue: Dictionary) -> Vector2i:
	if String(queue.get("source_type", "city")) == "city":
		return Vector2i(int(city_data.get("q", 0)), int(city_data.get("r", 0)))
	var source_tile_key: String = String(queue.get("source_tile_key", ""))
	return _coord_from_key(source_tile_key) if source_tile_key != "" else INVALID_PRODUCTION_COORD


func _find_production_queue_spawn(city_data: Dictionary, queue: Dictionary, unit_id: String) -> Vector2i:
	var origin_coord: Vector2i = _production_queue_origin(city_data, queue)
	if origin_coord == INVALID_PRODUCTION_COORD:
		return INVALID_PRODUCTION_COORD
	if _can_spawn_produced_unit_at(unit_id, origin_coord):
		return origin_coord
	var source_type: String = String(queue.get("source_type", "city"))
	var is_navy: bool = String(_unit_data_for_id(unit_id).get("class", "")) == "navy"
	# A city tile may already contain its friendly garrison.  City production
	# still has a valid display/deployment destination in that case, so use the
	# same legal adjacent-tile search instead of leaving the unit pending
	# indefinitely for player-owned cities.
	if source_type == "city" or source_type == "province_building" or String(city_data.get("owner", "neutral")) == "clan" or is_navy:
		return _find_adjacent_production_spawn(unit_id, origin_coord)
	return INVALID_PRODUCTION_COORD


func _find_adjacent_production_spawn(unit_id: String, city_coord: Vector2i) -> Vector2i:
	for neighbor: Vector2i in _neighbors(city_coord):
		if _can_spawn_produced_unit_at(unit_id, neighbor):
			return neighbor
	return INVALID_PRODUCTION_COORD


func _can_spawn_produced_unit_at(unit_id: String, coord: Vector2i) -> bool:
	var key: String = _tile_key(coord.x, coord.y)
	if not tile_lookup.has(key):
		return false

	var unit_data: Dictionary = _unit_data_for_id(unit_id)
	var is_eng: bool = bool(unit_data.get("is_engineer", false)) or (unit_data.get("categories", []) as Array).has("siege_cart")

	if is_eng:
		if engineer_lookup.has(key):
			return false
	else:
		if unit_lookup.has(key):
			return false

	var terrain: String = String(tile_lookup.get(key, ""))
	var is_navy: bool = String(unit_data.get("class", "")) == "navy"
	if not is_navy and (_is_water_terrain(terrain) or terrain == "high_mountain"):
		return false

	var terrain_value: Variant = terrain_config.get(terrain, {})
	if typeof(terrain_value) != TYPE_DICTIONARY:
		return true

	var terrain_data: Dictionary = terrain_value as Dictionary
	if not bool(terrain_data.get("passable", true)):
		return false

	if not is_navy:
		return bool(terrain_data.get("land_passable", true))

	return bool(terrain_data.get("navy_passable", false))


func _create_unit_at(unit_id: String, q: int, r: int, faction_override: String = "") -> UnitMarker:
	var unit_data: Dictionary = _unit_data_for_id(unit_id)
	if unit_data.is_empty():
		return null

	var key: String = _tile_key(q, r)
	var is_eng: bool = bool(unit_data.get("is_engineer", false)) or (unit_data.get("categories", []) as Array).has("siege_cart")

	# Encoding-damaged comment removed.
	if is_eng:
		if engineer_lookup.has(key):
			return null
	else:
		if unit_lookup.has(key):
			return null

	var unit_marker: UnitMarker = UNIT_MARKER_SCENE.instantiate() as UnitMarker
	unit_marker.position = origin + HexMathScript.axial_to_pixel(q, r, hex_size)
	add_child(unit_marker)
	var spawned_unit_data: Dictionary = unit_data.duplicate(true)
	if faction_override != "":
		spawned_unit_data["faction"] = faction_override
		spawned_unit_data["faction_group"] = "ally" if faction_override == "kingdom" else ("enemy" if faction_override == "clan" else faction_override)
	unit_marker.setup(spawned_unit_data, q, r)
	unit_marker.clicked.connect(_on_unit_clicked)

	if is_eng:
		engineer_lookup[key] = unit_marker
	else:
		unit_lookup[key] = unit_marker

	# 鍚屾牸甯冨眬鍒锋柊
	_refresh_tile_unit_layout(key)

	_update_housing_label()
	return unit_marker


func _try_deploy_pending_unit_for_city_key(city_key: String) -> bool:
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return false

	var city_data: Dictionary = city_value as Dictionary
	print("[ProductionInput] deploy city=%s owner=%s phase=%s player_turn=%s province_id=%s city_buildings=%s" % [
		city_key, String(city_data.get("owner", "")), current_phase, str(current_phase == "Player Turn"),
		_city_province_id(city_data), str(_city_buildings_data(city_data))
	])
	var queues: Dictionary = _ensure_city_unit_production_queues(city_key, city_data)
	var deployed: bool = false
	for queue_id_value: Variant in queues.keys():
		if _try_deploy_pending_production_queue(city_key, city_data, String(queue_id_value)):
			deployed = true
	if deployed and selected_city_key == city_key:
		_update_city_panel(city_data)
	return deployed


func _try_deploy_pending_production_queue(city_key: String, city_data: Dictionary, queue_id: String) -> bool:
	var queues: Dictionary = _ensure_city_unit_production_queues(city_key, city_data)
	var queue_value: Variant = queues.get(queue_id, {})
	if typeof(queue_value) != TYPE_DICTIONARY:
		return false
	var queue: Dictionary = queue_value as Dictionary
	if not bool(queue.get("completed_pending_deploy", false)) or String(queue.get("blocked_reason", "")) != "":
		return false
	var unit_id: String = String(queue.get("current_unit_type", ""))
	if unit_id == "":
		return false
	var spawn_coord: Vector2i = _find_production_queue_spawn(city_data, queue, unit_id)
	if spawn_coord == INVALID_PRODUCTION_COORD:
		return false
	var unit: UnitMarker = _create_unit_at(unit_id, spawn_coord.x, spawn_coord.y, String(city_data.get("owner", "neutral")))
	if unit == null:
		return false
	queue["current_unit_type"] = ""
	queue["remaining_turns"] = 0
	queue["completed_pending_deploy"] = false
	queues[queue_id] = queue
	city_data["unit_production_queues"] = queues
	_sync_legacy_city_production_fields(city_data)
	_update_housing_label()
	if battle_scenario_director != null and battle_scenario_director.is_scenario("chapter1_greenwater_outpost") and String(city_data.get("owner", "")) == "clan":
		battle_scenario_director.stage1_record_production_spawned(unit_id)
	print("Pending unit deployed: %s queue=%s at=(%d,%d)" % [unit.unit_name, queue_id, spawn_coord.x, spawn_coord.y])
	return true


func _try_deploy_pending_units_after_vacating(tile_key: String) -> void:
	for city_key_value: Variant in city_lookup.keys():
		_try_deploy_pending_unit_for_city_key(String(city_key_value))
	_refresh_province_info_if_needed_for_tile(tile_key)


func _refresh_province_info_if_needed_for_tile(tile_key: String) -> void:
	# Encoding-damaged comment removed.
	if not province_building_by_tile_key.has(tile_key):
		return
	if province_info_panel == null or not is_instance_valid(province_info_panel):
		return
	var pid: String = ""
	if province_overlay != null:
		pid = province_overlay.get_selected_province_id()
	if pid == "":
		return
	_refresh_province_info_panel()

	# Encoding-damaged comment removed.
	if province_building_action_panel != null and is_instance_valid(province_building_action_panel) and province_building_action_panel.visible:
		if province_building_action_panel.has_method("get_current_tile_key") and province_building_action_panel.get_current_tile_key() == tile_key:
			# Encoding-damaged comment removed.
			var pdata: Dictionary = province_manager.get_province_by_id(pid)
			if not pdata.is_empty():
				var bdata: Variant = province_building_by_tile_key.get(tile_key, {})
				if typeof(bdata) == TYPE_DICTIONARY and not (bdata as Dictionary).is_empty():
					var bd: Dictionary = bdata as Dictionary
					var btype: String = str(bd.get("building_type", ""))
					var province_name: String = str(pdata.get("name", ""))
					var income_desc: String = _single_building_income_desc(btype, 1, pid, tile_key)
					var removal_validation: Dictionary = _get_province_building_removal_validation(pid, tile_key)
					var can_remove: bool = removal_validation.get("valid", false)
					var is_occupied: bool = false
					if not can_remove and removal_validation.get("reason", "") == "enemy_unit_occupied":
						is_occupied = true
					if province_building_action_panel.has_method("show_panel"):
						province_building_action_panel.show_panel(pid, tile_key, btype, province_name, 0, 0, income_desc, can_remove, is_occupied, _province_building_display_name(btype))


func _ai_start_city_production() -> void:
	for key_value: Variant in city_lookup.keys():
		var key: String = String(key_value)
		var city_value: Variant = city_lookup.get(key, {})
		if typeof(city_value) != TYPE_DICTIONARY:
			continue

		var city_data: Dictionary = city_value as Dictionary
		if String(city_data.get("owner", "neutral")) != "clan":
			continue
		if battle_scenario_director != null and battle_scenario_director.is_scenario("chapter1_greenwater_outpost") and not battle_scenario_director.stage1_can_start_production():
			print("[Stage1ProductionBudget] blocked city=%s planned=%d budget=%d" % [String(city_data.get("name", key)), battle_scenario_director.stage1_production_planned, battle_scenario_director.stage1_production_budget])
			continue
		if String(city_data.get("current_production", "")) != "":
			continue
		if String(city_data.get("pending_unit_id", "")) != "":
			continue

		var unit_id: String = _ai_choose_city_production_unit(key, city_data)
		if unit_id == "":
			continue

		if _start_city_production(key, unit_id):
			if battle_scenario_director != null and battle_scenario_director.is_scenario("chapter1_greenwater_outpost"):
				battle_scenario_director.stage1_record_production_planned(key, unit_id)
			print("AI chooses production: %s / %s" % [String(city_data.get("name", "")), _unit_name_for_id(unit_id)])


func _ai_choose_city_production_unit(city_key: String, city_data: Dictionary) -> String:
	var candidate_ids: Array[String] = _available_production_units("clan")
	var best_unit_id: String = ""
	var best_score: int = -999999
	var threatened: bool = _ai_city_is_threatened(city_key, city_data)
	var has_garrison: bool = _city_has_friendly_garrison(city_key, city_data)

	for unit_id: String in candidate_ids:
		var unit_data: Dictionary = _unit_data_for_id(unit_id)
		if unit_data.is_empty():
			continue
		if _city_unit_production_block_reason(city_data, unit_id) != "":
			continue
		var cost: Dictionary = _unit_cost(unit_data)
		if not _faction_has_resources("clan", cost):
			continue

		var score: int = 0
		var unit_class: String = String(unit_data.get("class", ""))
		if unit_id == "clan_warrior":
			score += 45
			if threatened or not has_garrison:
				score += 50
		if unit_id == "clan_archer":
			score += 35
			if _ai_city_has_enemy_unit_cluster(city_key, 3):
				score += 45
			if _ai_city_has_enemy_garrison_target_nearby(city_key, 5):
				score += 35
		if unit_class == "cavalry":
			score += 40
		score -= int(unit_data.get("production_turns", 1)) * 4
		score -= int(float(cost.get("gold", 0)) / 10.0)

		if score > best_score:
			best_score = score
			best_unit_id = unit_id

	return best_unit_id


func _ai_city_is_threatened(city_key: String, city_data: Dictionary) -> bool:
	var city_coord: Vector2i = _coord_from_key(city_key)
	for unit in _units_for_faction("kingdom"):
		var distance: int = _hex_distance(Vector2i(unit.q, unit.r), city_coord)
		if distance <= 3:
			return true
	return bool(city_data.get("is_besieged", false))


func _ai_city_has_enemy_unit_cluster(city_key: String, distance_limit: int) -> bool:
	var city_coord: Vector2i = _coord_from_key(city_key)
	var count: int = 0
	for unit in _units_for_faction("kingdom"):
		if _hex_distance(Vector2i(unit.q, unit.r), city_coord) <= distance_limit:
			count += 1
	return count >= 2


func _ai_city_has_enemy_garrison_target_nearby(city_key: String, distance_limit: int) -> bool:
	var city_coord: Vector2i = _coord_from_key(city_key)
	for target_key_value: Variant in city_lookup.keys():
		var target_key: String = String(target_key_value)
		var city_value: Variant = city_lookup.get(target_key, {})
		if typeof(city_value) != TYPE_DICTIONARY:
			continue
		var target_city: Dictionary = city_value as Dictionary
		if String(target_city.get("owner", "neutral")) == "clan":
			continue
		var target_coord: Vector2i = _coord_from_key(target_key)
		if _hex_distance(city_coord, target_coord) > distance_limit:
			continue
		var garrison_value: Variant = unit_lookup.get(target_key, null)
		var garrison: UnitMarker = garrison_value as UnitMarker
		if garrison != null and is_instance_valid(garrison) and garrison.faction == "kingdom":
			return true
	return false


func _load_json(path: String) -> Variant:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Could not open %s. Error code: %s" % [path, FileAccess.get_open_error()])
		return null

	var json: JSON = JSON.new()
	var parse_error: int = json.parse(file.get_as_text())
	if parse_error != OK:
		push_error(
			"Could not parse %s at line %d: %s"
			% [path, json.get_error_line(), json.get_error_message()]
		)
		return null

	return json.data


func _build_grid(map_data: Dictionary) -> void:
	_reset_runtime_resources_for_map_load()
	_stage3_resource_trace("T2 map default resources applied")
	_prepare_stage1_runtime_setup(map_data)
	tile_lookup.clear()
	road_lookup.clear()
	river_edge_lookup.clear()
	bridge_overlay = null
	if stage1_objective_marker_layer != null and is_instance_valid(stage1_objective_marker_layer):
		stage1_objective_marker_layer.queue_free()
	stage1_objective_marker_layer = null
	if stage2_objective_marker_layer != null and is_instance_valid(stage2_objective_marker_layer):
		stage2_objective_marker_layer.queue_free()
	stage2_objective_marker_layer = null
	if stage3_objective_marker_layer != null and is_instance_valid(stage3_objective_marker_layer):
		stage3_objective_marker_layer.queue_free()
	stage3_objective_marker_layer = null
	tile_nodes.clear()
	unit_lookup.clear()
	city_lookup.clear()
	city_markers.clear()
	_clear_selection()

	# 清空战略地图层和行省建筑放置模式
	if map_border_overlay != null and is_instance_valid(map_border_overlay):
		map_border_overlay.queue_free()
		map_border_overlay = null
	if strategic_border_overlay != null and is_instance_valid(strategic_border_overlay):
		strategic_border_overlay.queue_free()
		strategic_border_overlay = null
	province_build_placement_active = false
	province_build_placement_type = ""
	province_build_placement_province_id = ""
	province_build_valid_tile_keys.clear()
	if province_building_action_panel != null and is_instance_valid(province_building_action_panel):
		if province_building_action_panel.has_method("hide_panel"):
			province_building_action_panel.hide_panel()

	var tiles_value: Variant = map_data.get("tiles", [])
	if typeof(tiles_value) != TYPE_ARRAY:
		push_error("Map field 'tiles' must be an array.")
		return

	var cities_value_for_victory: Variant = map_data.get("cities", [])
	map_initial_city_count = (cities_value_for_victory as Array).size() if typeof(cities_value_for_victory) == TYPE_ARRAY else 0
	var units_value_for_victory: Variant = map_data.get("initial_units", [])
	map_initial_unit_count = (units_value_for_victory as Array).size() if typeof(units_value_for_victory) == TYPE_ARRAY else 0
	victory_check_enabled = _should_enable_victory_checks(map_data)
	victory_check_skip_logged = false
	large_map_view_debug_printed = false
	_apply_map_initial_resources(map_data)

	var tiles: Array = tiles_value as Array
	for tile_data_value: Variant in tiles:
		if typeof(tile_data_value) != TYPE_DICTIONARY:
			push_warning("Skipping invalid tile entry: %s" % [tile_data_value])
			continue

		var tile_data: Dictionary = tile_data_value as Dictionary
		var q: int = int(tile_data.get("q", 0))
		var r: int = int(tile_data.get("r", 0))
		var terrain: String = String(tile_data.get("terrain", "plain"))
		var has_road: bool = bool(tile_data.get("road", false))
		var key: String = _tile_key(q, r)
		tile_lookup[key] = terrain
		road_lookup[key] = has_road

		if not terrain_config.has(terrain):
			push_warning("Unknown terrain '%s' at q=%d r=%d." % [terrain, q, r])

		var tile: HexTile = HEX_TILE_SCENE.instantiate() as HexTile
		tile.position = origin + HexMathScript.axial_to_pixel(q, r, hex_size)
		add_child(tile)
		tile.setup(q, r, terrain, has_road, terrain_config, hex_size)
		tile_nodes[key] = tile
	record_load_profile_stage("terrain_hex_build")

	_build_edges(map_data)
	_create_river_overlay()
	_update_river_visuals()
	_create_road_overlay()
	_update_road_visuals()
	_debug_print_road_tiles()
	_create_bridge_overlay()
	_update_bridge_visuals()
	_create_province_overlay()
	_create_province_building_marker_layer()
	_build_cities(map_data)
	record_load_profile_stage("map_features")
	# Load scenario metadata before units so controller/commander assignments are
	# available while the map entries become runtime markers.
	_setup_battle_scenario_director()
	_create_stage1_objective_marker_layer()
	_create_stage2_objective_marker_layer()
	_create_stage3_objective_marker_layer()
	_build_initial_units(map_data)
	record_load_profile_stage("unit_spawn_general_bind")
	_setup_fog_of_war()
	RUNTIME_LOAD_TIMING.mark("T_UNITS_READY")
	_init_province_manager(map_data)

	# Encoding-damaged comment removed.
	_init_province_buildings_from_provinces()

	# 建筑索引初始化后，刷新所有行省中心城市的有效城防上限
	var all_provinces: Array = province_manager.get_all_provinces()
	for pv: Variant in all_provinces:
		if typeof(pv) != TYPE_DICTIONARY:
			continue
		var pd: Dictionary = pv as Dictionary
		var pid: String = str(pd.get("province_id", ""))
		if pid != "":
			_refresh_city_defense_for_province(pid)

	var tile_centers: Dictionary = {}
	for tk: String in tile_nodes.keys():
		var tile_node: HexTile = tile_nodes[tk] as HexTile
		if tile_node != null:
			tile_centers[tk] = tile_node.position

	if province_overlay != null and province_manager != null:
		province_overlay.setup(province_manager, hex_size, tile_centers)
		# Every map (test map, Stage 1, Stage 2) uses the same ProvinceOverlay
		# renderer. StrategicBorderOverlay is coastline/tint support only.
		province_overlay.strategic_mode = false
		print("PROVINCE_RENDER_CHAIN map=%s node=%s script=%s strategic_mode=%s manager=%s" % [
			map_source_path,
			province_overlay.get_path(),
			String(province_overlay.get_script().resource_path),
			str(province_overlay.strategic_mode),
			province_manager.get_script().resource_path if province_manager.get_script() != null else ""
		])

	if province_building_marker_layer != null and is_instance_valid(province_building_marker_layer):
		var marker_layer: ProvinceBuildingMarkerLayer = province_building_marker_layer as ProvinceBuildingMarkerLayer
		marker_layer.setup(hex_size, tile_centers)
		_refresh_province_building_markers()

	_create_province_build_overlay()
	if province_building_overlay != null and is_instance_valid(province_building_overlay):
		var overlay: ProvinceBuildOverlay = province_building_overlay as ProvinceBuildOverlay
		overlay.setup(hex_size, tile_centers)

	# Encoding-damaged comment removed.
	HexTile.strategic_border_hidden = STRATEGIC_MAP_STYLE
	HexTile.draw_terrain_textures = STRATEGIC_MAP_STYLE and STRATEGIC_TERRAIN_TEXTURES
	for tile_value: Variant in tile_nodes.values():
		var tile: HexTile = tile_value as HexTile
		if tile != null:
			tile.queue_redraw()
	if STRATEGIC_MAP_STYLE:
		_create_map_border_overlay()
		if map_border_overlay != null and is_instance_valid(map_border_overlay):
			map_border_overlay.setup(tile_lookup, province_manager, hex_size, tile_centers)
		if strategic_border_overlay != null and is_instance_valid(strategic_border_overlay):
			strategic_border_overlay.setup(tile_lookup, province_manager, hex_size, tile_centers)

	_compute_map_bounds()
	_initialize_map_camera_view()
	_print_large_map_view_debug()
	record_load_profile_stage("province_overlays_ready")


func _prepare_stage1_runtime_setup(map_data: Dictionary) -> void:
	# The authored Stage 1 map is identified by its BattleContext path; unlike
	# some older map fixtures it does not carry a top-level `name` field.
	var map_name := String(map_data.get("name", ""))
	var is_stage1_greenwater := map_name == "chapter1_greenwater_outpost" or String(map_source_path).ends_with("chapter1_greenwater_outpost.json")
	if not is_stage1_greenwater:
		return
	var cities: Array = map_data.get("cities", []) as Array
	var has_player_start := false
	for city_value: Variant in cities:
		if typeof(city_value) == TYPE_DICTIONARY and String((city_value as Dictionary).get("id", "")) == "player_start_city":
			has_player_start = true
			break
	if not has_player_start:
		cities.append({
			"id": "player_start_city",
			"name": "北岸起始城",
			"city_type": "kingdom_outpost",
			"owner": "kingdom",
			"owner_faction": "kingdom",
			"command_authority": "player",
			"q": 7,
			"r": 6,
			"city_level": 3,
			"max_city_level": 4,
			"defense_level": 3,
			"defense_max_hp": 220,
			"defense_hp": 220,
			"buildings": {"blacksmith": 0, "housing": 0, "magic_academy": 0, "market": 0, "stable": 0, "wall": 0}
		})
	map_data["cities"] = cities

	var tiles: Array = map_data.get("tiles", []) as Array
	for tile_value: Variant in tiles:
		if typeof(tile_value) != TYPE_DICTIONARY:
			continue
		var tile: Dictionary = tile_value as Dictionary
		if int(tile.get("q", -1)) == 7 and int(tile.get("r", -1)) == 6:
			tile["terrain"] = "city"
			break
	map_data["tiles"] = tiles

	# Split a small, contiguous north-bank province around the actual player
	# start. This keeps resource buildings on real ProvinceManager records while
	# leaving the fortress province independently owned by AI2.
	var player_tiles: Array = []
	for q in range(6, 9):
		for r in range(6, 10):
			player_tiles.append({"q": q, "r": r})
	var provinces: Array = map_data.get("provinces", []) as Array
	var greenwater_province: Dictionary = {}
	for province_value: Variant in provinces:
		if typeof(province_value) == TYPE_DICTIONARY and String((province_value as Dictionary).get("province_id", "")) == "greenwater_outpost_province":
			greenwater_province = province_value as Dictionary
			break
	if not greenwater_province.is_empty():
		var remaining_tiles: Array = []
		for tile_value: Variant in greenwater_province.get("tiles", []) as Array:
			var tile: Dictionary = tile_value as Dictionary
			var is_player_tile := false
			for player_tile_value: Variant in player_tiles:
				var player_tile: Dictionary = player_tile_value as Dictionary
				if int(tile.get("q", -1)) == int(player_tile.get("q", -2)) and int(tile.get("r", -1)) == int(player_tile.get("r", -2)):
					is_player_tile = true
					break
			if not is_player_tile:
				remaining_tiles.append(tile)
		greenwater_province["tiles"] = remaining_tiles
		greenwater_province["buildings"] = [
			_stage1_map_building("barracks", 16, 11),
			_stage1_map_building("province_marketplace", 17, 11)
		]
	for province_value: Variant in provinces:
		if typeof(province_value) != TYPE_DICTIONARY:
			continue
		var province: Dictionary = province_value as Dictionary
		if String(province.get("province_id", "")) == "jaye_rally_point_province":
			province["buildings"] = [_stage1_map_building("workshop", 29, 9)]
			break
	var has_player_province := false
	for province_value: Variant in provinces:
		if typeof(province_value) == TYPE_DICTIONARY and String((province_value as Dictionary).get("province_id", "")) == "player_start_province":
			has_player_province = true
			break
	if not has_player_province:
		provinces.append({
			"province_id": "player_start_province",
			"name": "北岸起始城辖区",
			"city_key": "player_start_city",
			"owner": "kingdom",
			"status": "normal",
			"building_capacity": 2,
			"town_capacity": 0,
			"tiles": player_tiles,
			"buildings": [
				_stage1_map_building("iron_mine", 7, 9),
				_stage1_map_building("pasture", 8, 8)
			]
		})
	for city_value: Variant in cities:
		if typeof(city_value) != TYPE_DICTIONARY:
			continue
		var city: Dictionary = city_value as Dictionary
		if String(city.get("id", "")) == "greenwater_outpost":
			var fortress_buildings: Dictionary = city.get("buildings", {}) as Dictionary
			fortress_buildings["wall"] = 2
			city["buildings"] = fortress_buildings
			city["command_authority"] = "greenwater_garrison"
		elif String(city.get("id", "")) == "jaye_rally_point":
			var jaye_buildings: Dictionary = city.get("buildings", {}) as Dictionary
			jaye_buildings["stable"] = 1
			city["buildings"] = jaye_buildings
	map_data["provinces"] = provinces

	# Add a small, distributed AI1 defensive subgroup near Jaye's rally point.
	var initial_units: Array = map_data.get("initial_units", []) as Array
	var defensive_entries: Array = [
		{"unit_id": "kingdom_guard", "controller": "ally_ai", "group_id": "jaye_defensive_garrison", "q": 29, "r": 8},
		{"unit_id": "kingdom_guard", "controller": "ally_ai", "group_id": "jaye_defensive_garrison", "q": 28, "r": 8},
		{"unit_id": "pikeman", "controller": "ally_ai", "group_id": "jaye_defensive_garrison", "q": 30, "r": 9},
		{"unit_id": "novice_archer", "controller": "ally_ai", "group_id": "jaye_defensive_garrison", "q": 28, "r": 7}
	]
	for entry: Dictionary in defensive_entries:
		var exists := false
		for current_value: Variant in initial_units:
			if typeof(current_value) == TYPE_DICTIONARY and String((current_value as Dictionary).get("group_id", "")) == "jaye_defensive_garrison" and int((current_value as Dictionary).get("q", -1)) == int(entry["q"]) and int((current_value as Dictionary).get("r", -1)) == int(entry["r"]):
				exists = true
				break
		if not exists:
			initial_units.append(entry)
	map_data["initial_units"] = initial_units
	print("[Stage1Setup] player_start_city=(7,6) level=3 province=player_start_province; fortress_controller=greenwater_garrison wall=2; jaye_stable=1; defensive_garrison=4")


func _stage1_map_building(building_type: String, q: int, r: int) -> Dictionary:
	return {"building_type": building_type, "tile_key": "%d,%d" % [q, r], "q": q, "r": r, "level": 1, "pillaged": false}


func _create_stage1_objective_marker_layer() -> void:
	if battle_scenario_director == null or not battle_scenario_director.is_scenario("chapter1_greenwater_outpost"):
		return
	if stage1_objective_marker_layer != null and is_instance_valid(stage1_objective_marker_layer):
		stage1_objective_marker_layer.queue_free()
	stage1_objective_marker_layer = STAGE1_OBJECTIVE_MARKER_LAYER_SCRIPT.new() as Node2D
	stage1_objective_marker_layer.name = "Stage1ObjectiveMarkerLayer"
	stage1_objective_marker_layer.z_index = 30
	add_child(stage1_objective_marker_layer)
	var objective_cities: Array = []
	for city_id: String in battle_scenario_director.stage1_objective_city_ids():
		var city: Dictionary = city_data_for_id(city_id)
		if not city.is_empty():
			objective_cities.append(city)
	stage1_objective_marker_layer.setup(hex_size, origin, objective_cities)
	print("[Stage1ObjectiveMarkers] count=%d ids=%s always_visible=true input=none" % [objective_cities.size(), str(battle_scenario_director.stage1_objective_city_ids())])


func _create_stage2_objective_marker_layer() -> void:
	if battle_scenario_director == null or not battle_scenario_director.is_scenario("chapter1_xuanhe_high_bridge"):
		return
	if stage2_objective_marker_layer != null and is_instance_valid(stage2_objective_marker_layer):
		stage2_objective_marker_layer.queue_free()
	stage2_objective_marker_layer = STAGE1_OBJECTIVE_MARKER_LAYER_SCRIPT.new() as Node2D
	stage2_objective_marker_layer.name = "Stage2ObjectiveMarkerLayer"
	# Same canvas layer as terrain, added before units: terrain -> ring -> unit.
	# Match Stage1's objective layer. Fog uses z=20, while units/HUD are above
	# this layer, so rings remain visible in shadow without intercepting input.
	stage2_objective_marker_layer.z_index = 30
	add_child(stage2_objective_marker_layer)
	var objective_coords: Array = []
	for coord: Vector2i in battle_scenario_director.control_zone_coords("east_bridge_defense_cells"):
		var key := _tile_key(coord.x, coord.y)
		if not tile_lookup.has(key):
			push_error("STAGE2_OBJECTIVE_INVALID_COORD coord=%s reason=missing_tile" % str(coord))
			continue
		var terrain := String(tile_lookup.get(key, ""))
		if terrain in ["lake", "deep_water"]:
			push_error("STAGE2_OBJECTIVE_INVALID_COORD coord=%s reason=water terrain=%s" % [str(coord), terrain])
			continue
		objective_coords.append(coord)
	stage2_objective_marker_layer.setup_coords(hex_size, origin, objective_coords, Color(0.25, 0.95, 0.56, 0.98))
	print("[Stage2ObjectiveMarkers] count=%d zone=east_bridge_defense_cells style=green_ring input=none" % objective_coords.size())


func _create_stage3_objective_marker_layer() -> void:
	if battle_scenario_director == null or not battle_scenario_director.is_scenario("chapter1_dense_forest_battle"):
		return
	if stage3_objective_marker_layer != null and is_instance_valid(stage3_objective_marker_layer):
		stage3_objective_marker_layer.queue_free()
	stage3_objective_marker_layer = STAGE1_OBJECTIVE_MARKER_LAYER_SCRIPT.new() as Node2D
	stage3_objective_marker_layer.name = "Stage3ObjectiveMarkerLayer"
	stage3_objective_marker_layer.z_index = 30
	add_child(stage3_objective_marker_layer)
	var objective_cities: Array = []
	for city_id: String in battle_scenario_director.stage3_objective_city_ids():
		var city: Dictionary = city_data_for_id(city_id)
		if not city.is_empty():
			objective_cities.append(city)
	stage3_objective_marker_layer.setup(hex_size, origin, objective_cities)
	print("[Stage3ObjectiveMarkers] count=%d ids=%s style=red_ring input=none" % [objective_cities.size(), str(battle_scenario_director.stage3_objective_city_ids())])


func _apply_map_initial_resources(map_data: Dictionary) -> void:
	_stage3_resource_trace("T5 difficulty resolved")
	var battle_context := get_node_or_null("/root/BattleContext")
	var is_new_campaign := battle_context != null and battle_context.has_method("is_campaign_session") and bool(battle_context.call("is_campaign_session")) and not bool(battle_context.call("is_resume_session"))
	var map_name := String(map_data.get("name", ""))
	var is_stage1_greenwater := map_name == "chapter1_greenwater_outpost" or String(map_source_path).ends_with("chapter1_greenwater_outpost.json")
	if is_stage1_greenwater and is_new_campaign:
		kingdom_resources = {"gold": 200, "iron": 40, "horse": 30, "crystal": 0, "science": 0, "saltpeter": 0}
		_apply_map_ai_initial_resources(map_data)
		_mark_runtime_resources_ready("chapter1_stage1_new_campaign")
		print("STAGE1_NEW_CAMPAIGN_RESOURCES resources=%s" % str(kingdom_resources))
		return
	var configured_value: Variant = map_data.get("initial_resources", null)
	if typeof(configured_value) != TYPE_DICTIONARY:
		_mark_runtime_resources_ready("fallback_default")
		return
	var configured: Dictionary = configured_value as Dictionary
	var difficulty := _battle_difficulty_id()
	var selected_value: Variant = configured.get(difficulty, configured.get("story", {}))
	if typeof(selected_value) != TYPE_DICTIONARY:
		_mark_runtime_resources_ready("fallback_default")
		return
	var selected: Dictionary = selected_value as Dictionary
	for resource_key: String in RESOURCE_KEYS:
		if selected.has(resource_key):
			kingdom_resources[resource_key] = maxi(0, int(selected.get(resource_key, 0)))
	_apply_map_ai_initial_resources(map_data)
	_mark_runtime_resources_ready("map_initial_resources:%s/%s" % [map_source_path, difficulty])
	print("STAGE_INITIAL_RESOURCES map=%s difficulty=%s resources=%s" % [map_source_path, difficulty, str(kingdom_resources)])
	_stage3_resource_trace("T6 Stage3 initial resources applied")


func _apply_map_ai_initial_resources(map_data: Dictionary) -> void:
	var configured_value: Variant = map_data.get("ai_initial_resources", null)
	if typeof(configured_value) != TYPE_DICTIONARY:
		return
	var configured: Dictionary = configured_value as Dictionary
	var difficulty := _battle_difficulty_id()
	var selected_value: Variant = configured.get(difficulty, configured.get("story", {}))
	if typeof(selected_value) != TYPE_DICTIONARY:
		return
	clan_resources = _normalized_resource_dict(selected_value)
	print("AI_INITIAL_RESOURCES map=%s difficulty=%s faction=clan resources=%s" % [map_source_path, difficulty, str(clan_resources)])


func _setup_battle_scenario_director() -> void:
	if battle_scenario_director != null and is_instance_valid(battle_scenario_director):
		return
	var battle_context: Node = get_node_or_null("/root/BattleContext")
	if battle_context == null:
		return
	var scenario_path: String = String(battle_context.get("scenario_path"))
	if scenario_path.is_empty() or not FileAccess.file_exists(scenario_path):
		return
	battle_scenario_director = BATTLE_SCENARIO_DIRECTOR_SCRIPT.new() as BattleScenarioDirector
	if battle_scenario_director == null:
		push_error("SCENARIO_DIRECTOR_CREATE_FAILED")
		return
	battle_scenario_director.name = "BattleScenarioDirector"
	add_child(battle_scenario_director)
	battle_scenario_director.configure(self, scenario_path, _battle_difficulty_id())
	_stage3_resource_trace("T4 Scenario loaded")
	_stage_restart_log("scenario_started", "scenario=%s" % scenario_path)


func _init_province_manager(map_data: Dictionary) -> void:
	province_manager = PROVINCE_MANAGER_SCRIPT.new() as ProvinceManager
	if province_manager == null:
		push_error("Failed to create ProvinceManager")
		return
	_normalize_province_catalog_ids(map_data)
	province_manager.load_from_map_data(map_data, tile_lookup)
	_sync_controller_ownership_to_province_manager()


func _sync_controller_ownership_to_province_manager() -> void:
	if province_manager == null:
		return
	for city_id_value: Variant in province_manager.cities_by_id.keys():
		var city_id := String(city_id_value)
		var runtime_city := _city_data_by_id(city_id)
		if runtime_city.is_empty():
			continue
		var managed_city := province_manager.cities_by_id[city_id] as Dictionary
		var controller := _city_controller(runtime_city)
		managed_city["controller"] = controller
		managed_city["economic_owner"] = controller
		managed_city["administrative_owner"] = controller
		province_manager.cities_by_id[city_id] = managed_city
	for province_id_value: Variant in province_manager.provinces_by_id.keys():
		var province_id := String(province_id_value)
		var province := province_manager.provinces_by_id[province_id] as Dictionary
		var city := _city_data_by_id(String(province.get("city_key", "")))
		if city.is_empty():
			continue
		var controller := _city_controller(city)
		province["controller"] = controller
		province["economic_owner"] = controller
		province["administrative_owner"] = controller
		province_manager.provinces_by_id[province_id] = province


func _normalize_province_catalog_ids(map_data: Dictionary) -> void:
	for province_value: Variant in map_data.get("provinces", []):
		if typeof(province_value) != TYPE_DICTIONARY:
			continue
		var province: Dictionary = province_value as Dictionary
		for building_value: Variant in province.get("buildings", []):
			if typeof(building_value) != TYPE_DICTIONARY:
				continue
			var building: Dictionary = building_value as Dictionary
			if String(building.get("building_type", "")) == "market":
				building["building_type"] = "province_marketplace"


func _create_road_overlay() -> void:
	if road_overlay != null and is_instance_valid(road_overlay):
		road_overlay.queue_free()

	road_overlay = ROAD_OVERLAY_SCRIPT.new() as RoadOverlay
	road_overlay.name = "RoadOverlay"
	road_overlay.z_index = 0
	add_child(road_overlay)


func _update_road_visuals() -> void:
	for tile_value: Variant in tile_nodes.values():
		var tile: HexTile = tile_value as HexTile
		if tile == null:
			continue

		var key: String = _tile_key(tile.q, tile.r)
		var has_road: bool = bool(road_lookup.get(key, false))
		tile.set_road_data(has_road, _road_neighbor_directions(tile.q, tile.r))

	if road_overlay == null or not is_instance_valid(road_overlay):
		return

	var segment_starts: Array[Vector2] = []
	var segment_ends: Array[Vector2] = []

	for key_value: Variant in road_lookup.keys():
		var key: String = String(key_value)
		if not bool(road_lookup.get(key, false)):
			continue

		var parts: PackedStringArray = key.split(",")
		if parts.size() < 2:
			continue

		var q: int = int(parts[0])
		var r: int = int(parts[1])
		var road_dirs: Array[Vector2i] = _road_neighbor_directions(q, r)
		var center: Vector2 = _road_center(q, r)

		if road_dirs.is_empty():
			segment_starts.append(center + Vector2(-hex_size * 0.35, 0.0))
			segment_ends.append(center + Vector2(hex_size * 0.35, 0.0))
			continue

		for direction: Vector2i in road_dirs:
			var neighbor_q: int = q + direction.x
			var neighbor_r: int = r + direction.y
			if not _should_draw_road_segment(q, r, neighbor_q, neighbor_r):
				continue

			segment_starts.append(center)
			segment_ends.append(_road_center(neighbor_q, neighbor_r))

	road_overlay.set_road_segments(segment_starts, segment_ends)


func _road_center(q: int, r: int) -> Vector2:
	return origin + HexMathScript.axial_to_pixel(q, r, hex_size)


func _should_draw_road_segment(q: int, r: int, neighbor_q: int, neighbor_r: int) -> bool:
	if q < neighbor_q:
		return true
	if q == neighbor_q and r < neighbor_r:
		return true
	return false


func _road_neighbor_directions(q: int, r: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var center: Vector2i = Vector2i(q, r)
	var key: String = _tile_key(q, r)
	if not bool(road_lookup.get(key, false)):
		return result

	for neighbor: Vector2i in _neighbors(center):
		var neighbor_key: String = _tile_key(neighbor.x, neighbor.y)
		if not bool(road_lookup.get(neighbor_key, false)):
			continue

		result.append(Vector2i(neighbor.x - q, neighbor.y - r))

	return result


func _debug_print_road_tiles() -> void:
	var road_keys: Array[String] = []
	var printed: int = 0

	for key_value: Variant in road_lookup.keys():
		var key: String = String(key_value)
		if not bool(road_lookup.get(key, false)):
			continue

		road_keys.append(key)

	print("road tile count = %d" % road_keys.size())
	print("Road tiles loaded: %d" % road_keys.size())

	for key: String in road_keys:
		if printed >= 10:
			break

		var parts: PackedStringArray = key.split(",")
		if parts.size() < 2:
			continue

		var q: int = int(parts[0])
		var r: int = int(parts[1])
		var terrain: String = String(tile_lookup.get(key, ""))
		var road_dirs: Array[Vector2i] = _road_neighbor_directions(q, r)
		print("Road tile q=%d r=%d terrain=%s road=true dirs=%s" % [q, r, terrain, str(road_dirs)])
		printed += 1


func _build_edges(map_data: Dictionary) -> void:
	river_edge_lookup.clear()

	var edges_value: Variant = map_data.get("edges", [])
	if typeof(edges_value) != TYPE_ARRAY:
		push_warning("Map field 'edges' must be an array when present.")
		return

	var edges: Array = edges_value as Array
	for edge_value: Variant in edges:
		if typeof(edge_value) != TYPE_DICTIONARY:
			push_warning("Skipping invalid edge entry: %s" % [edge_value])
			continue

		var edge_data: Dictionary = edge_value as Dictionary
		var edge_type: String = String(edge_data.get("type", ""))
		if edge_type != "river":
			continue

		var from_value: Variant = edge_data.get("from", [])
		var to_value: Variant = edge_data.get("to", [])
		if typeof(from_value) != TYPE_ARRAY or typeof(to_value) != TYPE_ARRAY:
			push_warning("Skipping river edge with invalid endpoints: %s" % [edge_data])
			continue

		var from_coord: Array = from_value as Array
		var to_coord: Array = to_value as Array
		if from_coord.size() < 2 or to_coord.size() < 2:
			push_warning("Skipping river edge with incomplete endpoints: %s" % [edge_data])
			continue

		var from_q: int = int(from_coord[0])
		var from_r: int = int(from_coord[1])
		var to_q: int = int(to_coord[0])
		var to_r: int = int(to_coord[1])
		var from_key: String = _tile_key(from_q, from_r)
		var to_key: String = _tile_key(to_q, to_r)
		if not tile_lookup.has(from_key) or not tile_lookup.has(to_key):
			push_warning("Skipping river edge outside map: %s -> %s" % [from_key, to_key])
			continue
		if _hex_distance(Vector2i(from_q, from_r), Vector2i(to_q, to_r)) != 1:
			push_warning("Skipping non-adjacent river edge: %s -> %s" % [from_key, to_key])
			continue
		if _is_water_terrain(String(tile_lookup.get(from_key, ""))) and _is_water_terrain(String(tile_lookup.get(to_key, ""))):
			# A river edge between two water hexes duplicates the water body. Keep
			# the authored record for compatibility, but make the topology issue
			# visible to map validation instead of silently drawing it as a bank.
			push_warning("[MAP_VALIDATE] redundant_river_edge water_water=%s<->%s" % [from_key, to_key])

		var edge_key: String = _river_edge_key(from_q, from_r, to_q, to_r)
		river_edge_lookup[edge_key] = {
			"edge_key": edge_key,
			"river_id": String(edge_data.get("river_id", "river")),
			"from_q": from_q,
			"from_r": from_r,
			"to_q": to_q,
			"to_r": to_r,
			"bridge": bool(edge_data.get("bridge", false))
		}


# River geometry is derived from the same pointy-top HexMath vertices used by
# HexTile. Quantized world coordinates are the canonical fallback key because
# the JSON edge schema stores adjacent hexes rather than explicit corner ids.
# The geometry is mathematically shared, but sin/cos evaluation can differ by
# a few thousandths between two hex centers. Tenth-pixel quantization preserves
# the real lattice vertex while absorbing that harmless floating-point noise.
const RIVER_VERTEX_QUANTIZATION := 10.0


var _river_polyline_cache: Array[Dictionary] = []
var _bridge_segment_starts: Array[Vector2] = []
var _bridge_segment_ends: Array[Vector2] = []


func _create_river_overlay() -> void:
	if river_overlay != null and is_instance_valid(river_overlay):
		river_overlay.queue_free()

	river_overlay = RIVER_OVERLAY_SCRIPT.new() as RiverOverlay
	river_overlay.name = "RiverOverlay"
	river_overlay.z_index = 0
	add_child(river_overlay)


func _create_bridge_overlay() -> void:
	if bridge_overlay != null and is_instance_valid(bridge_overlay):
		bridge_overlay.queue_free()

	var new_bridge = BRIDGE_OVERLAY_SCRIPT.new()
	bridge_overlay = new_bridge
	bridge_overlay.name = "BridgeOverlay"
	bridge_overlay.z_index = 0
	add_child(bridge_overlay)


func _river_vertex_key(position: Vector2) -> String:
	return "%d,%d" % [roundi(position.x * RIVER_VERTEX_QUANTIZATION), roundi(position.y * RIVER_VERTEX_QUANTIZATION)]


func _river_edge_geometry(edge_data: Dictionary) -> Dictionary:
	var from_center := _road_center(int(edge_data.get("from_q", 0)), int(edge_data.get("from_r", 0)))
	var to_center := _road_center(int(edge_data.get("to_q", 0)), int(edge_data.get("to_r", 0)))
	var from_vertices: PackedVector2Array = HexMathScript.hex_vertices(from_center, hex_size)
	var to_vertices: PackedVector2Array = HexMathScript.hex_vertices(to_center, hex_size)
	var matches: Array[Dictionary] = []
	for from_index: int in range(from_vertices.size()):
		for to_index: int in range(to_vertices.size()):
			if from_vertices[from_index].distance_to(to_vertices[to_index]) <= 0.05:
				matches.append({"from_index": from_index, "to_index": to_index, "position": from_vertices[from_index]})
	if matches.size() != 2:
		return {}
	var first: Vector2 = matches[0].get("position", Vector2.ZERO)
	var second: Vector2 = matches[1].get("position", Vector2.ZERO)
	if first.x > second.x or (is_equal_approx(first.x, second.x) and first.y > second.y):
		var swap := first
		first = second
		second = swap
	return {
		"a": first,
		"b": second,
		"a_key": _river_vertex_key(first),
		"b_key": _river_vertex_key(second),
		"from_center": from_center,
		"to_center": to_center
	}


func _river_polyline_paths() -> Array[Dictionary]:
	var edge_records: Array[Dictionary] = []
	var adjacency: Dictionary = {}
	var vertex_positions: Dictionary = {}
	for edge_value: Variant in river_edge_lookup.values():
		var edge_data := edge_value as Dictionary
		if edge_data == null:
			continue
		var geometry := _river_edge_geometry(edge_data)
		if geometry.is_empty():
			continue
		var edge_index := edge_records.size()
		var record := {
			"a_key": String(geometry.get("a_key", "")),
			"b_key": String(geometry.get("b_key", "")),
			"a": geometry.get("a", Vector2.ZERO),
			"b": geometry.get("b", Vector2.ZERO),
			"edge_key": String(edge_data.get("edge_key", ""))
		}
		edge_records.append(record)
		var a_key: String = record["a_key"]
		var b_key: String = record["b_key"]
		vertex_positions[a_key] = record["a"]
		vertex_positions[b_key] = record["b"]
		var a_edges: Array = adjacency.get(a_key, []) as Array
		a_edges.append(edge_index)
		adjacency[a_key] = a_edges
		var b_edges: Array = adjacency.get(b_key, []) as Array
		b_edges.append(edge_index)
		adjacency[b_key] = b_edges

	var visited_edges: Dictionary = {}
	var paths: Array[Dictionary] = []
	for vertex_value: Variant in adjacency.keys():
		var start_vertex := String(vertex_value)
		var degree: int = (adjacency[start_vertex] as Array).size()
		if degree == 2:
			continue
		for edge_value: Variant in adjacency[start_vertex] as Array:
			var edge_index: int = int(edge_value)
			if visited_edges.has(edge_index):
				continue
			paths.append({"points": _walk_river_path(start_vertex, edge_index, edge_records, adjacency, vertex_positions, visited_edges)})
	for edge_index: int in range(edge_records.size()):
		if visited_edges.has(edge_index):
			continue
		var cycle_record: Dictionary = edge_records[edge_index]
		paths.append({"points": _walk_river_path(String(cycle_record["a_key"]), edge_index, edge_records, adjacency, vertex_positions, visited_edges)})
	return paths


func _walk_river_path(start_vertex: String, first_edge_index: int, edge_records: Array[Dictionary], adjacency: Dictionary, vertex_positions: Dictionary, visited_edges: Dictionary) -> PackedVector2Array:
	var points: PackedVector2Array = []
	var current_vertex: String = start_vertex
	var edge_index: int = first_edge_index
	points.append(vertex_positions.get(current_vertex, Vector2.ZERO))
	while edge_index >= 0 and not visited_edges.has(edge_index):
		visited_edges[edge_index] = true
		var edge: Dictionary = edge_records[edge_index]
		var next_vertex: String = String(edge["b_key"]) if String(edge["a_key"]) == current_vertex else String(edge["a_key"])
		points.append(vertex_positions.get(next_vertex, Vector2.ZERO))
		current_vertex = next_vertex
		if current_vertex == start_vertex:
			break
		var next_edge_index: int = -1
		for candidate_value: Variant in adjacency.get(current_vertex, []) as Array:
			var candidate_index: int = int(candidate_value)
			if not visited_edges.has(candidate_index):
				next_edge_index = candidate_index
				break
		if next_edge_index < 0:
			break
		edge_index = next_edge_index
	return points


func river_topology_audit(print_segments: bool = false) -> Dictionary:
	var adjacency: Dictionary = {}
	var vertex_positions: Dictionary = {}
	var degree: Dictionary = {}
	var edge_count := 0
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	for tile_key_value: Variant in tile_lookup.keys():
		var tile_parts := String(tile_key_value).split(",")
		if tile_parts.size() != 2:
			continue
		var tile_center := _road_center(int(tile_parts[0]), int(tile_parts[1]))
		for vertex: Vector2 in HexMathScript.hex_vertices(tile_center, hex_size):
			min_x = minf(min_x, vertex.x)
			max_x = maxf(max_x, vertex.x)
			min_y = minf(min_y, vertex.y)
			max_y = maxf(max_y, vertex.y)
	var degree1_total := 0
	var degree1_map_edge := 0
	for edge_value: Variant in river_edge_lookup.values():
		var edge_data := edge_value as Dictionary
		if edge_data == null:
			continue
		var geometry := _river_edge_geometry(edge_data)
		if geometry.is_empty():
			continue
		var a_key := String(geometry.get("a_key", ""))
		var b_key := String(geometry.get("b_key", ""))
		var a_pos: Vector2 = geometry.get("a", Vector2.ZERO)
		var b_pos: Vector2 = geometry.get("b", Vector2.ZERO)
		vertex_positions[a_key] = a_pos
		vertex_positions[b_key] = b_pos
		var a_edges: Array = adjacency.get(a_key, []) as Array
		a_edges.append(b_key)
		adjacency[a_key] = a_edges
		var b_edges: Array = adjacency.get(b_key, []) as Array
		b_edges.append(a_key)
		adjacency[b_key] = b_edges
		degree[a_key] = int(degree.get(a_key, 0)) + 1
		degree[b_key] = int(degree.get(b_key, 0)) + 1
		if print_segments:
			var from_q := int(edge_data.get("from_q", 0))
			var from_r := int(edge_data.get("from_r", 0))
			var to_q := int(edge_data.get("to_q", 0))
			var to_r := int(edge_data.get("to_r", 0))
			print("[RiverAudit] river_id=%s segment_index=%d hex_coord=(%d,%d)->(%d,%d) edge_direction=(%d,%d) world_start=%s world_end=%s" % [
				String(edge_data.get("river_id", "river")), edge_count, from_q, from_r, to_q, to_r, to_q - from_q, to_r - from_r, str(a_pos), str(b_pos)
			])
		edge_count += 1
	for vertex_value: Variant in degree.keys():
		if int(degree[vertex_value]) != 1:
			continue
		degree1_total += 1
		var position: Vector2 = vertex_positions.get(String(vertex_value), Vector2.ZERO)
		var map_edge := absf(position.x - min_x) <= 0.1 or absf(position.x - max_x) <= 0.1 or absf(position.y - min_y) <= 0.1 or absf(position.y - max_y) <= 0.1
		if print_segments:
			print("[RiverAudit] canonical_vertex=%s world=%s degree=1 map_edge=%s" % [String(vertex_value), str(position), str(map_edge)])
		if map_edge:
			degree1_map_edge += 1
	var visited: Dictionary = {}
	var network_count := 0
	for vertex_value: Variant in adjacency.keys():
		var start := String(vertex_value)
		if visited.has(start):
			continue
		network_count += 1
		var pending: Array[String] = [start]
		visited[start] = true
		while not pending.is_empty():
			var current: String = String(pending.pop_back())
			for neighbor_value: Variant in adjacency.get(current, []) as Array:
				var neighbor := String(neighbor_value)
				if visited.has(neighbor):
					continue
				visited[neighbor] = true
				pending.append(neighbor)
	var result := {
		"river_network_count": network_count,
		"river_segment_count": edge_count,
		"vertex_count": degree.size(),
		"degree1_total": degree1_total,
		"degree1_map_edge": degree1_map_edge,
		"internal_dangling_endpoint_count": degree1_total - degree1_map_edge
	}
	print("RIVER_TOPOLOGY_AUDIT networks=%d segments=%d vertices=%d degree1_total=%d degree1_map_edge=%d internal_dangling_endpoint_count=%d" % [
		int(result["river_network_count"]), int(result["river_segment_count"]), int(result["vertex_count"]), int(result["degree1_total"]), int(result["degree1_map_edge"]), int(result["internal_dangling_endpoint_count"])
	])
	return result


func _update_river_visuals() -> void:
	if river_overlay == null or not is_instance_valid(river_overlay):
		return

	_river_polyline_cache.clear()
	_bridge_segment_starts.clear()
	_bridge_segment_ends.clear()

	for edge_value: Variant in river_edge_lookup.values():
		if typeof(edge_value) != TYPE_DICTIONARY:
			continue

		var edge_data: Dictionary = edge_value as Dictionary
		var raw_from_q: int = int(edge_data.get("from_q", 0))
		var raw_from_r: int = int(edge_data.get("from_r", 0))
		var raw_to_q: int = int(edge_data.get("to_q", 0))
		var raw_to_r: int = int(edge_data.get("to_r", 0))

		var from_center: Vector2 = _road_center(raw_from_q, raw_from_r)
		var to_center: Vector2 = _road_center(raw_to_q, raw_to_r)
		var direction: Vector2 = to_center - from_center
		if direction.length_squared() <= 0.001:
			continue

		var midpoint: Vector2 = (from_center + to_center) * 0.5
		var geometry := _river_edge_geometry(edge_data)
		if geometry.is_empty():
			continue

		if bool(edge_data.get("bridge", false)):
			var bridge_dir: Vector2 = direction.normalized()
			var bridge_half_length: float = hex_size * 0.22
			_bridge_segment_starts.append(midpoint - bridge_dir * bridge_half_length)
			_bridge_segment_ends.append(midpoint + bridge_dir * bridge_half_length)

	_river_polyline_cache = _river_polyline_paths()
	river_overlay.set_river_polylines(_river_polyline_cache)


func _update_bridge_visuals() -> void:
	if bridge_overlay == null or not is_instance_valid(bridge_overlay):
		return
	bridge_overlay.set_bridge_segments(_bridge_segment_starts, _bridge_segment_ends)


func _river_edge_key(q1: int, r1: int, q2: int, r2: int) -> String:
	var first: String = _tile_key(q1, r1)
	var second: String = _tile_key(q2, r2)
	if q1 < q2 or (q1 == q2 and r1 <= r2):
		return "%s|%s" % [first, second]
	return "%s|%s" % [second, first]


func _river_edge_data_between(q1: int, r1: int, q2: int, r2: int) -> Dictionary:
	var key: String = _river_edge_key(q1, r1, q2, r2)
	var edge_value: Variant = river_edge_lookup.get(key, {})
	if typeof(edge_value) == TYPE_DICTIONARY:
		return edge_value as Dictionary
	return {}


func _river_extra_move_cost(q1: int, r1: int, q2: int, r2: int, unit: UnitMarker) -> int:
	if _is_navy_unit(unit):
		return 0
	var from_terrain: String = String(tile_lookup.get(_tile_key(q1, r1), ""))
	var to_terrain: String = String(tile_lookup.get(_tile_key(q2, r2), ""))
	if _is_water_terrain(from_terrain) or _is_water_terrain(to_terrain):
		return 0

	var edge_data: Dictionary = _river_edge_data_between(q1, r1, q2, r2)
	if edge_data.is_empty():
		return 0
	if bool(edge_data.get("bridge", false)):
		return 0
	return 1


func _scenario_ford_step_type(q1: int, r1: int, q2: int, r2: int) -> String:
	if battle_scenario_director == null:
		return ""
	return battle_scenario_director.ford_step_type(Vector2i(q1, r1), Vector2i(q2, r2))


func _scenario_ford_extra_cost(ford_step_type: String) -> int:
	return 2 if ford_step_type == "enter" else 0


func _has_bridge_between(q1: int, r1: int, q2: int, r2: int) -> bool:
	var edge_data: Dictionary = _river_edge_data_between(q1, r1, q2, r2)
	return not edge_data.is_empty() and bool(edge_data.get("bridge", false))


func _has_river_between(q1: int, r1: int, q2: int, r2: int) -> bool:
	return not _river_edge_data_between(q1, r1, q2, r2).is_empty()


func _create_province_overlay() -> void:
	if province_overlay != null and is_instance_valid(province_overlay):
		province_overlay.queue_free()

	province_overlay = PROVINCE_OVERLAY_SCRIPT.new() as ProvinceOverlay
	province_overlay.name = "ProvinceOverlay"
	province_overlay.z_index = 0
	add_child(province_overlay)


func _build_cities(map_data: Dictionary) -> void:
	var cities_value: Variant = map_data.get("cities", [])
	if typeof(cities_value) != TYPE_ARRAY:
		push_error("Map field 'cities' must be an array.")
		return

	var cities: Array = cities_value as Array
	for city_value: Variant in cities:
		if typeof(city_value) != TYPE_DICTIONARY:
			push_warning("Skipping invalid city entry: %s" % [city_value])
			continue

		var city_data: Dictionary = city_value as Dictionary
		var owner_faction := String(city_data.get("owner_faction", city_data.get("owner", "neutral")))
		city_data["owner"] = owner_faction
		city_data["owner_faction"] = owner_faction
		if not city_data.has("command_authority"):
			city_data["command_authority"] = _city_command_authority(city_data)
		var controller := _city_controller(city_data)
		city_data["controller"] = controller
		city_data["economic_owner"] = controller
		city_data["administrative_owner"] = controller
		var q: int = int(city_data.get("q", 0))
		var r: int = int(city_data.get("r", 0))
		var key: String = _tile_key(q, r)
		if not tile_lookup.has(key):
			push_warning("City '%s' is outside the map at q=%d r=%d." % [String(city_data.get("id", "")), q, r])
			continue

		var terrain: String = String(tile_lookup.get(key, ""))
		if terrain != "city":
			push_warning("City '%s' is on terrain '%s'; expected terrain=city." % [String(city_data.get("id", "")), terrain])

		if not city_data.has("current_production"):
			city_data["current_production"] = ""
		if not city_data.has("production_turns_remaining"):
			city_data["production_turns_remaining"] = 0
		if not city_data.has("pending_unit_id"):
			city_data["pending_unit_id"] = ""
		if not city_data.has("pending_unit_name"):
			city_data["pending_unit_name"] = ""
		# 加载基础地形视觉字段，旧地图默认为plain
		var base_terrain: String = String(city_data.get("base_terrain", "plain"))
		if base_terrain != "plain" and base_terrain != "hill":
			base_terrain = "plain"
			push_warning("City '%s' has invalid base_terrain '%s'; defaulting to plain." % [String(city_data.get("id", "")), String(city_data.get("base_terrain", ""))])
		city_data["base_terrain"] = base_terrain

		_apply_city_level_defaults(city_data)
		if not city_data.has("income"):
			city_data["income"] = _city_income_data(city_data)
		_apply_city_building_defaults(city_data)
		_apply_city_defense_defaults(city_data)
		_apply_city_wall_defaults(city_data)
		city_lookup[key] = city_data

		# 设置城市格的视觉地形
		var tile_node: HexTile = tile_nodes.get(key) as HexTile
		if tile_node != null:
			tile_node.set_visual_terrain(base_terrain)

		var city_marker: CityMarker = CITY_MARKER_SCRIPT.new() as CityMarker
		city_marker.name = "CityMarker_%s" % String(city_data.get("id", key))
		city_marker.z_index = 0
		add_child(city_marker)
		city_marker.setup(city_data, origin + HexMathScript.axial_to_pixel(q, r, hex_size))
		city_markers[key] = city_marker
		_refresh_city_marker_defense(key, city_data)
	_audit_city_consistency(map_data)


func _audit_city_consistency(map_data: Dictionary) -> void:
	var terrain_city_keys: Dictionary = {}
	for key_value: Variant in tile_lookup.keys():
		var key := String(key_value)
		if String(tile_lookup.get(key, "")) == "city":
			terrain_city_keys[key] = true
	var record_city_keys: Dictionary = {}
	for key_value: Variant in city_lookup.keys():
		record_city_keys[String(key_value)] = true
	var orphan_terrain: Array[String] = []
	for key: String in terrain_city_keys.keys():
		if not record_city_keys.has(key):
			orphan_terrain.append(key)
	var record_without_city_terrain: Array[String] = []
	for key: String in record_city_keys.keys():
		if not terrain_city_keys.has(key):
			record_without_city_terrain.append(key)
	print("[CityConsistency] map=%s terrain_city=%d city_records=%d orphan_terrain_city=%s record_without_city_terrain=%s" % [
		String(map_data.get("name", "")), terrain_city_keys.size(), record_city_keys.size(),
		str(orphan_terrain), str(record_without_city_terrain)
	])


func _build_initial_units(map_data: Dictionary) -> void:
	UnitMarker.reset_spawn_profile()
	UnitMarker.reset_startup_required_paths()
	unit_spawn_profile.clear()
	if general_registry != null:
		general_registry.reset_bind_profile()
	var initial_units_value: Variant = map_data.get("initial_units", [])
	if typeof(initial_units_value) != TYPE_ARRAY:
		push_error("Map field 'initial_units' must be an array.")
		return

	var initial_units: Array = initial_units_value as Array
	for unit_entry_value: Variant in initial_units:
		if typeof(unit_entry_value) != TYPE_DICTIONARY:
			push_warning("Skipping invalid initial unit entry: %s" % [unit_entry_value])
			continue

		var unit_entry: Dictionary = unit_entry_value as Dictionary
		var required_difficulty: String = String(unit_entry.get("difficulty_id", ""))
		if not required_difficulty.is_empty() and required_difficulty != _battle_difficulty_id():
			continue
		var unit_id: String = String(unit_entry.get("unit_id", ""))
		var q: int = int(unit_entry.get("q", 0))
		var r: int = int(unit_entry.get("r", 0))
		var stage_start_usec := Time.get_ticks_usec()
		var unit_data_value: Variant = unit_config.get(unit_id, {})
		_record_unit_spawn_profile("unit_data_lookup", Time.get_ticks_usec() - stage_start_usec)

		if typeof(unit_data_value) != TYPE_DICTIONARY:
			push_warning("Unknown unit '%s' at q=%d r=%d." % [unit_id, q, r])
			continue

		var unit_data: Dictionary = unit_data_value as Dictionary
		var is_eng: bool = bool(unit_data.get("is_engineer", false)) or (unit_data.get("categories", []) as Array).has("siege_cart")
		var key: String = _tile_key(q, r)

		stage_start_usec = Time.get_ticks_usec()
		var unit_marker: UnitMarker = UNIT_MARKER_SCENE.instantiate() as UnitMarker
		_record_unit_spawn_profile("marker_instantiate", Time.get_ticks_usec() - stage_start_usec)
		unit_marker.position = origin + HexMathScript.axial_to_pixel(q, r, hex_size)
		stage_start_usec = Time.get_ticks_usec()
		add_child(unit_marker)
		_record_unit_spawn_profile("add_child_enter_tree", Time.get_ticks_usec() - stage_start_usec)
		stage_start_usec = Time.get_ticks_usec()
		unit_marker.setup(unit_data, q, r)
		if unit_entry.has("current_hp"):
			unit_marker.hp = clampi(int(unit_entry.get("current_hp", unit_marker.hp)), 1, unit_marker.max_hp)
		var default_controller: String = "player" if String(unit_data.get("faction", "neutral")) == "kingdom" else "enemy_ai"
		var scenario_group := String(unit_entry.get("group_id", ""))
		var configured_controller := String(unit_entry.get("controller", default_controller))
		if battle_scenario_director != null:
			configured_controller = battle_scenario_director.controller_for_group(scenario_group, configured_controller)
		unit_marker.set_meta("controller", configured_controller)
		unit_marker.set_meta("scenario_group", scenario_group)
		if battle_scenario_director != null:
			unit_marker.set_meta("ai_commander_id", battle_scenario_director.ai_commander_for_group(scenario_group))
		_record_unit_spawn_profile("unit_marker_setup", Time.get_ticks_usec() - stage_start_usec)
		stage_start_usec = Time.get_ticks_usec()
		unit_marker.clicked.connect(_on_unit_clicked)
		_record_unit_spawn_profile("signal_connect", Time.get_ticks_usec() - stage_start_usec)
		if general_registry != null and unit_entry.has("general_id"):
			stage_start_usec = Time.get_ticks_usec()
			general_registry.bind_unit(String(unit_entry.get("general_id", "")), unit_marker)
			_record_unit_spawn_profile("general_bind", Time.get_ticks_usec() - stage_start_usec)

		stage_start_usec = Time.get_ticks_usec()
		if is_eng:
			engineer_lookup[key] = unit_marker
		else:
			unit_lookup[key] = unit_marker
		_record_unit_spawn_profile("occupancy_register", Time.get_ticks_usec() - stage_start_usec)

		# 允许 JSON 单元条目覆盖 road_build_charges_remaining
		if unit_entry.has("road_build_charges_remaining"):
			var override_charges: int = int(unit_entry.get("road_build_charges_remaining", -1))
			if override_charges >= 0:
				unit_marker.road_build_charges_remaining = override_charges

	# 鍒锋柊鎵€鏈夊崟浣嶅悓鏍煎竷灞€
	var layout_start_usec := Time.get_ticks_usec()
	for lk_key_value: Variant in unit_lookup.keys():
		var lk_key: String = String(lk_key_value)
		_refresh_tile_unit_layout(lk_key)
	for lk_key_value: Variant in engineer_lookup.keys():
		var lk_key: String = String(lk_key_value)
		_refresh_tile_unit_layout(lk_key)
	_record_unit_spawn_profile("post_spawn_layout", Time.get_ticks_usec() - layout_start_usec)
	_print_unit_spawn_profile()
	UnitMarker.report_prewarm_coverage()
	var greenwater: Dictionary = city_data_for_id("greenwater_outpost")
	if not greenwater.is_empty():
		_ensure_greenwater_anchor(Vector2i(int(greenwater.get("q", 0)), int(greenwater.get("r", 0))))
	_audit_unit_group_visuals("herman_border_army")
	_occupancy_audit("initial_spawn")


func _audit_unit_group_visuals(group_id: String) -> void:
	var members: Array[UnitMarker] = []
	for unit_value: Variant in unit_lookup.values():
		var unit := unit_value as UnitMarker
		if unit != null and is_instance_valid(unit) and String(unit.get_meta("scenario_group", "")) == group_id:
			members.append(unit)
	if members.is_empty():
		return
	print("[HermanAudit] group=%s count=%d" % [group_id, members.size()])
	for unit: UnitMarker in members:
		var role := "ranged" if unit.unit_class == "ranged" or unit.categories.has("ranged") else "guard_melee"
		var idle_art := UnitMarker.idle_texture_path_for_unit_id(unit.unit_id)
		var art := idle_art if not idle_art.is_empty() else "fallback_placeholder:%s" % unit.placeholder_symbol
		print("[HermanAudit] unit_id=%s name=%s role=%s art=%s scout=%s controller=%s" % [
			unit.unit_id, unit.unit_name, role, art, str(unit.tags.has("scout")), String(unit.get_meta("controller", ""))
		])


func spawn_scenario_group(group_id: String) -> void:
	if battle_scenario_director == null or group_id.is_empty():
		return
	var entries := battle_scenario_director.deferred_units_for_group(group_id)
	var spawned := 0
	for entry_value: Variant in entries:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = (entry_value as Dictionary).duplicate(true)
		var required_difficulty := String(entry.get("difficulty_id", ""))
		if not required_difficulty.is_empty() and required_difficulty != _battle_difficulty_id():
			continue
		entry["group_id"] = group_id
		if not entry.has("controller"):
			entry["controller"] = "enemy_ai"
		if _spawn_scenario_unit(entry):
			spawned += 1
	for key_value: Variant in unit_lookup.keys():
		_refresh_tile_unit_layout(String(key_value))
	print("SCENARIO_GROUP_SPAWN group=%s count=%d difficulty=%s" % [group_id, spawned, _battle_difficulty_id()])


func _spawn_scenario_unit(unit_entry: Dictionary) -> bool:
	var unit_id := String(unit_entry.get("unit_id", ""))
	var q := int(unit_entry.get("q", 0))
	var r := int(unit_entry.get("r", 0))
	var unit_data_value: Variant = unit_config.get(unit_id, {})
	if typeof(unit_data_value) != TYPE_DICTIONARY:
		push_warning("Unknown scenario unit '%s' at q=%d r=%d." % [unit_id, q, r])
		return false
	var key := _tile_key(q, r)
	if not tile_lookup.has(key) or unit_lookup.has(key):
		push_warning("Scenario unit spawn blocked unit=%s coord=(%d,%d)" % [unit_id, q, r])
		return false
	var unit_marker := UNIT_MARKER_SCENE.instantiate() as UnitMarker
	if unit_marker == null:
		return false
	unit_marker.position = origin + HexMathScript.axial_to_pixel(q, r, hex_size)
	add_child(unit_marker)
	unit_marker.setup(unit_data_value as Dictionary, q, r)
	if unit_entry.has("current_hp"):
		unit_marker.hp = clampi(int(unit_entry.get("current_hp", unit_marker.hp)), 1, unit_marker.max_hp)
	var group_id := String(unit_entry.get("group_id", ""))
	var default_controller := "player" if unit_marker.faction == "kingdom" else "enemy_ai"
	var controller := String(unit_entry.get("controller", default_controller))
	unit_marker.set_meta("controller", battle_scenario_director.controller_for_group(group_id, controller) if battle_scenario_director != null else controller)
	unit_marker.set_meta("scenario_group", group_id)
	if battle_scenario_director != null:
		unit_marker.set_meta("ai_commander_id", battle_scenario_director.ai_commander_for_group(group_id))
	unit_marker.clicked.connect(_on_unit_clicked)
	if general_registry != null and unit_entry.has("general_id"):
		general_registry.bind_unit(String(unit_entry.get("general_id", "")), unit_marker)
	unit_lookup[key] = unit_marker
	_refresh_tile_unit_layout(key)
	return true


func set_scenario_city_owner(city_id: String, new_owner: String) -> void:
	var city := city_data_for_id(city_id)
	if city.is_empty():
		return
	var key := _tile_key(int(city.get("q", 0)), int(city.get("r", 0)))
	_set_city_owner_for_key(key, new_owner)
	print("SCENARIO_CITY_OWNER_CHANGED city=%s owner=%s visual_refresh=true" % [city_id, new_owner])


func scenario_city_target_audit(city_id: String) -> Dictionary:
	var city := city_data_for_id(city_id)
	if city.is_empty():
		return {}
	var coord := Vector2i(int(city.get("q", 0)), int(city.get("r", 0)))
	var key := _tile_key(coord.x, coord.y)
	var occupant := unit_lookup.get(key, null) as UnitMarker
	return {
		"target_city_id": city_id,
		"city_coord": coord,
		"actual_terrain": String(tile_lookup.get(key, "")),
		"owner_faction": String(city.get("owner_faction", city.get("owner", "neutral"))),
		"command_authority": String(city.get("command_authority", "")),
		"city_hp": _city_current_defense_hp(city),
		"defense_hp": _city_current_defense_hp(city),
		"wall_hp": int(city.get("wall_hp", 0)),
		"garrison": _city_has_real_garrison(key),
		"unit_on_city": occupant.runtime_id if occupant != null and is_instance_valid(occupant) else "",
		"unit_on_city_faction": occupant.faction if occupant != null and is_instance_valid(occupant) else "",
	}


func unit_at_scenario_coord(coord: Vector2i) -> UnitMarker:
	var value: Variant = unit_lookup.get(_tile_key(coord.x, coord.y), null)
	return value as UnitMarker if value is UnitMarker else null


func reveal_scenario_zone(zone_id: String) -> void:
	if battle_scenario_director == null or fog_of_war == null:
		return
	var cells := battle_scenario_director.reveal_zone_coords(zone_id)
	for coord: Vector2i in cells:
		var key := _tile_key(coord.x, coord.y)
		if not tile_lookup.has(key):
			continue
		fog_of_war.current_visible_cells[key] = true
		fog_of_war.explored_cells[key] = true
		fog_of_war.last_changed_visible_cells[key] = true
		var unit := unit_at_scenario_coord(coord)
		if unit != null:
			unit.set_meta("fog_player_visible", true)
			unit.visible = true
			unit.visual_state_changed.emit(unit)
	if fog_overlay != null:
		fog_overlay.refresh()
	print("FOG_CINEMATIC_REVEAL zone=%s cells=%d" % [zone_id, cells.size()])


func _try_handle_wall_attack_button_click(mouse_global: Vector2) -> bool:
	for key_value: Variant in city_markers.keys():
		var city_key: String = String(key_value)
		var marker_value: Variant = city_markers.get(city_key, null)
		if marker_value == null:
			continue
		var marker: CityMarker = marker_value as CityMarker
		if not is_instance_valid(marker):
			continue
		if marker.wall_level <= 0 or not marker.wall_attackable:
			continue

		var button_pos: Vector2 = marker.get_wall_attack_button_global_position()
		var hitbox: Rect2 = marker.get_wall_button_hitbox_rect()
		var local_mouse: Vector2 = mouse_global - marker.global_position
		if hitbox.has_point(local_mouse):
			var city_value: Variant = city_lookup.get(city_key, {})
			if typeof(city_value) != TYPE_DICTIONARY:
				continue
			var city_data: Dictionary = city_value as Dictionary
			if String(city_data.get("owner", "neutral")) != "kingdom" or not _city_player_can_operate(city_data):
				print("WALL_ATTACK_INPUT_DENIED city=%s authority=%s phase=%s" % [city_key, _city_command_authority(city_data), current_phase])
				continue
			print("WALL_ATTACK_BUTTON_CLICKED city=%s" % String(city_data.get("name", city_key)))
			_deselect_selected_unit(false)
			_enter_wall_attack_mode(city_key)
			return true
	return false


func _try_handle_province_defense_attack_button_click(mouse_global: Vector2) -> bool:
	if province_building_marker_layer == null or not is_instance_valid(province_building_marker_layer):
		return false
	var layer: ProvinceBuildingMarkerLayer = province_building_marker_layer as ProvinceBuildingMarkerLayer
	var local_mouse: Vector2 = layer.to_local(mouse_global)
	for tile_key_value: Variant in province_building_by_tile_key.keys():
		var tile_key: String = String(tile_key_value)
		if not _province_defense_building_can_attack(tile_key):
			continue
		if not layer.get_defense_attack_button_hitbox(tile_key).has_point(local_mouse):
			continue
		selected_province_defense_building_tile_key = tile_key
		layer.set_defense_selection(tile_key, true)
		_enter_province_defense_attack_mode(tile_key)
		return true
	return false


func _input(event: InputEvent) -> void:
	# Encoding-damaged comment removed.
	if game_over or _is_inspection_input_blocked():
		if map_drag_active or map_drag_candidate:
			map_drag_candidate = false
			map_drag_active = false
			map_drag_button = 0
		return

	if is_mouse_over_blocking_ui():
		if map_drag_active or map_drag_candidate:
			map_drag_candidate = false
			map_drag_active = false
			map_drag_button = 0
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				map_drag_candidate = true
				map_drag_active = false
				map_drag_button = mb.button_index
				map_drag_start_mouse = get_global_mouse_position()
				var cam := get_node_or_null("../MapCamera") as Camera2D
				if cam != null:
					map_drag_start_position = cam.position
			elif map_drag_active and mb.button_index == map_drag_button:
				# Encoding-damaged comment removed.
				if map_drag_button == MOUSE_BUTTON_LEFT:
					suppress_map_click_once = true
				var release_mouse: Vector2 = get_global_mouse_position()
				var drag_distance: float = map_drag_start_mouse.distance_to(release_mouse)
				var cam := get_node_or_null("../MapCamera") as Camera2D
				var cam_pos: Vector2 = map_drag_start_position
				if cam != null:
					cam_pos = cam.position
				print("MAP_DRAG_END map_pos=(%.1f,%.1f) distance=%.1f" % [
					cam_pos.x, cam_pos.y, drag_distance
				])
				map_drag_candidate = false
				map_drag_active = false
				map_drag_button = 0
				get_viewport().set_input_as_handled()
			elif mb.button_index == map_drag_button:
				map_drag_candidate = false
				map_drag_button = 0

		# Encoding-damaged comment removed.
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			call_deferred("_clamp_camera_position")

	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if map_drag_active:
			var cam := get_node_or_null("../MapCamera") as Camera2D
			if cam != null:
				cam.position -= mm.relative / cam.zoom.x
				_clamp_camera_position()
				get_viewport().set_input_as_handled()
		elif map_drag_candidate:
			var current_mouse: Vector2 = get_global_mouse_position()
			if map_drag_start_mouse.distance_to(current_mouse) >= MAP_DRAG_THRESHOLD:
				map_drag_active = true
				print("MAP_DRAG_START mouse=(%.1f,%.1f) map_pos=(%.1f,%.1f)" % [
					current_mouse.x, current_mouse.y,
					map_drag_start_position.x, map_drag_start_position.y
				])


func _unhandled_input(event: InputEvent) -> void:
	if game_over or _is_inspection_input_blocked():
		return
	if _is_pointer_over_city_panel():
		get_viewport().set_input_as_handled()
		return

	# Esc cancels province build placement mode or closes action panel
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if province_building_action_panel != null and is_instance_valid(province_building_action_panel) and province_building_action_panel.visible:
			if province_building_action_panel.has_method("hide_panel"):
				province_building_action_panel.hide_panel()
			get_viewport().set_input_as_handled()
			return
		if _is_province_build_confirm_visible():
			_on_province_build_confirm_cancel()
			get_viewport().set_input_as_handled()
			return
		if province_build_placement_active:
			_exit_province_build_placement_mode("escape")
			get_viewport().set_input_as_handled()
			return
		if province_defense_attack_source_tile_key != "":
			_exit_province_defense_attack_mode()
			get_viewport().set_input_as_handled()
			return

	# Right-click cancels province build placement mode or wall attack mode
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if _is_province_build_confirm_visible():
			_on_province_build_confirm_cancel()
			get_viewport().set_input_as_handled()
			return
		if province_build_placement_active:
			_exit_province_build_placement_mode("right_click")
			get_viewport().set_input_as_handled()
			return
		if wall_attack_mode_city_key != "":
			_exit_wall_attack_mode()
			get_viewport().set_input_as_handled()
			return
		if province_defense_attack_source_tile_key != "":
			_exit_province_defense_attack_mode()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_global: Vector2 = get_canvas_transform().affine_inverse() * event.position
		_handle_map_mouse_button(event, mouse_global)
		return

	# Right-click already handled above; keyboard is handled above.


func _is_world_position_inside_unit(unit: UnitMarker, world_position: Vector2) -> bool:
	"""Check if a world position is within the unit's clickable radius.
	Uses _visual_offset for dual-slot detection and scales radius."""
	if unit == null:
		return false
	var click_center: Vector2 = unit.global_position + unit._visual_offset
	var click_radius: float = maxf(8.0, unit.marker_radius * unit._visual_scale)
	return click_center.distance_to(world_position) <= click_radius


func _pick_unit_at_world_position(tile_key: String, world_position: Vector2) -> UnitMarker:
	"""Select the closest clickable unit at the given tile.
	Uses _visual_offset for distance check (dual-slot).
	Click radius scales with _visual_scale."""
	var combat: UnitMarker = _get_combat_unit_at(tile_key)
	var eng: UnitMarker = _get_engineer_at(tile_key)
	var candidates: Array[UnitMarker] = []
	if combat != null:
		candidates.append(combat)
	if eng != null:
		candidates.append(eng)
	if candidates.is_empty():
		return null
	if candidates.size() == 1:
		var single: UnitMarker = candidates[0]
		if _is_world_position_inside_unit(single, world_position):
			return single
		return null
	# Multiple units: pick closest within radius (use visual_offset + scaled radius)
	var best: UnitMarker = null
	var best_dist: float = INF
	for unit: UnitMarker in candidates:
		var visual_pos: Vector2 = unit.global_position + unit._visual_offset
		var hit_radius: float = maxf(8.0, unit.marker_radius * unit._visual_scale)
		var dist: float = visual_pos.distance_to(world_position)
		if dist <= hit_radius and dist < best_dist:
			best = unit
			best_dist = dist
	return best


func handle_tabletop_mouse_button(event: InputEventMouseButton, viewport_position: Vector2) -> bool:
	"""Public entry for tabletop mode. viewport_position is in SubViewport logical pixels.
	Returns true if the event was handled.
	"""
	if game_over or _is_inspection_input_blocked():
		_unit_input_debug("tabletop_blocked", null, event != null, false, false, false)
		return false

	var world_position: Vector2 = get_canvas_transform().affine_inverse() * viewport_position
	var local_pos: Vector2 = to_local(world_position) - origin

	# 娓呴櫎娈嬬暀鐨勬嫋鍔ㄦ姂鍒?
	if suppress_map_click_once:
		suppress_map_click_once = false

	# PRIORITY 0: Special modes（保留原有处理）
	if not _is_command_input_blocked() and (province_build_placement_active or wall_attack_mode_city_key != "" or province_defense_attack_source_tile_key != ""):
		_handle_map_mouse_button(event, world_position)
		return true

	# PRIORITY 1: 可视单位视觉命中优先
	# 浣跨敤 world_position锛堜笌 unit.global_position 鍚屼竴鍧愭爣绯伙級
	var visible_unit: UnitMarker = _find_visible_unit_at(world_position)
	if visible_unit != null:
		var pu: UnitMarker = visible_unit
		var visible_key := _tile_key(pu.q, pu.r)
		# A selected unit owns the first click on a shared city hex. Once it has
		# no legal actions left, the same tile click intentionally falls through
		# to the city inspector instead of toggling the unit selection.
		if city_lookup.has(visible_key) and selected_unit == pu and not _unit_has_actionable_actions(pu):
			_handle_map_mouse_button(event, world_position)
			return true
		var is_attack_target: bool = selected_unit != null and attack_targets.has(_tile_key(pu.q, pu.r))
		if is_attack_target:
			_on_unit_clicked(pu, event != null)
			return true
		_on_unit_clicked(pu, event != null)
		return true

	# Encoding-damaged comment removed.
	var axial: Vector2i = HexMathScript.pixel_to_axial_round(local_pos, hex_size)
	var key: String = _tile_key(axial.x, axial.y)
	if city_lookup.has(key):
		var tile_unit := _primary_unit_at_tile(key)
		if tile_unit != null:
			if selected_unit == tile_unit and not _unit_has_actionable_actions(tile_unit):
				_handle_map_mouse_button(event, world_position)
				return true
			if selected_unit != tile_unit:
				_on_unit_clicked(tile_unit, event != null)
				return true
	var picked_unit: UnitMarker = _pick_unit_at_world_position(key, world_position)
	if picked_unit != null:
		var unit_marker: UnitMarker = picked_unit
		var can_act: bool = unit_marker.move_points_remaining > 0 and not unit_marker.moved
		var has_city: bool = city_lookup.has(key)
		var is_attack_target: bool = selected_unit != null and attack_targets.has(key)

		if is_attack_target:
			_on_unit_clicked(unit_marker, event != null)
			return true
		if can_act or not has_city:
			_on_unit_clicked(unit_marker, event != null)
			return true

	# Fall through to shared hex tile click logic (city, province, building, etc.)
	_handle_map_mouse_button(event, world_position)
	_unit_input_debug("tabletop_hit_miss", null, event != null, false, false, false)
	return true


func _primary_unit_at_tile(tile_key: String) -> UnitMarker:
	for lookup: Dictionary in [unit_lookup, engineer_lookup]:
		var value: Variant = lookup.get(tile_key, null)
		if value is UnitMarker:
			var unit := value as UnitMarker
			if is_instance_valid(unit) and unit.hp > 0 and _tile_key(unit.q, unit.r) == tile_key:
				return unit
	return null


func _unit_has_actionable_actions(unit: UnitMarker) -> bool:
	if unit == null or not is_instance_valid(unit) or unit.hp <= 0:
		return false
	if unit.move_points_remaining > 0 and not unit.moved:
		return true
	if not unit.has_attacked and unit.can_take_active_action():
		return true
	if unit.is_engineer and unit.road_build_charges_remaining > 0 and not unit.moved:
		return true
	return false


func _handle_map_mouse_button(event: InputEventMouseButton, mouse_global: Vector2) -> void:
	"""Shared click processing for both original 2D and tabletop mode.
	Called by _unhandled_input (2D) and handle_tabletop_mouse_button (tabletop).
	"""
	# Encoding-damaged comment removed.
	if suppress_map_click_once:
		suppress_map_click_once = false
		get_viewport().set_input_as_handled()
		return

	# PRIORITY 0: Province build placement mode - highest priority
	if province_build_placement_active:
		var local_position: Vector2 = to_local(mouse_global) - origin
		var axial: Vector2i = HexMathScript.pixel_to_axial_round(local_position, hex_size)
		var key: String = _tile_key(axial.x, axial.y)
		get_viewport().set_input_as_handled()
		if province_build_valid_tile_keys.has(key):
				province_build_candidate_tile_key = key
				if province_building_overlay != null and is_instance_valid(province_building_overlay):
					var overlay: ProvinceBuildOverlay = province_building_overlay as ProvinceBuildOverlay
					overlay.select_tile(key)
				print("PROVINCE_BUILD_TILE_SELECTED province_id=%s type=%s key=%s q=%d r=%d" % [
					province_build_placement_province_id,
					province_build_placement_type,
					key, axial.x, axial.y
				])
				_show_province_build_confirm_panel(
					province_build_placement_province_id,
					key,
					province_build_placement_type,
					axial.x, axial.y
				)
		else:
			var terrain: String = String(tile_lookup.get(key, ""))
			var has_road: bool = bool(road_lookup.get(key, false))
			var river_tags: Dictionary = _tile_adjacent_river_tags(key)
			var has_river: bool = river_tags.get("has_river", false)
			var validation: Dictionary = _get_province_build_tile_validation(
				province_build_placement_province_id, key, province_build_placement_type
			)
			var reason: String = validation.get("reason", "invalid_tile")
			print("PROVINCE_BUILD_TILE_REJECTED key=%s terrain=%s road=%s river=%s reason=%s" % [
				key, terrain, has_road, has_river, reason
			])
			_exit_province_build_placement_mode("invalid_tile")
		return

	if province_defense_attack_source_tile_key != "":
		var defense_local_position: Vector2 = to_local(mouse_global) - origin
		var defense_axial: Vector2i = HexMathScript.pixel_to_axial_round(defense_local_position, hex_size)
		var defense_key: String = _tile_key(defense_axial.x, defense_axial.y)
		get_viewport().set_input_as_handled()
		if province_defense_attack_targets.has(defense_key):
			_perform_province_defense_building_attack(province_defense_attack_source_tile_key, defense_key)
		else:
			_exit_province_defense_attack_mode()
		return

	# PRIORITY 1: Wall attack mode
	if wall_attack_mode_city_key != "":
		var local_position: Vector2 = to_local(mouse_global) - origin
		var axial: Vector2i = HexMathScript.pixel_to_axial_round(local_position, hex_size)
		var key: String = _tile_key(axial.x, axial.y)
		get_viewport().set_input_as_handled()
		if wall_attack_targets.has(key):
			_perform_wall_attack(wall_attack_mode_city_key, key)
		else:
			_exit_wall_attack_mode()
		return

	# PRIORITY 2: Wall attack button click
	if not _is_command_input_blocked() and _try_handle_wall_attack_button_click(mouse_global):
		get_viewport().set_input_as_handled()
		return
	if not _is_command_input_blocked() and _try_handle_province_defense_attack_button_click(mouse_global):
		get_viewport().set_input_as_handled()
		return

	# PRIORITY 3: Normal hex tile processing
	var local_position: Vector2 = to_local(mouse_global) - origin
	var axial: Vector2i = HexMathScript.pixel_to_axial_round(local_position, hex_size)
	var key: String = _tile_key(axial.x, axial.y)

	if not tile_lookup.has(key):
		_clear_province_defense_selection()
		_clear_province_selection()
		return

	# Move or attack with selected unit. During AI only inspection remains open.
	if not _is_command_input_blocked() and selected_unit != null:
		if reachable_tiles.has(key):
			if _is_tile_blocked_by_province_defense_building(key):
				print("MOVE_BLOCKED_BY_PROVINCE_DEFENSE_BUILDING tile=%s" % key)
				get_viewport().set_input_as_handled()
				return
			_move_selected_unit(axial.x, axial.y)
			get_viewport().set_input_as_handled()
			return

		if attack_targets.has(key):
			var attack_target_value: Variant = attack_targets.get(key, null)
			if attack_target_value is UnitMarker:
				_attack_target(attack_target_value as UnitMarker)
			elif typeof(attack_target_value) == TYPE_DICTIONARY:
				var target_data: Dictionary = attack_target_value as Dictionary
				if String(target_data.get("type", "")) == "province_defense_building":
					_attack_province_defense_building_at_key(key)
				elif String(target_data.get("type", "")) == "province_township":
					_attack_township_at_key(key)
				else:
					_attack_city_target_at_key(key)
			get_viewport().set_input_as_handled()
			return

	# City click
	if city_lookup.has(key):
		_city_input_debug("before_city_click", key, String((city_lookup.get(key, {}) as Dictionary).get("id", "")))
		print("[MoveSelectionTrace] city_click_before key=%s selected_unit=%s animating=%s" % [key, str(selected_unit != null and is_instance_valid(selected_unit)), str(is_unit_move_animating)])
		_deselect_selected_unit(false)
		print("[MoveSelectionTrace] city_click_after_deselect key=%s selected_unit=%s animating=%s" % [key, str(selected_unit != null and is_instance_valid(selected_unit)), str(is_unit_move_animating)])
		_clear_province_defense_selection()
		_clear_province_selection()
		_show_city_info_for_key(key)
		get_viewport().set_input_as_handled()
		return

	# Province building marker click (before province selection)
	if province_building_by_tile_key.has(key):
		var building_record: Variant = province_building_by_tile_key.get(key, {})
		if typeof(building_record) == TYPE_DICTIONARY and not (building_record as Dictionary).is_empty():
			var bdata: Dictionary = building_record as Dictionary
			var pid: String = str(bdata.get("province_id", ""))
			var btype: String = str(bdata.get("building_type", ""))
			if pid != "" and btype != "":
				if btype in PROVINCE_DEFENSE_BUILDING_TYPES:
					_deselect_selected_unit(false)
					_hide_city_panel()
					if province_building_action_panel != null and is_instance_valid(province_building_action_panel) and province_building_action_panel.has_method("hide_panel"):
						province_building_action_panel.hide_panel()
					selected_province_defense_building_tile_key = key
					_refresh_province_building_markers()
					get_viewport().set_input_as_handled()
					return
				var pdata: Dictionary = province_manager.get_province_by_id(pid)
				if not pdata.is_empty():
					var province_name: String = str(pdata.get("name", ""))
					var income_desc: String = _single_building_income_desc(btype, 1, pid, key)
					var removal_validation: Dictionary = _get_province_building_removal_validation(pid, key)
					var can_remove: bool = removal_validation.get("valid", false)
					var is_occupied: bool = false
					if not can_remove and removal_validation.get("reason", "") == "enemy_unit_occupied":
						is_occupied = true
					print("PROVINCE_BUILDING_SELECTED province_id=%s tile_key=%s building_type=%s owner=%s can_remove=%s" % [
						pid, key, btype, removal_validation.get("owner", ""), str(can_remove)
					])
					if province_building_action_panel != null and is_instance_valid(province_building_action_panel):
						if province_building_action_panel.has_method("show_panel"):
							province_building_action_panel.show_panel(pid, key, btype, province_name, axial.x, axial.y, income_desc, can_remove, is_occupied, _province_building_display_name(btype))
					_hide_city_panel()
					if selected_unit != null and is_instance_valid(selected_unit):
						selected_unit.set_selected(false)
						selected_unit = null
					_clear_highlights()
					get_viewport().set_input_as_handled()
					return

	# Province selection
	_clear_province_defense_selection()
	if province_manager != null and province_manager.has_province_at_tile_key(key):
		_hide_province_build_panel()
		if selected_unit != null and is_instance_valid(selected_unit):
			selected_unit.set_selected(false)
		selected_unit = null
		_clear_highlights()
		_hide_city_panel()

		var pid: String = province_manager.get_province_id_at_tile_key(key)
		if province_overlay.get_selected_province_id() != pid:
			var province_data: Dictionary = province_manager.get_province_by_id(pid)
			print("PROVINCE_SELECTED id=%s name=%s tiles=%d" % [
				pid,
				province_data.get("name", ""),
				(province_data.get("tiles", []) as Array).size()
			])
		province_overlay.select_province(pid)
		var province_data: Dictionary = province_manager.get_province_by_id(pid)
		_show_province_info_panel(province_data)
		get_viewport().set_input_as_handled()
		return

	# Deselect unit / clear
	if selected_unit != null:
		_deselect_selected_unit(true)
	_hide_city_panel()
	_clear_province_selection()

	var terrain: String = String(tile_lookup.get(key, ""))
	var has_road: bool = bool(road_lookup.get(key, false))
	print("Hex clicked q=%d r=%d terrain=%s road=%s" % [axial.x, axial.y, terrain, str(has_road)])
	get_viewport().set_input_as_handled()


func _tile_key(q: int, r: int) -> String:
	return "%d,%d" % [q, r]


func _show_city_info_for_key(key: String) -> void:
	_clear_province_selection()
	var city_value: Variant = city_lookup.get(key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return

	var city_data: Dictionary = city_value as Dictionary
	var province_id := _city_province_id(city_data)
	if province_overlay != null and not province_id.is_empty():
		province_overlay.select_province(province_id)
		print("PROVINCE_SELECTED_FROM_CITY city_id=%s province_id=%s" % [String(city_data.get("id", "")), province_id])
	selected_city_key = key
	_city_input_debug("show_city_request", key, String(city_data.get("id", "")))
	_update_city_panel(city_data)


func _city_command_authority(city_data: Dictionary) -> String:
	var authority := String(city_data.get("command_authority", ""))
	if not authority.is_empty():
		return authority
	var owner := String(city_data.get("owner_faction", city_data.get("owner", "neutral")))
	if owner == "kingdom":
		var city_id := String(city_data.get("id", ""))
		return "jaye_bridge_army" if city_id.begins_with("jaye_") else "player"
	return "clan_ai" if owner == "clan" else "neutral_ai"


func _normalize_controller_id(value: String) -> String:
	match value.to_lower():
		"player": return "player"
		"ally_ai", "ai1", "ai_1": return "ally_ai"
		"ai2", "ai_2": return "ai2"
		"enemy_ai", "enemy_ai_1", "clan_ai": return "enemy_ai"
		"neutral_ai": return "neutral_ai"
	return value


func _city_controller(city_data: Dictionary) -> String:
	for field_name: String in ["controller", "economic_owner", "administrative_owner"]:
		var configured := String(city_data.get(field_name, ""))
		if not configured.is_empty():
			return _normalize_controller_id(configured)
	var authority := String(city_data.get("command_authority", ""))
	if authority == "player":
		return "player"
	if authority in ["jaye_bridge_army", "jaye_army", "herman_border_army", "ally_ai"]:
		return "ally_ai"
	var owner := String(city_data.get("owner_faction", city_data.get("owner", "neutral")))
	if owner == "clan":
		return "enemy_ai"
	if owner == "kingdom":
		return "player"
	return "neutral_ai"


func _city_data_by_id(city_id: String) -> Dictionary:
	for value: Variant in city_lookup.values():
		if typeof(value) == TYPE_DICTIONARY and String((value as Dictionary).get("id", "")) == city_id:
			return value as Dictionary
	return {}


func _command_authority_display_name(authority: String) -> String:
	match authority:
		"player":
			return "玩家"
		"jaye_bridge_army", "jaye_army":
			return "杰伊桥军"
		"greenwater_garrison":
			return "绿水河要塞守军"
		"herman_border_army":
			return "赫曼边军"
		"clan_ai":
			return "氏族军"
		_:
			return "友军军团" if authority == "ally_ai" else "中立"


func _city_player_can_operate(city_data: Dictionary) -> bool:
	return String(city_data.get("owner_faction", city_data.get("owner", "neutral"))) == LOCAL_PLAYER_OWNER and _city_controller(city_data) == "player" and current_phase == "Player Turn"


func _province_player_can_operate(province_id: String) -> bool:
	if province_manager == null:
		return false
	var province_data := province_manager.get_province_by_id(province_id)
	if province_data.is_empty():
		return false
	var city_data := province_manager.get_city_by_id(String(province_data.get("city_key", "")))
	return _city_player_can_operate(city_data)


func _command_authority_for_unit(unit: UnitMarker) -> String:
	if unit == null:
		return "neutral_ai"
	if unit.faction != LOCAL_PLAYER_OWNER:
		return "clan_ai"
	var controller := String(unit.get_meta("controller", "player"))
	if controller == "player":
		return "player"
	var commander := String(unit.get_meta("ai_commander_id", ""))
	if commander in ["jaye_bridge_army", "jaye_army", "herman_border_army"]:
		return commander
	return "ally_ai"


func _update_city_panel(city_data: Dictionary) -> void:
	if city_panel == null:
		return
	var live_city_value: Variant = city_lookup.get(selected_city_key, null)
	if selected_city_key == "" or typeof(live_city_value) != TYPE_DICTIONARY:
		_hide_city_panel()
		return
	# Resolve by key at the last possible moment. Captured dictionaries become
	# stale after capture/production/upgrade; the panel must never render one.
	city_data = live_city_value as Dictionary

	var owner: String = String(city_data.get("owner", "neutral"))
	var queues: Dictionary = _ensure_city_unit_production_queues(selected_city_key, city_data)
	var total_income: Dictionary = _apply_housing_output_modifier_to_income(owner, _city_income_data(city_data))
	var show_full_details: bool = owner == "kingdom"
	var can_operate_city: bool = _city_player_can_operate(city_data)
	var city_level: int = _city_level(city_data)
	var max_city_level: int = _city_max_level(city_data)
	var building_slots: int = _city_inner_building_slots(city_data)
	var built_buildings: int = _city_built_inner_building_count(city_data)
	var is_capital: bool = bool(city_data.get("is_capital", false))

	_apply_city_panel_border(is_capital)
	var city_display_name: String = String(city_data.get("name", ""))
	if city_display_name == "":
		city_display_name = "\u57ce\u5e02\u6982\u51b5"
	if city_info_title_label != null:
		city_info_title_label.text = city_display_name
	if city_upgrade_button != null:
		var upgraded_this_turn: bool = int(city_data.get("last_upgraded_turn", -1)) == turn_number
		city_upgrade_button.visible = show_full_details and city_level < max_city_level
		city_upgrade_button.disabled = upgraded_this_turn or not can_operate_city
		city_upgrade_button.tooltip_text = "该城市由友军军团控制" if not can_operate_city and show_full_details else ""
		city_upgrade_button.text = "\u5df2\u5347\u7ea7" if upgraded_this_turn else "\u5347\u7ea7"
	city_name_label.text = ""
	if city_command_authority_label != null:
		city_command_authority_label.text = "管理：%s" % _command_authority_display_name(_city_command_authority(city_data))
	city_owner_label.text = "\u5f52\u5c5e\uff1a%s" % _faction_display_name(owner)
	city_capital_label.text = ""
	city_capital_label.visible = false
	city_level_label.text = "\u7b49\u7ea7\uff1a%s\uff1b\u6700\u9ad8\u7b49\u7ea7\uff1a%s" % [_to_roman_level(city_level), _to_roman_level(max_city_level)]
	city_building_slots_label.text = ""
	city_building_slots_label.visible = false
	city_building_max_level_label.text = ""
	city_building_max_level_label.visible = false
	if city_building_title_label != null:
		city_building_title_label.text = "\u57ce\u5185\u5efa\u7b51        %d / %d" % [built_buildings, building_slots]
	if city_level >= max_city_level:
		city_level_limit_label.text = "\u5df2\u8fbe\u6700\u9ad8\u7b49\u7ea7"
	elif int(city_data.get("last_upgraded_turn", -1)) == turn_number:
		city_level_limit_label.text = "\u672c\u56de\u5408\u5df2\u5347\u7ea7"
	else:
		city_level_limit_label.text = ""
	city_defense_hp_label.text = "\u57ce\u9632\uff1a%d / %d" % [
		int(city_data.get("defense_hp", 0)),
		int(city_data.get("defense_max_hp", 0))
	]
	city_defense_level_label.text = "\u57ce\u9632\u7b49\u7ea7\uff1a%d" % int(city_data.get("defense_level", 1))
	city_status_label.text = "\u72b6\u6001\uff1a%s" % ("\u88ab\u5305\u56f4" if bool(city_data.get("is_besieged", false)) else "\u6b63\u5e38")

	_set_city_panel_detail_visibility(show_full_details)
	if not show_full_details:
		city_income_label.text = ""
		city_housing_label.text = ""
		city_housing_label.visible = false
		city_defense_level_label.visible = false
		city_garrison_label.text = ""
		city_garrison_reduction_label.text = ""
		city_garrison_heal_label.text = ""
		city_garrison_protection_label.text = ""
		city_production_label.text = ""
		city_production_remaining_label.text = ""
		if city_upgrade_button != null:
			city_upgrade_button.visible = false
		city_capital_label.visible = false
		city_building_slots_label.visible = false
		city_building_max_level_label.visible = false
		city_level_limit_label.visible = false
		city_pending_label.text = "\u654c\u65b9\u57ce\u5e02\u60c5\u62a5\u4e0d\u8db3"
		city_pending_hint_label.text = "\u5360\u9886\u540e\u53ef\u67e5\u770b\u5b8c\u6574\u57ce\u5e02\u4fe1\u606f"
		_clear_city_production_buttons()
		_clear_city_building_cards()
		city_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		city_panel_root.mouse_filter = Control.MOUSE_FILTER_STOP
		city_panel.visible = true
		_city_input_debug("shown_enemy_city", selected_city_key, String(city_data.get("id", "")))
		_request_tabletop_ui_layout_refresh()
		_audit_city_panel_content()
		call_deferred("_verify_city_panel_layout")
		return

	city_income_label.text = "\u6536\u5165\uff1a%s" % _resource_delta_inline(total_income, false)
	city_housing_label.text = "\u4f4f\u623f\uff1a%d" % _city_provided_housing(city_data)
	city_housing_label.visible = true
	city_defense_level_label.visible = false
	city_capital_label.visible = false
	city_building_slots_label.visible = false
	city_building_max_level_label.visible = false
	city_level_limit_label.visible = city_level_limit_label.text != ""
	city_garrison_label.text = "\u9a7b\u519b\uff1a%s" % _city_garrison_name(selected_city_key, owner)
	city_garrison_reduction_label.text = "\u9a7b\u519b\u51cf\u4f24\uff1a%d%%" % int(round(_city_garrison_damage_reduction(int(city_data.get("defense_level", 1))) * 100.0))
	city_garrison_heal_label.text = "\u9a7b\u519b\u56de\u8840\uff1a%d%%" % int(round(_city_garrison_heal_percent(int(city_data.get("defense_level", 1))) * 100.0))
	city_garrison_protection_label.text = "\u57ce\u9632\u53d7\u9a7b\u519b\u4fdd\u62a4\uff1a%s" % ("\u662f" if _city_has_friendly_garrison(selected_city_key, city_data) else "\u5426")
	city_production_label.text = "\u751f\u4ea7\u961f\u5217\uff1a%d" % queues.size()
	var township_city_id: String = String(city_data.get("id", selected_city_key))
	city_production_remaining_label.text = "\u8bbe\u65bd\u9646\u519b\u5bb9\u91cf\uff1a%d / %d  \u4e61\u9547\u5de5\u7a0b\u5e08\u69fd\uff1a%d  \u5efa\u7b51\u69fd\uff1a%d" % [_city_used_land_unit_capacity(queues), _city_land_unit_capacity(city_data, queues), _active_township_engineer_slot_count(township_city_id), _active_township_inner_building_production_slot_count(township_city_id)]
	var pending_count: int = 0
	for queue_value: Variant in queues.values():
		if typeof(queue_value) == TYPE_DICTIONARY and bool((queue_value as Dictionary).get("completed_pending_deploy", false)):
			pending_count += 1
	city_pending_label.text = "\u5df2\u5b8c\u6210\u7b49\u5f85\u90e8\u7f72\uff1a%d" % pending_count
	city_pending_hint_label.text = "\u79fb\u5f00\u76ee\u6807\u683c\u5355\u4f4d\u540e\u5c06\u81ea\u52a8\u5c1d\u8bd5\u90e8\u7f72" if pending_count > 0 else ""

	_rebuild_city_production_buttons(owner, selected_city_key)
	_rebuild_city_building_cards(owner, selected_city_key)
	var production_scroll := city_production_list.get_parent() as ScrollContainer if city_production_list != null else null
	var production_scroll_value := production_scroll.scroll_vertical if production_scroll != null else 0
	if production_scroll != null:
		call_deferred("_restore_city_production_scroll", production_scroll, production_scroll_value)
	city_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	city_panel_root.mouse_filter = Control.MOUSE_FILTER_STOP
	city_panel.visible = true
	_city_input_debug("shown_kingdom_city", selected_city_key, String(city_data.get("id", "")))
	_request_tabletop_ui_layout_refresh()
	_audit_city_panel_content()
	call_deferred("_verify_city_panel_layout")


func _set_city_panel_detail_visibility(show_full_details: bool) -> void:
	city_capital_label.visible = false
	city_income_label.visible = show_full_details
	city_housing_label.visible = show_full_details
	city_defense_level_label.visible = false
	city_building_slots_label.visible = false
	city_building_max_level_label.visible = false
	city_garrison_label.visible = show_full_details
	city_garrison_reduction_label.visible = show_full_details
	city_garrison_heal_label.visible = show_full_details
	city_garrison_protection_label.visible = show_full_details
	city_production_label.visible = show_full_details
	city_production_remaining_label.visible = show_full_details
	city_pending_label.visible = true
	city_pending_hint_label.visible = true
	_set_city_section_visible(city_building_grid, show_full_details)
	_set_city_section_visible(city_production_list, show_full_details)


func _set_city_section_visible(content: Control, visible_state: bool) -> void:
	var section: Control = _city_section_from_content(content)
	if section != null:
		section.visible = visible_state


func _city_section_from_content(content: Control) -> Control:
	if content == null:
		return null

	var current: Node = content
	while current != null and current != city_panel:
		if current is PanelContainer:
			var node_name: String = String(current.name)
			if node_name == "BuildingsSubPanel" or node_name == "ProductionSection" or node_name == "ResourceSection":
				return current as Control
		current = current.get_parent()
	return null


func _clear_city_production_buttons() -> void:
	if city_production_list == null:
		return
	for child: Node in city_production_list.get_children():
		city_production_list.remove_child(child)
		child.queue_free()


func _request_selected_city_panel_refresh() -> void:
	if selected_city_key.is_empty() or _city_panel_refresh_queued:
		return
	_city_panel_refresh_queued = true
	_city_panel_refresh_revision += 1
	call_deferred("_flush_selected_city_panel_refresh", _city_panel_refresh_revision)


func _flush_selected_city_panel_refresh(requested_revision: int) -> void:
	_city_panel_refresh_queued = false
	if requested_revision != _city_panel_refresh_revision:
		return
	var city_value: Variant = city_lookup.get(selected_city_key, null)
	if typeof(city_value) == TYPE_DICTIONARY and city_panel != null and city_panel.visible:
		_update_city_panel(city_value as Dictionary)


func _restore_city_production_scroll(scroll: ScrollContainer, value: int) -> void:
	if scroll != null and is_instance_valid(scroll):
		scroll.scroll_vertical = value


func _clear_city_building_cards() -> void:
	if city_building_grid == null:
		return
	for child: Node in city_building_grid.get_children():
		city_building_grid.remove_child(child)
		child.queue_free()


func _sorted_city_production_queue_ids(queues: Dictionary) -> Array[String]:
	var result: Array[String] = []
	if queues.has(CITY_BASE_PRODUCTION_QUEUE_ID):
		result.append(CITY_BASE_PRODUCTION_QUEUE_ID)
	for queue_id_value: Variant in queues.keys():
		var city_queue_id: String = String(queue_id_value)
		if city_queue_id.begins_with("city_building:"):
			result.append(city_queue_id)
	for building_type: String in PRODUCTION_PROVINCE_BUILDING_TYPES:
		for queue_id_value: Variant in queues.keys():
			var queue_id: String = String(queue_id_value)
			if queue_id.begins_with(building_type + ":"):
				result.append(queue_id)
	for queue_id_value: Variant in queues.keys():
		var queue_id: String = String(queue_id_value)
		if queue_id.begins_with("township:"):
			result.append(queue_id)
	return result


func _production_queue_display_name(queue: Dictionary) -> String:
	if String(queue.get("source_type", "city")) == "city":
		return "\u57ce\u5e02\u961f\u5217"
	if String(queue.get("source_type", "")) == "city_building":
		var city_building_type := String(queue.get("source_building_type", ""))
		return {"barracks": "\u57ce\u5185\u519b\u8425", "stable": "\u57ce\u5185\u9a6c\u5382", "workshop": "\u57ce\u5185\u5de5\u574a", "port": "\u57ce\u5185\u6e2f\u53e3"}.get(city_building_type, city_building_type)
	return _province_building_display_name(String(queue.get("source_building_type", "")))


func _production_queue_status_text(queue: Dictionary) -> String:
	var unit_id: String = String(queue.get("current_unit_type", ""))
	var blocked_reason: String = String(queue.get("blocked_reason", ""))
	if blocked_reason != "":
		if blocked_reason == "pillaged":
			return "\u88ab\u63a0\u593a\uff0c\u751f\u4ea7\u6682\u505c" if unit_id != "" else "\u88ab\u63a0\u593a\uff0c\u65e0\u6cd5\u751f\u4ea7"
		return "\u8bbe\u65bd\u505c\u7528\uff0c\u751f\u4ea7\u6682\u505c" if unit_id != "" else "\u8bbe\u65bd\u505c\u7528"
	if bool(queue.get("completed_pending_deploy", false)):
		return "%s \u5df2\u5b8c\u6210\uff0c\u7b49\u5f85\u90e8\u7f72" % _unit_name_for_id(unit_id)
	if unit_id != "":
		return "%s \u5269\u4f59 %d \u56de\u5408" % [_unit_name_for_id(unit_id), int(queue.get("remaining_turns", 0))]
	return "\u7a7a\u95f2"


func _city_land_unit_capacity(city_data: Dictionary, queues: Dictionary) -> int:
	var city_id: String = String(city_data.get("id", city_data.get("city_key", "")))
	var total: int = 1 + _active_township_facility_land_capacity(city_id) + _active_township_facility_mixed_capacity(city_id)
	for queue_id_value: Variant in queues.keys():
		var queue_value: Variant = queues.get(queue_id_value, {})
		if typeof(queue_value) != TYPE_DICTIONARY:
			continue
		var queue: Dictionary = queue_value as Dictionary
		if String(queue.get("source_type", "city")) != "province_building" or String(queue.get("blocked_reason", "")) != "":
			continue
		var building_type: String = String(queue.get("source_building_type", ""))
		var source_tile_key: String = String(queue.get("source_tile_key", ""))
		var building_value: Variant = province_building_by_tile_key.get(source_tile_key, {})
		var level: int = int((building_value as Dictionary).get("level", 1)) if typeof(building_value) == TYPE_DICTIONARY else 1
		total += int(_building_level_data(building_type, level).get("land_unit_capacity_bonus", 0))
	return total


func _city_used_land_unit_capacity(queues: Dictionary) -> int:
	var used: int = 0
	for queue_value: Variant in queues.values():
		if typeof(queue_value) != TYPE_DICTIONARY:
			continue
		var queue: Dictionary = queue_value as Dictionary
		if bool(queue.get("completed_pending_deploy", false)) and String(queue.get("blocked_reason", "")) == "":
			used += 1
	return used


func _queue_allows_unit(city_data: Dictionary, queue: Dictionary, unit_id: String) -> bool:
	var unit_data: Dictionary = _unit_data_for_id(unit_id)
	var allowed_role: String = String(queue.get("allowed_unit_role", "any"))
	var categories: Array = unit_data.get("categories", []) as Array
	if allowed_role == "engineer":
		return String(unit_data.get("unit_id", unit_data.get("id", ""))) == "engineer"
	if allowed_role != "any":
		return categories.has(allowed_role)
	# The base queue is the city's general slot. A coastal city can use it for
	# existing naval units; river adjacency alone is intentionally not enough.
	return not categories.has("navy") or _city_has_adjacent_real_water(city_data)


func _city_has_adjacent_real_water(city_data: Dictionary) -> bool:
	var city_coord := Vector2i(int(city_data.get("q", 0)), int(city_data.get("r", 0)))
	for neighbor: Vector2i in _neighbors(city_coord):
		var tile_key: String = _tile_key(neighbor.x, neighbor.y)
		if tile_lookup.has(tile_key) and _is_water_terrain(tile_lookup.get(tile_key, "")):
			return true
	return false


func _rebuild_city_production_buttons(building_owner: String, city_key: String) -> void:
	_rebuild_city_production_buttons_v2(building_owner, city_key)
	return
	if city_production_list == null:
		return

	_clear_city_production_buttons()

	var city_value: Variant = city_lookup.get(city_key, {})
	var city_data: Dictionary = {}
	if typeof(city_value) == TYPE_DICTIONARY:
		city_data = city_value as Dictionary
	var queues: Dictionary = _ensure_city_unit_production_queues(city_key, city_data)
	if not queues.has(selected_city_production_queue_id):
		selected_city_production_queue_id = CITY_BASE_PRODUCTION_QUEUE_ID

	var capacity_label: Label = _make_city_panel_label(12)
	capacity_label.name = "ProductionCapacityLabel"
	var township_city_id: String = String(city_data.get("id", city_key))
	capacity_label.text = "\u8bbe\u65bd\u9646\u519b\u5bb9\u91cf\uff1a%d / %d  \u4e61\u9547\u5de5\u7a0b\u5e08\u69fd\uff1a%d  \u5efa\u7b51\u69fd\uff1a%d" % [_city_used_land_unit_capacity(queues), _city_land_unit_capacity(city_data, queues), _active_township_engineer_slot_count(township_city_id), _active_township_inner_building_production_slot_count(township_city_id)]
	city_production_list.add_child(capacity_label)

	var slot_grid := GridContainer.new()
	slot_grid.name = "FacilitySlotGrid"
	slot_grid.columns = 2
	slot_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_grid.add_theme_constant_override("h_separation", 4)
	slot_grid.add_theme_constant_override("v_separation", 4)
	city_production_list.add_child(slot_grid)

	for queue_id: String in _sorted_city_production_queue_ids(queues):
		var queue_value: Variant = queues.get(queue_id, {})
		if typeof(queue_value) != TYPE_DICTIONARY:
			continue
		var queue: Dictionary = queue_value as Dictionary
		var queue_button: Button = Button.new()
		queue_button.name = "FacilitySlot_%s" % queue_id.replace(":", "_")
		queue_button.custom_minimum_size = Vector2(0.0, 32.0)
		queue_button.toggle_mode = true
		queue_button.button_pressed = queue_id == selected_city_production_queue_id
		queue_button.text = "%s\uff1a%s" % [_production_queue_display_name(queue), _production_queue_status_text(queue)]
		queue_button.add_theme_font_size_override("font_size", 12)
		queue_button.pressed.connect(_on_city_production_queue_selected.bind(city_key, queue_id))
		slot_grid.add_child(queue_button)

	var category_grid := GridContainer.new()
	category_grid.name = "UnitCategoryChips"
	category_grid.columns = 3
	category_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	category_grid.add_theme_constant_override("h_separation", 3)
	category_grid.add_theme_constant_override("v_separation", 3)
	city_production_list.add_child(category_grid)
	var categories: Array = [["all", "\u5168\u90e8"], ["basic", "\u57fa\u7840"], ["infantry", "\u6b65\u5175"], ["cavalry", "\u9a91\u5175"], ["ranged", "\u8fdc\u7a0b"], ["navy", "\u6d77\u519b"]]
	for category_value: Array in categories:
		var category_button := Button.new()
		category_button.name = "Category_%s" % String(category_value[0])
		category_button.text = String(category_value[1])
		category_button.toggle_mode = true
		category_button.button_pressed = selected_city_production_category == String(category_value[0])
		category_button.custom_minimum_size = Vector2(0.0, 26.0)
		category_button.add_theme_font_size_override("font_size", 11)
		category_button.pressed.connect(_on_city_production_category_selected.bind(city_key, String(category_value[0])))
		category_grid.add_child(category_button)

	var unit_list := VBoxContainer.new()
	unit_list.name = "UnitList"
	unit_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unit_list.add_theme_constant_override("separation", 4)
	city_production_list.add_child(unit_list)

	var selected_value: Variant = queues.get(selected_city_production_queue_id, {})
	if typeof(selected_value) != TYPE_DICTIONARY:
		return
	var selected_queue: Dictionary = selected_value as Dictionary
	if String(selected_queue.get("blocked_reason", "")) != "":
		return
	if bool(selected_queue.get("completed_pending_deploy", false)):
		var deploy_button: Button = Button.new()
		deploy_button.text = "\u5c1d\u8bd5\u90e8\u7f72"
		deploy_button.add_theme_font_size_override("font_size", 12)
		deploy_button.pressed.connect(_on_city_deploy_pending_pressed.bind(city_key, selected_city_production_queue_id))
		unit_list.add_child(deploy_button)
		return
	if String(selected_queue.get("current_unit_type", "")) != "":
		return
	if building_owner != "kingdom" or current_phase != "Player Turn":
		return

	for unit_id: String in _available_production_units(building_owner):
		if not _queue_allows_unit(city_data, selected_queue, unit_id):
			continue
		var unit_data: Dictionary = _unit_data_for_id(unit_id)
		var production_state: Dictionary = _production_rule_state(city_data, selected_queue, queues, building_owner)
		var validation: Dictionary = ProductionRuleService.validate(unit_data, _production_city_view(city_data), production_state)
		var button: Button = Button.new()
		button.text = "%s  %s  住房%d  %d回合" % [
			String(unit_data.get("name", unit_id)),
			_resource_amount_summary(_unit_cost(unit_data), true),
			_unit_housing_for_id(unit_id),
			int(unit_data.get("production_turns", 1))
		]
		var housing_text: String = "—" if String(unit_data.get("housing_mode", "fixed")) == "exempt" else str(_unit_housing_for_id(unit_id))
		button.text = "%s  %s  住房%s  城市%s  %d回合" % [
			String(unit_data.get("display_name", unit_data.get("name", unit_id))),
			_resource_amount_summary(_unit_cost(unit_data), true),
			housing_text,
			_to_roman_level(int(unit_data.get("minimum_city_level", 1))),
			int(unit_data.get("production_turns", 1))
		]
		button.disabled = not bool(validation.get("ok", false))
		if button.disabled:
			button.tooltip_text = ProductionRuleService.failure_text(validation)
		button.add_theme_font_size_override("font_size", 12)
		button.pressed.connect(_on_city_production_pressed.bind(city_key, unit_id, selected_city_production_queue_id))
		city_production_list.add_child(button)


func _rebuild_city_production_buttons_v2(building_owner: String, city_key: String) -> void:
	if city_production_list == null:
		return
	_clear_city_production_buttons()
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return
	var city_data: Dictionary = city_value as Dictionary
	print("[ProductionInput] panel city=%s owner=%s phase=%s player_turn=%s province_id=%s city_buildings=%s" % [
		city_key, String(city_data.get("owner", "")), current_phase, str(current_phase == "Player Turn"),
		_city_province_id(city_data), str(_city_buildings_data(city_data))
	])
	var queues: Dictionary = _ensure_city_unit_production_queues(city_key, city_data)
	if not queues.has(selected_city_production_queue_id):
		selected_city_production_queue_id = CITY_BASE_PRODUCTION_QUEUE_ID
	var capacity_label := _make_city_panel_label(11)
	capacity_label.name = "ProductionCapacityLabel"
	var township_city_id := String(city_data.get("id", city_key))
	capacity_label.text = "\u5bb9\u91cf %d/%d   \u4e61\u9547\u5de5\u7a0b\u5e08 %d   \u5efa\u7b51\u69fd %d" % [_city_used_land_unit_capacity(queues), _city_land_unit_capacity(city_data, queues), _active_township_engineer_slot_count(township_city_id), _active_township_inner_building_production_slot_count(township_city_id)]
	city_production_list.add_child(capacity_label)
	var slot_grid := GridContainer.new()
	slot_grid.name = "FacilitySlotGrid"
	slot_grid.columns = 2
	slot_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_grid.add_theme_constant_override("h_separation", 4)
	slot_grid.add_theme_constant_override("v_separation", 4)
	city_production_list.add_child(slot_grid)
	for queue_id: String in _sorted_city_production_queue_ids(queues):
		var queue_value: Variant = queues.get(queue_id, {})
		if typeof(queue_value) != TYPE_DICTIONARY:
			continue
		var queue: Dictionary = queue_value as Dictionary
		var queue_button := Button.new()
		queue_button.name = "FacilitySlot_%s" % queue_id.replace(":", "_")
		queue_button.custom_minimum_size = Vector2(0.0, 32.0)
		queue_button.toggle_mode = true
		queue_button.button_pressed = queue_id == selected_city_production_queue_id
		queue_button.text = "%s\uff1a%s" % [_production_queue_display_name(queue), _production_queue_status_text(queue)]
		queue_button.add_theme_font_size_override("font_size", 11)
		queue_button.pressed.connect(_on_city_production_queue_selected.bind(city_key, queue_id))
		slot_grid.add_child(queue_button)
	var category_grid := GridContainer.new()
	category_grid.name = "UnitCategoryChips"
	category_grid.columns = 3
	category_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	category_grid.add_theme_constant_override("h_separation", 3)
	category_grid.add_theme_constant_override("v_separation", 3)
	city_production_list.add_child(category_grid)
	var category_values: Array = [["all", "\u5168\u90e8"], ["basic", "\u57fa\u7840"], ["infantry", "\u6b65\u5175"], ["cavalry", "\u9a91\u5175"], ["ranged", "\u8fdc\u7a0b"], ["navy", "\u6d77\u519b"]]
	for category_value: Array in category_values:
		var category_button := Button.new()
		category_button.name = "Category_%s" % String(category_value[0])
		category_button.text = String(category_value[1])
		category_button.toggle_mode = true
		category_button.button_pressed = selected_city_production_category == String(category_value[0])
		category_button.custom_minimum_size = Vector2(0.0, 25.0)
		category_button.add_theme_font_size_override("font_size", 11)
		category_button.pressed.connect(_on_city_production_category_selected.bind(city_key, String(category_value[0])))
		category_grid.add_child(category_button)
	var category_hint := _make_city_category_requirement_hint()
	city_production_list.add_child(category_hint)
	var unit_list := VBoxContainer.new()
	unit_list.name = "UnitList"
	unit_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unit_list.add_theme_constant_override("separation", 4)
	city_production_list.add_child(unit_list)
	var category_validations: Array[Dictionary] = []
	var selected_value: Variant = queues.get(selected_city_production_queue_id, {})
	if typeof(selected_value) != TYPE_DICTIONARY:
		return
	var selected_queue: Dictionary = selected_value as Dictionary
	if String(selected_queue.get("blocked_reason", "")) != "":
		return
	if bool(selected_queue.get("completed_pending_deploy", false)):
		var deploy_button := Button.new()
		deploy_button.name = "DeployPendingButton"
		deploy_button.text = "\u5c1d\u8bd5\u90e8\u7f72"
		deploy_button.pressed.connect(_on_city_deploy_pending_pressed.bind(city_key, selected_city_production_queue_id))
		unit_list.add_child(deploy_button)
		return
	if String(selected_queue.get("current_unit_type", "")) != "" or building_owner != "kingdom" or current_phase != "Player Turn":
		return
	var can_operate_city := _city_player_can_operate(city_data)
	var all_available_units := _available_production_units(building_owner)
	var filtered_units: Array[String] = []
	var production_state: Dictionary = _production_rule_state(city_data, selected_queue, queues, building_owner)
	_log_production_filter(city_key, city_data, selected_queue, all_available_units, production_state)
	for unit_id: String in all_available_units:
		if not _queue_allows_unit(city_data, selected_queue, unit_id):
			continue
		var unit_data: Dictionary = _unit_data_for_id(unit_id)
		var unit_categories: Array = unit_data.get("categories", []) as Array
		var unit_facilities: Array = unit_data.get("production_facility", []) as Array
		if selected_city_production_category == "basic" and not unit_facilities.has("city"):
			continue
		if selected_city_production_category != "all" and selected_city_production_category != "basic" and not unit_categories.has(selected_city_production_category):
			continue
		var validation: Dictionary = ProductionRuleService.validate(unit_data, _production_city_view(city_data), production_state)
		category_validations.append(validation)
		filtered_units.append(unit_id)
		var row := _make_city_production_unit_row(city_key, selected_city_production_queue_id, unit_id, unit_data, validation)
		if not can_operate_city:
			var produce_button := row.find_child("ProduceButton", true, false) as Button
			var locked_reason := row.find_child("LockedReasonLabel", true, false) as Label
			if produce_button != null:
				produce_button.disabled = true
				produce_button.visible = true
				produce_button.tooltip_text = "该城市由友军军团控制"
			if locked_reason != null:
				locked_reason.visible = false
		unit_list.add_child(row)
	_update_city_category_requirement_hint(category_hint, category_validations)


func _log_production_filter(city_key: String, city_data: Dictionary, selected_queue: Dictionary, all_available_units: Array[String], production_state: Dictionary) -> void:
	var filtered_units: Array[String] = []
	var remote_units: Array[String] = []
	var province_id := _city_province_id(city_data)
	for unit_id: String in all_available_units:
		var unit_data := _unit_data_for_id(unit_id)
		var categories: Array = unit_data.get("categories", []) as Array
		if not categories.has("ranged"):
			continue
		remote_units.append(unit_id)
		var queue_allows := _queue_allows_unit(city_data, selected_queue, unit_id)
		var category_matches := selected_city_production_category == "all" or selected_city_production_category == "ranged"
		var validation := ProductionRuleService.validate(unit_data, _production_city_view(city_data), production_state)
		if queue_allows and category_matches:
			filtered_units.append(unit_id)
		var requirement := "city_level>=%d; facility=%s (%s)" % [
			int(unit_data.get("minimum_city_level", 0)),
			str(unit_data.get("production_facility", [])),
			String(unit_data.get("production_facility_mode", "any"))
		]
		var source := "%s/%s" % [String(selected_queue.get("source_type", "city")), String(selected_queue.get("source_building_type", "city_base"))]
		var province_sources: Array[String] = []
		for tile_key: String in province_building_by_tile_key.keys():
			var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
			if typeof(building_value) != TYPE_DICTIONARY:
				continue
			var building := building_value as Dictionary
			if String(building.get("province_id", "")) == province_id and String(building.get("building_type", "")) in PRODUCTION_PROVINCE_BUILDING_TYPES:
				province_sources.append("%s:%s" % [String(building.get("building_type", "")), tile_key])
		var reason := "可生产"
		if not category_matches:
			reason = "category_mismatch"
		elif not queue_allows:
			reason = "queue_role_mismatch:%s" % String(selected_queue.get("allowed_unit_role", "any"))
		elif not bool(validation.get("ok", false)):
			reason = ProductionRuleService.failure_text(validation).replace("\n", " | ")
		print("[ProductionFilter] city=%s selected_category=%s unit_id=%s unit_name=%s category=%s unlock_requirement=%s unlock_source=%s city_level_requirement=%d building_requirement=%s resource_requirement=%s province_requirement=province_id:%s sources:%s reason_not_available=%s" % [
			city_key, selected_city_production_category, unit_id, String(unit_data.get("display_name", unit_id)), str(categories),
			requirement, source, int(unit_data.get("minimum_city_level", 0)), str(unit_data.get("production_facility", [])),
			str(_unit_cost(unit_data)), province_id, str(province_sources), reason
		])
	print("[ProductionFilter] city=%s selected_category=%s all_available_units=%s filtered_units=%s remote_units=%s queue=%s queue_role=%s facilities=%s" % [
		city_key, selected_city_production_category, str(all_available_units), str(filtered_units), str(remote_units),
		String(selected_queue.get("queue_id", "")), String(selected_queue.get("allowed_unit_role", "any")), str(production_state.get("facilities", {}))
	])


func _make_city_production_unit_row(city_key: String, queue_id: String, unit_id: String, unit_data: Dictionary, validation: Dictionary) -> PanelContainer:
	var row := PanelContainer.new()
	row.name = "UnitRow_%s" % unit_id
	row.custom_minimum_size = Vector2(0.0, 76.0)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 5)
	margin.add_theme_constant_override("margin_top", 3)
	margin.add_theme_constant_override("margin_right", 5)
	margin.add_theme_constant_override("margin_bottom", 3)
	row.add_child(margin)
	var line := HBoxContainer.new()
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_theme_constant_override("separation", 4)
	margin.add_child(line)
	var avatar_column := CenterContainer.new()
	avatar_column.name = "UnitAvatarColumn"
	avatar_column.custom_minimum_size = Vector2(80.0, 60.0)
	avatar_column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	line.add_child(avatar_column)
	var avatar_path := UnitMarker.idle_texture_path_for_unit_id(unit_id)
	var avatar := TextureRect.new()
	avatar.name = "UnitArtPreview"
	avatar.custom_minimum_size = Vector2(64.0, 56.0)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if not avatar_path.is_empty():
		avatar.texture = load(avatar_path) as Texture2D
	if avatar.texture != null:
		avatar_column.add_child(avatar)
	else:
		var placeholder := ColorRect.new()
		placeholder.name = "UnitArtMissingPlaceholder"
		placeholder.color = Color(0.24, 0.26, 0.29, 1.0)
		placeholder.custom_minimum_size = Vector2(56.0, 48.0)
		placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		avatar_column.add_child(placeholder)
	var details := VBoxContainer.new()
	details.name = "UnitDetails"
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.custom_minimum_size = Vector2(120.0, 0.0)
	details.add_theme_constant_override("separation", 1)
	line.add_child(details)
	var name_label := _make_city_panel_label(12)
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.clip_text = true
	name_label.text = String(unit_data.get("display_name", unit_id))
	details.add_child(name_label)
	details.add_child(_make_city_cost_row(unit_data))
	var meta_row := HBoxContainer.new()
	meta_row.name = "ConditionRow"
	meta_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_row.add_theme_constant_override("separation", 2)
	var housing_icon := TextureRect.new()
	housing_icon.custom_minimum_size = Vector2(14.0, 14.0)
	housing_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	housing_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	housing_icon.texture = load(String(RESOURCE_ICON_PATHS.get("housing", ""))) as Texture2D
	housing_icon.tooltip_text = "\u4f4f\u623f"
	meta_row.add_child(housing_icon)
	var meta := _make_city_panel_label(10)
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.custom_minimum_size = Vector2(150.0, 14.0)
	meta.autowrap_mode = TextServer.AUTOWRAP_OFF
	meta.clip_text = true
	meta.text = "\u4f4f\u623f%s   \u57ce\u5e02%s   %d\u56de\u5408" % ["\u2014" if String(unit_data.get("housing_mode", "fixed")) == "exempt" else str(_unit_housing_for_id(unit_id)), _to_roman_level(int(unit_data.get("minimum_city_level", 1))), int(unit_data.get("production_turns", 1))]
	meta_row.add_child(meta)
	details.add_child(meta_row)
	var action_column := VBoxContainer.new()
	action_column.name = "UnitActionColumn"
	action_column.custom_minimum_size = Vector2(92.0, 0.0)
	action_column.size_flags_horizontal = Control.SIZE_SHRINK_END
	action_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	action_column.alignment = BoxContainer.ALIGNMENT_CENTER
	action_column.add_theme_constant_override("separation", 2)
	var action := Button.new()
	action.name = "ProduceButton"
	action.custom_minimum_size = Vector2(72.0, 36.0)
	action.size_flags_horizontal = Control.SIZE_SHRINK_END
	var ui_state: Dictionary = _get_unit_production_ui_state(validation)
	var can_produce: bool = bool(ui_state.get("can_produce", false))
	action.disabled = not can_produce
	action.text = "\u751f\u4ea7"
	action.tooltip_text = "" if can_produce else String(ui_state.get("tooltip", ""))
	action.add_theme_font_size_override("font_size", 9)
	action.pressed.connect(_on_city_production_pressed.bind(city_key, unit_id, queue_id))
	var locked_reason := _make_city_panel_label(9)
	locked_reason.name = "LockedReasonLabel"
	locked_reason.custom_minimum_size = Vector2(92.0, 36.0)
	locked_reason.size_flags_horizontal = Control.SIZE_SHRINK_END
	locked_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	locked_reason.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	locked_reason.autowrap_mode = TextServer.AUTOWRAP_OFF
	locked_reason.clip_text = false
	locked_reason.text = "\u9501\u5b9a：%s" % String(ui_state.get("primary_reason", "无法生产"))
	locked_reason.tooltip_text = String(ui_state.get("tooltip", ""))
	locked_reason.visible = not can_produce
	action.visible = can_produce
	action_column.add_child(action)
	action_column.add_child(locked_reason)
	line.add_child(action_column)
	return row


func _get_unit_production_ui_state(validation: Dictionary) -> Dictionary:
	var can_produce: bool = bool(validation.get("ok", false))
	var primary_reason: String = "" if can_produce else ProductionRuleService.primary_failure_text(validation)
	var all_reasons: Array = validation.get("all_reasons", []) as Array
	if all_reasons.is_empty() and not can_produce:
		all_reasons.append(primary_reason)
	var tooltip: String = "" if can_produce else ProductionRuleService.failure_text(validation)
	return {
		"can_produce": can_produce,
		"primary_reason": primary_reason,
		"primary_reason_type": ProductionRuleService.reason_type(validation),
		"all_reasons": all_reasons,
		"tooltip": tooltip,
	}


func _make_city_category_requirement_hint() -> PanelContainer:
	var hint := PanelContainer.new()
	hint.name = "CategoryRequirementHint"
	hint.custom_minimum_size = Vector2(0.0, 30.0)
	hint.visible = false
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	margin.name = "HintMargin"
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_top", 3)
	margin.add_theme_constant_override("margin_bottom", 3)
	hint.add_child(margin)
	var label := _make_city_panel_label(10)
	label.name = "CategoryRequirementHintLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = false
	label.text = ""
	margin.add_child(label)
	return hint


func _update_city_category_requirement_hint(hint: PanelContainer, validations: Array[Dictionary]) -> void:
	hint.visible = false
	if validations.is_empty():
		return
	var primary_reason := ""
	var reason_type := ""
	for validation: Dictionary in validations:
		if bool(validation.get("ok", false)):
			return
		var ui_state: Dictionary = _get_unit_production_ui_state(validation)
		var current_reason := String(ui_state.get("primary_reason", ""))
		var current_type := String(ui_state.get("primary_reason_type", ""))
		if not current_type in ["facility", "geography"]:
			return
		if primary_reason == "":
			primary_reason = current_reason
			reason_type = current_type
		elif primary_reason != current_reason or reason_type != current_type:
			return
	var label := hint.get_node_or_null("HintMargin/CategoryRequirementHintLabel") as Label
	if label == null:
		return
	var category_name: String = {
		"all": "全部",
		"basic": "基础",
		"infantry": "步兵",
		"cavalry": "骑兵",
		"ranged": "远程",
		"navy": "海军",
	}.get(selected_city_production_category, selected_city_production_category)
	label.text = "\u9501\u5b9a：%s · 建造后解锁%s生产" % [primary_reason, category_name]
	hint.visible = true


func _make_city_cost_row(unit_data: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "CostRow"
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.custom_minimum_size = Vector2(0.0, 19.0)
	row.add_theme_constant_override("separation", 5)
	var cost := _unit_cost(unit_data)
	for resource_key: String in CITY_COST_RESOURCE_KEYS:
		var amount := int(cost.get(resource_key, 0))
		if amount <= 0:
			continue
		var item := HBoxContainer.new()
		item.name = "Cost_%s" % resource_key
		item.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		item.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		item.add_theme_constant_override("separation", 1)
		var icon := TextureRect.new()
		icon.name = "Icon"
		icon.custom_minimum_size = Vector2(16.0, 16.0)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = load(String(RESOURCE_ICON_PATHS.get(resource_key, ""))) as Texture2D
		icon.tooltip_text = _resource_display_name(resource_key)
		item.add_child(icon)
		var label := _make_city_panel_label(10)
		label.name = "Amount"
		label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.clip_text = false
		label.text = str(amount)
		var value_width := maxf(18.0, label.get_minimum_size().x)
		label.custom_minimum_size = Vector2(value_width, 16.0)
		item.add_child(label)
		item.custom_minimum_size = Vector2(17.0 + value_width, 18.0)
		row.add_child(item)
	return row


func _rebuild_city_building_cards(building_owner: String, city_key: String) -> void:
	if city_building_grid == null:
		return

	_clear_city_building_cards()

	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return

	var city_data: Dictionary = city_value as Dictionary
	_apply_city_building_defaults(city_data)
	var buildings: Dictionary = _city_buildings_data(city_data)
	var built_count: int = _city_built_inner_building_count(city_data)
	var building_slots: int = _city_inner_building_slots(city_data)
	if built_count > building_slots:
		print("City inner building count exceeds slots: %s %d/%d" % [String(city_data.get("name", "")), built_count, building_slots])
	for building_id_value: Variant in buildings.keys():
		var building_id: String = String(building_id_value)
		var building_data: Dictionary = _city_building_data_for_id(building_id)
		var level: int = int(buildings.get(building_id, 0))
		city_building_grid.add_child(_make_building_card(city_key, building_owner, city_data, building_id, building_data, level))


func _make_building_card(city_key: String, building_owner: String, city_data: Dictionary, building_id: String, building_data: Dictionary, level: int) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(108.0, 126.0)
	var card_style: StyleBoxFlat = StyleBoxFlat.new()
	card_style.bg_color = Color(0.14, 0.15, 0.16, 0.92)
	card_style.border_color = Color(0.75, 0.75, 0.70, 0.28)
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(5)
	card.add_theme_stylebox_override("panel", card_style)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 5)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_right", 5)
	margin.add_theme_constant_override("margin_bottom", 5)
	card.add_child(margin)

	var root: VBoxContainer = VBoxContainer.new()
	root.add_theme_constant_override("separation", 3)
	margin.add_child(root)

	var level_row: HBoxContainer = HBoxContainer.new()
	level_row.add_theme_constant_override("separation", 3)
	root.add_child(level_row)

	if level > 0:
		var left_spacer: Control = Control.new()
		left_spacer.custom_minimum_size = Vector2(20.0, 20.0)
		level_row.add_child(left_spacer)

	var level_label: Label = _make_city_panel_label(12)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_label.text = _building_level_to_roman(level) if level > 0 else "\u672a\u5efa"
	level_row.add_child(level_label)

	if level > 0:
		var info_button: Button = Button.new()
		info_button.text = "i"
		info_button.custom_minimum_size = Vector2(20.0, 20.0)
		info_button.focus_mode = Control.FOCUS_NONE
		info_button.add_theme_font_size_override("font_size", 10)
		info_button.pressed.connect(_on_building_info_pressed.bind(building_id, level, city_key))
		level_row.add_child(info_button)

	var icon: TextureRect = TextureRect.new()
	icon.name = "BuildingArt"
	icon.custom_minimum_size = Vector2(92.0, 44.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var art_path: String = String(BUILDING_ART_PATHS.get(building_id, ""))
	if art_path != "":
		icon.texture = load(art_path) as Texture2D
	if icon.texture == null:
		# City art never falls back to a Province texture.
		var placeholder := ColorRect.new()
		placeholder.name = "CityBuildingPlaceholder"
		placeholder.color = Color(0.28, 0.29, 0.31, 1.0)
		placeholder.custom_minimum_size = Vector2(92.0, 44.0)
		placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(placeholder)
	else:
		root.add_child(icon)

	var name_label: Label = _make_city_panel_label(12)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.text = String(building_data.get("name", building_id))
	root.add_child(name_label)

	var button_row: HBoxContainer = HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(button_row)

	var upgrade_button: Button = Button.new()
	upgrade_button.custom_minimum_size = Vector2(48.0, 22.0)
	upgrade_button.add_theme_font_size_override("font_size", 11)

	if building_id == "wall" and city_data.has("wall_construction_target_level"):
		var construction_remaining: int = _get_wall_construction_remaining_turns(city_data)
		if construction_remaining > 0:
			upgrade_button.text = "\u5efa\u8bbe\u4e2d\uff1a\u5269\u4f59" + str(construction_remaining) + "\u56de\u5408"
			upgrade_button.disabled = true
		else:
			upgrade_button.text = "\u5347\u7ea7"
			upgrade_button.disabled = true
			upgrade_button.pressed.connect(_on_building_upgrade_pressed.bind(city_key, building_id))
	else:
		var block_reason: String = _building_upgrade_block_reason(city_data, building_data, level)
		if block_reason != "":
			upgrade_button.text = block_reason
			upgrade_button.disabled = true
		else:
			upgrade_button.text = "\u5347\u7ea7"
			upgrade_button.disabled = building_owner != "kingdom"
			upgrade_button.pressed.connect(_on_building_upgrade_pressed.bind(city_key, building_id))
	if not _city_player_can_operate(city_data):
		upgrade_button.disabled = true
		upgrade_button.tooltip_text = "该城市由友军军团控制"
	button_row.add_child(upgrade_button)

	return card


func _hide_city_panel() -> void:
	var old_key := selected_city_key
	selected_city_key = ""
	selected_city_production_queue_id = CITY_BASE_PRODUCTION_QUEUE_ID
	_exit_wall_attack_mode()
	_hide_building_info_popup()
	if city_panel != null:
		city_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		city_panel.visible = false
	if city_panel_root != null:
		city_panel_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	print("CITY_PANEL_HIDE root_visible=%s" % (city_panel.is_visible_in_tree() if city_panel != null else false))
	_city_input_debug("hidden", old_key, "")


func _on_city_panel_close_pressed() -> void:
	_hide_city_panel()
	_clear_province_selection()


func _control_input_state(control: Control) -> String:
	if control == null or not is_instance_valid(control):
		return "missing"
	return "visible=%s tree=%s filter=%d" % [control.visible, control.is_visible_in_tree(), control.mouse_filter]


func _city_input_debug(event_name: String, clicked_hex: String, city_id: String) -> void:
	var scene: Node = get_tree().current_scene
	var screen_mask := scene.find_child("ScreenMask", true, false) as Control if scene != null else null
	var objective := battle_scenario_director.objective_panel if battle_scenario_director != null else null
	var hovered := get_viewport().gui_get_hovered_control()
	print("[CityInput] event=%s clicked_hex=%s city_id=%s selected_city=%s current_phase=%s scenario_lock=%s command_lock=%s inspection_lock=%s view_blocked=%s city_panel={%s} screen_mask={%s} battle_hud={%s} objective_panel={%s} hovered_control=%s" % [
		event_name, clicked_hex, city_id, selected_city_key, current_phase,
		str(scenario_input_locked), str(command_input_locked), str(inspection_input_locked), str(_is_inspection_input_blocked()),
		_control_input_state(city_panel), _control_input_state(screen_mask), _control_input_state(battle_panel), _control_input_state(objective),
		hovered.get_path() if hovered != null else "none"
	])


func _verify_city_panel_layout() -> void:
	if city_panel == null or not is_instance_valid(city_panel):
		return
	var safe_rect: Rect2 = Rect2()
	var scene: Node = get_tree().current_scene
	if scene != null and scene.has_method("get_runtime_ui_safe_rect"):
		safe_rect = scene.call("get_runtime_ui_safe_rect")
	print("CITY_PANEL_PARENT_IS_CONTAINER=%s parent=%s parent_class=%s" % [
		city_panel.get_parent() is Container,
		city_panel.get_parent().get_path() if city_panel.get_parent() != null else "none",
		city_panel.get_parent().get_class() if city_panel.get_parent() != null else "none"
	])
	_print_city_panel_control_layout("CityPanelWindow", city_panel)
	_print_city_panel_control_layout("CityPanelMargin", city_panel.get_node_or_null("CityPanelMargin") as Control)
	_print_city_panel_control_layout("CityPanelContent", city_panel_root)
	print("CITY_PANEL_LAYOUT root_visible=%s window_rect=%s window_size=%s window_min=%s content_min=%s safe_rect=%s" % [
		city_panel.is_visible_in_tree(),
		city_panel.get_global_rect(), city_panel.size, city_panel.get_combined_minimum_size(),
		city_panel_root.get_combined_minimum_size() if city_panel_root != null else Vector2.ZERO,
		safe_rect
	])
	_audit_city_panel_content()


func _audit_city_panel_content() -> void:
	if city_panel == null or not is_instance_valid(city_panel):
		return
	var basic_info := city_panel.find_child("ResourceSection", true, false)
	var building_section := city_panel.find_child("BuildingsSubPanel", true, false)
	var building_cards := city_panel.find_child("BuildingsSubPanelContent", true, false)
	var production_section := city_panel.find_child("ProductionSection", true, false)
	var production_list := city_panel.find_child("ProductionSectionContent", true, false)
	var queue_count := production_list.get_child_count() if production_list != null else 0
	print("CITY_PANEL_CONTENT_AUDIT basic_info=%s building_section=%s building_cards=%s production_section=%s production_list=%s production_queue=%d child_count=%d" % [
		is_instance_valid(basic_info), is_instance_valid(building_section),
		is_instance_valid(building_cards), is_instance_valid(production_section),
		is_instance_valid(production_list), queue_count, city_panel.get_child_count()
	])


func _print_city_panel_control_layout(tag: String, control: Control) -> void:
	if control == null or not is_instance_valid(control):
		print("CITY_PANEL_NODE tag=%s missing=true" % tag)
		return
	var parent: Node = control.get_parent()
	print("CITY_PANEL_NODE tag=%s path=%s parent=%s parent_class=%s visible=%s tree_visible=%s position=%s size=%s global_rect=%s custom_min=%s combined_min=%s flags=(%d,%d) anchors=(%.2f,%.2f,%.2f,%.2f) offsets=(%.1f,%.1f,%.1f,%.1f) clip=%s" % [
		tag, control.get_path(), parent.get_path() if parent != null else "none",
		parent.get_class() if parent != null else "none", control.visible, control.is_visible_in_tree(),
		control.position, control.size, control.get_global_rect(), control.custom_minimum_size,
		control.get_combined_minimum_size(), control.size_flags_horizontal, control.size_flags_vertical,
		control.anchor_left, control.anchor_top, control.anchor_right, control.anchor_bottom,
		control.offset_left, control.offset_top, control.offset_right, control.offset_bottom,
		control.clip_contents
	])


func _on_city_upgrade_pressed() -> void:
	if selected_city_key == "":
		return

	_show_city_upgrade_confirm(selected_city_key)


func _show_city_upgrade_confirm(city_key: String) -> void:
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return

	var city_data: Dictionary = city_value as Dictionary
	if not _city_player_can_operate(city_data):
		print("CITY_UPGRADE_DENIED city=%s authority=%s" % [city_key, _city_command_authority(city_data)])
		return

	var current_level: int = _city_level(city_data)
	var max_level: int = _city_max_level(city_data)
	if current_level >= max_level:
		if city_upgrade_button != null:
			city_upgrade_button.visible = false
		return

	if int(city_data.get("last_upgraded_turn", -1)) == turn_number:
		print("City already upgraded this turn.")
		_update_city_panel(city_data)
		return

	var target_level: int = current_level + 1
	var cost: Dictionary = _get_city_upgrade_cost(target_level)
	pending_city_upgrade_key = city_key
	if city_upgrade_confirm_title_label != null:
		city_upgrade_confirm_title_label.text = "\u5347\u7ea7\u57ce\u5e02"
	if city_upgrade_confirm_body_label != null:
		city_upgrade_confirm_body_label.text = _city_upgrade_confirm_text(current_level, target_level, cost)

	is_modal_open = true
	_hide_tile_tooltip_immediately()
	if city_upgrade_confirm_overlay != null:
		city_upgrade_confirm_overlay.visible = true
		city_upgrade_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_update_undo_button()


func _hide_city_upgrade_confirm() -> void:
	pending_city_upgrade_key = ""
	if city_upgrade_confirm_overlay != null:
		city_upgrade_confirm_overlay.visible = false
		city_upgrade_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_modal_open = false
	_update_undo_button()


func _on_city_upgrade_confirmed() -> void:
	if pending_city_upgrade_key == "":
		_hide_city_upgrade_confirm()
		return

	var city_key: String = pending_city_upgrade_key
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		_hide_city_upgrade_confirm()
		return

	var city_data: Dictionary = city_value as Dictionary
	if not _city_player_can_operate(city_data):
		_hide_city_upgrade_confirm()
		return

	var current_level: int = _city_level(city_data)
	var max_level: int = _city_max_level(city_data)
	if current_level >= max_level:
		_hide_city_upgrade_confirm()
		if city_key == selected_city_key:
			_update_city_panel(city_data)
		return

	if int(city_data.get("last_upgraded_turn", -1)) == turn_number:
		print("City already upgraded this turn.")
		_hide_city_upgrade_confirm()
		if city_key == selected_city_key:
			_update_city_panel(city_data)
		return

	var target_level: int = current_level + 1
	var cost: Dictionary = _get_city_upgrade_cost(target_level)
	if not _faction_has_resources("kingdom", cost):
		print("\u8d44\u6e90\u4e0d\u8db3\uff1a\u9700\u8981%s" % _resource_delta_inline(cost, true))
		if city_upgrade_confirm_body_label != null:
			city_upgrade_confirm_body_label.text = "%s\n\n\u8d44\u6e90\u4e0d\u8db3" % _city_upgrade_confirm_text(current_level, target_level, cost)
		return

	_spend_faction_resources("kingdom", cost)
	city_data["city_level"] = target_level
	city_data["last_upgraded_turn"] = turn_number
	city_lookup[city_key] = city_data
	_refresh_city_marker_defense(city_key, city_data)
	print("City upgraded: %s level=%d" % [String(city_data.get("name", "")), target_level])
	_update_gold_label()
	if city_key == selected_city_key:
		_update_city_panel(city_data)
	_hide_city_upgrade_confirm()


func _on_city_production_pressed(city_key: String, unit_id: String, queue_id: String = CITY_BASE_PRODUCTION_QUEUE_ID) -> void:
	print("[ProductionInput] pressed_received=true city=%s unit=%s queue=%s" % [city_key, unit_id, queue_id])
	var started := _start_city_production(city_key, unit_id, queue_id)
	print("[ProductionInput] result=%s city=%s unit=%s queue=%s" % ["started" if started else "rejected", city_key, unit_id, queue_id])
	# Rebuild after the pressed signal returns. Replacing the button tree from
	# inside its own callback caused intermittent dead controls and lost scroll.
	if city_key == selected_city_key:
		_request_selected_city_panel_refresh()


func _on_city_production_queue_selected(city_key: String, queue_id: String) -> void:
	selected_city_production_queue_id = queue_id
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) == TYPE_DICTIONARY:
		_update_city_panel(city_value as Dictionary)


func _on_city_production_category_selected(city_key: String, category: String) -> void:
	selected_city_production_category = category
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) == TYPE_DICTIONARY:
		_update_city_panel(city_value as Dictionary)


func _on_city_deploy_pending_pressed(city_key: String, queue_id: String = CITY_BASE_PRODUCTION_QUEUE_ID) -> void:
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) == TYPE_DICTIONARY:
		_try_deploy_pending_production_queue(city_key, city_value as Dictionary, queue_id)
		_update_city_panel(city_value as Dictionary)


func _on_building_upgrade_pressed(city_key: String, building_id: String) -> void:
	_hide_building_info_popup()
	_show_building_upgrade_confirm(city_key, building_id)


func _on_building_info_pressed(building_id: String, level: int, city_key: String) -> void:
	_show_building_info_popup(building_id, level, city_key)


func _show_building_info_popup(building_id: String, level: int, city_key: String) -> void:
	if level <= 0:
		return

	var building_data: Dictionary = _city_building_data_for_id(building_id)
	if building_data.is_empty():
		return

	var level_data: Dictionary = _city_building_level_data(building_id, level)
	if level_data.is_empty():
		return

	if building_info_title_label != null:
		building_info_title_label.text = String(building_data.get("name", building_id))
	if building_info_body_label != null:
		var body_text: String = _building_info_text_v2(building_data, level_data, level)
		var popup_city_data: Dictionary = {}
		var popup_city_value: Variant = city_lookup.get(city_key, {})
		if typeof(popup_city_value) == TYPE_DICTIONARY:
			popup_city_data = popup_city_value as Dictionary
		# Canonical city formatter below owns the complete popup. Keep the legacy wall block unreachable for compatibility with old runtime snapshots.
		if false and building_id == "wall":
			var wall_hp: int = 0
			var wall_max_hp: int = 0
			var city_value: Variant = city_lookup.get(city_key, {})
			if typeof(city_value) == TYPE_DICTIONARY:
				var city_data: Dictionary = city_value as Dictionary
				wall_hp = int(city_data.get("wall_hp", 0))
				wall_max_hp = int(city_data.get("wall_max_hp", _get_wall_max_hp_for_level(level)))
			else:
				wall_max_hp = _get_wall_max_hp_for_level(level)

			var attack: int = int(level_data.get("attack", 0))
			var damage_type: String = String(level_data.get("damage_type", ""))
			var repair_cost: Dictionary = _normalized_resource_dict(level_data.get("repair_cost", {}), 0)
			var repair_cost_text: String = _resource_amount_summary(repair_cost, true)
			var repair_turns: int = int(level_data.get("repair_turns", 0))

			var damage_type_display: String = "物理" if damage_type == "physical" else damage_type

			body_text = "%s\n\n%s\n%s\n\n%s\n%s\n\n%s\n%d / %d\n\n%s\n%d\n\n%s\n%s" % [
				"\u7b49\u7ea7\uff1a%s" % _building_level_to_roman(level),
				"\u6536\u76ca\uff1a",
				"\u65e0",
				"\u7ef4\u62a4\u8d39\uff1a",
				_resource_maintenance_multiline(_building_income(level_data)),
				"\u57ce\u5899\u751f\u547d\uff1a",
				wall_hp, wall_max_hp,
				"\u653b\u51fb\u529b\uff1a",
				attack,
				"\u4f24\u5bb3\u7c7b\u578b\uff1a",
				damage_type_display
			]

			if repair_cost_text != "\u65e0" and repair_turns > 0:
				body_text += "\n\n%s\n%s %d\u56de\u5408" % [
					"\u4fee\u590d\uff1a",
					repair_cost_text,
					repair_turns
				]
		body_text = _city_building_info_text(building_data, level_data, level, popup_city_data)
		building_info_body_label.text = body_text
	if building_info_overlay != null:
		building_info_overlay.visible = true
		building_info_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	is_modal_open = true
	_hide_tile_tooltip_immediately()
	_update_undo_button()


func _hide_building_info_popup() -> void:
	if building_info_overlay != null:
		building_info_overlay.visible = false
		building_info_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_modal_open = false
	_update_undo_button()


func _show_building_upgrade_confirm(city_key: String, building_id: String) -> void:
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return

	var city_data: Dictionary = city_value as Dictionary
	if String(city_data.get("owner", "neutral")) != "kingdom":
		return

	var buildings: Dictionary = _city_buildings_data(city_data)
	var current_level: int = int(buildings.get(building_id, 0))
	var building_data: Dictionary = _city_building_data_for_id(building_id)
	var block_reason: String = _building_upgrade_block_reason(city_data, building_data, current_level)
	if block_reason != "":
		print("Building upgrade blocked: %s" % block_reason)
		return

	var next_level: int = current_level + 1
	var level_data: Dictionary = _city_building_level_data(building_id, next_level)
	var cost: Dictionary = _building_cost(level_data)
	pending_upgrade_city_key = city_key
	pending_upgrade_building_id = building_id
	if building_confirm_error_label != null:
		building_confirm_error_label.text = ""
		building_confirm_error_label.visible = false

	if building_confirm_title_label != null:
		building_confirm_title_label.text = "升级建筑"
	if building_confirm_body_label != null:
		building_confirm_body_label.text = _building_upgrade_confirm_text(building_data, current_level, next_level, cost)

	is_modal_open = true
	_hide_tile_tooltip_immediately()
	if building_confirm_overlay != null:
		building_confirm_overlay.visible = true
		building_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_update_undo_button()


func _hide_building_upgrade_confirm() -> void:
	pending_upgrade_city_key = ""
	pending_upgrade_building_id = ""
	if building_confirm_error_label != null:
		building_confirm_error_label.text = ""
		building_confirm_error_label.visible = false
	if building_confirm_overlay != null:
		building_confirm_overlay.visible = false
		building_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	is_modal_open = false
	_update_undo_button()


func _on_building_upgrade_confirmed() -> void:
	var city_key: String = pending_upgrade_city_key
	var building_id: String = pending_upgrade_building_id
	if city_key == "" or building_id == "":
		_hide_building_upgrade_confirm()
		return

	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		_hide_building_upgrade_confirm()
		return

	var city_data: Dictionary = city_value as Dictionary
	if String(city_data.get("owner", "neutral")) != "kingdom":
		_hide_building_upgrade_confirm()
		return

	_apply_city_building_defaults(city_data)
	var buildings: Dictionary = _city_buildings_data(city_data)
	var current_level: int = int(buildings.get(building_id, 0))
	var building_data: Dictionary = _city_building_data_for_id(building_id)
	var block_reason: String = _building_upgrade_block_reason(city_data, building_data, current_level)
	if block_reason != "":
		print("Building upgrade blocked: %s" % block_reason)
		_hide_building_upgrade_confirm()
		return

	var next_level: int = current_level + 1
	var level_data: Dictionary = _city_building_level_data(building_id, next_level)
	var cost: Dictionary = _building_cost(level_data)
	if not _faction_has_resources("kingdom", cost):
		print("Not enough resources for building upgrade.")
		if building_confirm_error_label != null:
			building_confirm_error_label.text = "\u8d44\u6e90\u4e0d\u8db3"
			building_confirm_error_label.visible = true
		return

	var old_wall_level: int = _city_wall_level(city_data)
	var old_wall_hp: int = int(city_data.get("wall_hp", 0))
	var old_wall_max_hp: int = int(city_data.get("wall_max_hp", 0))

	_spend_faction_resources("kingdom", cost)

	if building_id == "wall":
		# 城墙使用施工系统
		var target_level: int = next_level
		var turns: int = WALL_CONSTRUCTION_TURNS_BY_TARGET_LEVEL.get(target_level, 1)
		city_data["wall_construction_target_level"] = target_level
		city_data["wall_construction_turns_total"] = turns
		city_data["wall_construction_turns_remaining"] = turns
		city_data["wall_construction_last_progress_owner_turn"] = turn_number
		print("WALL_CONSTRUCTION_STARTED city_id=%s active_level=%d target_level=%d turns=%d" % [
			String(city_data.get("id", "")),
			old_wall_level, target_level, turns
		])
	else:
		# Encoding-damaged comment removed.
		buildings[building_id] = next_level
		city_data["buildings"] = buildings
		_update_gold_label()
		_update_housing_label()
		if city_key == selected_city_key:
			_update_city_panel(city_data)
		_refresh_city_marker_defense(city_key, city_data)
		print("Building upgraded: %s %s level=%d" % [
			String(city_data.get("name", "")),
			String(building_data.get("name", building_id)),
			next_level
		])

	_hide_building_upgrade_confirm()
	# Encoding-damaged comment removed.
	if building_id == "wall":
		_update_gold_label()
		if city_key == selected_city_key:
			_update_city_panel(city_data)
		_refresh_city_marker_defense(city_key, city_data)


func _sync_city_wall_state(city_data: Dictionary, changed_building_id: String, old_wall_level: int, old_wall_hp: int, old_wall_max_hp: int) -> void:
	var new_wall_level: int = _city_wall_level(city_data)

	if changed_building_id == "wall":
		# Encoding-damaged comment removed.
		var new_wall_max_hp: int = _get_wall_max_hp_for_level(new_wall_level)

		if old_wall_level <= 0 and new_wall_level > 0:
			# Encoding-damaged comment removed.
			city_data["wall_max_hp"] = new_wall_max_hp
			city_data["wall_hp"] = new_wall_max_hp
			print("WALL_CREATED city_id=%s level=%d hp=%d max_hp=%d" % [
				String(city_data.get("id", "")), new_wall_level, new_wall_max_hp, new_wall_max_hp
			])
		else:
			# Encoding-damaged comment removed.
			var preserved_hp: int = clampi(old_wall_hp, 0, new_wall_max_hp)
			city_data["wall_max_hp"] = new_wall_max_hp
			city_data["wall_hp"] = preserved_hp
			print("WALL_UPGRADE_STATE city_id=%s old_level=%d new_level=%d old_hp=%d old_max=%d new_hp=%d new_max=%d" % [
				String(city_data.get("id", "")),
				old_wall_level, new_wall_level,
				old_wall_hp, old_wall_max_hp,
				preserved_hp, new_wall_max_hp
			])
	else:
		# 非城墙设施升级：调用默认同步以处理字段初始化
		_apply_city_wall_defaults(city_data)

	# 刷新视觉输出
	var final_wall_level: int = _city_wall_level(city_data)
	var final_wall_hp: int = int(city_data.get("wall_hp", 0))
	var final_wall_max_hp: int = int(city_data.get("wall_max_hp", 0))
	var wall_visible: bool = final_wall_level > 0
	print("WALL_VISUAL_REFRESH city_id=%s level=%d hp=%d max_hp=%d visible=%s" % [
		String(city_data.get("id", "")), final_wall_level, final_wall_hp, final_wall_max_hp, str(wall_visible)
	])


func _get_wall_construction_remaining_turns(city_data: Dictionary) -> int:
	# 返回施工剩余回合数，0 表示无施工或无墙
	if not city_data.has("wall_construction_target_level"):
		return 0
	var target_level: int = int(city_data.get("wall_construction_target_level", 0))
	if target_level <= 0:
		return 0
	var remaining: int = int(city_data.get("wall_construction_turns_remaining", 0))
	return maxi(remaining, 0)


func _get_wall_construction_target_level(city_data: Dictionary) -> int:
	if not city_data.has("wall_construction_target_level"):
		return 0
	return int(city_data.get("wall_construction_target_level", 0))


func _process_wall_construction_for_faction(faction: String) -> void:
	for key_value: Variant in city_lookup.keys():
		var city_key: String = String(key_value)
		var city_value: Variant = city_lookup.get(city_key, {})
		if typeof(city_value) != TYPE_DICTIONARY:
			continue
		var city_data: Dictionary = city_value as Dictionary
		var owner: String = String(city_data.get("owner", "neutral"))
		if owner != faction:
			continue

		var remaining: int = _get_wall_construction_remaining_turns(city_data)
		if remaining <= 0:
			continue

		# Encoding-damaged comment removed.
		var last_progress_turn: int = int(city_data.get("wall_construction_last_progress_owner_turn", 0))
		if last_progress_turn == turn_number:
			continue

		# 鎺ㄨ繘鏂藉伐
		var new_remaining: int = remaining - 1
		city_data["wall_construction_turns_remaining"] = new_remaining
		city_data["wall_construction_last_progress_owner_turn"] = turn_number

		var active_level: int = _city_wall_level(city_data)
		var target_level: int = _get_wall_construction_target_level(city_data)

		print("WALL_CONSTRUCTION_PROGRESS city_id=%s owner=%s active_level=%d target_level=%d remaining_before=%d remaining_after=%d owner_turn=%d" % [
			String(city_data.get("id", "")), owner,
			active_level, target_level,
			remaining, new_remaining,
			turn_number
		])

		if new_remaining <= 0:
			_complete_wall_construction(city_key, city_data, target_level, active_level)

		# 鍒锋柊UI
		if city_key == selected_city_key:
			_update_city_panel(city_data)
		_refresh_city_marker_defense(city_key, city_data)


func _complete_wall_construction(city_key: String, city_data: Dictionary, target_level: int, old_active_level: int) -> void:
	var old_hp: int = int(city_data.get("wall_hp", 0))
	var old_max_hp: int = int(city_data.get("wall_max_hp", 0))

	# 鏇存柊鐢熸晥绛夌骇
	var buildings: Dictionary = _city_buildings_data(city_data)
	buildings["wall"] = target_level
	city_data["buildings"] = buildings

	var new_max_hp: int = _get_wall_max_hp_for_level(target_level)
	var hp_added: int = maxi(new_max_hp - old_max_hp, 0)
	var new_hp: int = clampi(old_hp + hp_added, 1, new_max_hp)

	city_data["wall_max_hp"] = new_max_hp
	city_data["wall_hp"] = new_hp

	# 清理施工字段
	city_data.erase("wall_construction_target_level")
	city_data.erase("wall_construction_turns_total")
	city_data.erase("wall_construction_turns_remaining")
	city_data.erase("wall_construction_last_progress_owner_turn")

	print("WALL_CONSTRUCTION_COMPLETED city_id=%s old_level=%d new_level=%d old_hp=%d old_max=%d hp_added=%d new_hp=%d new_max=%d" % [
		String(city_data.get("id", "")),
		old_active_level, target_level,
		old_hp, old_max_hp,
		hp_added, new_hp, new_max_hp
	])


func _building_level_display(level: int) -> String:
	if level <= 0:
		return "未建"
	return _building_level_to_roman(level)


func _building_upgrade_confirm_text(building_data: Dictionary, current_level: int, next_level: int, cost: Dictionary) -> String:
	var level_text: String = "\u7b49\u7ea7\uff1a%s" % _building_level_display(next_level)
	if current_level > 0:
		level_text = "\u7b49\u7ea7\uff1a%s \u2192 %s" % [
			_building_level_display(current_level),
			_building_level_display(next_level)
		]

	return "%s\n\n%s\n\n%s\n%s" % [
		String(building_data.get("name", "")),
		level_text,
		"\u6240\u9700\u8d44\u6e90\uff1a",
		_building_upgrade_cost_summary(cost)
	]


func _building_upgrade_cost_summary(cost: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(cost.get(resource_key, 0))
		if amount > 0:
			parts.append("%d%s" % [amount, _resource_short_display_name(resource_key)])
	if parts.is_empty():
		return "\u65e0"
	return " ".join(parts)


func _apply_city_level_defaults(city_data: Dictionary) -> void:
	if not city_data.has("city_type"):
		city_data["city_type"] = _infer_city_type(city_data)
	if not city_data.has("max_city_level"):
		city_data["max_city_level"] = _city_type_max_level(String(city_data.get("city_type", "")))

	var max_level: int = _city_max_level(city_data)
	var level: int = int(city_data.get("city_level", 1))
	city_data["city_level"] = clampi(level, 1, max_level)


func _infer_city_type(city_data: Dictionary) -> String:
	if bool(city_data.get("is_capital", false)):
		return "kingdom_capital"

	var id_text: String = String(city_data.get("id", "")).to_lower()
	var name_text: String = String(city_data.get("name", ""))
	var owner: String = String(city_data.get("owner", "neutral"))
	if id_text.find("neutral") >= 0 or name_text.find("中立") >= 0 or owner == "neutral":
		return "neutral_town"
	if id_text.find("clan") >= 0 or name_text.find("氏族") >= 0 or name_text.find("蛮族") >= 0 or owner == "clan":
		return "clan_stronghold"
	return "neutral_town"


func _city_type_max_level(city_type: String) -> int:
	match city_type:
		"kingdom_capital":
			return 6
		"neutral_town":
			return 3
		"clan_stronghold":
			return 4
		_:
			return 3


func _city_max_level(city_data: Dictionary) -> int:
	if city_data.has("max_city_level"):
		return clampi(int(city_data.get("max_city_level", 1)), 1, 6)
	return _city_type_max_level(String(city_data.get("city_type", _infer_city_type(city_data))))


func _city_level(city_data: Dictionary) -> int:
	return clampi(int(city_data.get("city_level", 1)), 1, _city_max_level(city_data))


func _get_city_upgrade_cost(target_level: int) -> Dictionary:
	match target_level:
		2:
			return {"gold": 75, "iron": 10}
		3:
			return {"gold": 120, "iron": 20}
		4:
			return {"gold": 250, "iron": 45}
		5:
			return {"gold": 400, "iron": 60}
		6:
			return {"gold": 550, "iron": 80}
		_:
			return {}


func _city_upgrade_confirm_text(current_level: int, target_level: int, cost: Dictionary) -> String:
	return "\u7b49\u7ea7\uff1a%s \u2192 %s\n\n\u6240\u9700\u8d44\u6e90\uff1a\n%s" % [
		_to_roman_level(current_level),
		_to_roman_level(target_level),
		_city_upgrade_cost_summary(cost)
	]


func _city_upgrade_cost_summary(cost: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	var gold_cost: int = int(cost.get("gold", 0))
	var iron_cost: int = int(cost.get("iron", 0))
	if gold_cost > 0:
		parts.append("%d\u91d1" % gold_cost)
	if iron_cost > 0:
		parts.append("%d\u94c1" % iron_cost)
	if parts.is_empty():
		return "\u65e0"
	return " ".join(parts)


func _city_level_rule(level: int) -> Dictionary:
	var rule_value: Variant = CITY_LEVEL_RULES.get(clampi(level, 1, 6), {})
	if typeof(rule_value) == TYPE_DICTIONARY:
		return rule_value as Dictionary
	return {"inner_building_slots": 1, "inner_building_max_level": 1}


func _city_inner_building_slots(city_data: Dictionary) -> int:
	var rule: Dictionary = _city_level_rule(_city_level(city_data))
	return int(rule.get("inner_building_slots", 1)) + _active_townships_for_city(city_data).size() * 2


func _city_inner_building_max_level(city_data: Dictionary) -> int:
	var rule: Dictionary = _city_level_rule(_city_level(city_data))
	return int(rule.get("inner_building_max_level", 1))


func _city_built_inner_building_count(city_data: Dictionary) -> int:
	var count: int = 0
	var buildings: Dictionary = _city_buildings_data(city_data)
	for building_id_value: Variant in buildings.keys():
		var building_id: String = String(building_id_value)
		if int(buildings.get(building_id, 0)) > 0:
			count += 1
	return count


func _city_wall_level(city_data: Dictionary) -> int:
	var buildings: Dictionary = _city_buildings_data(city_data)
	return int(buildings.get("wall", 0))


func _city_effective_building_max_level(city_data: Dictionary, building_data: Dictionary) -> int:
	var building_own_max_level: int = int(building_data.get("max_level", 3))
	return mini(building_own_max_level, _city_inner_building_max_level(city_data))


func _building_upgrade_block_reason(city_data: Dictionary, building_data: Dictionary, current_level: int) -> String:
	var building_own_max_level: int = int(building_data.get("max_level", 3))
	var effective_max_level: int = _city_effective_building_max_level(city_data, building_data)
	if current_level >= building_own_max_level:
		return "满级"
	if current_level >= effective_max_level:
		return "受限"
	if current_level <= 0 and _city_built_inner_building_count(city_data) >= _city_inner_building_slots(city_data):
		return "槽满"
	# Encoding-damaged comment removed.
	if str(building_data.get("id", "")) == "wall" and city_data.has("wall_construction_target_level"):
		return "\u65bd\u5de5\u4e2d"
	return ""


func _start_city_production(city_key: String, unit_id: String, queue_id: String = CITY_BASE_PRODUCTION_QUEUE_ID) -> bool:
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		print("[ProductionInput] validation=reject reason=city_missing city=%s unit=%s" % [city_key, unit_id])
		return false

	var city_data: Dictionary = city_value as Dictionary
	var owner: String = String(city_data.get("owner", "neutral"))
	if not _city_player_can_operate(city_data) and current_phase == "Player Turn":
		print("[ProductionInput] validation=reject reason=authority city=%s unit=%s authority=%s" % [city_key, unit_id, _city_command_authority(city_data)])
		return false
	print("[ProductionInput] attempt city=%s unit=%s queue=%s owner=%s phase=%s command_lock=%s inspection_lock=%s province_id=%s" % [
		city_key, unit_id, queue_id, owner, current_phase, str(command_input_locked),
		str(inspection_input_locked), _city_province_id(city_data)
	])
	if not _available_production_units(owner).has(unit_id):
		print("[ProductionInput] validation=reject reason=%s city=%s unit=%s" % [ProductionRuleService.UNIT_NOT_PRODUCIBLE, city_key, unit_id])
		return false
	var queues: Dictionary = _ensure_city_unit_production_queues(city_key, city_data)
	var queue_value: Variant = queues.get(queue_id, {})
	if typeof(queue_value) != TYPE_DICTIONARY:
		print("[ProductionInput] validation=reject reason=queue_missing city=%s unit=%s queue=%s" % [city_key, unit_id, queue_id])
		return false
	var queue: Dictionary = queue_value as Dictionary
	if not _queue_allows_unit(city_data, queue, unit_id):
		print("[ProductionInput] validation=reject reason=%s city=%s unit=%s queue=%s" % [ProductionRuleService.FACILITY_MISSING, city_key, unit_id, queue_id])
		return false

	var unit_data: Dictionary = _unit_data_for_id(unit_id)
	var validation: Dictionary = ProductionRuleService.validate(
		unit_data,
		_production_city_view(city_data),
		_production_rule_state(city_data, queue, queues, owner)
	)
	if not bool(validation.get("ok", false)):
		print("[ProductionInput] validation=reject reason=%s city=%s unit=%s queue=%s detail=%s" % [
			String(validation.get("reason", "UNKNOWN")),
			city_key, unit_id, queue_id,
			ProductionRuleService.failure_text(validation)
		])
		return false

	var cost: Dictionary = _unit_cost(unit_data)
	_spend_faction_resources(owner, cost)
	queue["current_unit_type"] = unit_id
	queue["remaining_turns"] = int(unit_data.get("production_turns", 1))
	queue["completed_pending_deploy"] = false
	queues[queue_id] = queue
	city_data["unit_production_queues"] = queues
	_sync_legacy_city_production_fields(city_data)
	_update_gold_label()
	print("City production started: %s queue=%s -> %s" % [String(city_data.get("name", "")), queue_id, String(unit_data.get("name", unit_id))])
	return true


func _available_production_units(owner: String) -> Array[String]:
	var result: Array[String] = []
	var faction_group: String = "ally" if owner == "kingdom" else ("enemy" if owner == "clan" else owner)
	for unit_id_value: Variant in unit_config.keys():
		var unit_id: String = String(unit_id_value)
		var unit_data: Dictionary = _unit_data_for_id(unit_id)
		if bool(unit_data.get("producible", false)) and String(unit_data.get("faction_group", "")) == faction_group:
			result.append(unit_id)
	result.sort_custom(func(a: String, b: String) -> bool:
		var a_data: Dictionary = _unit_data_for_id(a)
		var b_data: Dictionary = _unit_data_for_id(b)
		var a_level: int = int(a_data.get("minimum_city_level", 1))
		var b_level: int = int(b_data.get("minimum_city_level", 1))
		if a_level != b_level:
			return a_level < b_level
		return String(a_data.get("display_name", a)) < String(b_data.get("display_name", b))
	)
	return result


func _production_city_view(city_data: Dictionary) -> Dictionary:
	return {
		"city_level": _city_level(city_data),
		"city_id": String(city_data.get("id", "")),
		"owner": String(city_data.get("owner", "neutral")),
	}


func _production_rule_state(city_data: Dictionary, queue: Dictionary, queues: Dictionary, owner: String) -> Dictionary:
	var facilities: Dictionary = {"city": true}
	var disabled_facilities: Dictionary = {}
	if _city_has_adjacent_real_water(city_data):
		# Existing navy units use the city's legal coastal water access. This is
		# not a port building and does not unlock a new building type.
		facilities["port"] = true
	var inner_buildings: Dictionary = _city_buildings_data(city_data)
	for facility: String in ["barracks", "stable", "workshop", "magic_academy"]:
		if int(inner_buildings.get(facility, 0)) > 0:
			facilities[facility] = true
			if facility == "stable":
				facilities["province_stable"] = true

	var province_id: String = _city_province_id(city_data)
	for tile_key: String in province_building_by_tile_key.keys():
		var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
		if typeof(building_value) != TYPE_DICTIONARY:
			continue
		var building: Dictionary = building_value as Dictionary
		if String(building.get("province_id", "")) != province_id:
			continue
		var building_type: String = String(building.get("building_type", ""))
		var facility: String = building_type
		if building_type == "province_stable":
			facility = "province_stable"
		if building_type in PROVINCE_TOWNSHIP_BUILDING_TYPES:
			facilities["township"] = true
			if not _is_township_effective(building):
				disabled_facilities["township"] = true
		elif building_type in PRODUCTION_PROVINCE_BUILDING_TYPES:
			facilities[facility] = true
			if building_type == "barracks":
				facilities["province_barracks"] = true
			var operational: Dictionary = _get_province_building_operational_state(province_id, tile_key, building_type)
			if int(building.get("level", 1)) < 1 or not bool(operational.get("active", false)):
				disabled_facilities[facility] = true
				if building_type == "barracks":
					disabled_facilities["province_barracks"] = true

	var source_facility: String = String(queue.get("source_building_type", ""))
	if source_facility != "":
		facilities[source_facility] = true
		if source_facility == "stable":
			facilities["province_stable"] = true
		if String(queue.get("blocked_reason", "")) != "":
			disabled_facilities[source_facility] = true

	var slots_used: int = 0
	if String(queue.get("current_unit_type", "")) != "" or bool(queue.get("completed_pending_deploy", false)):
		slots_used = 1
	var capacity_remaining: int = maxi(0, _city_land_unit_capacity(city_data, queues) - _city_used_land_unit_capacity(queues))
	var production_slots_total: int = 1
	var slot_field_by_role: Dictionary = {
		"infantry": "infantry_production_slot_bonus",
		"cavalry": "cavalry_production_slot_bonus",
		"ranged": "ranged_production_slot_bonus",
	}
	var queue_role: String = String(queue.get("allowed_unit_role", ""))
	var slot_field: String = String(slot_field_by_role.get(queue_role, ""))
	if slot_field != "":
		var source_type: String = String(queue.get("source_building_type", ""))
		var source_level: int = 1
		if source_type != "":
			var source_value: Variant = province_building_by_tile_key.get(String(queue.get("source_tile_key", "")), {})
			if typeof(source_value) == TYPE_DICTIONARY:
				source_level = int((source_value as Dictionary).get("level", 1))
		production_slots_total += maxi(0, int(_building_level_data(source_type, source_level).get(slot_field, 0)))
	var display_slots_available: int = mini(production_slots_total, capacity_remaining) if capacity_remaining > 0 else 0
	return {
		"faction_group": "ally" if owner == "kingdom" else ("enemy" if owner == "clan" else owner),
		"facilities": facilities,
		"disabled_facilities": disabled_facilities,
		# City production uses the selected city's own housing allowance.  The
		# global faction pool also contains deployed units from the large test map,
		# which otherwise blocks the city's base melee slot incorrectly.
		"housing_available": maxi(get_available_housing(_city_controller(city_data)), _city_provided_housing(city_data)),
		"production_slots_used": slots_used,
		"production_slots_total": production_slots_total,
		"display_slots_available": display_slots_available,
		"storage_slots_available": maxi(0, capacity_remaining - display_slots_available),
		"production_category": queue_role,
		"resources": _resources_for_faction(owner).duplicate(true),
	}


func _city_unit_production_block_reason(city_data: Dictionary, unit_id: String) -> String:
	var unit_data: Dictionary = _unit_data_for_id(unit_id)
	var unit_class: String = String(unit_data.get("class", ""))
	var base_queue: Dictionary = _new_unit_production_queue(CITY_BASE_PRODUCTION_QUEUE_ID, "city", "", "", "any")
	if _queue_allows_unit(city_data, base_queue, unit_id):
		return ""
	return "\u9700\u8981\u57ce\u5185\u9a6c\u573a" if unit_class == "cavalry" else "\u9700\u8981\u5bf9\u5e94\u57ce\u5185\u8bbe\u65bd"


func _city_has_operational_province_building(city_data: Dictionary, building_type: String) -> bool:
	return not _city_operational_province_building_level_data(city_data, building_type).is_empty()


func _city_operational_province_building_level_data(city_data: Dictionary, building_type: String) -> Dictionary:
	var province_id: String = String(city_data.get("_province_id", ""))
	if province_id == "" and province_manager != null:
		var city_id: String = String(city_data.get("id", ""))
		var managed_city: Dictionary = province_manager.get_city_by_id(city_id)
		province_id = String(managed_city.get("_province_id", ""))
	if province_id == "":
		return {}
	for tile_key: String in province_building_by_tile_key.keys():
		var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
		if typeof(building_value) != TYPE_DICTIONARY:
			continue
		var building_data: Dictionary = building_value as Dictionary
		if String(building_data.get("province_id", "")) != province_id or String(building_data.get("building_type", "")) != building_type:
			continue
		var state: Dictionary = _get_province_building_operational_state(province_id, tile_key, building_type)
		if bool(state.get("active", false)):
			return _province_building_level_data(building_type, int(building_data.get("level", 1)))
	return {}


func _unit_data_for_id(unit_id: String) -> Dictionary:
	var unit_value: Variant = unit_config.get(unit_id, {})
	if typeof(unit_value) == TYPE_DICTIONARY:
		return unit_value as Dictionary
	return {}


func _unit_name_for_id(unit_id: String) -> String:
	var unit_data: Dictionary = _unit_data_for_id(unit_id)
	return String(unit_data.get("name", unit_id))


func _validate_building_catalog() -> void:
	var seen_scopes: Dictionary = {}
	for building_id_value: Variant in building_config.keys():
		var building_id := String(building_id_value)
		var value: Variant = building_config.get(building_id)
		if typeof(value) != TYPE_DICTIONARY:
			push_error("BUILDING_CATALOG_INVALID id=%s reason=definition_not_object" % building_id)
			continue
		var data := value as Dictionary
		var declared_id := String(data.get("id", building_id))
		var scope := String(data.get("scope", data.get("building_scope", ""))).to_upper()
		if declared_id != building_id:
			push_error("BUILDING_CATALOG_INVALID id=%s declared_id=%s" % [building_id, declared_id])
		if scope.is_empty():
			push_error("BUILDING_CATALOG_INVALID id=%s reason=missing_scope" % building_id)
		if seen_scopes.has(building_id) and String(seen_scopes[building_id]) != scope:
			push_error("BUILDING_CATALOG_SCOPE_COLLISION id=%s scopes=%s,%s" % [building_id, seen_scopes[building_id], scope])
		seen_scopes[building_id] = scope
	for city_id: String in CITY_BUILDING_TYPES:
		var city_data := building_config.get(city_id, {}) as Dictionary
		if String(city_data.get("scope", "")).to_upper() != "CITY":
			push_error("BUILDING_CATALOG_CITY_SCOPE_ERROR id=%s" % city_id)
			continue
		var max_level: int = int(city_data.get("max_level", 0))
		var levels_value: Variant = city_data.get("levels", {})
		if max_level <= 0 or typeof(levels_value) != TYPE_DICTIONARY:
			push_error("BUILDING_CATALOG_CITY_LEVELS_ERROR id=%s" % city_id)
			continue
		var levels: Dictionary = levels_value as Dictionary
		for level in range(1, max_level + 1):
			var level_value: Variant = levels.get("%d" % level, null)
			if typeof(level_value) != TYPE_DICTIONARY:
				push_error("BUILDING_CATALOG_CITY_LEVEL_MISSING id=%s level=%d" % [city_id, level])
				continue
			var level_data: Dictionary = level_value as Dictionary
			if typeof(level_data.get("cost", null)) != TYPE_DICTIONARY:
				push_error("BUILDING_CATALOG_CITY_COST_MISSING id=%s level=%d" % [city_id, level])
			if typeof(level_data.get("income", null)) != TYPE_DICTIONARY:
				push_error("BUILDING_CATALOG_CITY_YIELD_MISSING id=%s level=%d" % [city_id, level])
			if typeof(level_data.get("maintenance", null)) != TYPE_DICTIONARY:
				push_error("BUILDING_CATALOG_CITY_MAINTENANCE_MISSING id=%s level=%d" % [city_id, level])
	for province_id: String in PROVINCE_BUILDING_CATALOG_TYPES:
		var province_data := building_config.get(province_id, {}) as Dictionary
		if String(province_data.get("scope", "")).to_upper() not in ["PROVINCE", "TOWN", "DEFENSE"]:
			push_error("BUILDING_CATALOG_PROVINCE_SCOPE_ERROR id=%s" % province_id)
	print("BUILDING_CATALOG_VALIDATED city_ids=%s province_ids=%s" % [str(CITY_BUILDING_TYPES), str(PROVINCE_BUILDING_CATALOG_TYPES)])


func _building_data_for_id(building_id: String) -> Dictionary:
	var building_value: Variant = building_config.get(building_id, {})
	if typeof(building_value) == TYPE_DICTIONARY:
		var building_data: Dictionary = building_value as Dictionary
		if not building_data.is_empty():
			return building_data
	return {}


func _city_building_data_for_id(building_id: String) -> Dictionary:
	if building_id not in CITY_BUILDING_TYPES:
		push_warning("CITY_BUILDING_SCOPE_REJECTED id=%s" % building_id)
		return {}
	var data: Dictionary = _building_data_for_id(building_id)
	if String(data.get("scope", "")).to_upper() != "CITY":
		push_error("CITY_BUILDING_SCOPE_ERROR id=%s" % building_id)
		return {}
	return data


func _province_building_data_for_id(building_id: String) -> Dictionary:
	if building_id not in PROVINCE_BUILDING_CATALOG_TYPES:
		push_warning("PROVINCE_BUILDING_SCOPE_REJECTED id=%s" % building_id)
		return {}
	var data: Dictionary = _building_data_for_id(building_id)
	if String(data.get("scope", "")).to_upper() not in ["PROVINCE", "TOWN", "DEFENSE"]:
		push_error("PROVINCE_BUILDING_SCOPE_ERROR id=%s" % building_id)
		return {}
	return data


func _province_building_display_name(building_type: String) -> String:
	match building_type:
		"province_marketplace":
			return "市集"
		"farm":
			return "农田"
		"pasture":
			return "牧场"
		"iron_mine":
			return "铁矿山"
		"academy":
			return "学院"
		"crystal_mine":
			return "魔石矿山"
		"saltpeter_mine":
			return "硝石矿山"

	var bdata: Dictionary = _province_building_data_for_id(building_type)
	var name: String = String(bdata.get("name", ""))
	if not name.is_empty():
		return name
	return building_type


func _building_level_data(building_id: String, level: int) -> Dictionary:
	var building_data: Dictionary = _building_data_for_id(building_id)
	var levels_value: Variant = building_data.get("levels", {})
	if typeof(levels_value) != TYPE_DICTIONARY:
		return {}

	var levels: Dictionary = levels_value as Dictionary
	var level_value: Variant = levels.get("%d" % level, {})
	if typeof(level_value) == TYPE_DICTIONARY:
		return level_value as Dictionary
	return {}


func _city_building_level_data(building_id: String, level: int) -> Dictionary:
	var building_data: Dictionary = _city_building_data_for_id(building_id)
	if building_data.is_empty():
		return {}
	return _building_level_data_from_definition(building_data, level)


func _province_building_level_data(building_id: String, level: int) -> Dictionary:
	var building_data: Dictionary = _province_building_data_for_id(building_id)
	if building_data.is_empty():
		return {}
	return _building_level_data_from_definition(building_data, level)


func _building_level_data_from_definition(building_data: Dictionary, level: int) -> Dictionary:
	var levels_value: Variant = building_data.get("levels", {})
	if typeof(levels_value) != TYPE_DICTIONARY:
		return {}
	var levels: Dictionary = levels_value as Dictionary
	var level_value: Variant = levels.get("%d" % level, {})
	return level_value as Dictionary if typeof(level_value) == TYPE_DICTIONARY else {}


func _building_cost(level_data: Dictionary) -> Dictionary:
	return _normalized_resource_dict(level_data.get("cost", {}), 0)


func _building_income(level_data: Dictionary) -> Dictionary:
	return _normalized_resource_dict(level_data.get("income", {}), 0)


func _building_effect_text(level_data: Dictionary) -> String:
	var effect_text: String = String(level_data.get("effect_text", ""))
	var income: Dictionary = _building_income(level_data)
	var income_text: String = _resource_delta_multiline(income)
	if income_text != "\u65e0":
		if effect_text != "":
			return "%s\n%s" % [effect_text, income_text]
		return income_text
	if effect_text != "":
		return effect_text
	return "\u65e0"


func _building_info_text(level_data: Dictionary, level: int) -> String:
	var income: Dictionary = _building_income(level_data)
	# Build benefit lines: positive income + housing bonus
	var benefit_lines: PackedStringArray = PackedStringArray()
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(income.get(resource_key, 0))
		if amount > 0:
			benefit_lines.append(_resource_signed_text(resource_key, amount, false))
	# Include housing bonus if present in level_data
	var housing_bonus: int = int(level_data.get("housing_bonus", 0))
	if housing_bonus > 0:
		benefit_lines.append("\u4f4f\u623f +%d" % housing_bonus)
	var benefit_text: String = "\u65e0" if benefit_lines.is_empty() else "\n".join(benefit_lines)
	return "%s\n\n%s\n%s\n\n%s\n%s" % [
		"\u7b49\u7ea7\uff1a%s" % _building_level_to_roman(level),
		"\u6536\u76ca\uff1a",
		benefit_text,
		"\u7ef4\u62a4\u8d39\uff1a",
		_resource_maintenance_multiline(income)
	]


func _building_info_text_v2(building_data: Dictionary, level_data: Dictionary, level: int) -> String:
	return _city_building_info_text(building_data, level_data, level)


func _city_building_info_text(building_data: Dictionary, level_data: Dictionary, level: int, city_data: Dictionary = {}) -> String:
	var benefit_lines: PackedStringArray = PackedStringArray()
	var income: Dictionary = _building_income(level_data)
	var yield_text: String = _resource_income_multiline(income)
	if yield_text != "\u65e0":
		benefit_lines.append(yield_text)

	var housing_bonus: int = int(level_data.get("housing_bonus", 0))
	if housing_bonus != 0:
		benefit_lines.append("\u4f4f\u623f %+d" % housing_bonus)

	var effect_text: String = String(level_data.get("effect_text", ""))
	if not effect_text.is_empty() and effect_text not in benefit_lines:
		benefit_lines.append(effect_text)

	var maintenance: Dictionary = _city_building_maintenance(level_data)
	var maintenance_lines: PackedStringArray = PackedStringArray()
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(maintenance.get(resource_key, 0))
		if amount > 0:
			maintenance_lines.append(_resource_signed_text(resource_key, -amount, false))
	if not maintenance_lines.is_empty():
		benefit_lines.append("\u7ef4\u62a4\u8d39\uff1a" + "\uff0c".join(maintenance_lines))

	if String(building_data.get("id", "")) == "wall":
		var wall_hp: int = int(level_data.get("hp", 0))
		var current_hp: int = int(city_data.get("wall_hp", wall_hp)) if not city_data.is_empty() else wall_hp
		var current_max_hp: int = int(city_data.get("wall_max_hp", wall_hp)) if not city_data.is_empty() else wall_hp
		benefit_lines.append("\u57ce\u5899\u751f\u547d\uff1a%d / %d\uff08\u4e0a\u9650 %d\uff09" % [current_hp, current_max_hp, wall_hp])
		benefit_lines.append("\u653b\u51fb\u529b +%d" % int(level_data.get("attack", 0)))
		var repair_turns: int = int(level_data.get("repair_turns", 0))
		var repair_cost: Dictionary = _normalized_resource_dict(level_data.get("repair_cost", {}), 0)
		if repair_turns > 0:
			benefit_lines.append("\u4fee\u590d：%s，%d\u56de\u5408" % [_resource_amount_summary(repair_cost, true), repair_turns])
		var damage_type: String = String(level_data.get("damage_type", ""))
		if not damage_type.is_empty():
			benefit_lines.append("\u4f24\u5bb3\u7c7b\u578b：%s" % ("\u7269\u7406" if damage_type == "physical" else damage_type))

	return "\u6536\u76ca：\n%s" % ("\n".join(benefit_lines) if not benefit_lines.is_empty() else "\u65e0")


func _city_building_maintenance(level_data: Dictionary) -> Dictionary:
	var explicit_value: Variant = level_data.get("maintenance", null)
	if typeof(explicit_value) == TYPE_DICTIONARY:
		return _normalized_resource_dict(explicit_value, 0)
	var result: Dictionary = _empty_resource_dict()
	var income: Dictionary = _building_income(level_data)
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(income.get(resource_key, 0))
		if amount < 0:
			result[resource_key] = -amount
	return result


func _resource_income_multiline(resources: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(resources.get(resource_key, 0))
		if amount > 0:
			parts.append(_resource_signed_text(resource_key, amount, false))
	if parts.is_empty():
		return "\u65e0"
	return "\n".join(parts)


func _resource_maintenance_multiline(resources: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(resources.get(resource_key, 0))
		if amount < 0:
			parts.append(_resource_signed_text(resource_key, amount, false))
	if parts.is_empty():
		return "\u65e0"
	return "\n".join(parts)


func _building_level_to_roman(level: int) -> String:
	match level:
		1:
			return "\u2160"
		2:
			return "\u2161"
		3:
			return "\u2162"
		_:
			return ""


func _to_roman_level(value: int) -> String:
	match value:
		1:
			return "\u2160"
		2:
			return "\u2161"
		3:
			return "\u2162"
		4:
			return "\u2163"
		5:
			return "\u2164"
		6:
			return "\u2165"
		7:
			return "\u2166"
		8:
			return "\u2167"
		9:
			return "\u2168"
		10:
			return "\u2169"
		_:
			return str(value)


func _default_city_buildings() -> Dictionary:
	return {
		"market": 0,
		"housing": 0,
		"blacksmith": 0,
		"stable": 0,
		"magic_academy": 0,
		"wall": 0
	}


func _apply_city_building_defaults(city_data: Dictionary) -> void:
	var buildings: Dictionary = _default_city_buildings()
	var buildings_value: Variant = city_data.get("buildings", {})
	if typeof(buildings_value) == TYPE_DICTIONARY:
		var source: Dictionary = buildings_value as Dictionary
		for building_id_value: Variant in source.keys():
			var building_id: String = String(building_id_value)
			if buildings.has(building_id):
				buildings[building_id] = clampi(int(source.get(building_id, 0)), 0, 3)
	city_data["buildings"] = buildings


func _city_buildings_data(city_data: Dictionary) -> Dictionary:
	var buildings_value: Variant = city_data.get("buildings", {})
	if typeof(buildings_value) == TYPE_DICTIONARY:
		return buildings_value as Dictionary
	return _default_city_buildings()


func _empty_resource_dict() -> Dictionary:
	return {"gold": 0, "iron": 0, "horse": 0, "crystal": 0, "science": 0, "saltpeter": 0}


func _reset_runtime_resources_for_map_load() -> void:
	kingdom_resources = DEFAULT_KINGDOM_RESOURCES.duplicate()
	clan_resources = DEFAULT_CLAN_RESOURCES.duplicate()
	runtime_resources_ready = false
	runtime_resource_source = "fallback_default"


func _mark_runtime_resources_ready(source: String) -> void:
	runtime_resources_ready = true
	runtime_resource_source = source
	_emit_resources_changed("kingdom", "initialization")


func _emit_resources_changed(faction: String, reason: String) -> void:
	var snapshot := _resources_for_faction(faction).duplicate()
	resources_changed.emit(faction, snapshot, reason)


func _on_resources_changed(faction: String, snapshot: Dictionary, reason: String) -> void:
	if faction == "kingdom":
		_update_gold_label()
		print("[ResourceHUD] reason=%s source=%s runtime=%s hud=%s" % [reason, runtime_resource_source, str(snapshot), str(resource_hud_snapshot())])


func _stage3_resource_trace(step: String) -> void:
	var battle_context: Node = get_node_or_null("/root/BattleContext")
	var stage_id := String(battle_context.get("stage_id")) if battle_context != null else ""
	if not stage_id == "chapter1_dense_forest_battle" and not map_source_path.ends_with("chapter1_dense_forest_battle.json"):
		return
	var hud := resource_hud_snapshot()
	print("[Stage3ResourceTrace] %s map=%s difficulty=%s source=%s ready=%s gold=%d horse=%d iron=%d magic=%d niter=%d science=%d hud=%s" % [
		step,
		map_source_path,
		_battle_difficulty_id(),
		runtime_resource_source,
		str(runtime_resources_ready),
		_resource_amount("kingdom", "gold"),
		_resource_amount("kingdom", "horse"),
		_resource_amount("kingdom", "iron"),
		_resource_amount("kingdom", "crystal"),
		_resource_amount("kingdom", "saltpeter"),
		_resource_amount("kingdom", "science"),
		str(hud),
	])


func runtime_resource_snapshot(faction: String = "kingdom") -> Dictionary:
	return _resources_for_faction(faction).duplicate()


func resource_hud_snapshot() -> Dictionary:
	var result := _empty_resource_dict()
	if resource_hud_row == null or not is_instance_valid(resource_hud_row):
		return result
	for resource_key: String in RESOURCE_KEYS:
		var item := resource_hud_row.get_node_or_null("Resource_%s" % resource_key)
		var label := item.get_node_or_null("Amount") as Label if item != null else null
		if label != null and not label.text.is_empty():
			result[resource_key] = int(label.text)
	return result


func _resources_for_faction(faction: String) -> Dictionary:
	if faction == "kingdom":
		return kingdom_resources
	if faction == "clan":
		return clan_resources
	return _empty_resource_dict()


func _resource_amount(faction: String, resource_key: String) -> int:
	var resources: Dictionary = _resources_for_faction(faction)
	return int(resources.get(resource_key, 0))


func _add_resources_to_faction(faction: String, delta: Dictionary) -> void:
	var resources: Dictionary = _resources_for_faction(faction)
	for resource_key: String in RESOURCE_KEYS:
		resources[resource_key] = int(resources.get(resource_key, 0)) + int(delta.get(resource_key, 0))
	_emit_resources_changed(faction, "delta_add")
	_request_selected_city_panel_refresh()


func _faction_has_resources(faction: String, cost: Dictionary) -> bool:
	var resources: Dictionary = _resources_for_faction(faction)
	for resource_key: String in RESOURCE_KEYS:
		if int(resources.get(resource_key, 0)) < int(cost.get(resource_key, 0)):
			return false
	return true


func _missing_resource_cost_text(faction: String, cost: Dictionary) -> String:
	var resources: Dictionary = _resources_for_faction(faction)
	var missing: Dictionary = _empty_resource_dict()
	for resource_key: String in RESOURCE_KEYS:
		var shortfall: int = int(cost.get(resource_key, 0)) - int(resources.get(resource_key, 0))
		if shortfall > 0:
			missing[resource_key] = shortfall
	return "\u7f3a\u5c11\uff1a" + _resource_amount_summary(missing, true)


func _spend_faction_resources(faction: String, cost: Dictionary) -> void:
	var resources: Dictionary = _resources_for_faction(faction)
	for resource_key: String in RESOURCE_KEYS:
		resources[resource_key] = int(resources.get(resource_key, 0)) - int(cost.get(resource_key, 0))
	_emit_resources_changed(faction, "delta_spend")
	_request_selected_city_panel_refresh()


func _normalized_resource_dict(value: Variant, fallback_gold: int = 0) -> Dictionary:
	var result: Dictionary = _empty_resource_dict()
	result["gold"] = fallback_gold
	if typeof(value) != TYPE_DICTIONARY:
		return result

	var source: Dictionary = value as Dictionary
	for resource_key: String in RESOURCE_KEYS:
		result[resource_key] = int(source.get(resource_key, result.get(resource_key, 0)))
	return result


func _city_income_data(city_data: Dictionary) -> Dictionary:
	return _add_resource_dicts(_city_base_income_data(city_data), _city_building_income_data(city_data))


func _city_base_income_data(city_data: Dictionary) -> Dictionary:
	if city_data.has("city_level"):
		return _city_level_income(int(city_data.get("city_level", city_data.get("defense_level", 1))))

	var income_value: Variant = city_data.get("income", {})
	var fallback_gold: int = int(city_data.get("gold_income", 0))
	return _normalized_resource_dict(income_value, fallback_gold)


func _city_building_income_data(city_data: Dictionary) -> Dictionary:
	var result: Dictionary = _empty_resource_dict()
	var buildings: Dictionary = _city_buildings_data(city_data)
	for building_id_value: Variant in buildings.keys():
		var building_id: String = String(building_id_value)
		var level: int = int(buildings.get(building_id, 0))
		if level <= 0:
			continue

		var level_data: Dictionary = _city_building_level_data(building_id, level)
		var income: Dictionary = _building_income(level_data)
		result = _add_resource_dicts(result, income)

	return result


func _get_province_building_operational_state(province_id: String, tile_key: String, building_type: String) -> Dictionary:
	var result: Dictionary = {
		"active": true,
		"reason": "ok",
		"building_owner": "",
		"occupant_faction": "",
		"occupant_unit_id": ""
	}

	# Province ownership check.
	if province_manager == null:
		return result
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	if province_data.is_empty():
		return result
	result["building_owner"] = str(province_data.get("owner", "neutral"))

	# 建筑记录存在
	if not province_building_by_tile_key.has(tile_key):
		return result
	var bdata: Variant = province_building_by_tile_key.get(tile_key, {})
	if typeof(bdata) != TYPE_DICTIONARY or (bdata as Dictionary).is_empty():
		return result
	var building_data: Dictionary = bdata as Dictionary
	if str(building_data.get("province_id", "")) != province_id:
		return result
	if str(building_data.get("building_type", "")) != building_type:
		return result

	# 浼樺厛绾?锛氬凡鎺犲ず 鈫?鍋滅敤
	var pillaged: bool = bool(building_data.get("pillaged", false))
	if pillaged:
		result["active"] = false
		result["reason"] = "pillaged"
		return result

	# Encoding-damaged comment removed.
	var unit_value: Variant = unit_lookup.get(tile_key, null)
	if unit_value == null:
		return result
	var unit: UnitMarker = unit_value as UnitMarker
	if unit == null or not is_instance_valid(unit):
		return result
	if unit.hp <= 0:
		return result

	# Encoding-damaged comment removed.
	result["occupant_faction"] = unit.faction
	result["occupant_unit_id"] = unit.unit_id if unit.unit_id != "" else str(unit.unit_name)

	if unit.faction != result["building_owner"]:
		result["active"] = false
		result["reason"] = "enemy_unit_occupied"

	return result


func _province_building_income_for_faction(faction_id: String, controller_id: String = "") -> Dictionary:
	var total: Dictionary = _empty_resource_dict()
	var stat_active: int = 0
	var stat_suppressed: int = 0

	for tile_key: String in province_building_by_tile_key.keys():
		var bdata: Variant = province_building_by_tile_key.get(tile_key, {})
		if typeof(bdata) != TYPE_DICTIONARY:
			continue
		var building_data: Dictionary = bdata as Dictionary
		var province_id: String = str(building_data.get("province_id", ""))
		if province_id == "":
			continue

		# 通过 ProvinceManager 查询省份归属
		if province_manager == null:
			continue
		var province_data: Dictionary = province_manager.get_province_by_id(province_id)
		if province_data.is_empty():
			continue
		var owner: String = str(province_data.get("owner", "neutral"))
		if owner != faction_id:
			continue
		if not controller_id.is_empty():
			var city_data := _city_data_by_id(String(province_data.get("city_key", "")))
			if city_data.is_empty() or _city_controller(city_data) != controller_id:
				continue

		var building_type: String = str(building_data.get("building_type", ""))
		if building_type in PROVINCE_TOWNSHIP_BUILDING_TYPES:
			if _is_township_effective(building_data) and String(building_data.get("owner_faction", "neutral")) == faction_id:
				total = _add_resource_dicts(total, {"gold": 15})
			continue
		if building_type not in RESOURCE_PROVINCE_BUILDING_TYPES:
			continue
		var level: int = int(building_data.get("level", 1))

		var level_data: Dictionary = _building_level_data(building_type, level)
		if level_data.is_empty():
			push_warning("PROVINCE_BUILDING_INCOME_MISSING type=%s level=%d tile=%s" % [building_type, level, tile_key])
			continue

		# Encoding-damaged comment removed.
		var state: Dictionary = _get_province_building_operational_state(province_id, tile_key, building_type)
		if not state.get("active", true):
			stat_suppressed += 1
			print("PROVINCE_BUILDING_SUPPRESSED province_id=%s tile_key=%s building_type=%s building_owner=%s occupant_faction=%s occupant_unit_id=%s reason=%s" % [
				province_id, tile_key, building_type,
				state.get("building_owner", ""),
				state.get("occupant_faction", ""),
				state.get("occupant_unit_id", ""),
				state.get("reason", "")
			])
			continue

		stat_active += 1
		var income: Dictionary = _building_income(level_data)
		if income.is_empty():
			continue
		total = _add_resource_dicts(total, income)

	print("PROVINCE_BUILDING_EFFECT_SUMMARY owner=%s province_id=aggregated active_markets=%d suppressed_markets=%d market_income=%d" % [
		faction_id, stat_active, stat_suppressed, int(total.get("gold", 0))
	])

	return total


func _province_defense_building_maintenance_for_faction(faction_id: String) -> Dictionary:
	var total: Dictionary = _empty_resource_dict()
	for tile_key_value: Variant in province_building_by_tile_key.keys():
		var building_value: Variant = province_building_by_tile_key.get(String(tile_key_value), {})
		if typeof(building_value) != TYPE_DICTIONARY:
			continue
		var building_data: Dictionary = building_value as Dictionary
		var building_type: String = String(building_data.get("building_type", ""))
		if building_type not in PROVINCE_DEFENSE_BUILDING_TYPES:
			continue
		if bool(building_data.get("destroyed", false)) or int(building_data.get("hp", 0)) <= 0:
			continue
		if String(building_data.get("faction_id", "neutral")) != faction_id:
			continue
		var maintenance: Dictionary = _building_level_data(building_type, 1).get("maintenance", {}) as Dictionary
		for resource_key: String in RESOURCE_KEYS:
			total[resource_key] = int(total.get(resource_key, 0)) - int(maintenance.get(resource_key, 0))
	return total


func _province_production_building_effect_desc(level_data: Dictionary, include_pillage: bool) -> String:
	var lines: PackedStringArray = PackedStringArray()
	var income: Dictionary = _building_income(level_data)
	lines.append("\u7ef4\u62a4\u8d39\uff1a" + _resource_maintenance_multiline(income).replace("\n", " "))
	lines.append("\u4e3b\u8981\u6548\u679c\uff1a")
	if bool(level_data.get("unlock_cavalry_production", false)):
		lines.append("\u89e3\u9501\u9a91\u5175\u751f\u4ea7")
	if bool(level_data.get("unlock_ranged_production", false)):
		lines.append("\u89e3\u9501\u8fdc\u7a0b\u5355\u4f4d\u751f\u4ea7")
	var infantry_level: int = int(level_data.get("infantry_start_level_bonus", 0))
	if infantry_level != 0:
		lines.append("\u6b65\u5175\u521d\u59cb\u7b49\u7ea7 +%d" % infantry_level)
	for field_name: String in ["infantry_production_slot_bonus", "cavalry_production_slot_bonus", "ranged_production_slot_bonus"]:
		var slot_bonus: int = int(level_data.get(field_name, 0))
		if slot_bonus == 0:
			continue
		var unit_class_name: String = {"infantry_production_slot_bonus": "\u6b65\u5175", "cavalry_production_slot_bonus": "\u9a91\u5175", "ranged_production_slot_bonus": "\u8fdc\u7a0b"}.get(field_name, "")
		lines.append("%s\u751f\u4ea7\u69fd +%d" % [unit_class_name, slot_bonus])
	var capacity: int = int(level_data.get("land_unit_capacity_bonus", 0))
	if capacity != 0:
		lines.append("\u9646\u519b\u5bb9\u91cf +%d" % capacity)
	var garrison: int = int(level_data.get("friendly_garrison_damage_reduction_percent", 0))
	if garrison != 0:
		lines.append("\u53cb\u519b\u9a7b\u519b\u51cf\u4f24 +%d%%" % garrison)
	var defense: int = int(level_data.get("city_defense_bonus_percent", 0))
	if defense != 0:
		lines.append("\u57ce\u9632 +%d%%" % defense)
	if include_pillage:
		var reward_value: Variant = level_data.get("pillage_reward", {})
		if typeof(reward_value) == TYPE_DICTIONARY:
			var reward: Dictionary = reward_value as Dictionary
			var reward_resources: Dictionary = _normalized_resource_dict(reward.get("resources", {}), 0)
			lines.append("\u63a0\u593a\u5956\u52b1\uff1a" + _resource_amount_summary(reward_resources, true))
	return "\n".join(lines)


func _single_building_income_desc(building_type: String, level: int, province_id: String = "", tile_key: String = "") -> String:
	var level_data: Dictionary = _building_level_data(building_type, level)
	if level_data.is_empty():
		return ""

	# Encoding-damaged comment removed.
	var is_active: bool = true
	var status_reason: String = ""
	if province_id != "" and tile_key != "":
		var state: Dictionary = _get_province_building_operational_state(province_id, tile_key, building_type)
		is_active = state.get("active", true)
		status_reason = state.get("reason", "")
	if building_type in PRODUCTION_PROVINCE_BUILDING_TYPES:
		var status_text: String = "\u72b6\u6001\uff1a\u6b63\u5e38"
		if not is_active:
			status_text = "\u72b6\u6001\uff1a\u88ab\u63a0\u593a" if status_reason == "pillaged" else "\u72b6\u6001\uff1a\u505c\u7528\uff08\u654c\u519b\u9a7b\u624e\uff09"
		return status_text + "\n" + _province_production_building_effect_desc(level_data, true) + ("\n\u5f53\u524d\u6548\u679c\uff1a\u5931\u6548" if not is_active else "")

	var income: Dictionary = _building_income(level_data)
	var parts: Array[String] = []
	var resource_names: Dictionary = _resource_short_display_map()
	if building_type == "farm":
		var farm_housing: int = 2
		if tile_key != "":
			farm_housing = _farm_housing_for_tile(tile_key, level_data)
		parts.append("\u4f4f\u623f +" + str(farm_housing))
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(income.get(resource_key, 0))
		if amount > 0 or amount < 0:
			var sign: String = "+" if amount > 0 else ""
			var name: String = resource_names.get(resource_key, resource_key)
			parts.append(name + " " + sign + str(amount))

	if parts.is_empty():
		return ""

	var normal_effect: String = "\u6b63\u5e38\u6548\u679c\uff1a" + "".join(parts)
	if is_active:
		return normal_effect

	# Encoding-damaged comment removed.
	var status_text: String = "\u72b6\u6001\uff1a\u505c\u7528\uff08\u654c\u519b\u9a7b\u624e\uff09"
	if status_reason == "pillaged":
		status_text = "\u72b6\u6001\uff1a\u88ab\u63a0\u593a"
	var result: String = status_text + "\n"
	result += normal_effect + "\n"
	result += "\u5f53\u524d\u6709\u6548\u6548\u679c\uff1a\u6bcf\u56de\u5408 +0"
	return result


func _province_building_income_desc_for_province(province_data: Dictionary) -> String:
	var buildings_arr: Array = province_data.get("buildings", []) as Array
	if buildings_arr.is_empty():
		return ""

	var province_id: String = str(province_data.get("province_id", ""))
	var total: Dictionary = _empty_resource_dict()
	var suppressed_count: int = 0
	var production_effects: PackedStringArray = PackedStringArray()
	var township_count: int = 0
	var active_township_count: int = 0
	var occupied_township_count: int = 0

	for building_entry: Variant in buildings_arr:
		if typeof(building_entry) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = building_entry as Dictionary
		var building_type: String = str(entry.get("building_type", ""))
		var tile_key: String = str(entry.get("tile_key", ""))
		var level: int = int(entry.get("level", 1))
		if building_type == "township":
			township_count += 1
			var runtime_value: Variant = province_building_by_tile_key.get(tile_key, entry)
			var township: Dictionary = runtime_value as Dictionary if typeof(runtime_value) == TYPE_DICTIONARY else entry
			if _is_township_effective(township):
				active_township_count += 1
				total["gold"] = int(total.get("gold", 0)) + 15
				total["housing"] = int(total.get("housing", 0)) + (10 if _is_tile_adjacent_to_river_or_lake(tile_key) else 8)
			else:
				suppressed_count += 1
				if bool(township.get("occupied", false)):
					occupied_township_count += 1
			continue

		# Encoding-damaged comment removed.
		if tile_key != "":
			var state: Dictionary = _get_province_building_operational_state(province_id, tile_key, building_type)
			if not state.get("active", true):
				suppressed_count += 1
				continue

		var level_data: Dictionary = _building_level_data(building_type, level)
		if level_data.is_empty():
			continue
		var income: Dictionary = _building_income(level_data)
		total = _add_resource_dicts(total, income)
		if building_type == "farm":
			total["housing"] = int(total.get("housing", 0)) + _farm_housing_for_tile(tile_key, level_data)
		if building_type in PRODUCTION_PROVINCE_BUILDING_TYPES:
			production_effects.append(_province_building_display_name(building_type) + "\n" + _province_production_building_effect_desc(level_data, false))

	var parts: Array[String] = []
	var resource_names: Dictionary = _resource_short_display_map()
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(total.get(resource_key, 0))
		if amount > 0 or amount < 0:
			var sign: String = "+" if amount > 0 else ""
			var name: String = resource_names.get(resource_key, resource_key)
			parts.append(name + " " + sign + str(amount))
	var housing_amount: int = int(total.get("housing", 0))
	if housing_amount > 0:
		parts.append("\u4f4f\u623f +" + str(housing_amount))
	if township_count > 0:
		parts.append("\u4e61\u9547 %d\uff08\u6709\u6548 %d\uff0c\u88ab\u5360\u9886 %d\uff09" % [township_count, active_township_count, occupied_township_count])
		parts.append("\u6709\u6548\u4e61\u9547\u57ce\u9632 +%d%%" % (active_township_count * 10))

	if parts.is_empty():
		if suppressed_count > 0:
			var suppressed_result: String = "\u672c\u56de\u5408\u6536\u5165\uff1a0"
			if not production_effects.is_empty():
				suppressed_result += "\n" + "\n".join(production_effects)
			return suppressed_result
		if not production_effects.is_empty():
			return "\n".join(production_effects)
		return ""

	var result: String = "".join(parts)
	if suppressed_count > 0:
		result += "\n" + str(suppressed_count) + ("\u4e2a\u5efa\u7b51\u88ab\u654c\u519b\u538b\u5236" if suppressed_count == 1 else "\u4e2a\u5efa\u7b51\u88ab\u654c\u519b\u538b\u5236")
	if not production_effects.is_empty():
		result += "\n" + "\n".join(production_effects)
	return result


func _resource_short_display_map() -> Dictionary:
	return {
		"gold": "金币",
		"iron": "铁",
		"horse": "马",
		"crystal": "魔晶",
		"science": "科技",
		"saltpeter": "硝石",
		"housing": "住房"
	}

func _unit_controller(unit: UnitMarker) -> String:
	if unit == null:
		return ""
	return _normalize_controller_id(String(unit.get_meta("controller", "")))


func _housing_floor_for_policy() -> int:
	# Campaign stages deliberately use actual capacity. The Conquest floor is
	# kept behind an explicit policy switch for future mode work.
	return 100 if housing_policy == HOUSING_POLICY_CONQUEST else 0


func get_used_housing(controller_id: String) -> int:
	var used: int = 0
	for unit_value: Variant in unit_lookup.values() + engineer_lookup.values():
		var unit: UnitMarker = unit_value as UnitMarker
		if unit == null or not is_instance_valid(unit):
			continue
		if _unit_controller(unit) == _normalize_controller_id(controller_id):
			if unit.housing_mode == "inherited":
				used += maxi(0, int(unit.inherited_housing))
			elif unit.housing_mode != "exempt":
				used += maxi(0, int(unit.housing))

	for city_key_value: Variant in city_lookup.keys():
		var city_key: String = String(city_key_value)
		var city_value: Variant = city_lookup.get(city_key, {})
		if typeof(city_value) != TYPE_DICTIONARY:
			continue

		var city_data: Dictionary = city_value as Dictionary
		if _city_controller(city_data) != _normalize_controller_id(controller_id):
			continue

		var queues: Dictionary = _ensure_city_unit_production_queues(city_key, city_data)
		for queue_value: Variant in queues.values():
			if typeof(queue_value) != TYPE_DICTIONARY:
				continue
			var queue: Dictionary = queue_value as Dictionary
			if bool(queue.get("completed_pending_deploy", false)):
				used += _unit_housing_for_id(String(queue.get("current_unit_type", "")))

	return used


func get_max_housing(controller_id: String) -> int:
	return int(calculate_housing_capacity(controller_id).get("total", 0))


func calculate_housing_capacity(controller_id: String) -> Dictionary:
	var controller := _normalize_controller_id(controller_id)
	var city_base_housing: int = 0
	var province_housing: int = 0
	var city_building_housing: int = 0
	var city_count: int = 0
	for city_value: Variant in city_lookup.values():
		if typeof(city_value) != TYPE_DICTIONARY:
			continue

		var city_data: Dictionary = city_value as Dictionary
		if _city_controller(city_data) != controller:
			continue

		city_count += 1
		city_base_housing += _city_base_housing(city_data)
		province_housing += _province_farm_housing_bonus_for_city(city_data) + _active_township_housing_for_city(city_data)
		city_building_housing += _city_housing_building_bonus(city_data)

	var pre_floor_total := city_base_housing + province_housing
	var minimum_floor: int = _housing_floor_for_policy() if city_count <= 3 and pre_floor_total <= _housing_floor_for_policy() else 0
	var base_and_province_total := maxi(pre_floor_total, minimum_floor)
	var result := {
		"controller": controller,
		"cities": city_count,
		"city_base": city_base_housing,
		"province_buildings": province_housing,
		"city_buildings": city_building_housing,
		"minimum_floor": minimum_floor,
		"total": base_and_province_total + city_building_housing
	}
	if DEBUG_HOUSING_CONTROLLER:
		print("[HOUSING_CONTROLLER] controller=%s cities=%d city_housing=%d building_housing=%d province_housing=%d other=0 floor=%d capacity=%d unit_count=%d used=%d tax_modifier=%.2f" % [controller, city_count, city_base_housing, city_building_housing, province_housing, minimum_floor, int(result["total"]), _housing_unit_count(controller), get_used_housing(controller), get_housing_output_modifier(controller)])
	return result


func _housing_unit_count(controller_id: String) -> int:
	var count := 0
	for value: Variant in unit_lookup.values() + engineer_lookup.values():
		var unit := value as UnitMarker
		if unit != null and is_instance_valid(unit) and _unit_controller(unit) == _normalize_controller_id(controller_id):
			count += 1
	return count


func get_available_housing(controller_id: String) -> int:
	return get_max_housing(controller_id) - get_used_housing(controller_id)


func _unit_housing_for_id(unit_id: String) -> int:
	var unit_data: Dictionary = _unit_data_for_id(unit_id)
	return UnitFactory.effective_housing(unit_data)


func _city_base_housing(city_data: Dictionary) -> int:
	var level: int = clampi(_city_level(city_data), 1, 6)
	return int(CITY_BASE_HOUSING_BY_LEVEL.get(level, 5))


func _city_provided_housing(city_data: Dictionary) -> int:
	return _city_base_housing(city_data) + _city_housing_building_bonus(city_data) + _province_farm_housing_bonus_for_city(city_data) + _active_township_housing_for_city(city_data)


func _farm_housing_for_tile(tile_key: String, level_data: Dictionary) -> int:
	var income_value: Variant = level_data.get("income", {})
	var base_housing: int = 0
	if typeof(income_value) == TYPE_DICTIONARY:
		base_housing = int((income_value as Dictionary).get("housing", 0))

	var bonus_housing: int = 0
	if _is_tile_adjacent_to_river_or_lake(tile_key):
		var bonus_value: Variant = level_data.get("river_or_lake_bonus", {})
		if typeof(bonus_value) == TYPE_DICTIONARY:
			bonus_housing = int((bonus_value as Dictionary).get("housing", 0))
	return base_housing + bonus_housing


func _province_farm_housing_bonus_for_city(city_data: Dictionary) -> int:
	var city_id: String = String(city_data.get("id", ""))
	if city_id == "" or province_manager == null:
		return 0

	var city_info: Dictionary = province_manager.get_city_by_id(city_id)
	var province_id: String = str(city_info.get("_province_id", ""))
	if province_id == "":
		return 0

	var total: int = 0
	for tile_key: String in province_building_by_tile_key.keys():
		var bdata: Variant = province_building_by_tile_key.get(tile_key, {})
		if typeof(bdata) != TYPE_DICTIONARY:
			continue
		var building_data: Dictionary = bdata as Dictionary
		if str(building_data.get("province_id", "")) != province_id:
			continue
		if str(building_data.get("building_type", "")) != "farm":
			continue
		var state: Dictionary = _get_province_building_operational_state(province_id, tile_key, "farm")
		if not bool(state.get("active", true)):
			continue
		var level: int = int(building_data.get("level", 1))
		var level_data: Dictionary = _building_level_data("farm", level)
		total += _farm_housing_for_tile(tile_key, level_data)
	return total


func _province_farm_defense_bonus_ratio_for_city(city_data: Dictionary) -> float:
	var city_id: String = String(city_data.get("id", ""))
	if city_id == "" or province_manager == null:
		return 0.0

	var city_info: Dictionary = province_manager.get_city_by_id(city_id)
	var province_id: String = str(city_info.get("_province_id", ""))
	if province_id == "":
		return 0.0

	var total: float = 0.0
	for tile_key: String in province_building_by_tile_key.keys():
		var bdata: Variant = province_building_by_tile_key.get(tile_key, {})
		if typeof(bdata) != TYPE_DICTIONARY:
			continue
		var building_data: Dictionary = bdata as Dictionary
		if str(building_data.get("province_id", "")) != province_id:
			continue
		if str(building_data.get("building_type", "")) != "farm":
			continue
		var state: Dictionary = _get_province_building_operational_state(province_id, tile_key, "farm")
		if not bool(state.get("active", true)):
			continue
		var level: int = int(building_data.get("level", 1))
		var level_data: Dictionary = _building_level_data("farm", level)
		total += float(level_data.get("defense_bonus_ratio", 0.0))
	return total


func _city_housing_building_bonus(city_data: Dictionary) -> int:
	var buildings: Dictionary = _city_buildings_data(city_data)
	var housing_level: int = int(buildings.get("housing", 0))
	if housing_level <= 0:
		return 0

	housing_level = clampi(housing_level, 1, 3)
	var level_data: Dictionary = _city_building_level_data("housing", housing_level)
	return int(level_data.get("housing_bonus", 0))


func get_housing_status(controller_id: String) -> Dictionary:
	var used_housing: int = get_used_housing(controller_id)
	var max_housing: int = get_max_housing(controller_id)
	var remaining_housing: int = max_housing - used_housing
	var livability: int = get_livability(controller_id)
	var output_modifier: float = get_housing_output_modifier(controller_id)
	return {
		"used_housing": used_housing,
		"max_housing": max_housing,
		"remaining_housing": remaining_housing,
		"livability": livability,
		"output_modifier": output_modifier
	}


func get_livability(controller_id: String) -> int:
	var used_housing: int = get_used_housing(controller_id)
	if used_housing <= 0:
		# 鏃犲崟浣嶆椂鏈€楂樺疁灞呭害 +2锛屼笉鍐嶈繑鍥?+4
		return 2

	var remaining_ratio: float = float(get_max_housing(controller_id) - used_housing) / float(used_housing)
	# 宸茬Щ闄?+4 妗ｏ紙鍘?remaining_ratio >= 0.3锛?
	if remaining_ratio >= 0.2:
		return 2
	if remaining_ratio >= -0.05:
		return 0
	if remaining_ratio >= -0.1:
		return -1
	if remaining_ratio >= -0.15:
		return -2
	if remaining_ratio >= -0.25:
		return -3
	if remaining_ratio >= -0.3:
		return -4
	if remaining_ratio >= -0.4:
		return -5
	if remaining_ratio >= -0.5:
		return -6
	if remaining_ratio >= -0.55:
		return -8
	if remaining_ratio >= -0.75:
		return -9
	return -10


func get_housing_output_modifier(controller_id: String) -> float:
	var livability: int = get_livability(controller_id)
	match livability:
		2:
			return 0.2
		0:
			return 0.0
		-1:
			return -0.1
		-2:
			return -0.2
		-3:
			return -0.3
		-4:
			return -0.4
		-5:
			return -0.5
		-6:
			return -0.6
		-8:
			return -0.8
		-9:
			return -0.9
		-10:
			return -1.0
		_:
			return 0.0


func _add_resource_dicts(left: Dictionary, right: Dictionary) -> Dictionary:
	var result: Dictionary = _empty_resource_dict()
	for resource_key: String in RESOURCE_KEYS:
		result[resource_key] = int(left.get(resource_key, 0)) + int(right.get(resource_key, 0))
	return result


func _city_level_income(level: int) -> Dictionary:
	var result: Dictionary = _empty_resource_dict()
	match clampi(level, 1, 6):
		1:
			result["gold"] = 20
			result["iron"] = 2
			result["crystal"] = 1
			result["science"] = 1
		2:
			result["gold"] = 30
			result["iron"] = 4
			result["crystal"] = 2
			result["science"] = 2
		3:
			result["gold"] = 45
			result["iron"] = 8
			result["crystal"] = 5
			result["science"] = 4
		4:
			result["gold"] = 70
			result["iron"] = 12
			result["crystal"] = 10
			result["science"] = 6
		5:
			result["gold"] = 100
			result["iron"] = 20
			result["crystal"] = 18
			result["science"] = 12
		6:
			result["gold"] = 150
			result["iron"] = 35
			result["crystal"] = 30
			result["science"] = 20
	return result


func _unit_cost(unit_data: Dictionary) -> Dictionary:
	var cost_value: Variant = unit_data.get("cost", {})
	var fallback_gold: int = int(unit_data.get("gold_cost", 0))
	return _normalized_resource_dict(cost_value, fallback_gold)


func _resource_display_name(resource_key: String) -> String:
	match resource_key:
		"gold":
			return "\u91d1\u5e01"
		"iron":
			return "\u94c1"
		"horse":
			return "\u9a6c"
		"crystal":
			return "\u9b54\u6676"
		"science":
			return "\u79d1\u6280"
		"saltpeter":
			return "\u785d\u77f3"
		_:
			return resource_key


func _resource_short_display_name(resource_key: String) -> String:
	match resource_key:
		"gold":
			return "\u91d1"
		"iron":
			return "\u94c1"
		"horse":
			return "\u9a6c"
		"crystal":
			return "\u9b54\u6676"
		"science":
			return "\u79d1\u6280"
		"saltpeter":
			return "\u785d\u77f3"
		_:
			return resource_key


func _resource_signed_text(resource_key: String, amount: int, compact: bool) -> String:
	var sign: String = "+" if amount >= 0 else "-"
	var separator: String = "" if compact else " "
	return "%s%s%s%d" % [_resource_display_name(resource_key), separator, sign, abs(amount)]


func _resource_amount_summary(resources: Dictionary, only_non_zero: bool) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(resources.get(resource_key, 0))
		if only_non_zero and amount == 0:
			continue
		parts.append("%s%d" % [_resource_display_name(resource_key), amount])

	if parts.is_empty():
		return "\u65e0"
	return " ".join(parts)


func _resource_delta_summary(resources: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(resources.get(resource_key, 0))
		if amount == 0:
			continue
		parts.append(_resource_signed_text(resource_key, amount, false))

	if parts.is_empty():
		return "金币 +0"
	return ", ".join(parts)


func _resource_delta_inline(resources: Dictionary, hide_zero: bool) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(resources.get(resource_key, 0))
		if hide_zero and amount == 0:
			continue
		parts.append(_resource_signed_text(resource_key, amount, true))

	if parts.is_empty():
		return "\u65e0"
	return "  ".join(parts)


func _resource_delta_multiline(resources: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(resources.get(resource_key, 0))
		if amount == 0:
			continue
		parts.append(_resource_signed_text(resource_key, amount, false))

	if parts.is_empty():
		return "\u65e0"
	return "\n".join(parts)


func _rebuild_turn_income_resource_list(income: Dictionary) -> void:
	if turn_income_resource_list == null:
		return

	for child: Node in turn_income_resource_list.get_children():
		turn_income_resource_list.remove_child(child)
		child.queue_free()

	var has_any_income: bool = false
	for resource_key: String in RESOURCE_KEYS:
		var amount: int = int(income.get(resource_key, 0))
		if amount == 0:
			continue

		has_any_income = true
		var label: Label = Label.new()
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.text = _resource_signed_text(resource_key, amount, false)
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", Color(0.10, 0.10, 0.10))
		turn_income_resource_list.add_child(label)

	if has_any_income:
		return

	var empty_label: Label = Label.new()
	empty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	empty_label.text = "\u65e0\u6536\u5165"
	empty_label.add_theme_font_size_override("font_size", 16)
	empty_label.add_theme_color_override("font_color", Color(0.10, 0.10, 0.10))
	turn_income_resource_list.add_child(empty_label)


func _unit_input_debug(stage: String, unit: UnitMarker, mouse_event_received: bool, selection_attempted: bool, can_select: bool, can_issue: bool) -> void:
	if unit == null:
		print("[UnitInput] stage=%s unit=none mouse_event_received=%s selection_attempted=%s can_select=%s can_issue=%s current_phase=%s current_controller=%s player_turn=%s ai_phase_running=%s command_lock=%s inspection_lock=%s" % [
			stage, str(mouse_event_received), str(selection_attempted), str(can_select), str(can_issue),
			current_phase, _current_input_controller(), str(current_phase == "Player Turn"),
			str(current_phase in ["Ally AI Turn", "AI Turn"]), str(command_input_locked), str(inspection_input_locked)
		])
		return
	print("[UnitInput] stage=%s unit=%s controller=%s faction=%s coord=(%d,%d) visible=%s logic_dead=%s mouse_event_received=%s selection_attempted=%s can_select=%s can_issue=%s current_phase=%s current_controller=%s player_turn=%s ai_phase_running=%s command_lock=%s inspection_lock=%s" % [
		stage, unit.unit_id, String(unit.get_meta("controller", "")), unit.faction, unit.q, unit.r,
		str(unit.visible), str(unit.is_logic_dead), str(mouse_event_received), str(selection_attempted),
		str(can_select), str(can_issue), current_phase, _current_input_controller(),
		str(current_phase == "Player Turn"), str(current_phase in ["Ally AI Turn", "AI Turn"]),
		str(command_input_locked), str(inspection_input_locked)
	])


func _on_unit_clicked(unit: UnitMarker, mouse_event_received: bool = true) -> void:
	_unit_input_debug("clicked", unit, mouse_event_received, true, not _is_inspection_input_blocked() and not _is_command_input_blocked() and _is_player_controlled(unit), not _is_command_input_blocked() and _is_player_controlled(unit))
	if game_over or _is_inspection_input_blocked():
		return
	# AI keeps the map and unit inspection path open, but never lets a click
	# mutate movement, attack, stance, or special-mode state.
	if _is_command_input_blocked():
		_hide_tile_tooltip_immediately()
		_update_unit_info_panel(unit)
		print("[CityInput] unit_inspection_only unit=%s phase=%s" % [unit.unit_id, current_phase])
		get_viewport().set_input_as_handled()
		return
	if province_defense_attack_source_tile_key != "":
		var defense_target_key: String = _tile_key(unit.q, unit.r)
		if province_defense_attack_targets.has(defense_target_key):
			_perform_province_defense_building_attack(province_defense_attack_source_tile_key, defense_target_key)
		else:
			_exit_province_defense_attack_mode()
		get_viewport().set_input_as_handled()
		return
	# Wall attack mode: handle target clicks before anything else
	if wall_attack_mode_city_key != "":
		var unit_key: String = _tile_key(unit.q, unit.r)
		if wall_attack_targets.has(unit_key):
			print("WALL_ATTACK_TARGET_CLICK hex=%s unit=%s" % [unit_key, unit.unit_name])
			_perform_wall_attack(wall_attack_mode_city_key, unit_key)
			get_viewport().set_input_as_handled()
			return
		else:
			print("WALL_ATTACK_CANCEL_OR_MISS hex=%s" % unit_key)
			_exit_wall_attack_mode()
			get_viewport().set_input_as_handled()
			return

	if _is_pointer_over_city_panel():
		get_viewport().set_input_as_handled()
		return

	if _handle_entity_stack_click(unit):
		get_viewport().set_input_as_handled()
		return

	_hide_tile_tooltip_immediately()
	_hide_city_panel()
	_clear_province_defense_selection()

	if _is_selected_unit(unit):
		_deselect_selected_unit(true)
		return

	if selected_unit != null and is_instance_valid(selected_unit) and _is_player_controlled(selected_unit):
		if unit == selected_unit:
			_deselect_selected_unit(true)
			return

		var clicked_key: String = _tile_key(unit.q, unit.r)

		# PRIORITY: If clicked tile is a reachable move target, execute move directly.
		# Cannot rely on _handle_map_mouse_button because UnitMarker._input calls
		# set_input_as_handled() after emitting clicked, blocking _unhandled_input.
		if selected_unit.q != unit.q or selected_unit.r != unit.r:
			if reachable_tiles.has(clicked_key):
				if _is_tile_blocked_by_province_defense_building(clicked_key):
					print("MOVE_BLOCKED_BY_PROVINCE_DEFENSE_BUILDING tile=%s" % clicked_key)
					get_viewport().set_input_as_handled()
					return
				var occ: Dictionary = _get_tile_occupancy_for_unit(selected_unit, clicked_key)
				if occ.get("can_enter", false):
					_move_selected_unit(unit.q, unit.r)
					get_viewport().set_input_as_handled()
					return

		if attack_targets.has(clicked_key):
			_attack_target(unit)
			return

		if not _is_player_controlled(unit):
			if _is_friendly_ai_unit(unit):
				_inspect_friendly_ai_unit(unit)
				get_viewport().set_input_as_handled()
			return

		_deselect_selected_unit(false)

	if not _is_player_controlled(unit):
		if _is_friendly_ai_unit(unit):
			_inspect_friendly_ai_unit(unit)
			get_viewport().set_input_as_handled()
		return

	_select_kingdom_unit(unit)


func _inspect_friendly_ai_unit(unit: UnitMarker) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	if selected_unit != null and is_instance_valid(selected_unit):
		_deselect_selected_unit(false)
	_clear_highlights()
	selected_unit = null
	selected_unit_id = ""
	selected_unit_cell_key = ""
	_update_unit_info_panel(unit)
	_refresh_context_action_bar()
	_update_undo_button()
	_hide_pillage_button()
	_refresh_engineer_action_buttons()


func _is_selected_unit(unit: UnitMarker) -> bool:
	if unit == null or selected_unit == null:
		return false
	if not is_instance_valid(unit) or not is_instance_valid(selected_unit):
		return false
	# Encoding-damaged comment removed.
	return unit == selected_unit


func _select_kingdom_unit(unit: UnitMarker) -> void:
	_clear_highlights()
	selected_unit = unit
	selected_unit_id = unit.unit_id
	selected_unit_cell_key = _tile_key(unit.q, unit.r)
	unit_action_revision += 1
	if _is_player_controlled(unit):
		last_selected_player_unit = unit
	selected_unit.set_selected(true)
	_update_unit_info_panel(selected_unit)
	_refresh_context_action_bar()
	_update_undo_button()
	print("selected unit: %s" % selected_unit.unit_name)

	# 显示掠夺按钮（如果符合条件）
	_update_pillage_button_position()
	# Encoding-damaged comment removed.
	_refresh_engineer_action_buttons()

	# UNIT_LOOKUP_SNAPSHOT: dump all unit positions for debugging
	print("UNIT_LOOKUP_SNAPSHOT turn=%d selected=%s qr=(%d,%d)" % [turn_number, unit.unit_name, unit.q, unit.r])
	for lk_key_value: Variant in unit_lookup.keys():
		var lk_key: String = String(lk_key_value)
		var lk_val: Variant = unit_lookup.get(lk_key, null)
		if lk_val == null:
			continue
		var lookup_unit: UnitMarker = lk_val as UnitMarker
		if lookup_unit == null or not is_instance_valid(lookup_unit):
			continue
		var expected_key: String = _tile_key(lookup_unit.q, lookup_unit.r)
		var key_ok: String = str(lk_key == expected_key)
		if lk_key != expected_key:
			print("UNIT_LOOKUP_KEY_MISMATCH key=%s unit=%s actual_qr=(%d,%d) expected_key=%s" % [lk_key, lookup_unit.unit_name, lookup_unit.q, lookup_unit.r, expected_key])
		print("UNIT_LOOKUP_SNAPSHOT key=%s unit=%s faction=%s qr=(%d,%d) key_match=%s" % [lk_key, lookup_unit.unit_name, lookup_unit.faction, lookup_unit.q, lookup_unit.r, key_ok])

	# Check for stale movement cache
	if not reachable_tiles.is_empty():
		print("MOVEMENT_CACHE_NOT_CLEARED reachable_tiles.size=%d" % reachable_tiles.size())
	if not attack_targets.is_empty():
		print("MOVEMENT_CACHE_NOT_CLEARED attack_targets.size=%d" % attack_targets.size())

	if selected_unit.move_points_remaining > 0:
		reachable_tiles = _calculate_movement_range(selected_unit)
		_show_reachable_tiles()

	if not selected_unit.has_attacked:
		attack_targets = _calculate_attack_targets(selected_unit)
		print("Attack targets in range: %d" % attack_targets.size())
		if attack_targets.is_empty():
			print("No attack targets in range")
		_show_attack_targets()
	else:
		print("Attack targets in range: 0")
		print("No attack targets in range")


func _deselect_selected_unit(log_deselected: bool) -> void:
	_clear_selection(log_deselected)
	_hide_tile_tooltip_immediately()
	_hide_pillage_button()


func _calculate_movement_range(unit: UnitMarker) -> Dictionary:
	var result: Dictionary = {}
	if unit == null or not unit.can_take_active_action():
		return result
	var best_cost: Dictionary = {}
	var best_expand_cost: Dictionary = {}
	var best_river_extra: Dictionary = {}
	var best_bridge_crossing: Dictionary = {}
	var frontier: Array[Vector2i] = []
	var start: Vector2i = Vector2i(unit.q, unit.r)
	var start_key: String = _tile_key(start.x, start.y)
	var move_limit: int = unit.move_points_remaining
	var debug_enabled: bool = DEBUG_REACHABILITY and unit == selected_unit
	var iteration_count: int = 0
	var max_iterations: int = maxi(5000, tile_lookup.size() * 12)

	best_cost[start_key] = 0
	best_expand_cost[start_key] = 0
	best_river_extra[start_key] = 0
	best_bridge_crossing[start_key] = false
	frontier.append(start)

	while not frontier.is_empty():
		iteration_count += 1
		if iteration_count > max_iterations:
			push_warning("MOVEMENT_RANGE_LOOP_GUARD unit=%s start=(%d,%d) iteration=%d frontier=%d" % [unit.unit_name, start.x, start.y, iteration_count, frontier.size()])
			break

		var current_index: int = _lowest_cost_frontier_index(frontier, best_expand_cost)
		var current: Vector2i = frontier[current_index]
		frontier.remove_at(current_index)

		var current_key: String = _tile_key(current.x, current.y)
		var current_cost: int = int(best_expand_cost.get(current_key, 0))
		var current_river_extra: int = int(best_river_extra.get(current_key, 0))
		var current_bridge_crossing: bool = bool(best_bridge_crossing.get(current_key, false))
		var current_in_zoc: bool = _is_enemy_zoc(current.x, current.y, unit.faction)
		var current_terrain: String = String(tile_lookup.get(current_key, ""))
		var neighbors: Array[Vector2i] = _neighbors(current)

		for neighbor: Vector2i in neighbors:
			var neighbor_key: String = _tile_key(neighbor.x, neighbor.y)

			# Debug accumulators
			var reason: String = ""
			var dbg_terrain_passable: bool = false
			var dbg_has_unit: bool = false
			var dbg_unit_is_opposing: bool = false
			var dbg_unit_is_allied: bool = false
			var dbg_has_city: bool = false
			var dbg_city_faction: String = ""
			var dbg_neighbor_in_zoc: bool = false
			var dbg_zoc_stop: bool = false
			var dbg_cost_ok: bool = false
			var dbg_can_be_transit: bool = false
			var dbg_add_to_reachable: bool = false
			var dbg_add_to_frontier: bool = false
			var dbg_reroute: bool = false
			var dbg_allied_cost: int = -1
			var dbg_new_cost: int = -1

			if not tile_lookup.has(neighbor_key):
				reason = "no_tile"
				if debug_enabled:
					print("REACHABILITY_CHECK unit=%s qr=(%d,%d) target=(%d,%d) reason=%s" % [unit.unit_name, current.x, current.y, neighbor.x, neighbor.y, reason])
				continue

			if not _can_unit_enter_city_tile(unit, neighbor_key, unit, true):
				reason = "city_entry_blocked"
				if debug_enabled:
					print("REACHABILITY_CHECK unit=%s qr=(%d,%d) target=(%d,%d) reason=%s" % [unit.unit_name, current.x, current.y, neighbor.x, neighbor.y, reason])
				continue
			if not _can_unit_enter_township_tile(unit, neighbor_key, unit):
				continue

			var terrain: String = String(tile_lookup.get(neighbor_key, ""))
			if not _terrain_passable_for_unit(terrain, unit):
				reason = "terrain_impassable"
				if debug_enabled:
					print("REACHABILITY_CHECK unit=%s qr=(%d,%d) target=(%d,%d) terrain=%s reason=%s" % [unit.unit_name, current.x, current.y, neighbor.x, neighbor.y, terrain, reason])
				continue
			dbg_terrain_passable = true

			# Check dual-slot occupancy: use unified function
			var occ: Dictionary = _get_tile_occupancy_for_unit(unit, neighbor_key)
			dbg_has_unit = occ.get("combat_unit", null) != null or occ.get("engineer", null) != null

			if occ.get("can_enter", false):
				# Unit can stop or transit here
				var occ_reason: String = String(occ.get("reason", ""))

				if occ_reason == "friendly_combat_present" or occ_reason == "friendly_engineer_present":
					# Dual-slot friendly: both stoppable AND transit
					dbg_unit_is_allied = false
					var neighbor_has_road: bool = bool(road_lookup.get(neighbor_key, false))
					var transit_cost: int = current_cost + _terrain_move_cost_between(current_terrain, terrain, neighbor_has_road, unit)
					if not best_expand_cost.has(neighbor_key) or transit_cost < int(best_expand_cost.get(neighbor_key, 0)):
						best_expand_cost[neighbor_key] = transit_cost
						best_river_extra[neighbor_key] = current_river_extra
						best_bridge_crossing[neighbor_key] = current_bridge_crossing
						dbg_add_to_frontier = true
						frontier.append(neighbor)
					dbg_can_be_transit = true
					# Fall through to empty-tile logic below for adding to result
				else:
					# Self-occupied or empty: fall through
					pass
			else:
				# Blocked as final destination - check if transit is still allowed
				var occ_reason: String = String(occ.get("reason", ""))
				if occ_reason == "enemy_occupied":
					reason = "opposing_unit_block"
					if debug_enabled:
						print("REACHABILITY_CHECK unit=%s qr=(%d,%d) target=(%d,%d) reason=%s" % [unit.unit_name, current.x, current.y, neighbor.x, neighbor.y, reason])
					continue
				elif occ_reason == "combat_occupied":
					# Second combat unit: can transit through (same faction), cannot stop
					var occupying_combat: UnitMarker = occ.get("combat_unit", null)
					if occupying_combat != null and not _is_zoc_opposing_faction(unit.faction, occupying_combat.faction):
						# Friendly combat unit: allow transit but NOT stop
						reason = "friendly_combat_transit_only"
						var neighbor_has_road: bool = bool(road_lookup.get(neighbor_key, false))
						var transit_cost: int = current_cost + _terrain_move_cost_between(current_terrain, terrain, neighbor_has_road, unit)
						if not best_expand_cost.has(neighbor_key) or transit_cost < int(best_expand_cost.get(neighbor_key, 0)):
							best_expand_cost[neighbor_key] = transit_cost
							best_river_extra[neighbor_key] = current_river_extra
							best_bridge_crossing[neighbor_key] = current_bridge_crossing
							dbg_add_to_frontier = true
							dbg_can_be_transit = true
							frontier.append(neighbor)
						if debug_enabled:
							print("REACHABILITY_CHECK unit=%s qr=(%d,%d) target=(%d,%d) reason=%s frontier=%s cost=%d" % [unit.unit_name, current.x, current.y, neighbor.x, neighbor.y, reason, str(dbg_add_to_frontier), transit_cost])
						# Do NOT fall through to result (can't stop here)
						continue
					else:
						reason = "opposing_unit_block"
						if debug_enabled:
							print("REACHABILITY_CHECK unit=%s qr=(%d,%d) target=(%d,%d) reason=%s" % [unit.unit_name, current.x, current.y, neighbor.x, neighbor.y, reason])
						continue
				elif occ_reason == "engineer_occupied":
					# Second engineer: completely blocked
					reason = "engineer_occupied_block"
					if debug_enabled:
						print("REACHABILITY_CHECK unit=%s qr=(%d,%d) target=(%d,%d) reason=%s" % [unit.unit_name, current.x, current.y, neighbor.x, neighbor.y, reason])
					continue
				else:
					reason = occ_reason
					if debug_enabled:
						print("REACHABILITY_CHECK unit=%s qr=(%d,%d) target=(%d,%d) reason=%s" % [unit.unit_name, current.x, current.y, neighbor.x, neighbor.y, reason])
					continue

			# If we reach here with a friendly dual-slot unit, fall through to empty-tile logic
			# No early continue

			dbg_neighbor_in_zoc = _is_enemy_zoc(neighbor.x, neighbor.y, unit.faction)
			dbg_zoc_stop = dbg_neighbor_in_zoc
			var zoc_stop: bool = dbg_zoc_stop
			var ford_step_type: String = _scenario_ford_step_type(current.x, current.y, neighbor.x, neighbor.y)
			var movement_end: bool = (ford_step_type == "exit") or (ford_step_type.is_empty() and _movement_ends_after_step(current_terrain, terrain, unit))
			var is_embark: bool = ford_step_type.is_empty() and _is_embark_step(current_terrain, terrain, unit)
			var is_disembark: bool = ford_step_type.is_empty() and _is_disembark_step(current_terrain, terrain, unit)

			var neighbor_has_road: bool = bool(road_lookup.get(neighbor_key, false))
			var river_extra_cost: int = _river_extra_move_cost(current.x, current.y, neighbor.x, neighbor.y, unit)
			var bridge_crossing: bool = river_extra_cost == 0 and not _is_navy_unit(unit) and not _is_water_terrain(current_terrain) and not _is_water_terrain(terrain) and _has_bridge_between(current.x, current.y, neighbor.x, neighbor.y)
			var river_extra_total: int = current_river_extra + river_extra_cost
			var bridge_crossing_total: bool = current_bridge_crossing or bridge_crossing
			var new_cost: int = current_cost + _terrain_move_cost_between(current_terrain, terrain, neighbor_has_road, unit) + river_extra_cost + _scenario_ford_extra_cost(ford_step_type)
			dbg_new_cost = new_cost
			if new_cost > move_limit:
				reason = "movement_insufficient"
				if debug_enabled:
					print("REACHABILITY_CHECK unit=%s qr=(%d,%d) target=(%d,%d) terrain=%s cost=%d limit=%d reason=%s" % [unit.unit_name, current.x, current.y, neighbor.x, neighbor.y, terrain, new_cost, move_limit, reason])
				continue
			dbg_cost_ok = true

			if not best_cost.has(neighbor_key) or new_cost < int(best_cost.get(neighbor_key, 0)):
				dbg_reroute = true
				best_cost[neighbor_key] = new_cost
				result[neighbor_key] = {
					"cost": new_cost,
					"zoc": dbg_neighbor_in_zoc,
					"zoc_stop": zoc_stop,
					"movement_end": movement_end,
					"embark": is_embark,
					"disembark": is_disembark,
					"river_extra": river_extra_total,
					"bridge_crossing": bridge_crossing_total,
					"ford_crossing": not ford_step_type.is_empty(),
					"from_key": current_key
				}
				dbg_add_to_reachable = true

			#if zoc_stop or movement_end:
			# continue
			var frontier_skipped: bool = false
			if zoc_stop or movement_end:
				frontier_skipped = true
			else:
				if best_expand_cost.has(neighbor_key) and new_cost >= int(best_expand_cost.get(neighbor_key, 0)):
					frontier_skipped = true
				else:
					best_expand_cost[neighbor_key] = new_cost
					best_river_extra[neighbor_key] = river_extra_total
					best_bridge_crossing[neighbor_key] = bridge_crossing_total
					dbg_add_to_frontier = true
					frontier.append(neighbor)

			# Only log for empty-tile candidates (not allied unit transit)
			if debug_enabled and not dbg_has_unit:
				if zoc_stop:
					reason = "reachable_but_zoc_stop"
				else:
					reason = "reachable"
				if not frontier_skipped:
					reason += "_can_transit"
				else:
					reason += "_no_transit"
				if new_cost > move_limit:
					reason = "movement_insufficient"
				print("REACHABILITY_CHECK unit=%s qr=(%d,%d) target=(%d,%d) terrain=%s cost=%d limit=%d zoc=%s zoc_stop=%s reachable=%s frontier=%s reason=%s" % [
					unit.unit_name, current.x, current.y, neighbor.x, neighbor.y, terrain, new_cost, move_limit,
					str(dbg_neighbor_in_zoc), str(dbg_zoc_stop),
					str(dbg_add_to_reachable), str(dbg_add_to_frontier), reason
				])

	# Target-specific diagnostic for (2,6)
	if debug_enabled:
		var target_key_26: String = "2,6"
		if result.has(target_key_26):
			var rd_26: Dictionary = result[target_key_26] as Dictionary
			print("TARGET_DIAG target=(2,6) reachable=true cost=%d zoc=%s zoc_stop=%s" % [
				int(rd_26.get("cost", -1)), str(rd_26.get("zoc", false)), str(rd_26.get("zoc_stop", false))
			])
		else:
			print("TARGET_DIAG target=(2,6) reachable=false reason=not_in_result")

	return result


func _lowest_cost_frontier_index(frontier: Array[Vector2i], best_cost: Dictionary) -> int:
	var best_index: int = 0
	var best_value: int = 999999

	for index: int in range(frontier.size()):
		var coord: Vector2i = frontier[index]
		var key: String = _tile_key(coord.x, coord.y)
		var cost: int = int(best_cost.get(key, 999999))
		if cost < best_value:
			best_value = cost
			best_index = index

	return best_index


func _neighbors(center: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	result.append(Vector2i(center.x + 1, center.y))
	result.append(Vector2i(center.x + 1, center.y - 1))
	result.append(Vector2i(center.x, center.y - 1))
	result.append(Vector2i(center.x - 1, center.y))
	result.append(Vector2i(center.x - 1, center.y + 1))
	result.append(Vector2i(center.x, center.y + 1))
	return result


func _terrain_move_cost(terrain: String, unit: UnitMarker) -> int:
	var terrain_value: Variant = terrain_config.get(terrain, {})
	if typeof(terrain_value) != TYPE_DICTIONARY:
		return 1

	var terrain_data: Dictionary = terrain_value as Dictionary
	if unit != null and unit.unit_class == "cavalry" and terrain_data.has("cavalry_move_cost"):
		return int(terrain_data.get("cavalry_move_cost", terrain_data.get("move_cost", 1)))

	return int(terrain_data.get("move_cost", 1))


func _terrain_move_cost_between(from_terrain: String, to_terrain: String, to_has_road: bool, unit: UnitMarker) -> int:
	if _is_land_water_transition(from_terrain, to_terrain, unit):
		return 3

	if _road_applies_to_terrain(to_terrain, to_has_road, unit):
		if to_terrain == "mountain":
			return 2
		return 1

	var cost: int = _terrain_move_cost(to_terrain, unit)
	var rainforest_movement: Dictionary = AbilityRegistry.find_ability(unit.abilities, "rainforest_movement")
	if not rainforest_movement.is_empty() and to_terrain in ["forest", "forest_hill", "rainforest", "rainforest_hill"]:
		cost = maxi(int(rainforest_movement.get("minimum", 1)), cost - int(rainforest_movement.get("amount", 1)))
	var general_discount: Dictionary = AbilityRegistry.find_ability(unit.abilities, "terrain_move_discount")
	if not general_discount.is_empty() and cost > int(general_discount.get("threshold", 1)):
		# The existing movement grid uses integer action points; a formal half-point
		# discount is represented as the next lower playable integer cost.
		cost = maxi(1, floori(float(cost) - float(general_discount.get("amount", 0.5))))
	return cost


func _terrain_passable_for_unit(terrain: String, unit: UnitMarker) -> bool:
	if battle_scenario_director != null:
		var scenario_override := battle_scenario_director.scenario_terrain_passable_override(terrain, unit)
		if scenario_override >= 0:
			return scenario_override == 1
	var terrain_value: Variant = terrain_config.get(terrain, {})
	if typeof(terrain_value) != TYPE_DICTIONARY:
		return true

	var terrain_data: Dictionary = terrain_value as Dictionary
	if not bool(terrain_data.get("passable", true)):
		return false

	if unit != null and unit.unit_class == "navy" and unit.transported_unit_data.is_empty():
		return bool(terrain_data.get("navy_passable", false))

	if _is_water_terrain(terrain):
		return true

	return bool(terrain_data.get("land_passable", true))


func _movement_ends_after_step(from_terrain: String, to_terrain: String, unit: UnitMarker) -> bool:
	return _is_land_water_transition(from_terrain, to_terrain, unit)


func _is_embark_step(from_terrain: String, to_terrain: String, unit: UnitMarker) -> bool:
	return unit != null and unit.transported_unit_data.is_empty() and not _is_navy_unit(unit) and not _is_water_terrain(from_terrain) and _is_water_terrain(to_terrain)


func _is_disembark_step(from_terrain: String, to_terrain: String, unit: UnitMarker) -> bool:
	return unit != null and not unit.transported_unit_data.is_empty() and _is_water_terrain(from_terrain) and not _is_water_terrain(to_terrain)


func _is_land_water_transition(from_terrain: String, to_terrain: String, unit: UnitMarker) -> bool:
	return _is_embark_step(from_terrain, to_terrain, unit) or _is_disembark_step(from_terrain, to_terrain, unit)


func _is_water_terrain(terrain: String) -> bool:
	var terrain_data: Dictionary = terrain_config.get(terrain, {}) as Dictionary
	if String(terrain_data.get("category", "")) == "water":
		return true
	return terrain == "water" or terrain == "lake" or terrain == "ocean_shallow" or terrain == "ocean_deep"


func _is_navy_unit(unit: UnitMarker) -> bool:
	return unit != null and unit.unit_class == "navy"


func _transform_unit_for_transport(unit: UnitMarker) -> void:
	if unit == null or not is_instance_valid(unit) or not unit.transported_unit_data.is_empty() or unit.unit_class == "navy":
		return
	var original: Dictionary = {
		"unit_id": unit.unit_id,
		"unit_name": unit.unit_name,
		"unit_class": unit.unit_class,
		"categories": unit.categories.duplicate(true),
		"tags": unit.tags.duplicate(true),
		"attack_profiles": unit.attack_profiles.duplicate(true),
		"abilities": unit.abilities.duplicate(true),
		"attack": unit.attack,
		"attack_type": unit.attack_type,
		"physical_armor": unit.physical_armor,
		"magic_armor": unit.magic_armor,
		"move": unit.move,
		"vision_radius": unit.vision_radius,
		"vision_terrain_modifiers": unit.vision_terrain_modifiers.duplicate(true),
		"max_hp": unit.max_hp,
		"housing": unit.housing,
		"housing_mode": unit.housing_mode,
		"placeholder_symbol": unit.placeholder_symbol,
	}
	var hp_ratio: float = float(unit.hp) / maxf(1.0, float(unit.max_hp))
	var transport: Dictionary = _unit_data_for_id("transport_ship")
	if transport.is_empty():
		return
	unit.transported_unit_data = original
	unit.unit_id = "transport_ship"
	unit.unit_name = String(transport.get("display_name", transport.get("name", "运输船")))
	unit.unit_class = String(transport.get("class", "navy"))
	unit.categories = (transport.get("categories", ["navy", "transport"]) as Array).duplicate(true)
	unit.tags = (transport.get("tags", []) as Array).duplicate(true)
	unit.attack_profiles = (transport.get("attack_profiles", []) as Array).duplicate(true)
	unit.abilities = (transport.get("abilities", []) as Array).duplicate(true)
	unit.attack = int(transport.get("attack", 0))
	unit.attack_type = String(transport.get("attack_type", "physical"))
	unit.physical_armor = float(transport.get("armor_physical", 0.0))
	unit.magic_armor = float(transport.get("armor_magic", 0.0))
	unit.move = int(transport.get("move_points", 4))
	# The transformation-only transport template historically declared hp_max=0.
	# Resolve that invalid template to the authored ferry durability so embarking
	# does not turn a healthy land unit into a one-hit/zero-HP entity.
	unit.max_hp = maxi(DEFAULT_TRANSPORT_HP, int(transport.get("hp_max", 0)))
	unit.hp = maxi(1, roundi(float(unit.max_hp) * hp_ratio))
	unit.housing_mode = "inherited"
	unit.inherited_housing = int(original.get("housing", 0))
	unit.placeholder_symbol = String(transport.get("placeholder_symbol", "运"))
	unit.queue_redraw()
	print("[FERRY_DEBUG] embark runtime_id=%s carried_unit=%s transport_hp=%d/%d" % [unit.runtime_id, String(original.get("unit_id", "")), unit.hp, unit.max_hp])


func _restore_transported_unit(unit: UnitMarker) -> void:
	if unit == null or not is_instance_valid(unit) or unit.transported_unit_data.is_empty():
		return
	var original: Dictionary = unit.transported_unit_data.duplicate(true)
	var hp_ratio: float = float(unit.hp) / maxf(1.0, float(unit.max_hp))
	unit.unit_id = String(original.get("unit_id", unit.unit_id))
	unit.unit_name = String(original.get("unit_name", unit.unit_name))
	unit.unit_class = String(original.get("unit_class", unit.unit_class))
	unit.categories = (original.get("categories", []) as Array).duplicate(true)
	unit.tags = (original.get("tags", []) as Array).duplicate(true)
	unit.attack_profiles = (original.get("attack_profiles", []) as Array).duplicate(true)
	unit.abilities = (original.get("abilities", []) as Array).duplicate(true)
	unit.attack = int(original.get("attack", unit.attack))
	unit.attack_type = String(original.get("attack_type", unit.attack_type))
	unit.physical_armor = float(original.get("physical_armor", unit.physical_armor))
	unit.magic_armor = float(original.get("magic_armor", unit.magic_armor))
	unit.move = int(original.get("move", unit.move))
	unit.vision_radius = maxi(0, int(original.get("vision_radius", unit.vision_radius)))
	unit.vision_terrain_modifiers = (original.get("vision_terrain_modifiers", unit.vision_terrain_modifiers) as Dictionary).duplicate(true)
	unit.max_hp = int(original.get("max_hp", unit.max_hp))
	unit.hp = maxi(1, roundi(float(unit.max_hp) * hp_ratio))
	unit.housing = int(original.get("housing", unit.housing))
	unit.housing_mode = String(original.get("housing_mode", "fixed"))
	unit.placeholder_symbol = String(original.get("placeholder_symbol", unit.placeholder_symbol))
	unit.transported_unit_data.clear()
	unit.queue_redraw()
	print("[FERRY_DEBUG] disembark runtime_id=%s restored_unit=%s unit_hp=%d/%d" % [unit.runtime_id, unit.unit_id, unit.hp, unit.max_hp])


func _road_applies_to_terrain(terrain: String, has_road: bool, unit: UnitMarker) -> bool:
	if not has_road:
		return false
	if _is_navy_unit(unit):
		return false
	if _is_water_terrain(terrain):
		return false
	if not _terrain_passable_for_unit(terrain, unit):
		return false

	return true


func _show_reachable_tiles() -> void:
	for key_value: Variant in reachable_tiles.keys():
		var key: String = String(key_value)
		var tile_value: Variant = tile_nodes.get(key, null)
		if tile_value == null:
			continue

		var tile: HexTile = tile_value as HexTile
		var reachable_value: Variant = reachable_tiles.get(key, {})
		var is_zoc: bool = false
		if typeof(reachable_value) == TYPE_DICTIONARY:
			var reachable_data: Dictionary = reachable_value as Dictionary
			is_zoc = bool(reachable_data.get("zoc", false))
		tile.set_move_highlight_type(is_zoc)


func _clear_highlights() -> void:
	hovered_attack_target = null

	for key_value: Variant in reachable_tiles.keys():
		var key: String = String(key_value)
		var tile_value: Variant = tile_nodes.get(key, null)
		if tile_value == null:
			continue

		var tile: HexTile = tile_value as HexTile
		tile.set_move_highlighted(false)

	reachable_tiles.clear()

	for key_value: Variant in attack_targets.keys():
		var key: String = String(key_value)
		var tile_value: Variant = tile_nodes.get(key, null)
		if tile_value == null:
			continue

		var tile: HexTile = tile_value as HexTile
		tile.set_attack_highlighted(false)

	attack_targets.clear()

	# All three target dictionaries share the red attack highlight. Clear every
	# mode here so a unit death or selection change cannot leave stale targets.
	_exit_wall_attack_mode()
	_exit_province_defense_attack_mode()


func _clear_selection(log_deselected: bool = false) -> void:
	preview_target_locked_by_ui = false
	preview_context.clear()
	_exit_wall_attack_mode()
	_clear_highlights()
	_clear_province_selection()
	_hide_engineer_action_buttons()
	if general_roster_panel != null and is_instance_valid(general_roster_panel):
		general_roster_panel.hide_roster()
	if selected_unit != null and is_instance_valid(selected_unit):
		var deselected_name: String = selected_unit.unit_name
		selected_unit.set_selected(false)
		if log_deselected:
			print("Unit deselected: %s" % deselected_name)
	selected_unit = null
	selected_unit_id = ""
	selected_unit_cell_key = ""
	unit_action_revision += 1
	if battle_panel != null:
		battle_panel.clear_state()
	_refresh_context_action_bar()
	_update_undo_button()


func _clear_province_selection() -> void:
	_hide_pillage_button()
	_exit_province_build_placement_mode("panel_closed")
	if province_overlay != null:
		province_overlay.clear_selection()
	_hide_province_info_panel()
	_hide_province_build_panel()
	_hide_province_build_shortcut()


func _compute_map_bounds() -> void:
	var min_x: float = INF
	var min_y: float = INF
	var max_x: float = -INF
	var max_y: float = -INF
	for tk: String in tile_nodes.keys():
		var tile_node: HexTile = tile_nodes[tk] as HexTile
		if tile_node == null:
			continue
		var pos: Vector2 = tile_node.position
		min_x = min(min_x, pos.x)
		min_y = min(min_y, pos.y)
		max_x = max(max_x, pos.x)
		max_y = max(max_y, pos.y)
	if tile_nodes.is_empty():
		map_pixel_bounds = Rect2()
		map_bounds = Rect2()
		map_pan_canvas_rect = Rect2()
		map_initial_center = Vector2.ZERO
		return

	map_pixel_bounds = Rect2(
		Vector2(min_x, min_y),
		Vector2(max_x - min_x, max_y - min_y)
	)
	map_initial_center = Vector2((min_x + max_x) * 0.5, (min_y + max_y) * 0.5)

	# Encoding-damaged comment removed.
	var margin: float = hex_size * 2.0
	map_bounds = Rect2(
		min_x - margin,
		min_y - margin,
		(max_x - min_x) + margin * 2.0,
		(max_y - min_y) + margin * 2.0
	)
	map_pan_canvas_rect = Rect2(map_bounds.position - map_bounds.size * 0.25, map_bounds.size * 1.5)


func _initialize_map_camera_view() -> void:
	var cam := get_node_or_null("../MapCamera") as Camera2D
	if cam == null:
		return
	if map_bounds.size.x <= 0.0 or map_bounds.size.y <= 0.0:
		return

	if cam.has_method("set_zoom_limits"):
		cam.call("set_zoom_limits", MAP_CAMERA_MIN_ZOOM, MAP_CAMERA_MAX_ZOOM)
	cam.cinematic_position_clamp = Callable(self, "clamp_camera_world_position")

	map_initial_zoom = clamp(MAP_CAMERA_INITIAL_ZOOM, MAP_CAMERA_MIN_ZOOM, MAP_CAMERA_MAX_ZOOM)

	var initial_focus := map_initial_center
	for value: Variant in unit_lookup.values():
		var candidate := value as UnitMarker
		if candidate != null and is_instance_valid(candidate) and String(candidate.get_meta("scenario_group", "")) == "player_reinforcement":
			initial_focus = candidate.global_position
			break
	cam.position = initial_focus
	cam.zoom = Vector2(map_initial_zoom, map_initial_zoom)
	_clamp_camera_position()


func _print_large_map_view_debug() -> void:
	if large_map_view_debug_printed:
		return
	large_map_view_debug_printed = true

	var q_values: Array[int] = []
	var r_values: Array[int] = []
	for key_value: Variant in tile_lookup.keys():
		var key: String = String(key_value)
		var parts: PackedStringArray = key.split(",")
		if parts.size() < 2:
			continue
		q_values.append(int(parts[0]))
		r_values.append(int(parts[1]))

	var q_min: int = 0
	var q_max: int = 0
	var r_min: int = 0
	var r_max: int = 0
	if not q_values.is_empty():
		q_min = q_values.min()
		q_max = q_values.max()
	if not r_values.is_empty():
		r_min = r_values.min()
		r_max = r_values.max()

	print("MAP_VIEW_DEBUG path=%s" % map_source_path)
	print("MAP_VIEW_DEBUG tiles=%d" % tile_lookup.size())
	print("MAP_VIEW_DEBUG q_range=%d..%d" % [q_min, q_max])
	print("MAP_VIEW_DEBUG r_range=%d..%d" % [r_min, r_max])
	print("MAP_VIEW_DEBUG pixel_bounds=(%.1f,%.1f)-(%.1f,%.1f) size=(%.1f,%.1f)" % [
		map_pixel_bounds.position.x,
		map_pixel_bounds.position.y,
		map_pixel_bounds.position.x + map_pixel_bounds.size.x,
		map_pixel_bounds.position.y + map_pixel_bounds.size.y,
		map_pixel_bounds.size.x,
		map_pixel_bounds.size.y
	])
	print("MAP_VIEW_DEBUG initial_center=(%.1f,%.1f)" % [
		map_initial_center.x,
		map_initial_center.y
	])
	print("MAP_VIEW_DEBUG initial_zoom=%.3f" % map_initial_zoom)
	print("MAP_VIEW_DEBUG pan_target=Camera2D")


func set_tabletop_camera_viewport_size(viewport_size: Vector2) -> void:
	tabletop_camera_viewport_size = viewport_size if viewport_size.x > 0.0 and viewport_size.y > 0.0 else Vector2.ZERO
	var cam := get_node_or_null("../MapCamera") as MapCamera
	if cam != null and cam.has_method("set_camera_viewport_size"):
		cam.set_camera_viewport_size(tabletop_camera_viewport_size)
	_clamp_camera_position()


func clamp_camera_world_position(desired: Vector2) -> Vector2:
	return _clamp_camera_world_position(desired, false)


func _clamp_camera_world_position(desired: Vector2, allow_overscroll: bool) -> Vector2:
	if map_pan_canvas_rect.size.x > 0.0 and map_pan_canvas_rect.size.y > 0.0:
		return Vector2(
			clampf(desired.x, map_pan_canvas_rect.position.x, map_pan_canvas_rect.end.x),
			clampf(desired.y, map_pan_canvas_rect.position.y, map_pan_canvas_rect.end.y)
		)
	if map_bounds.size.x <= 0.0 or map_bounds.size.y <= 0.0:
		return desired
	var cam := get_node_or_null("../MapCamera") as MapCamera
	if cam == null:
		return desired
	var viewport_size := tabletop_camera_viewport_size if tabletop_camera_viewport_size.x > 0.0 and tabletop_camera_viewport_size.y > 0.0 else get_viewport_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return map_bounds.get_center()
	var half_view := (viewport_size / cam.zoom) * 0.5
	var visible_world_size := viewport_size / cam.zoom
	var fixed_padding := _pan_overscroll_world() if allow_overscroll else Vector2.ZERO
	# Overscroll is a world-space distance derived from hex spacing. It is not
	# divided by zoom, so the camera center can move the same number of hexes at
	# zoom-out, default, and zoom-in.
	var x_min := map_bounds.position.x + half_view.x
	var x_max := map_bounds.end.x - half_view.x
	var y_min := map_bounds.position.y + half_view.y
	var y_max := map_bounds.end.y - half_view.y
	if map_bounds.size.x <= visible_world_size.x:
		desired.x = map_bounds.get_center().x
	else:
		desired.x = clampf(desired.x, x_min - fixed_padding.x, x_max + fixed_padding.x)
	if map_bounds.size.y <= visible_world_size.y:
		desired.y = map_bounds.get_center().y
	else:
		desired.y = clampf(desired.y, y_min - fixed_padding.y, y_max + fixed_padding.y)
	return desired


func _pan_overscroll_world() -> Vector2:
	return map_bounds.size * 0.25


func get_pan_overscroll_world() -> Vector2:
	return map_bounds.size * 0.25


func focus_world_position_clamped(target_position: Vector2, duration: float = 0.65) -> void:
	var cam := get_node_or_null("../MapCamera") as MapCamera
	if cam != null:
		cam.focus_world_position(clamp_camera_world_position(target_position), duration)


func _player_turn_camera_focus_blocked() -> bool:
	if battle_scenario_director != null and battle_scenario_director.has_method("player_turn_camera_focus_blocked"):
		return bool(battle_scenario_director.call("player_turn_camera_focus_blocked"))
	return false


func _live_player_units() -> Array[UnitMarker]:
	var result: Array[UnitMarker] = []
	for lookup_value: Variant in [unit_lookup, engineer_lookup]:
		var lookup: Dictionary = lookup_value as Dictionary
		for value: Variant in lookup.values():
			var unit := value as UnitMarker
			if unit != null and is_instance_valid(unit) and unit.hp > 0 and _is_player_controlled(unit) and not result.has(unit):
				result.append(unit)
	return result


func _request_player_turn_camera_return(reason: String = "phase_start") -> void:
	if current_phase != "Player Turn" or _player_turn_camera_focus_pending:
		return
	_player_turn_camera_focus_pending = true
	call_deferred("_perform_player_turn_camera_return", reason)


func _perform_player_turn_camera_return(reason: String) -> void:
	_player_turn_camera_focus_pending = false
	if current_phase != "Player Turn" or _player_turn_camera_focus_blocked():
		return
	var units := _live_player_units()
	if units.is_empty():
		return
	var target: UnitMarker = null
	var target_reason := ""
	if last_selected_player_unit != null and is_instance_valid(last_selected_player_unit) and last_selected_player_unit.hp > 0 and _is_player_controlled(last_selected_player_unit):
		target = last_selected_player_unit
		target_reason = "last_selected"
	elif last_operated_player_unit != null and is_instance_valid(last_operated_player_unit) and last_operated_player_unit.hp > 0 and _is_player_controlled(last_operated_player_unit):
		target = last_operated_player_unit
		target_reason = "last_operated"
	else:
		var groups: Dictionary = {}
		for unit: UnitMarker in units:
			var group_id := String(unit.get_meta("scenario_group", ""))
			if not group_id.is_empty():
				groups[group_id] = int(groups.get(group_id, 0)) + 1
		var best_group := ""
		var best_count := 0
		for group_id: String in groups.keys():
			if int(groups[group_id]) > best_count:
				best_group = group_id
				best_count = int(groups[group_id])
		if not best_group.is_empty():
			var cluster := units.filter(func(candidate: UnitMarker) -> bool: return String(candidate.get_meta("scenario_group", "")) == best_group)
			var cluster_center := Vector2.ZERO
			for candidate: UnitMarker in cluster:
				cluster_center += candidate.position
			target = cluster[0] if not cluster.is_empty() else units[0]
			target_reason = "primary_cluster"
			focus_world_position_clamped(cluster_center / maxf(1.0, float(cluster.size())), 0.65)
		else:
			var centroid := Vector2.ZERO
			for unit: UnitMarker in units:
				centroid += unit.position
			focus_world_position_clamped(centroid / float(units.size()), 0.65)
			target = units[0]
			target_reason = "player_centroid"
	var camera := get_node_or_null("../MapCamera") as MapCamera
	var before := camera.position if camera != null else Vector2.ZERO
	var zoom_before := camera.zoom.x if camera != null else 1.0
	if target_reason in ["last_selected", "last_operated"]:
		focus_world_position_clamped(target.position, 0.65)
	var after := clamp_camera_world_position(target.position) if camera != null else target.position
	print("[PlayerTurnFocus] target_unit_id=%s target_coord=(%d,%d) focus_reason=%s phase_reason=%s camera_position_before=%s camera_position_after=%s zoom_before=%.3f zoom_after=%.3f" % [target.runtime_id, target.q, target.r, target_reason, reason, str(before), str(after), zoom_before, camera.zoom.x if camera != null else 1.0])


func is_visual_initialization_ready(screen_layer: Variant) -> bool:
	if tile_lookup.is_empty() or fog_of_war == null or not fog_initial_refresh_done:
		return false
	if screen_layer == null:
		return false
	var live_units := 0
	for unit_value: Variant in unit_lookup.values():
		var unit := unit_value as UnitMarker
		if unit != null and is_instance_valid(unit) and unit.hp > 0:
			live_units += 1
	var proxies_value: Variant = screen_layer.get("proxies")
	return proxies_value is Dictionary and (proxies_value as Dictionary).size() >= live_units


func _stage_restart_log(step: String, details: String = "") -> void:
	var battle_context := get_node_or_null("/root/BattleContext")
	if battle_context == null or not battle_context.has_method("is_campaign_session") or not bool(battle_context.call("is_campaign_session")):
		return
	var active_present := FileAccess.file_exists("user://active_battle_save.json")
	print("[STAGE_RESTART] step=%s chapter_id=%s stage_id=%s difficulty=%s launch_context=%s active_save_present=%s %s" % [step, String(battle_context.get("chapter_id")), String(battle_context.get("stage_id")), String(battle_context.get("difficulty_id")), String(battle_context.get("launch_context")), str(active_present), details])


func _clamp_camera_position(raw_mouse_dx: float = 0.0, converted_pan_dx: float = 0.0) -> void:
	var cam := get_node_or_null("../MapCamera") as Camera2D
	if cam == null:
		return

	# Tabletop pan input uses SubViewport logical pixels. Keep the clamp in
	# that same coordinate space so a stretched render target cannot suppress
	# horizontal movement after zooming.
	var viewport_size: Vector2 = tabletop_camera_viewport_size if tabletop_camera_viewport_size.x > 0.0 and tabletop_camera_viewport_size.y > 0.0 else get_viewport_rect().size
	var visible_world_size: Vector2 = viewport_size / cam.zoom
	var half_view: Vector2 = visible_world_size * 0.5

	var map_left: float = map_bounds.position.x
	var map_right: float = map_bounds.position.x + map_bounds.size.x
	var map_top: float = map_bounds.position.y
	var map_bottom: float = map_bounds.position.y + map_bounds.size.y
	var map_screen_bounds := _map_screen_bounds()
	var safe_rect := Rect2(Vector2.ZERO, viewport_size)
	var x_pan_enabled := map_screen_bounds.size.x > safe_rect.size.x + PAN_SCREEN_EPSILON
	var y_pan_enabled := map_screen_bounds.size.y > safe_rect.size.y + PAN_SCREEN_EPSILON

	# Encoding-damaged comment removed.
	var min_cam_x: float
	var max_cam_x: float
	var x_mode: String

	if x_pan_enabled:
		# Encoding-damaged comment removed.
		min_cam_x = map_left + half_view.x
		max_cam_x = map_right - half_view.x
		x_mode = "large"
	else:
		# 小地图：地图比视口窄，保留两个六边形宽度的可拖动区间
		var center_x: float = (map_left + map_right) * 0.5
		min_cam_x = center_x
		max_cam_x = center_x
		x_mode = "small"

	# 防御：极端情况确保区间不反转
	if min_cam_x > max_cam_x:
		var center_x: float = (map_left + map_right) * 0.5
		min_cam_x = center_x
		max_cam_x = center_x

	# Encoding-damaged comment removed.
	var min_cam_y: float
	var max_cam_y: float
	var y_mode: String

	if y_pan_enabled:
		min_cam_y = map_top + half_view.y
		max_cam_y = map_bottom - half_view.y
		y_mode = "large"
	else:
		var center_y: float = (map_top + map_bottom) * 0.5
		min_cam_y = center_y
		max_cam_y = center_y
		y_mode = "small"

	if min_cam_y > max_cam_y:
		var center_y: float = (map_top + map_bottom) * 0.5
		min_cam_y = center_y
		max_cam_y = center_y

	var requested_x: float = cam.position.x
	var fixed_padding := _pan_overscroll_world()
	var clamped_position := _clamp_camera_world_position(cam.position, true)
	var clamped_x: float = clamped_position.x
	var clamped_y: float = clamped_position.y
	cam.position = clamped_position
	_debug_pan_clamp(raw_mouse_dx, converted_pan_dx, requested_x, clamped_x, min_cam_x - fixed_padding.x, max_cam_x + fixed_padding.x, map_screen_bounds, safe_rect)


func _map_screen_bounds() -> Rect2:
	if map_bounds.size.x <= 0.0 or map_bounds.size.y <= 0.0:
		return Rect2()
	return get_global_transform_with_canvas() * map_bounds


func debug_tabletop_pan_bounds(reason: String = "manual") -> void:
	if not DEBUG_PAN_BOUNDS:
		return
	var cam := get_node_or_null("../MapCamera") as Camera2D
	if cam == null:
		return
	print("[PanBounds] reason=%s zoom=%.4f map_rect=%s expanded_rect=%s current_camera=%s horizontal_margin=%.3f vertical_margin=%.3f" % [
		reason, cam.zoom.x, map_bounds, map_pan_canvas_rect, cam.position,
		map_bounds.size.x * 0.25, map_bounds.size.y * 0.25
	])


func get_map_pan_canvas_audit() -> Dictionary:
	return {
		"map_world_width": map_bounds.size.x,
		"map_world_height": map_bounds.size.y,
		"horizontal_margin": map_bounds.size.x * 0.25,
		"vertical_margin": map_bounds.size.y * 0.25,
		"expanded_rect": map_pan_canvas_rect,
		"bounds_zoom_independent": true,
	}


func _debug_pan_clamp(raw_mouse_dx: float, converted_pan_dx: float, requested_x: float, result_x: float, min_x: float, max_x: float, screen_bounds: Rect2, safe_rect: Rect2) -> void:
	if not DEBUG_PAN_BOUNDS:
		return
	if absf(requested_x - result_x) <= 0.001:
		return
	var cam := get_node_or_null("../MapCamera") as Camera2D
	print("[PanClamp] zoom=%.4f raw_dx=%.3f converted_dx=%.3f requested_x=%.3f result_x=%.3f min_x=%.3f max_x=%.3f screen_width=%.3f safe_width=%.3f" % [
		cam.zoom.x if cam != null else 0.0, raw_mouse_dx, converted_pan_dx, requested_x, result_x, min_x, max_x, screen_bounds.size.x, safe_rect.size.x
	])


func _reconstruct_path(start_key: String, target_key: String, came_from: Dictionary) -> Array[String]:
	var path: Array[String] = []
	var current: String = target_key
	while current != start_key:
		path.append(current)
		current = came_from.get(current, "")
		if current == "":
			return []
	path.reverse()
	return path


func _setup_fog_of_war() -> void:
	fog_of_war = FOG_CONTROLLER_SCRIPT.new() as FogOfWarController
	fog_overlay = FOG_OVERLAY_SCRIPT.new() as FogOfWarOverlay
	add_child(fog_overlay)
	fog_overlay.setup(self, fog_of_war)
	_refresh_fog_of_war()


func _fog_trace(unit: UnitMarker, event: String, old_cell: String = "", destination_cell: String = "", refresh_called: bool = false) -> void:
	if not DEBUG_FOG_MOVE or unit == null or not is_instance_valid(unit):
		return
	var fog_source_cell := "%d,%d" % [unit.q, unit.r]
	var destination_visible := false
	if fog_of_war != null and destination_cell != "":
		destination_visible = fog_of_war.current_visible_cells.has(destination_cell)
	print("[FogTrace] unit=%s unit_type=%s event=%s old_cell=%s destination_cell=%s marker_q=%d marker_r=%d fog_source_cell=%s refresh_called=%s destination_visible=%s" % [
		unit.unit_name,
		unit.unit_class,
		event,
		old_cell,
		destination_cell,
		unit.q,
		unit.r,
		fog_source_cell,
		str(refresh_called),
		str(destination_visible),
	])


func _refresh_fog_of_war(trace_unit: UnitMarker = null, trace_old_cell: String = "", trace_destination_cell: String = "") -> Dictionary:
	if fog_of_war == null:
		return {}
	var refresh_id: int = 0
	if DEBUG_FOG_PERF:
		_fog_perf_refresh_count += 1
		refresh_id = _fog_perf_refresh_count
	_fog_trace(trace_unit, "fog_refresh", trace_old_cell, trace_destination_cell, true)
	var fog_perf: Dictionary = fog_of_war.refresh_visibility(self, DEBUG_FOG_PERF, refresh_id)
	var enemy_visibility_us: int = 0
	var proxy_sync_us: int = 0
	for unit_value: Variant in unit_lookup.values():
		var unit := unit_value as UnitMarker
		if unit != null and is_instance_valid(unit):
			var visibility_start_usec: int = Time.get_ticks_usec()
			# Screen-facing proxies render above the world Fog CanvasItem, so they
			# must follow the cell state directly instead of faction ownership.
			var player_visible := fog_of_war.is_cell_visible(Vector2i(unit.q, unit.r))
			if DEBUG_FOG_PERF:
				enemy_visibility_us += Time.get_ticks_usec() - visibility_start_usec
			var had_previous_visibility: bool = unit.has_meta("fog_player_visible")
			var previous_visibility: bool = bool(unit.get_meta("fog_player_visible", false))
			if not had_previous_visibility or previous_visibility != player_visible:
				var proxy_sync_start_usec: int = Time.get_ticks_usec()
				unit.set_meta("fog_player_visible", player_visible)
				unit.visible = player_visible
				unit.visual_state_changed.emit(unit)
				if DEBUG_FOG_PERF:
					proxy_sync_us += Time.get_ticks_usec() - proxy_sync_start_usec
	if DEBUG_FOG_PERF:
		fog_perf["enemy_visibility_us"] = enemy_visibility_us
		fog_perf["proxy_sync_us"] = proxy_sync_us
	var overlay_prepare_start_usec: int = Time.get_ticks_usec()
	if fog_overlay != null:
		fog_overlay.refresh(fog_perf if DEBUG_FOG_PERF else {})
	if DEBUG_FOG_PERF:
		fog_perf["overlay_prepare_us"] = Time.get_ticks_usec() - overlay_prepare_start_usec
		fog_perf["logical_total_us"] = int(fog_perf.get("controller_total_us", 0)) + int(fog_perf.get("enemy_visibility_us", 0)) + int(fog_perf.get("proxy_sync_us", 0)) + int(fog_perf.get("overlay_prepare_us", 0))
		_print_fog_perf(fog_perf)
	_fog_trace(trace_unit, "overlay_update", trace_old_cell, trace_destination_cell, true)
	fog_initial_refresh_done = true
	return fog_perf


func _print_fog_perf(perf: Dictionary) -> void:
	print("[FogPerf] refresh_id=%d sources=%d enemy_units=%d total_units=%d map_cells=%d visible_cells=%d changed_visible_cells=%d overlay_cells=%d draw_polygons=pending sources_ms=%.3f visible_ms=%.3f explored_ms=%.3f enemy_visibility_ms=%.3f proxy_sync_ms=%.3f overlay_prepare_ms=%.3f queue_redraw_ms=%.3f overlay_ms=pending total_ms=%.3f" % [
		int(perf.get("refresh_id", 0)),
		int(perf.get("friendly_source_count", 0)),
		int(perf.get("enemy_unit_count", 0)),
		int(perf.get("total_unit_count", 0)),
		int(perf.get("map_cell_count", 0)),
		int(perf.get("visible_cell_count", 0)),
		int(perf.get("changed_visible_cell_count", 0)),
		int(perf.get("map_cell_count", 0)),
		float(perf.get("vision_sources_collect_us", 0)) / 1000.0,
		float(perf.get("current_visible_cells_us", 0)) / 1000.0,
		float(perf.get("explored_cells_us", 0)) / 1000.0,
		float(perf.get("enemy_visibility_us", 0)) / 1000.0,
		float(perf.get("proxy_sync_us", 0)) / 1000.0,
		float(perf.get("overlay_prepare_us", 0)) / 1000.0,
		float(perf.get("queue_redraw_us", 0)) / 1000.0,
		float(perf.get("logical_total_us", 0)) / 1000.0,
	])


func _finish_unit_move_animation(animation_token: int) -> void:
	"""Safely clear the animation lock. Only acts if token matches current animation."""
	if animation_token != _unit_move_animation_token:
		return
	is_unit_move_animating = false
	if DEBUG_FOG_MOVE and selected_unit != null and is_instance_valid(selected_unit):
		_fog_trace(selected_unit, "movement_finish", "", _tile_key(selected_unit.q, selected_unit.r), false)


func _face_unit_towards_tile(unit: UnitMarker, target_q: int, target_r: int) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	var target_world_position: Vector2 = origin + HexMathScript.axial_to_pixel(target_q, target_r, hex_size)
	var target_canvas_x: float = (get_global_transform_with_canvas() * target_world_position).x
	unit.face_towards_canvas_x(target_canvas_x)


func _face_units_towards_each_other(first: UnitMarker, second: UnitMarker) -> void:
	if first == null or second == null:
		return
	if not is_instance_valid(first) or not is_instance_valid(second):
		return
	first.face_towards_canvas_x(second.get_global_transform_with_canvas().origin.x)
	second.face_towards_canvas_x(first.get_global_transform_with_canvas().origin.x)


func _animate_unit_along_path(unit: UnitMarker, path: Array[String], step_duration: float) -> void:
	_unit_move_animation_token += 1
	var animation_token: int = _unit_move_animation_token
	is_unit_move_animating = true

	if DEBUG_UNIT_MOVE_ANIMATION:
		print("MOVE_ANIM_START token=%d unit_id=%s path_size=%d is_unit_move_animating=true" % [
			animation_token, unit.unit_name if unit != null else "null", path.size()
		])

	if unit == null or not is_instance_valid(unit):
		_finish_unit_move_animation(animation_token)
		return

	if path.is_empty():
		_finish_unit_move_animation(animation_token)
		return
	var final_parts: PackedStringArray = path[path.size() - 1].split(",")
	if final_parts.size() >= 2:
		_face_unit_towards_tile(unit, int(final_parts[0]), int(final_parts[1]))

	# 工程师移动动画开始前隐藏操作按钮
	if unit.uses_auxiliary_slot:
		_hide_engineer_action_buttons()
	if unit.has_unit_action("move"):
		unit.start_move_animation()

	# 安全超时：防止动画锁永久锁定
	var total_duration: float = float(path.size()) * (step_duration + 0.1) + 2.0
	var safety_timer: SceneTreeTimer = get_tree().create_timer(total_duration)
	safety_timer.timeout.connect(
		func() -> void:
			if animation_token != _unit_move_animation_token:
				return
			if not is_unit_move_animating:
				return
			push_warning("MOVE_ANIM_SAFETY_TIMEOUT token=%d" % animation_token)
			is_unit_move_animating = false
	)

	for step_index: int in range(path.size()):
		if animation_token != _unit_move_animation_token:
			return
		if not is_instance_valid(unit):
			_finish_unit_move_animation(animation_token)
			return

		var step_key: String = path[step_index]
		var parts: PackedStringArray = step_key.split(",")
		if parts.size() < 2:
			continue
		var target_q: int = int(parts[0])
		var target_r: int = int(parts[1])
		var target_pos: Vector2 = origin + HexMathScript.axial_to_pixel(target_q, target_r, hex_size)
		# Movement uses the current segment's screen-projected direction.  A later
		# combat/preview request may supersede this through _face_units_towards_each_other.
		_face_unit_towards_tile(unit, target_q, target_r)

		if DEBUG_UNIT_MOVE_ANIMATION:
			print("MOVE_ANIM_STEP token=%d step=%d/%d target=(%d,%d)" % [
				animation_token, step_index + 1, path.size(), target_q, target_r
			])

		var from_pos := unit.position
		unit.set_meta("movement_visual_trace_sample", -1)
		var tween: Tween = create_tween()
		if bool(unit.get_meta("cinematic_trace_request_usec", 0)):
			print("[CinematicTrace] unit_tween_started usec=%d unit=%s" % [Time.get_ticks_usec(), unit.runtime_id])
			# Tween's first non-zero callback can be deferred until a later frame.
			# Advance a tiny continuous amount now so the proxy's first visible
			# movement belongs to the same rendered frame as the camera request.
			_apply_unit_movement_tick(0.035, unit, from_pos, target_pos, step_index + 1, path.size())
		var movement_tick := _apply_unit_movement_tick.bind(unit, from_pos, target_pos, step_index + 1, path.size())
		tween.tween_method(movement_tick, 0.035 if bool(unit.get_meta("cinematic_trace_request_usec", 0)) else 0.0, 1.0, step_duration)
		await tween.finished

		if animation_token != _unit_move_animation_token:
			return
		if not is_instance_valid(unit):
			_finish_unit_move_animation(animation_token)
			return

		if DEBUG_UNIT_MOVE_ANIMATION:
			print("MOVE_ANIM_STEP_FINISHED token=%d step=%d unit_valid=%s" % [
				animation_token, step_index + 1, str(is_instance_valid(unit))
			])

		var previous_cell := _tile_key(unit.q, unit.r)
		var destination_cell := _tile_key(target_q, target_r)
		_fog_trace(unit, "visual_arrived", previous_cell, destination_cell, false)
		_fog_trace(unit, "cell_commit_before", previous_cell, destination_cell, false)
		_commit_unit_cell(unit, target_q, target_r, previous_cell, destination_cell)
		_fog_trace(unit, "cell_commit_after", previous_cell, destination_cell, false)
		_refresh_fog_of_war(unit, previous_cell, destination_cell)
		_occupancy_audit("movement_finished")

	# Stop visual move animation for any unit that has runtime frames.
	if unit.has_unit_animation():
		unit.stop_move_animation()

	_finish_unit_move_animation(animation_token)
	var final_destination := path[path.size() - 1]
	_release_unit_destination(final_destination, unit)
	if DEBUG_UNIT_MOVE_ANIMATION:
		print("MOVE_ANIM_END token=%d is_unit_move_animating=false" % animation_token)


func _apply_unit_movement_tick(progress: float, unit: UnitMarker, from_position: Vector2, to_position: Vector2, segment_index: int, segment_count: int) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	var clamped_progress := clampf(progress, 0.0, 1.0)
	var continuous_position := from_position.lerp(to_position, clamped_progress)
	if bool(unit.get_meta("cinematic_trace_logical_pending", false)) and continuous_position.distance_squared_to(from_position) > 0.0001:
		unit.set_meta("cinematic_trace_logical_pending", false)
		var request_usec := int(unit.get_meta("cinematic_trace_request_usec", Time.get_ticks_usec()))
		print("[CinematicTrace] logical_unit_first_position_change usec=%d elapsed_usec=%d unit=%s" % [Time.get_ticks_usec(), Time.get_ticks_usec() - request_usec, unit.runtime_id])
	unit.position = continuous_position
	var screen_layer: Variant = get_tree().get_first_node_in_group("screen_facing_unit_layer")
	if screen_layer == null or not is_instance_valid(screen_layer):
		return
	screen_layer.update_unit_movement(unit, continuous_position)
	if DEBUG_MOVEMENT_VISUAL_TRACE:
		var sample := floori(clamped_progress * 10.0)
		var trace_sample := int(unit.get_meta("movement_visual_trace_sample", -1))
		if sample > trace_sample:
			unit.set_meta("movement_visual_trace_sample", sample)
			var proxy := screen_layer.proxies.get(unit.get_instance_id(), null) as UnitScreenVisualProxy
			if proxy != null:
				print("MOVEMENT_VISUAL_TRACE segment=%d/%d t=%.2f map=%s screen=%s span=%.2f body=%s animation=%s frame=%d legacy_root_visible=%s" % [segment_index, segment_count, clamped_progress, str(continuous_position), str(proxy.position), proxy.screen_hex_span, str(proxy.body_size), unit._engineer_sprite.animation if unit._engineer_sprite != null else "none", unit._engineer_sprite.frame if unit._engineer_sprite != null else -1, str(unit.visual_root.visible if unit.visual_root != null else false)])


func _commit_unit_cell(unit: UnitMarker, target_q: int, target_r: int, previous_cell: String, destination_cell: String) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	unit.set_axial_position(target_q, target_r, origin + HexMathScript.axial_to_pixel(target_q, target_r, hex_size))
	if unit.uses_auxiliary_slot:
		if engineer_lookup.get(previous_cell) == unit:
			engineer_lookup.erase(previous_cell)
		engineer_lookup[destination_cell] = unit
	else:
		if unit_lookup.get(previous_cell) == unit:
			unit_lookup.erase(previous_cell)
		unit_lookup[destination_cell] = unit
	_refresh_tile_unit_layout(previous_cell)
	_refresh_tile_unit_layout(destination_cell)


func _move_selected_unit(q: int, r: int) -> void:
	# UI selection may change while the movement tween is awaiting. The
	# transaction must continue with the actor that passed validation.
	var moving_unit: UnitMarker = selected_unit
	if moving_unit == null or not is_instance_valid(moving_unit):
		return
	var moving_unit_runtime_id := moving_unit.runtime_id
	print("[MoveSelectionTrace] move_begin unit_id=%s selected_unit=%s selected_instance_id=%s" % [moving_unit_runtime_id, str(selected_unit != null), str(moving_unit.get_instance_id())])

	var old_key: String = _tile_key(moving_unit.q, moving_unit.r)
	var new_key: String = _tile_key(q, r)
	var is_eng: bool = moving_unit.uses_auxiliary_slot
	if _is_tile_blocked_by_province_defense_building(new_key):
		print("MOVE_BLOCKED_BY_PROVINCE_DEFENSE_BUILDING tile=%s" % new_key)
		return

	var reachable_value: Variant = reachable_tiles.get(new_key, {})
	if typeof(reachable_value) != TYPE_DICTIONARY:
		return
	if not _can_unit_enter_city_tile(moving_unit, new_key, moving_unit, true):
		return
	if not _can_unit_enter_township_tile(moving_unit, new_key, moving_unit):
		return

	# Check dual-slot occupancy before moving
	var occ: Dictionary = _get_tile_occupancy_for_unit(moving_unit, new_key)
	if not occ.get("can_enter", false):
		if DEBUG_DUAL_SLOT_MOVEMENT:
			print("MOVE_BLOCKED unit=%s target=%s reason=%s" % [moving_unit.unit_name, new_key, occ.get("reason", "unknown")])
		return

	var reachable_data: Dictionary = reachable_value as Dictionary
	var move_cost: int = int(reachable_data.get("cost", -1))
	var enters_enemy_zoc: bool = bool(reachable_data.get("zoc", false))
	var movement_end: bool = bool(reachable_data.get("movement_end", false))
	var is_embark: bool = bool(reachable_data.get("embark", false))
	var is_disembark: bool = bool(reachable_data.get("disembark", false))
	var river_extra_cost: int = int(reachable_data.get("river_extra", 0))
	var bridge_crossing: bool = bool(reachable_data.get("bridge_crossing", false))
	var ford_crossing: bool = bool(reachable_data.get("ford_crossing", false))
	if move_cost < 0:
		return

	var old_q: int = moving_unit.q
	var old_r: int = moving_unit.r
	var zoc_stop: bool = enters_enemy_zoc
	var unit_name: String = moving_unit.unit_name
	var undo_data: Dictionary = _build_move_undo_data(moving_unit, old_q, old_r, q, r)
	_fog_trace(moving_unit, "movement_start", _tile_key(old_q, old_r), new_key, false)

	# Reconstruct path from reachable_tiles
	var path: Array[String] = []
	var from_key_data: Dictionary = {}
	for reachable_key_value: Variant in reachable_tiles.keys():
		var rk: String = String(reachable_key_value)
		var rv: Variant = reachable_tiles.get(rk, {})
		if typeof(rv) == TYPE_DICTIONARY:
			var rd: Dictionary = rv as Dictionary
			var fk: String = String(rd.get("from_key", ""))
			if fk != "":
				from_key_data[rk] = fk
	path = _reconstruct_path(old_key, new_key, from_key_data)

	_clear_highlights()

	# If path is empty (adjacent move), just do a single step
	if path.is_empty():
		path.append(new_key)

	# Remove from old position in correct lookup
	if is_eng:
		if engineer_lookup.get(old_key) == moving_unit:
			engineer_lookup.erase(old_key)
	else:
		if unit_lookup.get(old_key) == moving_unit:
			unit_lookup.erase(old_key)

	# Log position before animation starts
	print("MOVE_ANIM_BEFORE unit=%s class=%s old_pos=(%.1f,%.1f) current_pos=(%.1f,%.1f) target_pos=(%.1f,%.1f) path_len=%d" % [
		unit_name, moving_unit.unit_class,
		origin.x + HexMathScript.axial_to_pixel(old_q, old_r, hex_size).x,
		origin.y + HexMathScript.axial_to_pixel(old_q, old_r, hex_size).y,
		moving_unit.position.x, moving_unit.position.y,
		origin.x + HexMathScript.axial_to_pixel(q, r, hex_size).x,
		origin.y + HexMathScript.axial_to_pixel(q, r, hex_size).y,
		path.size()
	])

	# Animate along the path: each tile gets a fixed duration
	var step_duration: float = MOVE_ANIMATION_SECONDS_PER_TILE
	print("[MoveSelectionTrace] before_await unit_id=%s selected_unit=%s" % [moving_unit_runtime_id, str(selected_unit != null and is_instance_valid(selected_unit))])
	await _animate_unit_along_path(moving_unit, path, step_duration)
	print("[MoveSelectionTrace] after_await unit_id=%s selected_unit=%s moving_unit_valid=%s" % [moving_unit_runtime_id, str(selected_unit != null and is_instance_valid(selected_unit)), str(is_instance_valid(moving_unit))])
	if not is_instance_valid(moving_unit):
		_release_unit_destination_by_runtime_id(new_key, moving_unit_runtime_id)
		_clear_highlights()
		_refresh_tile_unit_layout(old_key)
		print("[MoveSelectionTrace] transaction_aborted unit_id=%s reason=actor_invalid" % moving_unit_runtime_id)
		return
	_release_unit_destination_by_runtime_id(new_key, moving_unit_runtime_id)
	if _is_tile_blocked_by_province_defense_building(new_key):
		moving_unit.set_axial_position(old_q, old_r, origin + HexMathScript.axial_to_pixel(old_q, old_r, hex_size))
		if is_eng:
			engineer_lookup[old_key] = moving_unit
		else:
			unit_lookup[old_key] = moving_unit
		_refresh_tile_unit_layout(old_key)
		print("MOVE_COMMIT_BLOCKED_BY_PROVINCE_DEFENSE_BUILDING tile=%s" % new_key)
		return

	moving_unit.tiles_moved_this_turn += path.size()
	_try_deploy_pending_units_after_vacating(old_key)
	var remaining_move: int = moving_unit.move_points_remaining - move_cost
	if remaining_move < 0:
		remaining_move = 0
	if zoc_stop or movement_end:
		remaining_move = 0
	moving_unit.move_points_remaining = remaining_move
	moving_unit.moved = moving_unit.move_points_remaining <= 0

	# 鍙屾Ы鍚屾牸甯冨眬鍒锋柊
	_refresh_tile_unit_layout(old_key)
	_refresh_tile_unit_layout(new_key)

	_refresh_province_info_if_needed_for_tile(new_key)

	print(
		"Unit moved: %s from=(%d,%d) to=(%d,%d) cost=%d remaining=%d"
		% [unit_name, old_q, old_r, q, r, move_cost, moving_unit.move_points_remaining]
	)
	if enters_enemy_zoc:
		print("Entered or moved within enemy ZOC.")
	if zoc_stop:
		print("ZOC stop: movement ended.")
		print("MOVE_STOPPED_BY_ZOC target=%s" % new_key)
	if is_embark:
		_transform_unit_for_transport(moving_unit)
		print(
			"Embark: %s from=(%d,%d) to=(%d,%d) cost=3 movement ended"
			% [unit_name, old_q, old_r, q, r]
		)
	if is_disembark:
		_restore_transported_unit(moving_unit)
		print(
			"Disembark: %s from=(%d,%d) to=(%d,%d) cost=3 movement ended"
			% [unit_name, old_q, old_r, q, r]
		)
	if river_extra_cost > 0:
		print(
			"River crossing: %s from=(%d,%d) to=(%d,%d) extra_cost=%d"
			% [unit_name, old_q, old_r, q, r, river_extra_cost]
		)
	elif bridge_crossing:
		print(
			"Bridge crossing: %s from=(%d,%d) to=(%d,%d)"
			% [unit_name, old_q, old_r, q, r]
		)
	if ford_crossing:
		moving_unit.set_meta("completed_ford_crossing_this_turn", true)
		print("FORD_CROSSING unit=%s from=(%d,%d) to=(%d,%d) remaining=%d" % [unit_name, old_q, old_r, q, r, moving_unit.move_points_remaining])

	_capture_city_if_needed(moving_unit)
	_capture_township_if_needed(moving_unit)
	if _is_player_controlled(moving_unit):
		last_operated_player_unit = moving_unit
	if battle_scenario_director != null:
		battle_scenario_director.notify_unit_moved(moving_unit)
	if game_over:
		return

	if not undo_data.is_empty():
		last_move_undo = undo_data
		_update_undo_button()

	print("[MoveSelectionTrace] move_commit unit_id=%s selected_unit_same=%s" % [moving_unit_runtime_id, str(selected_unit == moving_unit)])
	if selected_unit == moving_unit and is_instance_valid(selected_unit):
		_update_unit_info_panel(moving_unit)

		if moving_unit.move_points_remaining > 0:
			reachable_tiles = _calculate_movement_range(moving_unit)
			_show_reachable_tiles()
			if not moving_unit.has_attacked:
				attack_targets = _calculate_attack_targets(moving_unit)
				if attack_targets.is_empty():
					print("No attack targets in range")
			_show_attack_targets()
		else:
			# Movement exhausted: stay selected, show attack range if not yet attacked
			_clear_highlights()
			if not moving_unit.has_attacked:
				attack_targets = _calculate_attack_targets(moving_unit)
				if attack_targets.is_empty():
					print("No attack targets in range")
				else:
					_show_attack_targets()
			_update_unit_info_panel(moving_unit)
	else:
		# City/province inspection may have intentionally replaced the selection.
		# The move is already committed; do not restore the old selection.
		_clear_highlights()
		print("[MoveSelectionTrace] ui_selection_preserved unit_id=%s" % moving_unit_runtime_id)

	# 移动结束后刷新工程师按钮（仅当仍选中且可操作时显示）
	_refresh_engineer_action_buttons()
	_refresh_province_defense_attack_buttons()


func _build_move_undo_data(unit: UnitMarker, from_q: int, from_r: int, to_q: int, to_r: int) -> Dictionary:
	if current_phase != "Player Turn" or unit.faction != "kingdom":
		return {}

	var data: Dictionary = {
		"unit": unit,
		"from_q": from_q,
		"from_r": from_r,
		"to_q": to_q,
		"to_r": to_r,
		"previous_move_points_remaining": unit.move_points_remaining,
		"previous_tiles_moved_this_turn": unit.tiles_moved_this_turn,
		"captured_city_key": "",
		"previous_city_owner": ""
	}

	var target_key: String = _tile_key(to_q, to_r)
	var city_value: Variant = city_lookup.get(target_key, {})
	if typeof(city_value) == TYPE_DICTIONARY:
		var city_data: Dictionary = city_value as Dictionary
		var previous_owner: String = String(city_data.get("owner", "neutral"))
		var defense_hp: int = _city_current_defense_hp(city_data)
		if previous_owner != unit.faction and defense_hp <= 0 and not _city_has_real_garrison(target_key, unit):
			data["captured_city_key"] = target_key
			data["previous_city_owner"] = previous_owner

	return data


func _clear_undo_move() -> void:
	last_move_undo.clear()
	_update_undo_button()


func _capture_city_if_needed(unit: UnitMarker) -> void:
	if unit == null or not is_instance_valid(unit):
		return

	# Only melee units (range_max == 1) can capture cities
	if unit.range_max > 1:
		return

	var key: String = _tile_key(unit.q, unit.r)
	var city_value: Variant = city_lookup.get(key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return

	var city_data: Dictionary = city_value as Dictionary
	var old_owner: String = String(city_data.get("owner", "neutral"))
	if old_owner == unit.faction:
		return

	var city_name: String = String(city_data.get("name", ""))
	if not _can_unit_enter_city_tile(unit, key, unit, true):
		return

	_clear_city_production_due_to_capture(city_data)
	_set_city_owner_for_key(key, unit.faction, _command_authority_for_unit(unit))
	print("[CityCaptureTrace] unit_id=%s unit_faction=%s unit_controller=%s to_coord=(%d,%d) city_id=%s owner_before=%s owner_after=%s city_hp=%d wall_hp=%d enemy_garrison=%s capture_condition_result=true" % [
		unit.runtime_id,
		unit.faction,
		String(unit.get_meta("controller", "")),
		unit.q,
		unit.r,
		String(city_data.get("id", "")),
		old_owner,
		String(city_data.get("owner_faction", city_data.get("owner", ""))),
		_city_current_defense_hp(city_data),
		int(city_data.get("wall_hp", 0)),
		str(_city_has_real_garrison(key, unit)),
	])
	if battle_scenario_director != null:
		battle_scenario_director.notify_city_captured(String(city_data.get("id", "")), unit)
	city_data["defense_hp"] = 0
	_refresh_city_marker_defense(key, city_data)
	print("City captured: %s owner=%s" % [city_name, _faction_display_name(unit.faction)])
	if unit.faction == "clan":
		print("AI captures city: %s" % city_name)
	if selected_city_key == key:
		_update_city_panel(city_data)

	_check_game_over()


func _capture_township_if_needed(unit: UnitMarker) -> void:
	if unit == null or not is_instance_valid(unit) or unit.range_max > 1:
		return
	var tile_key: String = _tile_key(unit.q, unit.r)
	var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
	if typeof(building_value) != TYPE_DICTIONARY:
		return
	var township: Dictionary = building_value as Dictionary
	if String(township.get("building_type", "")) != "township" or int(township.get("hp", 0)) > 0:
		return
	var controller: String = String(township.get("controller_faction", township.get("owner_faction", "neutral")))
	if controller == unit.faction or not _can_unit_enter_township_tile(unit, tile_key, unit):
		return
	var owner: String = String(township.get("owner_faction", "neutral"))
	township["controller_faction"] = unit.faction
	if unit.faction == owner:
		township["occupied"] = false
		township["occupied_by_faction"] = ""
	else:
		township["occupied"] = true
		township["occupied_by_faction"] = unit.faction
	_sync_province_defense_building_record(tile_key)
	_sync_production_queues_for_province(String(township.get("province_id", "")))
	_refresh_province_building_markers()
	_refresh_city_defense_for_province(String(township.get("province_id", "")))
	_update_housing_label()
	_refresh_province_info_panel()
	print("TOWNSHIP_CAPTURED tile=%s controller=%s owner=%s" % [tile_key, unit.faction, owner])


func _advance_attacker_after_kill(attacker: UnitMarker, target_key: String) -> void:
	# Only melee units (range_max <= 1) advance after a kill
	if attacker.range_max > 1:
		return
	# Don't advance if target hex still has an enemy unit
	if unit_lookup.has(target_key):
		return
	if _is_tile_blocked_by_province_defense_building(target_key):
		return
	var attacker_old_key: String = _tile_key(attacker.q, attacker.r)
	unit_lookup.erase(attacker_old_key)
	var target_coord: Vector2i = _coord_from_key(target_key)
	attacker.set_axial_position(target_coord.x, target_coord.y, origin + HexMathScript.axial_to_pixel(target_coord.x, target_coord.y, hex_size))
	unit_lookup[target_key] = attacker
	_capture_city_if_needed(attacker)
	_capture_township_if_needed(attacker)


func _clear_city_production_due_to_capture(city_data: Dictionary) -> void:
	var had_production: bool = String(city_data.get("current_production", "")) != "" or int(city_data.get("production_turns_remaining", 0)) != 0 or String(city_data.get("pending_unit_id", "")) != ""
	var queues_value: Variant = city_data.get("unit_production_queues", {})
	if typeof(queues_value) == TYPE_DICTIONARY:
		for queue_value: Variant in (queues_value as Dictionary).values():
			if typeof(queue_value) == TYPE_DICTIONARY and String((queue_value as Dictionary).get("current_unit_type", "")) != "":
				had_production = true
	city_data["unit_production_queues"] = {}
	city_data["current_production"] = ""
	city_data["production_turns_remaining"] = 0
	city_data["pending_unit_id"] = ""
	city_data["pending_unit_name"] = ""
	_update_housing_label()
	if had_production:
		print("City production and pending unit cleared due to capture.")


func _set_city_owner_for_key(key: String, new_owner: String, new_authority: String = "") -> void:
	var city_value: Variant = city_lookup.get(key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return

	var city_data: Dictionary = city_value as Dictionary
	var old_owner := String(city_data.get("owner_faction", city_data.get("owner", "neutral")))
	var next_authority := new_authority if not new_authority.is_empty() else _city_command_authority({"owner_faction": new_owner})
	var next_controller := _city_controller({"owner_faction": new_owner, "command_authority": next_authority})
	city_data["owner"] = new_owner
	city_data["owner_faction"] = new_owner
	city_data["command_authority"] = next_authority
	city_data["controller"] = next_controller
	city_data["economic_owner"] = next_controller
	city_data["administrative_owner"] = next_controller
	city_data["wall_owner"] = new_owner
	city_data["wall_controller"] = String(city_data.get("command_authority", new_owner))
	var city_id := String(city_data.get("id", ""))
	if province_manager != null and not city_id.is_empty():
		var managed_city := province_manager.get_city_by_id(city_id)
		managed_city["owner"] = new_owner
		managed_city["owner_faction"] = new_owner
		managed_city["command_authority"] = city_data.get("command_authority", "")
		managed_city["controller"] = next_controller
		managed_city["economic_owner"] = next_controller
		managed_city["administrative_owner"] = next_controller
		province_manager.cities_by_id[city_id] = managed_city
		var province_id := String(managed_city.get("_province_id", ""))
		if not province_id.is_empty():
			var province_data := province_manager.get_province_by_id(province_id)
			if not province_data.is_empty():
				province_data["owner"] = new_owner
				province_data["owner_faction"] = new_owner
				province_data["command_authority"] = city_data.get("command_authority", "")
				province_data["controller"] = next_controller
				province_data["economic_owner"] = next_controller
				province_data["administrative_owner"] = next_controller
				province_manager.provinces_by_id[province_id] = province_data
				for tile_key_value: Variant in province_building_by_tile_key.keys():
					var tile_key := String(tile_key_value)
					var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
					if typeof(building_value) == TYPE_DICTIONARY and String((building_value as Dictionary).get("province_id", "")) == province_id:
						var building_data := building_value as Dictionary
						building_data["controller"] = next_controller
						building_data["economic_owner"] = next_controller
						building_data["administrative_owner"] = next_controller
						province_building_by_tile_key[tile_key] = building_data
				if province_overlay != null:
					province_overlay.queue_redraw()
				if strategic_border_overlay != null:
					strategic_border_overlay.queue_redraw()
				if map_border_overlay != null:
					map_border_overlay.queue_redraw()
				print("PROVINCE_OWNER_SYNC city=%s province=%s owner=%s" % [city_id, province_id, new_owner])
	_update_housing_label()

	var marker_value: Variant = city_markers.get(key, null)
	if marker_value != null:
		var marker: CityMarker = marker_value as CityMarker
		if marker != null and is_instance_valid(marker):
			marker.set_city_owner(new_owner)
			_refresh_city_marker_defense(key, city_data)
	if old_owner != new_owner and not city_id.is_empty():
		city_owner_changed.emit(city_id, old_owner, new_owner, String(city_data.get("command_authority", "")))


func _has_wall_attack_targets(city_key: String, city_data: Dictionary) -> bool:
	var wall_level: int = _city_wall_level(city_data)
	if wall_level <= 0:
		return false
	var wall_hp: int = int(city_data.get("wall_hp", 0))
	if wall_hp <= 0:
		return false
	var city_coord: Vector2i = _coord_from_key(city_key)
	var owner := String(city_data.get("owner", "neutral"))
	var target_faction := "clan" if owner == "kingdom" else ("kingdom" if owner == "clan" else "")
	if target_faction.is_empty():
		return false
	var wall_attack_range: int = 2
	for unit_value: Variant in unit_lookup.values():
		var unit: UnitMarker = unit_value as UnitMarker
		if unit == null or not is_instance_valid(unit):
			continue
		if unit.faction != target_faction:
			continue
		if unit.hp <= 0:
			continue
		var unit_distance: int = _hex_distance(city_coord, Vector2i(unit.q, unit.r))
		if unit_distance < 1 or unit_distance > wall_attack_range:
			continue
		return true
	return false


func _refresh_city_marker_defense(city_key: String, city_data: Dictionary) -> void:
	var marker_value: Variant = city_markers.get(city_key, null)
	if marker_value == null:
		return

	var marker: CityMarker = marker_value as CityMarker
	if marker == null or not is_instance_valid(marker):
		return

	var city_level: int = clampi(int(city_data.get("city_level", 1)), 1, 6)
	marker.set_city_level(city_level)

	var level: int = int(city_data.get("defense_level", 1))
	var max_hp: int = int(city_data.get("defense_max_hp", _city_defense_max_hp(level)))
	var current_hp: int = int(city_data.get("defense_hp", max_hp))
	marker.set_defense_hp(current_hp, max_hp)

	var wall_level: int = _city_wall_level(city_data)
	var wall_max_hp: int = int(city_data.get("wall_max_hp", 0))
	var wall_hp: int = int(city_data.get("wall_hp", 0))
	var owner: String = String(city_data.get("owner", "neutral"))
	var has_targets: bool = _has_wall_attack_targets(city_key, city_data)
	var can_attack: bool = wall_level > 0 and wall_hp > 0 and owner == "kingdom" and _city_player_can_operate(city_data) and int(city_data.get("last_wall_attack_turn", -1)) != turn_number and has_targets
	marker.set_wall_hp(wall_hp, wall_max_hp, wall_level, can_attack)


func _city_has_enemy_unit(key: String, unit: UnitMarker) -> bool:
	var occupant_value: Variant = unit_lookup.get(key, null)
	if occupant_value == null:
		return false

	var occupant: UnitMarker = occupant_value as UnitMarker
	if occupant == null or not is_instance_valid(occupant):
		return false
	if occupant == unit:
		return false

	return _is_enemy_faction(unit.faction, occupant.faction)


func _city_has_real_garrison(key: String, ignored_unit: UnitMarker = null) -> bool:
	var occupant_value: Variant = unit_lookup.get(key, null)
	if occupant_value == null:
		return false

	var occupant: UnitMarker = occupant_value as UnitMarker
	if occupant == null or not is_instance_valid(occupant):
		return false
	if ignored_unit != null and occupant == ignored_unit:
		return false
	return true


func _can_unit_enter_city_tile(unit: UnitMarker, city_key: String, ignored_unit: UnitMarker = null, log_check: bool = false) -> bool:
	if unit == null or not is_instance_valid(unit):
		return false

	var target_coord: Vector2i = _coord_from_key(city_key)
	var terrain: String = String(tile_lookup.get(city_key, ""))
	var is_city: bool = city_lookup.has(city_key)
	if not is_city:
		if log_check:
			_print_move_check(unit, target_coord, terrain, false, "", 0, "")
		return true

	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		if log_check:
			_print_move_check(unit, target_coord, terrain, false, "", 0, "")
		return true

	var city_data: Dictionary = city_value as Dictionary
	var owner: String = String(city_data.get("owner", "neutral"))
	if owner == unit.faction:
		if log_check:
			_print_move_check(unit, target_coord, terrain, true, owner, _city_current_defense_hp(city_data), "")
			print("City entry allowed")
		return true

	var wall_hp: int = int(city_data.get("wall_hp", 0))
	var defense_hp: int = _city_current_defense_hp(city_data)
	var has_garrison: bool = _city_has_real_garrison(city_key, ignored_unit)
	if log_check:
		_print_move_check(unit, target_coord, terrain, true, owner, defense_hp, "")

	# Encoding-damaged comment removed.
	if unit.faction != owner or owner == "neutral":
		var city_name: String = str(city_data.get("name", ""))
		var wall_max_hp: int = int(city_data.get("wall_max_hp", 0))
		var garrison_info: String = "none"
		var occ_value: Variant = unit_lookup.get(city_key, null)
		if occ_value != null and occ_value is UnitMarker and is_instance_valid(occ_value):
			var occ: UnitMarker = occ_value as UnitMarker
			garrison_info = "faction=%s hp=%d valid=true" % [occ.faction, occ.hp]
		print("CITY_ENTRY_AUDIT city_id=%s city_name=%s city_faction=%s mover_faction=%s q=%d r=%d wall_hp=%d wall_hp_max=%d defense_hp=%d garrison=%s is_neutral=%s can_enter=false" % [
			city_key, city_name, owner, unit.faction,
			target_coord.x, target_coord.y,
			wall_hp, wall_max_hp, defense_hp,
			garrison_info,
			str(owner == "neutral")
		])

	if wall_hp > 0:
		if log_check:
			print("Cannot enter city: wall remains (wall_hp=%d)." % wall_hp)
			print("City entry blocked")
		return false
	if defense_hp > 0:
		if log_check:
			_print_move_check(unit, target_coord, terrain, true, owner, defense_hp, "defense remains")
			print("Cannot enter city: defense remains.")
			print("City entry blocked")
		return false
	if has_garrison:
		if log_check:
			_print_move_check(unit, target_coord, terrain, true, owner, defense_hp, "garrison present")
			print("Cannot enter city: garrison present.")
			print("City entry blocked")
		return false

	if log_check:
		print("City entry allowed")
	return true


func _can_unit_enter_township_tile(unit: UnitMarker, tile_key: String, ignored_unit: UnitMarker = null) -> bool:
	if unit == null or not is_instance_valid(unit):
		return false
	var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
	if typeof(building_value) != TYPE_DICTIONARY:
		return true
	var township: Dictionary = building_value as Dictionary
	if String(township.get("building_type", "")) != "township":
		return true
	var controller: String = String(township.get("controller_faction", township.get("owner_faction", "neutral")))
	if controller == unit.faction:
		return true
	if int(township.get("hp", 0)) > 0:
		return false
	var occupant_value: Variant = unit_lookup.get(tile_key, null)
	if occupant_value is UnitMarker:
		var occupant: UnitMarker = occupant_value as UnitMarker
		if is_instance_valid(occupant) and occupant != ignored_unit and occupant.hp > 0 and occupant.faction == controller:
			return false
	return true


func _print_move_check(unit: UnitMarker, target_coord: Vector2i, terrain: String, is_city: bool, city_owner: String, defense_hp: int, blocked_reason: String) -> void:
	var is_city_text: String = "true" if is_city else "false"
	print(
		"Move check: unit=%s from=(%d,%d) to=(%d,%d) terrain=%s is_city=%s city_owner=%s unit_faction=%s defense_hp=%d blocked_reason=%s"
		% [
			unit.unit_name,
			unit.q,
			unit.r,
			target_coord.x,
			target_coord.y,
			terrain,
			is_city_text,
			city_owner,
			unit.faction,
			defense_hp,
			blocked_reason
		]
	)


func _coord_from_key(key: String) -> Vector2i:
	var parts: PackedStringArray = key.split(",")
	if parts.size() < 2:
		return Vector2i.ZERO
	return Vector2i(int(parts[0]), int(parts[1]))


func _city_current_defense_hp(city_data: Dictionary) -> int:
	var level: int = int(city_data.get("defense_level", 1))
	var default_max_hp: int = int(city_data.get("defense_max_hp", _city_defense_max_hp(level)))
	return int(city_data.get("defense_hp", default_max_hp))


func _get_city_faction(city_data: Dictionary) -> String:
	# City faction is stored in the "owner" field.
	# Check for both "faction" and "owner" for robustness.
	var faction_val: String = String(city_data.get("faction", ""))
	var owner_val: String = String(city_data.get("owner", ""))
	if faction_val != "" and owner_val != "" and faction_val != owner_val:
		push_warning("City faction mismatch: faction=\"%s\" owner=\"%s\"" % [faction_val, owner_val])
	if faction_val != "":
		return faction_val
	if owner_val != "":
		return owner_val
	return "neutral"


func _is_enemy_zoc(q: int, r: int, faction: String) -> bool:
	# Check unit sources: each adjacent unit that generates ZOC
	for neighbor: Vector2i in _neighbors(Vector2i(q, r)):
		var neighbor_key: String = _tile_key(neighbor.x, neighbor.y)

		# A. Unit ZOC: infantry/cavalry generate ZOC, ranged/naval do not
		var unit_value: Variant = unit_lookup.get(neighbor_key, null)
		if unit_value != null:
			var unit: UnitMarker = unit_value as UnitMarker
			if unit != null and _unit_generates_zoc(unit) and _is_zoc_opposing_faction(faction, unit.faction):
				return true

		# B. City ZOC: city with wall_hp > 0 or same-faction garrison generates ZOC
		var city_value: Variant = city_lookup.get(neighbor_key, {})
		if typeof(city_value) == TYPE_DICTIONARY:
			var city_data: Dictionary = city_value as Dictionary
			if not city_data.is_empty():
				var city_faction: String = _get_city_faction(city_data)
				if _is_zoc_opposing_faction(faction, city_faction):
					# City produces ZOC if wall_hp > 0 OR has same-faction garrison
					var city_wall_hp: int = int(city_data.get("wall_hp", 0))
					var city_has_same_garrison: bool = _city_has_same_faction_garrison(neighbor_key, city_faction)
					if city_wall_hp > 0 or city_has_same_garrison:
						print("CITY_ZOC_SOURCE city=\"%s\" city_faction=%s mover_faction=%s wall_hp=%d has_garrison=%s opposing=true" % [
							String(city_data.get("name", "")), city_faction, faction, city_wall_hp, str(city_has_same_garrison)
						])
						return true

	return false


func _is_zoc_opposing_faction(mover_faction: String, source_faction: String) -> bool:
	# ZOC opposes any different faction (including neutral)
	return mover_faction != source_faction


func _unit_generates_zoc(unit: UnitMarker) -> bool:
	return unit.generates_zoc


func _city_has_same_faction_garrison(city_key: String, city_faction: String) -> bool:
	var unit_value: Variant = unit_lookup.get(city_key, null)
	if unit_value == null:
		return false
	var unit: UnitMarker = unit_value as UnitMarker
	if unit == null or not is_instance_valid(unit):
		return false
	return unit.faction == city_faction


func _is_enemy_faction(faction: String, other_faction: String) -> bool:
	if faction == "kingdom" and other_faction == "clan":
		return true
	if faction == "clan" and other_faction == "kingdom":
		return true
	return false


func _is_city_owned_by_other_faction(city_data: Dictionary, faction: String) -> bool:
	var owner: String = String(city_data.get("owner", "neutral"))
	return owner != faction


func _city_has_friendly_garrison(city_key: String, city_data: Dictionary) -> bool:
	var owner: String = String(city_data.get("owner", "neutral"))
	var unit_value: Variant = unit_lookup.get(city_key, null)
	if unit_value == null:
		return false

	var unit: UnitMarker = unit_value as UnitMarker
	if unit == null or not is_instance_valid(unit):
		return false

	return unit.faction == owner


func _calculate_attack_targets(unit: UnitMarker) -> Dictionary:
	var result: Dictionary = {}
	if unit == null or unit.has_attacked or not StatusEffectManager.can_act(unit.statuses):
		return result

	for key_value: Variant in unit_lookup.keys():
		var key: String = String(key_value)
		var target_value: Variant = unit_lookup.get(key, null)
		if target_value == null:
			continue

		var target: UnitMarker = target_value as UnitMarker
		if target == null:
			continue

		if not _is_enemy_faction(unit.faction, target.faction):
			continue

		var distance: int = _hex_distance(Vector2i(unit.q, unit.r), Vector2i(target.q, target.r))
		if unit.get_attack_profile(distance, false).is_empty():
			continue

		result[key] = target

	for city_key_value: Variant in city_lookup.keys():
		var city_key: String = String(city_key_value)
		if unit_lookup.has(city_key):
			continue

		var city_value: Variant = city_lookup.get(city_key, {})
		if typeof(city_value) != TYPE_DICTIONARY:
			continue

		var city_data: Dictionary = city_value as Dictionary
		if not _is_city_owned_by_other_faction(city_data, unit.faction):
			continue
		if int(city_data.get("defense_hp", 0)) <= 0:
			continue

		var city_coord: Vector2i = Vector2i(int(city_data.get("q", 0)), int(city_data.get("r", 0)))
		var city_distance: int = _hex_distance(Vector2i(unit.q, unit.r), city_coord)
		if unit.get_attack_profile(city_distance, false).is_empty():
			continue

		result[city_key] = {
			"type": "city_defense",
			"city_key": city_key
		}

	for defense_key_value: Variant in province_building_by_tile_key.keys():
		var defense_key: String = String(defense_key_value)
		if unit_lookup.has(defense_key):
			continue
		var defense_value: Variant = province_building_by_tile_key.get(defense_key, {})
		if typeof(defense_value) != TYPE_DICTIONARY:
			continue
		var defense_data: Dictionary = defense_value as Dictionary
		if String(defense_data.get("building_type", "")) not in PROVINCE_DEFENSE_BUILDING_TYPES:
			continue
		if int(defense_data.get("hp", 0)) <= 0 or bool(defense_data.get("destroyed", false)):
			continue
		if not _is_enemy_faction(unit.faction, String(defense_data.get("faction_id", "neutral"))):
			continue
		var defense_coord: Vector2i = _coord_from_key(defense_key)
		var defense_distance: int = _hex_distance(Vector2i(unit.q, unit.r), defense_coord)
		if unit.get_attack_profile(defense_distance, false).is_empty():
			continue
		result[defense_key] = {
			"type": "province_defense_building",
			"tile_key": defense_key
		}

	for township_key_value: Variant in province_building_by_tile_key.keys():
		var township_key: String = String(township_key_value)
		if unit_lookup.has(township_key):
			continue
		var township_value: Variant = province_building_by_tile_key.get(township_key, {})
		if typeof(township_value) != TYPE_DICTIONARY:
			continue
		var township_data: Dictionary = township_value as Dictionary
		if String(township_data.get("building_type", "")) != "township" or int(township_data.get("hp", 0)) <= 0:
			continue
		if not _is_enemy_faction(unit.faction, String(township_data.get("controller_faction", "neutral"))):
			continue
		var township_distance: int = _hex_distance(Vector2i(unit.q, unit.r), _coord_from_key(township_key))
		if township_distance >= unit.range_min and township_distance <= unit.range_max:
			result[township_key] = {"type": "province_township", "tile_key": township_key}

	return result


func _show_attack_targets() -> void:
	for key_value: Variant in attack_targets.keys():
		var key: String = String(key_value)
		var tile_value: Variant = tile_nodes.get(key, null)
		if tile_value == null:
			continue

		var tile: HexTile = tile_value as HexTile
		tile.set_attack_highlighted(true)


func _exit_province_defense_attack_mode() -> void:
	for key_value: Variant in province_defense_attack_targets.keys():
		var tile_value: Variant = tile_nodes.get(String(key_value), null)
		if tile_value is HexTile:
			(tile_value as HexTile).set_attack_highlighted(false)
	province_defense_attack_source_tile_key = ""
	province_defense_attack_targets.clear()
	if battle_panel != null:
		battle_panel.clear_state()


func _enter_province_defense_attack_mode(source_tile_key: String) -> void:
	if province_defense_attack_source_tile_key == source_tile_key:
		_exit_province_defense_attack_mode()
		return
	_exit_wall_attack_mode()
	_exit_province_defense_attack_mode()
	if not _province_defense_building_can_attack(source_tile_key):
		return
	province_defense_attack_source_tile_key = source_tile_key
	province_defense_attack_targets = _province_defense_attackable_units(source_tile_key)
	for key_value: Variant in province_defense_attack_targets.keys():
		var tile_value: Variant = tile_nodes.get(String(key_value), null)
		if tile_value is HexTile:
			(tile_value as HexTile).set_attack_highlighted(true)
	_hide_tile_tooltip_immediately()
	print("PROVINCE_DEFENSE_ATTACK_MODE source=%s targets=%d" % [source_tile_key, province_defense_attack_targets.size()])


func _exit_wall_attack_mode() -> void:
	for key_value: Variant in wall_attack_targets.keys():
		var key: String = String(key_value)
		var tile_value: Variant = tile_nodes.get(key, null)
		if tile_value == null:
			continue
		var tile: HexTile = tile_value as HexTile
		tile.set_attack_highlighted(false)
	wall_attack_mode_city_key = ""
	wall_attack_targets.clear()
	if battle_panel != null:
		battle_panel.clear_state()


func _enter_wall_attack_mode(city_key: String) -> void:
	if wall_attack_mode_city_key == city_key:
		_exit_wall_attack_mode()
		return

	_exit_wall_attack_mode()
	_exit_ai_wall_attack()

	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return

	var city_data: Dictionary = city_value as Dictionary
	var wall_level: int = _city_wall_level(city_data)
	if wall_level <= 0:
		return

	var wall_hp: int = int(city_data.get("wall_hp", 0))
	if wall_hp <= 0:
		return

	var owner: String = String(city_data.get("owner", "neutral"))
	if owner != "kingdom" or not _city_player_can_operate(city_data):
		print("WALL_ATTACK_MODE_DENIED city=%s authority=%s phase=%s" % [city_key, _city_command_authority(city_data), current_phase])
		return

	if int(city_data.get("last_wall_attack_turn", -1)) == turn_number:
		return

	wall_attack_mode_city_key = city_key

	var city_coord: Vector2i = _coord_from_key(city_key)
	var wall_attack_range: int = 2
	wall_attack_targets.clear()

	for unit_value: Variant in unit_lookup.values():
		var unit: UnitMarker = unit_value as UnitMarker
		if unit == null or not is_instance_valid(unit):
			continue
		if unit.faction != "clan":
			continue
		if unit.hp <= 0:
			continue

		var unit_distance: int = _hex_distance(city_coord, Vector2i(unit.q, unit.r))
		if unit_distance < 1 or unit_distance > wall_attack_range:
			continue

		var unit_key: String = _tile_key(unit.q, unit.r)
		wall_attack_targets[unit_key] = unit

	print("WALL_ATTACK_MODE_ENTER city=%s targets=%d" % [String(city_data.get("name", city_key)), wall_attack_targets.size()])
	_show_wall_attack_targets()
	_show_wall_attack_preview(city_data, null)
	_hide_tile_tooltip_immediately()


func _show_wall_attack_targets() -> void:
	for key_value: Variant in wall_attack_targets.keys():
		var key: String = String(key_value)
		var tile_value: Variant = tile_nodes.get(key, null)
		if tile_value == null:
			continue
		var tile: HexTile = tile_value as HexTile
		tile.set_attack_highlighted(true)


func _show_wall_attack_preview(city_data: Dictionary, target: UnitMarker) -> void:
	if battle_panel == null:
		return

	var wall_level: int = _city_wall_level(city_data)
	if wall_level <= 0:
		battle_panel.clear_state()
		return

	var wall_level_data: Dictionary = _building_level_data("wall", wall_level)
	var wall_attack: int = int(wall_level_data.get("attack", 0))
	var wall_hp: int = int(city_data.get("wall_hp", 0))
	var wall_max_hp: int = int(city_data.get("wall_max_hp", 0))
	var min_damage: int = maxi(1, roundi(float(wall_attack) * 0.95))
	var max_damage: int = maxi(1, roundi(float(wall_attack) * 1.05))

	# Build a pseudo-unit dictionary for the wall to display in battle panel
	var wall_unit: Dictionary = {
		"unit_name": "\u57ce\u5899Lv%d" % wall_level,
		"hp": wall_hp,
		"max_hp": wall_max_hp,
		"attack": wall_attack,
		"move": 0,
		"move_points_remaining": 0,
		"range_min": 1,
		"range_max": 2
	}

	var preview: Dictionary = {
		"min": min_damage,
		"max": max_damage,
		"target_type": "unit",
		"base_attack": wall_attack,
		"attack_bonus": 0.0,
		"defense_bonus": 0.0
	}

	if target != null:
		battle_panel.set_state(wall_unit, target, preview, {}, false)
	else:
		battle_panel.set_state(wall_unit, null, preview, {}, false)


func _exit_ai_wall_attack() -> void:
	pass


func _perform_wall_attack(city_key: String, target_key: String) -> void:
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		_exit_wall_attack_mode()
		return

	var city_data: Dictionary = city_value as Dictionary
	var wall_level: int = _city_wall_level(city_data)
	if wall_level <= 0:
		_exit_wall_attack_mode()
		return

	var wall_level_data: Dictionary = _building_level_data("wall", wall_level)
	var wall_attack: int = int(wall_level_data.get("attack", 0))
	if wall_attack <= 0:
		_exit_wall_attack_mode()
		return

	var target_value: Variant = wall_attack_targets.get(target_key, null)
	if target_value == null:
		_exit_wall_attack_mode()
		return

	var target: UnitMarker = target_value as UnitMarker
	if target == null or not is_instance_valid(target):
		_exit_wall_attack_mode()
		return

	var damage: int = maxi(1, roundi(float(wall_attack) * randf_range(0.95, 1.05)))
	_face_unit_towards_tile(target, int(city_data.get("q", 0)), int(city_data.get("r", 0)))

	print("WALL_ATTACK_EXECUTE city=%s target=%s damage=%d" % [
		String(city_data.get("name", "")),
		target.unit_name,
		damage
	])

	# Apply damage to target unit
	target.apply_hp_damage(damage)
	_try_begin_boss_transition(target)
	target.queue_redraw()

	# Mark wall as attacked this turn
	city_data["last_wall_attack_turn"] = turn_number

	_refresh_city_marker_defense(city_key, city_data)

	# Refresh target unit
	if selected_unit == target:
		_update_unit_info_panel(selected_unit)

	# Check if target died
	if target.hp <= 0:
		var tile_key: String = _tile_key(target.q, target.r)
		_begin_unit_death(target, tile_key, "Unit defeated by wall attack: %s" % target.unit_name)
		_update_housing_label()
		_check_game_over()
	else:
		target.play_unit_temporary_action("defend")

	# Refresh city panel if open
	if selected_city_key == city_key:
		_update_city_panel(city_data)

	_exit_wall_attack_mode()


func _perform_province_defense_building_attack(source_tile_key: String, primary_target_tile_key: String) -> void:
	var building_value: Variant = province_building_by_tile_key.get(source_tile_key, {})
	var target_value: Variant = province_defense_attack_targets.get(primary_target_tile_key, null)
	if typeof(building_value) != TYPE_DICTIONARY or not (target_value is UnitMarker):
		_exit_province_defense_attack_mode()
		return
	var building_data: Dictionary = building_value as Dictionary
	if not _province_defense_building_can_attack(source_tile_key):
		_exit_province_defense_attack_mode()
		return
	var primary_target: UnitMarker = target_value as UnitMarker
	if not is_instance_valid(primary_target) or primary_target.hp <= 0:
		_exit_province_defense_attack_mode()
		return
	var building_type: String = String(building_data.get("building_type", ""))
	var level_data: Dictionary = _building_level_data(building_type, 1)
	var primary_damage: int = int(level_data.get("primary_damage", 0))
	var extra_limit: int = int(level_data.get("extra_target_count", 0))
	var extra_cap: int = int(level_data.get("extra_damage_total_cap", 0))
	var candidate_keys: Array[String] = []
	for key_value: Variant in province_defense_attack_targets.keys():
		var candidate_key: String = String(key_value)
		if candidate_key != primary_target_tile_key:
			candidate_keys.append(candidate_key)
	candidate_keys.shuffle()
	_apply_province_defense_damage_to_unit(primary_target, primary_target_tile_key, primary_damage, building_type)
	var extra_damage_total: int = 0
	var extra_count: int = 0
	for candidate_key: String in candidate_keys:
		if extra_count >= extra_limit or extra_damage_total >= extra_cap:
			break
		var extra_value: Variant = province_defense_attack_targets.get(candidate_key, null)
		if not (extra_value is UnitMarker):
			continue
		var extra_target: UnitMarker = extra_value as UnitMarker
		if not is_instance_valid(extra_target) or extra_target.hp <= 0:
			continue
		var ratio: float = randf_range(float(level_data.get("extra_damage_min_ratio", 0.0)), float(level_data.get("extra_damage_max_ratio", 0.0)))
		var extra_damage: int = mini(int(round(float(primary_damage) * ratio)), extra_cap - extra_damage_total)
		if extra_damage <= 0:
			continue
		_apply_province_defense_damage_to_unit(extra_target, candidate_key, extra_damage, building_type)
		extra_damage_total += extra_damage
		extra_count += 1
	building_data["last_attack_turn"] = turn_number
	_sync_province_defense_building_record(source_tile_key)
	_exit_province_defense_attack_mode()
	_refresh_province_building_markers()
	_play_province_defense_building_attack_animation(source_tile_key)
	_update_housing_label()
	_check_game_over()
	print("PROVINCE_DEFENSE_ATTACK source=%s tile=%s primary=%s extra_count=%d" % [
		building_type, source_tile_key, primary_target_tile_key, extra_count
	])


func _apply_province_defense_damage_to_unit(target: UnitMarker, target_tile_key: String, damage: int, building_type: String) -> void:
	if target == null or not is_instance_valid(target) or target.hp <= 0:
		return
	var source_coord: Vector2i = _coord_from_key(province_defense_attack_source_tile_key)
	_face_unit_towards_tile(target, source_coord.x, source_coord.y)
	target.apply_hp_damage(damage)
	_try_begin_boss_transition(target)
	target.queue_redraw()
	if target.hp <= 0:
		_begin_unit_death(target, target_tile_key, "Unit defeated by province defense building: %s" % building_type)
	else:
		target.play_unit_temporary_action("defend")
	if selected_unit == target:
		_update_unit_info_panel(target)


func _counterattack_bypass_garrison_for_wall(target: UnitMarker) -> void:
	# Temporarily disable garrison counterattack status for wall attack
	# Wall attacks don't trigger garrison counterattack logic
	pass


func _can_unit_counterattack_city(defender: UnitMarker, city_key: String) -> bool:
	if defender == null or not is_instance_valid(defender):
		return false
	if defender.hp <= 0:
		return false
	if defender.stunned or defender.confused:
		return false
	var city_coord: Vector2i = _coord_from_key(city_key)
	var distance: int = _hex_distance(Vector2i(defender.q, defender.r), city_coord)
	return not defender.get_attack_profile(distance, true).is_empty()


func _perform_wall_counterattack(defender: UnitMarker, city_key: String, city_data: Dictionary) -> void:
	if defender == null or not is_instance_valid(defender):
		return
	if defender.hp <= 0:
		return

	var city_coord: Vector2i = _coord_from_key(city_key)
	_face_unit_towards_tile(defender, city_coord.x, city_coord.y)
	defender.play_unit_temporary_action("attack")
	var damage_data: Dictionary = _calculate_city_defense_damage(defender, city_key, city_data, 999, true)
	var base_attack: int = int(damage_data.get("base_attack", 0))
	var attack_bonus: float = float(damage_data.get("attack_bonus", 0.0))
	var defense_bonus: float = float(damage_data.get("defense_bonus", 0.0))
	var damage: int = int(damage_data.get("damage", 1))

	print("Wall counterattack: %s -> city base=%d attack_bonus=%.2f defense_bonus=%.2f damage=%d" % [
		defender.unit_name, base_attack, attack_bonus, defense_bonus, damage
	])

	_apply_city_structure_damage(city_data, damage)


func _apply_city_structure_damage(city_data: Dictionary, damage: int) -> Dictionary:
	var result: Dictionary = {"wall_damage": 0, "defense_damage": 0}
	if damage <= 0:
		return result

	var original_damage: int = damage
	var wall_hp: int = int(city_data.get("wall_hp", 0))
	var wall_max_hp: int = int(city_data.get("wall_max_hp", 0))
	var wall_damage: int = 0

	# Wall absorbs damage first if wall exists and has HP
	if wall_max_hp > 0 and wall_hp > 0:
		wall_damage = mini(wall_hp, damage)
		city_data["wall_hp"] = wall_hp - wall_damage
		damage -= wall_damage

	# Remaining damage goes to city defense
	var defense_damage: int = 0
	if damage > 0:
		var defense_hp: int = int(city_data.get("defense_hp", 0))
		defense_damage = mini(defense_hp, damage)
		city_data["defense_hp"] = maxi(0, defense_hp - damage)

	result["wall_damage"] = wall_damage
	result["defense_damage"] = defense_damage

	var city_name: String = String(city_data.get("name", ""))
	print("CITY_STRUCTURE_DAMAGE city=\"%s\" damage=%d wall=%d defense=%d wall_hp=%d defense_hp=%d" % [
		city_name, original_damage, wall_damage, defense_damage,
		int(city_data.get("wall_hp", 0)), int(city_data.get("defense_hp", 0))
	])

	return result


func _attack_target(target: UnitMarker) -> void:
	if selected_unit == null:
		return
	if selected_unit.has_attacked:
		return
	if not selected_unit.can_take_active_action():
		return
	if target.faction != "clan":
		return

	var attacker: UnitMarker = selected_unit
	var classification: Dictionary = _classify_combat_target(attacker, target, Vector2i(attacker.q, attacker.r), Vector2i(target.q, target.r), _can_counterattack(target, attacker))
	if String(classification.get("target_type", "unit")) == "garrisoned_city" and bool(classification.get("attack_hits_city", false)):
		_perform_city_tile_attack(attacker, target, String(classification.get("target_city_key", "")))
	else:
		_perform_attack(attacker, target, "Attack", "Unit defeated")
	_clear_selection()
	_update_unit_info_panel(null)


func _attack_province_defense_building_at_key(tile_key: String) -> void:
	if selected_unit == null or not is_instance_valid(selected_unit):
		return
	_perform_province_defense_building_unit_attack(selected_unit, tile_key)
	if selected_unit != null and is_instance_valid(selected_unit):
		_deselect_selected_unit(false)


func _attack_township_at_key(tile_key: String) -> void:
	if selected_unit == null or not is_instance_valid(selected_unit):
		return
	_perform_township_unit_attack(selected_unit, tile_key)
	if selected_unit != null and is_instance_valid(selected_unit):
		_deselect_selected_unit(false)


func _perform_township_unit_attack(attacker: UnitMarker, tile_key: String) -> void:
	var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
	if attacker == null or not is_instance_valid(attacker) or typeof(building_value) != TYPE_DICTIONARY:
		return
	var township: Dictionary = building_value as Dictionary
	if String(township.get("building_type", "")) != "township" or int(township.get("hp", 0)) <= 0:
		return
	if not _is_enemy_faction(attacker.faction, String(township.get("controller_faction", "neutral"))):
		return
	if unit_lookup.has(tile_key):
		return
	if current_phase == "Player Turn":
		_clear_undo_move()
	var target_coord: Vector2i = _coord_from_key(tile_key)
	_face_unit_towards_tile(attacker, target_coord.x, target_coord.y)
	attacker.play_unit_temporary_action("attack")
	attacker.has_attacked = true
	attacker.move_points_remaining = 0
	attacker.moved = true
	var damage: int = _damage_from_components(
		attacker.attack,
		_terrain_attack_bonus(String(tile_lookup.get(_tile_key(attacker.q, attacker.r), "")), attacker.unit_class),
		_terrain_defense_bonus(String(tile_lookup.get(tile_key, "")), "infantry"),
		randf_range(-5.0, 5.0)
	)
	township["hp"] = maxi(0, int(township.get("hp", 0)) - damage)
	_sync_province_defense_building_record(tile_key)
	_sync_production_queues_for_province(String(township.get("province_id", "")))
	if int(township["hp"]) <= 0 and attacker.range_max <= 1 and not unit_lookup.has(tile_key):
		var attacker_old_key: String = _tile_key(attacker.q, attacker.r)
		unit_lookup.erase(attacker_old_key)
		attacker.set_axial_position(target_coord.x, target_coord.y, origin + HexMathScript.axial_to_pixel(target_coord.x, target_coord.y, hex_size))
		unit_lookup[tile_key] = attacker
		_capture_township_if_needed(attacker)
	_refresh_province_building_markers()
	_refresh_city_defense_for_province(String(township.get("province_id", "")))
	_update_housing_label()
	print("TOWNSHIP_DAMAGED tile=%s damage=%d hp=%d" % [tile_key, damage, int(township["hp"])])


func _perform_province_defense_building_unit_attack(attacker: UnitMarker, tile_key: String) -> void:
	var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
	if attacker == null or not is_instance_valid(attacker) or typeof(building_value) != TYPE_DICTIONARY:
		return
	var building_data: Dictionary = building_value as Dictionary
	if String(building_data.get("building_type", "")) not in PROVINCE_DEFENSE_BUILDING_TYPES:
		return
	if not _is_enemy_faction(attacker.faction, String(building_data.get("faction_id", "neutral"))):
		return
	if current_phase == "Player Turn":
		_clear_undo_move()
	var defense_coord: Vector2i = _coord_from_key(tile_key)
	_face_unit_towards_tile(attacker, defense_coord.x, defense_coord.y)
	attacker.play_unit_temporary_action("attack")
	attacker.has_attacked = true
	attacker.move_points_remaining = 0
	attacker.moved = true
	attacker.queue_redraw()
	var attacker_terrain: String = String(tile_lookup.get(_tile_key(attacker.q, attacker.r), ""))
	var defense_terrain: String = String(tile_lookup.get(tile_key, ""))
	var damage: int = _damage_from_components(
		attacker.attack,
		_terrain_attack_bonus(attacker_terrain, attacker.unit_class),
		_terrain_defense_bonus(defense_terrain, "infantry"),
		randf_range(-5.0, 5.0)
	)
	building_data["hp"] = int(building_data.get("hp", 0)) - damage
	_sync_province_defense_building_record(tile_key)
	print("PROVINCE_DEFENSE_DAMAGED tile=%s attacker=%s damage=%d hp=%d" % [tile_key, attacker.unit_name, damage, int(building_data["hp"])])
	if int(building_data["hp"]) <= 0:
		_destroy_province_defense_building(tile_key)
	else:
		_try_province_defense_building_counterattack(tile_key, attacker)
	_refresh_province_building_markers()
	if selected_unit == attacker and is_instance_valid(attacker):
		_update_unit_info_panel(attacker)
	_update_housing_label()
	_check_game_over()


func _try_province_defense_building_counterattack(building_tile_key: String, attacker: UnitMarker) -> void:
	var building_value: Variant = province_building_by_tile_key.get(building_tile_key, {})
	if typeof(building_value) != TYPE_DICTIONARY or attacker == null or not is_instance_valid(attacker) or attacker.hp <= 0:
		return
	var building_data: Dictionary = building_value as Dictionary
	var building_type: String = String(building_data.get("building_type", ""))
	if building_type not in PROVINCE_DEFENSE_BUILDING_TYPES or int(building_data.get("hp", 0)) <= 0 or bool(building_data.get("destroyed", false)):
		return
	if turn_number < int(building_data.get("ready_turn", 0)):
		return
	var level_data: Dictionary = _building_level_data(building_type, 1)
	var source_coord: Vector2i = _coord_from_key(building_tile_key)
	if _hex_distance(source_coord, Vector2i(attacker.q, attacker.r)) > int(level_data.get("range", 0)):
		return
	var damage: int = int(level_data.get("primary_damage", 0))
	_play_province_defense_building_attack_animation(building_tile_key)
	_face_unit_towards_tile(attacker, source_coord.x, source_coord.y)
	attacker.apply_hp_damage(damage)
	_try_begin_boss_transition(attacker)
	attacker.queue_redraw()
	print("PROVINCE_DEFENSE_COUNTER tile=%s attacker=%s damage=%d" % [building_tile_key, attacker.unit_name, damage])
	if attacker.hp <= 0:
		var attacker_key: String = _tile_key(attacker.q, attacker.r)
		_begin_unit_death(attacker, attacker_key, "Unit defeated by province defense counterattack: %s" % attacker.unit_name)


func _play_province_defense_building_attack_animation(tile_key: String) -> void:
	if province_building_marker_layer == null or not is_instance_valid(province_building_marker_layer):
		return
	var layer: ProvinceBuildingMarkerLayer = province_building_marker_layer as ProvinceBuildingMarkerLayer
	layer.play_defense_attack(tile_key)


func _sync_province_defense_building_record(tile_key: String) -> void:
	var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
	if typeof(building_value) != TYPE_DICTIONARY or province_manager == null:
		return
	var building_data: Dictionary = building_value as Dictionary
	var province_id: String = String(building_data.get("province_id", ""))
	var province_data: Dictionary = province_manager.get_province_by_id(province_id)
	if province_data.is_empty():
		return
	var buildings: Array = province_data.get("buildings", []) as Array
	for index: int in range(buildings.size()):
		var entry_value: Variant = buildings[index]
		if typeof(entry_value) == TYPE_DICTIONARY and String((entry_value as Dictionary).get("tile_key", "")) == tile_key:
			buildings[index] = building_data.duplicate(true)
			break
	province_data["buildings"] = buildings
	province_manager.provinces_by_id[province_id] = province_data


func _destroy_province_defense_building(tile_key: String) -> void:
	var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
	if typeof(building_value) != TYPE_DICTIONARY:
		return
	var building_data: Dictionary = building_value as Dictionary
	var province_id: String = String(building_data.get("province_id", ""))
	if province_manager != null:
		var province_data: Dictionary = province_manager.get_province_by_id(province_id)
		if not province_data.is_empty():
			var retained: Array = []
			for entry_value: Variant in province_data.get("buildings", []):
				if typeof(entry_value) != TYPE_DICTIONARY or String((entry_value as Dictionary).get("tile_key", "")) != tile_key:
					retained.append(entry_value)
			province_data["buildings"] = retained
			province_manager.provinces_by_id[province_id] = province_data
	province_building_by_tile_key.erase(tile_key)
	if selected_province_defense_building_tile_key == tile_key:
		_clear_province_defense_selection()
	if province_defense_attack_source_tile_key == tile_key:
		_exit_province_defense_attack_mode()
	_refresh_province_info_panel()
	print("PROVINCE_DEFENSE_DESTROYED tile=%s type=%s" % [tile_key, String(building_data.get("building_type", ""))])


func _attack_city_target_at_key(city_key: String) -> void:
	if selected_unit == null:
		return
	if selected_unit.has_attacked:
		return

	var target_value: Variant = attack_targets.get(city_key, null)
	if typeof(target_value) != TYPE_DICTIONARY:
		return

	var target_data: Dictionary = target_value as Dictionary
	if String(target_data.get("type", "")) != "city_defense":
		return

	_perform_city_defense_attack(selected_unit, city_key)
	_clear_selection()
	_update_unit_info_panel(null)


func _is_same_unit_reference(value: Variant, unit: UnitMarker) -> bool:
	if unit == null:
		return false
	if value == unit:
		return true
	if value is Object and is_instance_valid(unit):
		var value_object: Object = value as Object
		return is_instance_valid(value_object) and value_object.get_instance_id() == unit.get_instance_id()
	return false


func _clear_lookup_reference(lookup: Dictionary, unit: UnitMarker, preferred_key: String) -> void:
	if preferred_key != "" and _is_same_unit_reference(lookup.get(preferred_key, null), unit):
		lookup.erase(preferred_key)
	for key_value: Variant in lookup.keys():
		var key: String = String(key_value)
		if _is_same_unit_reference(lookup.get(key, null), unit):
			lookup.erase(key)


func _clear_dead_unit_references(unit: UnitMarker, tile_key: String) -> void:
	if unit == null:
		return
	_clear_lookup_reference(unit_lookup, unit, tile_key)
	_clear_lookup_reference(engineer_lookup, unit, tile_key)
	_clear_dead_unit_target_reference(attack_targets, unit, tile_key)
	_clear_dead_unit_target_reference(wall_attack_targets, unit, tile_key)
	_clear_dead_unit_target_reference(province_defense_attack_targets, unit, tile_key)
	if _is_same_unit_reference(hovered_attack_target, unit):
		hovered_attack_target = null
	if _is_same_unit_reference(preview_context.get("attacker", null), unit) or _is_same_unit_reference(preview_context.get("defender", null), unit):
		preview_target_locked_by_ui = false
		preview_context.clear()
		if battle_panel != null:
			battle_panel.clear_state()
	if _is_same_unit_reference(selected_unit, unit):
		_clear_selection(true)
		_update_unit_info_panel(null)
	if not last_move_undo.is_empty() and _is_same_unit_reference(last_move_undo.get("unit", null), unit):
		last_move_undo = {}
		_update_undo_button()
	_refresh_tile_unit_layout(tile_key)


func _clear_dead_unit_target_reference(lookup: Dictionary, unit: UnitMarker, preferred_key: String) -> void:
	for key_value: Variant in lookup.keys().duplicate():
		var key: String = String(key_value)
		if not _is_same_unit_reference(lookup.get(key, null), unit):
			continue
		var tile_value: Variant = tile_nodes.get(key, null)
		if tile_value is HexTile:
			(tile_value as HexTile).set_attack_highlighted(false)
		lookup.erase(key)


func _begin_unit_death(unit: UnitMarker, tile_key: String, defeated_message: String) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	if battle_scenario_director != null and battle_scenario_director.is_scenario("chapter1_greenwater_outpost") and unit.general_id == "narr_jaye":
		print("[STAGE1_JAYE] turn=%d unit_id=%s hp=%d cell=(%d,%d) faction=%s ai_group=%s remove_reason=COMBAT_DEATH" % [
			turn_number, unit.runtime_id, unit.hp, unit.q, unit.r, unit.faction, String(unit.get_meta("scenario_group", ""))
		])
	var spawn_unit_id: String = ""
	var spawn_hp_ratio: float = 1.0
	var inherited_housing: int = unit.housing if unit.housing_mode != "inherited" else unit.inherited_housing
	var badger_spawn: Dictionary = AbilityRegistry.find_ability(unit.abilities, "badger_death_spawn")
	if not badger_spawn.is_empty():
		spawn_unit_id = String(badger_spawn.get("unit_id", "clan_warrior"))
		spawn_hp_ratio = float(badger_spawn.get("hp_ratio", 0.6))
	var canoe_transport: Dictionary = AbilityRegistry.find_ability(unit.abilities, "canoe_transport")
	if spawn_unit_id == "" and not canoe_transport.is_empty():
		spawn_unit_id = String(canoe_transport.get("death_fallback", "transport_ship"))
	unit.mark_logic_dead()
	if general_registry != null:
		general_registry.mark_unit_dead(unit)
	_clear_dead_unit_references(unit, tile_key)
	if spawn_unit_id != "":
		var coord: Vector2i = _coord_from_key(tile_key)
		var spawned: UnitMarker = _create_unit_at(spawn_unit_id, coord.x, coord.y, unit.faction)
		if spawned != null:
			spawned.hp = maxi(1, roundi(float(spawned.max_hp) * spawn_hp_ratio))
			if spawned.housing_mode == "inherited":
				spawned.inherited_housing = inherited_housing
			print("DEATH_SPAWN source=%s spawned=%s hp=%d" % [unit.unit_id, spawn_unit_id, spawned.hp])
	_try_deploy_pending_units_after_vacating(tile_key)
	_refresh_province_defense_attack_buttons()
	print(defeated_message)
	unit.play_death_and_queue_free()


func _perform_city_defense_attack(attacker: UnitMarker, city_key: String) -> void:
	if attacker == null or not is_instance_valid(attacker):
		return

	var classification: Dictionary = _classify_combat_target(attacker, null, Vector2i(attacker.q, attacker.r), _coord_from_key(city_key), false)
	if String(classification.get("target_type", "none")) != "city_defense" or not bool(classification.get("attack_hits_city", false)):
		return
	city_key = String(classification.get("target_city_key", ""))
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return

	var city_data: Dictionary = city_value as Dictionary
	if int(city_data.get("wall_hp", 0)) <= 0 and int(city_data.get("defense_hp", 0)) <= 0:
		return
	if not _is_city_owned_by_other_faction(city_data, attacker.faction):
		return

	if current_phase == "Player Turn":
		_clear_undo_move()

	var attack_city_coord: Vector2i = _coord_from_key(city_key)
	_face_unit_towards_tile(attacker, attack_city_coord.x, attack_city_coord.y)
	attacker.play_unit_temporary_action("attack")
	attacker.has_attacked = true
	attacker.move_points_remaining = 0
	attacker.moved = true
	attacker.queue_redraw()

	_apply_city_defense_damage(attacker, city_key, city_data)

	# 城墙被动还击
	_try_city_wall_counterattack(attacker, city_key, city_data)
	print("WALL_ATTACK_ANIMATION_ACTIONS attacker_id=%s target_city=%s target_kind=city_defense attacker_action=attack wall_defend_requested=false attacker_defend_after_counter=false" % [
		attacker.unit_id,
		String(city_data.get("name", ""))
	])

	# Check if melee unit can capture the now-broken city
	var wall_hp_after: int = int(city_data.get("wall_hp", 0))
	var defense_hp_after: int = int(city_data.get("defense_hp", 0))
	var has_enemy_garrison: bool = _city_has_real_garrison(city_key, null)
	var is_melee: bool = attacker.range_max <= 1
	var can_capture: bool = is_melee and wall_hp_after <= 0 and defense_hp_after <= 0 and not has_enemy_garrison

	print("CITY_DEFENSE_CAPTURE_CHECK city=\"%s\" attacker=\"%s\" melee=%s wall_hp=%d defense_hp=%d has_enemy_garrison=%s can_capture=%s" % [
		String(city_data.get("name", "")), attacker.unit_name, str(is_melee), wall_hp_after, defense_hp_after, str(has_enemy_garrison), str(can_capture)
	])

	if can_capture:
		var attacker_old_key: String = _tile_key(attacker.q, attacker.r)
		unit_lookup.erase(attacker_old_key)
		var city_coord: Vector2i = _coord_from_key(city_key)
		attacker.set_axial_position(city_coord.x, city_coord.y, origin + HexMathScript.axial_to_pixel(city_coord.x, city_coord.y, hex_size))
		unit_lookup[city_key] = attacker
		_capture_city_if_needed(attacker)
		print("CITY_CAPTURED_BY_MELEE city=\"%s\" faction=%s" % [String(city_data.get("name", "")), attacker.faction])
		if selected_unit == attacker:
			_update_unit_info_panel(attacker)


func _perform_city_tile_attack(attacker: UnitMarker, garrison: UnitMarker, city_key: String) -> void:
	if attacker == null or garrison == null:
		return
	if not is_instance_valid(attacker) or not is_instance_valid(garrison):
		return
	if not _is_enemy_faction(attacker.faction, garrison.faction):
		return

	var classification: Dictionary = _classify_combat_target(attacker, garrison, Vector2i(attacker.q, attacker.r), Vector2i(garrison.q, garrison.r), _can_counterattack(garrison, attacker))
	if String(classification.get("target_type", "unit")) != "garrisoned_city" or not bool(classification.get("attack_hits_city", false)):
		_perform_attack(attacker, garrison, "Attack", "Unit defeated")
		return
	city_key = String(classification.get("target_city_key", ""))
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		_perform_attack(attacker, garrison, "Attack", "Unit defeated")
		return

	var city_data: Dictionary = city_value as Dictionary
	if not _is_city_owned_by_other_faction(city_data, attacker.faction):
		_perform_attack(attacker, garrison, "Attack", "Unit defeated")
		return

	if current_phase == "Player Turn":
		_clear_undo_move()

	_face_units_towards_each_other(attacker, garrison)
	attacker.play_unit_temporary_action("attack")
	_try_activate_storm_barrier(garrison)
	var damage_data: Dictionary = _calculate_damage(attacker, garrison)
	var damage: int = int(damage_data.get("damage", 1))
	_print_garrison_damage_reduction_if_applied(damage_data)
	_apply_damage_result_to_unit(garrison, damage_data)
	_apply_combat_post_hit_effects(attacker, garrison, damage_data)
	_apply_secondary_profile_damage(attacker, garrison, damage_data)
	garrison.queue_redraw()
	if selected_unit == garrison or selected_unit == attacker:
		_update_unit_info_panel(selected_unit)

	print(
		"Attack city garrison: %s -> %s damage=%d hp=%d"
		% [attacker.unit_name, garrison.unit_name, damage, garrison.hp]
	)

	attacker.has_attacked = true
	attacker.move_points_remaining = 0
	attacker.moved = true
	attacker.queue_redraw()

	_apply_post_attack_action_unlock(attacker, damage_data)
	if int(city_data.get("wall_hp", 0)) > 0 or int(city_data.get("defense_hp", 0)) > 0:
		_apply_city_defense_damage(attacker, city_key, city_data)
		# Encoding-damaged comment removed.
		_try_city_wall_counterattack(attacker, city_key, city_data)

	if garrison.hp <= 0:
		_begin_unit_death(garrison, city_key, "Unit defeated: %s" % garrison.unit_name)
		attacker.add_experience(20)
		_apply_on_kill_triggers(attacker)
		_update_housing_label()
		_check_game_over()
		if not game_over:
			# Try to advance into the city if wall & defense are down
			var wall_hp_after: int = int(city_data.get("wall_hp", 0))
			var defense_hp_after: int = int(city_data.get("defense_hp", 0))
			if wall_hp_after <= 0 and defense_hp_after <= 0 and attacker.range_max <= 1:
				var attacker_old_key: String = _tile_key(attacker.q, attacker.r)
				unit_lookup.erase(attacker_old_key)
				var city_coord: Vector2i = _coord_from_key(city_key)
				attacker.set_axial_position(city_coord.x, city_coord.y, origin + HexMathScript.axial_to_pixel(city_coord.x, city_coord.y, hex_size))
				unit_lookup[city_key] = attacker
				_capture_city_if_needed(attacker)
	else:
		var counterattack_played: bool = _try_counterattack(garrison, attacker)
		if not counterattack_played:
			if garrison.hp > 0:
				garrison.add_experience(10)
			garrison.play_unit_temporary_action("defend")
		if attacker.hp > 0:
			attacker.add_experience(15)
		print("COMBAT_ANIMATION_ACTIONS attacker_id=%s attacker_unit_type=%s defender_id=%s defender_unit_type=%s defender_can_counterattack=%s attacker_action=%s defender_action=%s" % [
			attacker.unit_id, attacker.unit_class,
			garrison.unit_id, garrison.unit_class,
			str(counterattack_played),
			"attack",
			"attack" if counterattack_played else "defend"
		])


func _apply_city_defense_damage(attacker: UnitMarker, city_key: String, city_data: Dictionary) -> void:
	var wall_max_hp: int = int(city_data.get("wall_max_hp", 0))
	var wall_hp: int = int(city_data.get("wall_hp", 0))
	var defense_hp: int = int(city_data.get("defense_hp", 0))
	if wall_hp <= 0 and defense_hp <= 0:
		return

	var damage_data: Dictionary = _calculate_city_defense_damage(attacker, city_key, city_data, 999, true)
	var damage: int = int(damage_data.get("damage", 1))

	var result: Dictionary = _apply_city_structure_damage(city_data, damage)
	_refresh_city_marker_defense(city_key, city_data)

	var city_name: String = String(city_data.get("name", ""))
	var garrison_protection: bool = bool(damage_data.get("garrison_protection", false))
	if garrison_protection:
		print("City defense protected by garrison: reduction=15%%")
	print(
		"Attack city defense: %s -> %s damage=%d wall_damage=%d defense_damage=%d wall_hp=%d defense_hp=%d"
		% [attacker.unit_name, city_name, damage, int(result.get("wall_damage", 0)), int(result.get("defense_damage", 0)), int(city_data.get("wall_hp", 0)), int(city_data.get("defense_hp", 0))]
	)
	if defense_hp > 0 and int(city_data.get("defense_hp", 0)) <= 0 and wall_hp <= 0:
		print("City defense broken: %s" % city_name)
	if selected_city_key == city_key:
		_update_city_panel(city_data)


func _perform_attack(attacker: UnitMarker, target: UnitMarker, log_prefix: String, defeated_prefix: String) -> void:
	if current_phase == "Player Turn":
		_clear_undo_move()

	_face_units_towards_each_other(attacker, target)
	attacker.play_unit_temporary_action("attack")

	_try_activate_storm_barrier(target)
	var damage_data: Dictionary = _calculate_damage(attacker, target)
	var base_attack: int = int(damage_data.get("base_attack", 0))
	var attack_bonus: float = float(damage_data.get("attack_bonus", 0.0))
	var defense_bonus: float = float(damage_data.get("defense_bonus", 0.0))
	var damage: int = int(damage_data.get("damage", 1))
	_print_garrison_damage_reduction_if_applied(damage_data)

	var target_hp_before: int = target.hp
	_apply_damage_result_to_unit(target, damage_data)
	_print_combat_modifier_breakdown(attacker, target, damage_data, damage, damage)
	_print_conscript_damage_audit(attacker, target, damage_data, target_hp_before, target.hp, 1, 1)
	_apply_combat_post_hit_effects(attacker, target, damage_data)
	_apply_secondary_profile_damage(attacker, target, damage_data)
	target.queue_redraw()
	if selected_unit == target or selected_unit == attacker:
		_update_unit_info_panel(selected_unit)
	print(
		"%s: %s -> %s base=%d attack_bonus=%.2f defense_bonus=%.2f damage=%d target_hp=%d"
		% [log_prefix, attacker.unit_name, target.unit_name, base_attack, attack_bonus, defense_bonus, damage, target.hp]
	)

	attacker.has_attacked = true
	attacker.move_points_remaining = 0
	attacker.moved = true
	attacker.queue_redraw()

	_apply_post_attack_action_unlock(attacker, damage_data)
	if target.hp <= 0:
		var target_key: String = _tile_key(target.q, target.r)
		_begin_unit_death(target, target_key, "%s: %s" % [defeated_prefix, target.unit_name])
		attacker.add_experience(20)
		_apply_on_kill_triggers(attacker)
		_update_housing_label()
		_check_game_over()
		if not game_over:
			_advance_attacker_after_kill(attacker, target_key)
	else:
		var counterattack_played: bool = _try_counterattack(target, attacker)
		if not counterattack_played:
			if target.hp > 0:
				target.add_experience(10)
			target.play_unit_temporary_action("defend")
		if attacker.hp > 0:
			attacker.add_experience(15)
		print("COMBAT_ANIMATION_ACTIONS attacker_id=%s attacker_unit_type=%s defender_id=%s defender_unit_type=%s defender_can_counterattack=%s attacker_action=%s defender_action=%s" % [
			attacker.unit_id, attacker.unit_class,
			target.unit_id, target.unit_class,
			str(counterattack_played),
			"attack",
			"attack" if counterattack_played else "defend"
		])


func _ai_try_attack(unit: UnitMarker) -> bool:
	if unit.has_attacked or not unit.can_take_active_action():
		return false

	var targets: Dictionary = _calculate_attack_targets(unit)
	var chosen_target: Variant = null
	var best_score: int = -999999

	for target_value: Variant in targets.values():
		if target_value is UnitMarker:
			var target: UnitMarker = target_value as UnitMarker
			if target == null:
				continue
			var score: int = _ai_unit_attack_target_score(unit, target)
			if score > best_score:
				best_score = score
				chosen_target = target
		elif typeof(target_value) == TYPE_DICTIONARY:
			var target_data: Dictionary = target_value as Dictionary
			var city_key: String = String(target_data.get("city_key", ""))
			var city_value: Variant = city_lookup.get(city_key, {})
			if typeof(city_value) != TYPE_DICTIONARY:
				continue

			var city_data: Dictionary = city_value as Dictionary
			var city_score: int = _ai_city_defense_attack_score(unit, city_key, city_data)
			if city_score > best_score:
				best_score = city_score
				chosen_target = target_data

	if chosen_target == null:
		return false

	if chosen_target is UnitMarker:
		var chosen_unit: UnitMarker = chosen_target as UnitMarker
		var city_key: String = _enemy_city_key_for_target(unit, chosen_unit)
		if city_key != "":
			_perform_city_tile_attack(unit, chosen_unit, city_key)
		else:
			_perform_attack(unit, chosen_unit, "AI Attack", "Unit defeated")
	elif typeof(chosen_target) == TYPE_DICTIONARY:
		var chosen_data: Dictionary = chosen_target as Dictionary
		_perform_city_defense_attack(unit, String(chosen_data.get("city_key", "")))
	else:
		return false
	return true


func _ai_try_wall_attacks() -> void:
	"""Resolve legal kingdom wall attacks during the clan AI phase.

	Wall attacks are a city action rather than a UnitMarker action, so they do
	not appear in _calculate_attack_targets. Keep this pass separate from unit
	movement/attacks and reuse the existing validated wall damage executor.
	"""
	for city_key_value: Variant in city_lookup.keys():
		if game_over:
			return
		var city_key := String(city_key_value)
		var city_value: Variant = city_lookup.get(city_key, {})
		if typeof(city_value) != TYPE_DICTIONARY:
			continue
		var city_data: Dictionary = city_value as Dictionary
		var city_owner := String(city_data.get("owner", "neutral"))
		if city_owner not in ["kingdom", "clan"]:
			continue
		var wall_level := _city_wall_level(city_data)
		var wall_hp := int(city_data.get("wall_hp", 0))
		if wall_level <= 0 or wall_hp <= 0 or int(city_data.get("last_wall_attack_turn", -1)) == turn_number:
			continue
		var wall_level_data: Dictionary = _building_level_data("wall", wall_level)
		if int(wall_level_data.get("attack", 0)) <= 0:
			continue

		var city_coord := _coord_from_key(city_key)
		var target_faction := "clan" if city_owner == "kingdom" else "kingdom"
		var chosen_target: UnitMarker = null
		var chosen_score := -999999
		for unit_value: Variant in unit_lookup.values():
			var target := unit_value as UnitMarker
			if target == null or not is_instance_valid(target) or target.hp <= 0 or target.faction != target_faction:
				continue
			var distance := _hex_distance(city_coord, Vector2i(target.q, target.r))
			if distance < 1 or distance > 2:
				continue
			var score := 100 - distance * 10
			if int(wall_level_data.get("attack", 0)) >= target.hp:
				score += 120
			score += maxi(0, 60 - int(float(target.hp) / 3.0))
			if score > chosen_score:
				chosen_score = score
				chosen_target = target
		if chosen_target == null:
			continue

		var target_key := _tile_key(chosen_target.q, chosen_target.r)
		wall_attack_targets = {target_key: chosen_target}
		print("AI_WALL_ATTACK_SELECT city=%s target=%s distance=%d score=%d" % [
			String(city_data.get("name", city_key)), chosen_target.unit_name,
			_hex_distance(city_coord, Vector2i(chosen_target.q, chosen_target.r)), chosen_score
		])
		_perform_wall_attack(city_key, target_key)


func _ai_unit_attack_target_score(attacker: UnitMarker, target: UnitMarker) -> int:
	var score: int = 0
	var damage_range: Dictionary = _calculate_damage_range(attacker, target)
	if int(damage_range.get("max", 0)) >= target.hp:
		score += 140
	score += maxi(0, 80 - int(float(target.hp) / 4.0))
	if _ai_unit_threatens_clan_city(target):
		score += 100
	var city_key: String = _tile_key(target.q, target.r)
	if city_lookup.has(city_key):
		score += 70
	if _ai_unit_near_any_city(target, 2):
		score += 35
	return score


func _ai_city_defense_attack_score(attacker: UnitMarker, city_key: String, city_data: Dictionary) -> int:
	var score: int = 90
	var damage_range: Dictionary = _calculate_city_defense_damage_range(attacker, city_key, city_data)
	var defense_hp: int = int(city_data.get("defense_hp", 0))
	if int(damage_range.get("max", 0)) >= defense_hp:
		score += 120
	score += int(float(_ai_city_target_score(attacker, city_key, city_data)) / 4.0)
	score += maxi(0, 60 - int(float(defense_hp) / 3.0))
	return score


func _calculate_city_defense_damage_range(attacker: UnitMarker, city_key: String, city_data: Dictionary) -> Dictionary:
	var min_damage_data: Dictionary = _calculate_city_defense_damage(attacker, city_key, city_data, -5)
	var max_damage_data: Dictionary = _calculate_city_defense_damage(attacker, city_key, city_data, 5)
	return {
		"min": int(min_damage_data.get("damage", 1)),
		"max": int(max_damage_data.get("damage", 1)),
		"base_attack": int(min_damage_data.get("base_attack", attacker.attack)),
		"attack_bonus": float(min_damage_data.get("attack_bonus", 0.0)),
		"defense_bonus": float(min_damage_data.get("defense_bonus", 0.0)),
		"garrison_protection": bool(min_damage_data.get("garrison_protection", false)),
		"garrison_protection_percent": float(min_damage_data.get("garrison_protection_percent", 0.0)),
		"garrison_protection_reduction_min": int(min_damage_data.get("garrison_protection_reduction_damage", 0)),
		"garrison_protection_reduction_max": int(max_damage_data.get("garrison_protection_reduction_damage", 0)),
		"modifier_records": _merge_damage_modifier_records(min_damage_data.get("modifier_records", []), max_damage_data.get("modifier_records", []))
	}


func _ai_unit_threatens_clan_city(unit: UnitMarker) -> bool:
	for city_key_value: Variant in city_lookup.keys():
		var city_key: String = String(city_key_value)
		var city_value: Variant = city_lookup.get(city_key, {})
		if typeof(city_value) != TYPE_DICTIONARY:
			continue
		var city_data: Dictionary = city_value as Dictionary
		if String(city_data.get("owner", "neutral")) != "clan":
			continue
		if _hex_distance(Vector2i(unit.q, unit.r), _coord_from_key(city_key)) <= max(unit.move, unit.range_max):
			return true
	return false


func _ai_unit_near_any_city(unit: UnitMarker, distance_limit: int) -> bool:
	for city_key_value: Variant in city_lookup.keys():
		var city_key: String = String(city_key_value)
		if _hex_distance(Vector2i(unit.q, unit.r), _coord_from_key(city_key)) <= distance_limit:
			return true
	return false


func _enemy_city_key_for_target(attacker: UnitMarker, target: UnitMarker) -> String:
	if attacker == null or target == null:
		return ""

	var city_key: String = _tile_key(target.q, target.r)
	var city_value: Variant = city_lookup.get(city_key, {})
	if typeof(city_value) != TYPE_DICTIONARY:
		return ""

	var city_data: Dictionary = city_value as Dictionary
	if not _is_city_owned_by_other_faction(city_data, attacker.faction):
		return ""

	return city_key


func _ai_move_toward_nearest_enemy(unit: UnitMarker) -> void:
	if unit.moved or unit.move_points_remaining <= 0:
		return

	var target: UnitMarker = _nearest_enemy_unit(unit)
	if target == null:
		return

	var movement_range: Dictionary = _calculate_ai_movement_range(unit)
	if movement_range.is_empty():
		return

	var current_distance: int = _hex_distance(Vector2i(unit.q, unit.r), Vector2i(target.q, target.r))
	var best_key: String = ""
	var best_coord: Vector2i = Vector2i(unit.q, unit.r)
	var best_cost: int = 0
	var best_distance: int = current_distance
	var best_movement_end: bool = false
	var best_embark: bool = false
	var best_disembark: bool = false
	var best_river_extra: int = 0
	var best_bridge_crossing: bool = false

	for key_value: Variant in movement_range.keys():
		var key: String = String(key_value)
		var move_value: Variant = movement_range.get(key, {})
		if typeof(move_value) != TYPE_DICTIONARY:
			continue

		# 跳过已被其他 AI 单位预留的目标格
		if _is_reserved_by_other_unit(key, unit) or (unit_lookup.has(key) and unit_lookup.get(key) != unit):
			continue

		var move_data: Dictionary = move_value as Dictionary
		var coord: Vector2i = Vector2i(int(move_data.get("q", unit.q)), int(move_data.get("r", unit.r)))
		var cost: int = int(move_data.get("cost", 0))
		var movement_end: bool = bool(move_data.get("movement_end", false))
		var is_embark: bool = bool(move_data.get("embark", false))
		var is_disembark: bool = bool(move_data.get("disembark", false))
		var river_extra_cost: int = int(move_data.get("river_extra", 0))
		var bridge_crossing: bool = bool(move_data.get("bridge_crossing", false))
		var distance: int = _hex_distance(coord, Vector2i(target.q, target.r))

		if distance < best_distance or (distance == best_distance and best_key != "" and cost < best_cost):
			best_key = key
			best_coord = coord
			best_cost = cost
			best_distance = distance
			best_movement_end = movement_end
			best_embark = is_embark
			best_disembark = is_disembark
			best_river_extra = river_extra_cost
			best_bridge_crossing = bridge_crossing

	if best_key == "":
		return
	if _is_tile_blocked_by_province_defense_building(best_key):
		return

	# Encoding-damaged comment removed.
	_reserve_unit_destination(best_key, unit)

	var old_q: int = unit.q
	var old_r: int = unit.r
	var old_key: String = _tile_key(old_q, old_r)
	unit_lookup.erase(old_key)
	unit.set_axial_position(best_coord.x, best_coord.y, origin + HexMathScript.axial_to_pixel(best_coord.x, best_coord.y, hex_size))
	unit.tiles_moved_this_turn += _hex_distance(Vector2i(old_q, old_r), best_coord)
	_try_deploy_pending_units_after_vacating(old_key)
	unit.move_points_remaining -= best_cost
	if unit.move_points_remaining < 0:
		unit.move_points_remaining = 0
	if best_movement_end:
		unit.move_points_remaining = 0
	unit.moved = true
	unit_lookup[best_key] = unit
	_release_unit_destination(best_key, unit)

	print(
		"AI Move: %s from=(%d,%d) to=(%d,%d) cost=%d remaining=%d"
		% [unit.unit_name, old_q, old_r, best_coord.x, best_coord.y, best_cost, unit.move_points_remaining]
	)
	if best_embark:
		_transform_unit_for_transport(unit)
		print(
			"Embark: %s from=(%d,%d) to=(%d,%d) cost=3 movement ended"
			% [unit.unit_name, old_q, old_r, best_coord.x, best_coord.y]
		)
	if best_disembark:
		_restore_transported_unit(unit)
		print(
			"Disembark: %s from=(%d,%d) to=(%d,%d) cost=3 movement ended"
			% [unit.unit_name, old_q, old_r, best_coord.x, best_coord.y]
		)
	if best_river_extra > 0:
		print(
			"River crossing: %s from=(%d,%d) to=(%d,%d) extra_cost=%d"
			% [unit.unit_name, old_q, old_r, best_coord.x, best_coord.y, best_river_extra]
		)
	elif best_bridge_crossing:
		print(
			"Bridge crossing: %s from=(%d,%d) to=(%d,%d)"
			% [unit.unit_name, old_q, old_r, best_coord.x, best_coord.y]
		)
	_capture_city_if_needed(unit)
	_capture_township_if_needed(unit)
	if battle_scenario_director != null:
		battle_scenario_director.notify_unit_moved(unit)


func _ai_try_pillage(unit: UnitMarker) -> bool:
	"""AI opportunist pillage: if unit stands on an enemy un-pillaged market, pillage it.
	Returns true if pillage was executed.
	"""
	if unit.moved or unit.move_points_remaining < 1:
		return false
	if unit.hp <= 0:
		return false

	var tile_key: String = _tile_key(unit.q, unit.r)
	var validation: Dictionary = _get_province_building_pillage_validation(unit, tile_key)
	if not validation.get("valid", false):
		return false

	# 执行掠夺
	var province_id: String = validation.get("province_id", "")
	var building_type: String = validation.get("building_type", "")
	var pillager_faction: String = unit.faction
	var unit_id: String = unit.unit_id if unit.unit_id != "" else unit.unit_name

	# 1. 标记已被掠夺
	var bdata: Variant = province_building_by_tile_key.get(tile_key, {})
	if typeof(bdata) == TYPE_DICTIONARY:
		var building_data: Dictionary = bdata as Dictionary
		building_data["pillaged"] = true
		building_data["pillaged_by"] = pillager_faction
		province_building_by_tile_key[tile_key] = building_data
	_sync_production_queues_for_province(province_id)

	# 2. 澧炲姞鎺犲ず濂栧姳
	var reward_result: Dictionary = _apply_province_building_pillage_reward(building_type, unit, pillager_faction)

	# Encoding-damaged comment removed.
	unit.move_points_remaining = 0
	unit.moved = true
	unit.has_attacked = false

	# 4. 刷新 UI 相关（安全调用）
	_refresh_province_building_markers()
	_update_gold_label()
	_update_housing_label()

	# 4b. 刷新中心城市城防上限
	_refresh_city_defense_for_province(province_id)

	# 5. 鏃ュ織
	print("AI_PILLAGE province_id=%s tile_key=%s building_type=%s building_owner=%s pillager_faction=%s pillager_unit_id=%s resources=%s heal_requested=%d heal_applied=%d pillaged=true" % [
		province_id, tile_key, building_type,
		validation.get("building_owner", ""),
		pillager_faction, unit_id,
		str(reward_result.get("resources", {})),
		int(reward_result.get("heal_requested", 0)),
		int(reward_result.get("heal_applied", 0))
	])
	return true


func _ai_move_toward_city_objective(unit: UnitMarker) -> void:
	if unit.moved or unit.move_points_remaining <= 0:
		return

	var target_data: Dictionary = _ai_best_city_target_for_unit(unit)
	if target_data.is_empty():
		_ai_move_toward_nearest_enemy(unit)
		return

	print("AI target city: %s / score=%d" % [String(target_data.get("name", "")), int(target_data.get("score", 0))])
	var target_coord: Vector2i = Vector2i(int(target_data.get("q", unit.q)), int(target_data.get("r", unit.r)))
	var target_key: String = String(target_data.get("key", ""))
	var movement_range: Dictionary = _calculate_ai_movement_range(unit)
	if movement_range.is_empty():
		return

	var best_key: String = ""
	var best_score: int = -999999
	var best_coord: Vector2i = Vector2i(unit.q, unit.r)
	var best_cost: int = 0
	var best_movement_end: bool = false
	var best_embark: bool = false
	var best_disembark: bool = false
	var best_river_extra: int = 0
	var best_bridge_crossing: bool = false

	for key_value: Variant in movement_range.keys():
		var key: String = String(key_value)
		var move_value: Variant = movement_range.get(key, {})
		if typeof(move_value) != TYPE_DICTIONARY:
			continue

		# 跳过已被其他 AI 单位预留的目标格
		if _is_reserved_by_other_unit(key, unit) or (unit_lookup.has(key) and unit_lookup.get(key) != unit):
			continue

		var move_data: Dictionary = move_value as Dictionary
		var coord: Vector2i = Vector2i(int(move_data.get("q", unit.q)), int(move_data.get("r", unit.r)))
		var cost: int = int(move_data.get("cost", 0))
		var distance: int = _hex_distance(coord, target_coord)
		var score: int = 1000 - distance * 30 - cost
		if key == target_key:
			score += 10000
		score += _ai_position_support_score(coord)

		if score > best_score:
			best_key = key
			best_score = score
			best_coord = coord
			best_cost = cost
			best_movement_end = bool(move_data.get("movement_end", false))
			best_embark = bool(move_data.get("embark", false))
			best_disembark = bool(move_data.get("disembark", false))
			best_river_extra = int(move_data.get("river_extra", 0))
			best_bridge_crossing = bool(move_data.get("bridge_crossing", false))

	if best_key == "":
		return

	# Encoding-damaged comment removed.
	_reserve_unit_destination(best_key, unit)

	_ai_execute_move(unit, best_key, best_coord, best_cost, best_movement_end, best_embark, best_disembark, best_river_extra, best_bridge_crossing)


func _ai_execute_move(unit: UnitMarker, best_key: String, best_coord: Vector2i, best_cost: int, best_movement_end: bool, best_embark: bool, best_disembark: bool, best_river_extra: int, best_bridge_crossing: bool) -> void:
	if _is_tile_blocked_by_province_defense_building(best_key):
		return
	var old_q: int = unit.q
	var old_r: int = unit.r
	var old_key: String = _tile_key(old_q, old_r)
	unit_lookup.erase(old_key)
	unit.set_axial_position(best_coord.x, best_coord.y, origin + HexMathScript.axial_to_pixel(best_coord.x, best_coord.y, hex_size))
	unit.tiles_moved_this_turn += _hex_distance(Vector2i(old_q, old_r), best_coord)
	_try_deploy_pending_units_after_vacating(old_key)
	unit.move_points_remaining -= best_cost
	if unit.move_points_remaining < 0:
		unit.move_points_remaining = 0
	if best_movement_end:
		unit.move_points_remaining = 0
	unit.moved = true
	unit_lookup[best_key] = unit
	_release_unit_destination(best_key, unit)

	print(
		"AI Move: %s from=(%d,%d) to=(%d,%d) cost=%d remaining=%d"
		% [unit.unit_name, old_q, old_r, best_coord.x, best_coord.y, best_cost, unit.move_points_remaining]
	)
	if best_embark:
		_transform_unit_for_transport(unit)
		print(
			"Embark: %s from=(%d,%d) to=(%d,%d) cost=3 movement ended"
			% [unit.unit_name, old_q, old_r, best_coord.x, best_coord.y]
		)
	if best_disembark:
		_restore_transported_unit(unit)
		print(
			"Disembark: %s from=(%d,%d) to=(%d,%d) cost=3 movement ended"
			% [unit.unit_name, old_q, old_r, best_coord.x, best_coord.y]
		)
	if best_river_extra > 0:
		print(
			"River crossing: %s from=(%d,%d) to=(%d,%d) extra_cost=%d"
			% [unit.unit_name, old_q, old_r, best_coord.x, best_coord.y, best_river_extra]
		)
	elif best_bridge_crossing:
		print(
			"Bridge crossing: %s from=(%d,%d) to=(%d,%d)"
			% [unit.unit_name, old_q, old_r, best_coord.x, best_coord.y]
		)
	_capture_city_if_needed(unit)
	_capture_township_if_needed(unit)
	var fog_perf: Dictionary = _refresh_fog_of_war(unit, old_key, best_key)
	print("[FogPerf] trigger=ai_move unit=%s faction=%s old=%s destination=%s sources=%d visible_cells=%d refresh_ms=%.3f" % [
		unit.unit_id, unit.faction, old_key, best_key,
		int(fog_perf.get("friendly_source_count", 0)),
		int(fog_perf.get("visible_cell_count", 0)),
		float(fog_perf.get("total_refresh_ms", 0.0))
	])
	if battle_scenario_director != null:
		battle_scenario_director.notify_unit_moved(unit)


func _ai_best_city_target_for_unit(unit: UnitMarker) -> Dictionary:
	if String(unit.get_meta("controller", "player")) == "ally_ai" and battle_scenario_director != null:
		var route_city_id := battle_scenario_director.ally_target_city_id()
		var route_city: Dictionary = city_data_for_id(route_city_id)
		if not route_city.is_empty():
			var route_target := route_city.duplicate(true)
			route_target["key"] = _tile_key(int(route_city.get("q", 0)), int(route_city.get("r", 0)))
			route_target["score"] = 999999
			return route_target
	var best: Dictionary = {}
	var best_score: int = -999999
	for key_value: Variant in city_lookup.keys():
		var key: String = String(key_value)
		var city_value: Variant = city_lookup.get(key, {})
		if typeof(city_value) != TYPE_DICTIONARY:
			continue
		var city_data: Dictionary = city_value as Dictionary
		var score: int = _ai_city_target_score(unit, key, city_data)
		if score > best_score:
			best_score = score
			best = city_data.duplicate(true)
			best["key"] = key
			best["score"] = score
	return best


func _ai_city_target_score(unit: UnitMarker, city_key: String, city_data: Dictionary) -> int:
	var owner: String = String(city_data.get("owner", "neutral"))
	var city_coord: Vector2i = _coord_from_key(city_key)
	var distance: int = _hex_distance(Vector2i(unit.q, unit.r), city_coord)
	var score: int = 0

	if owner == "kingdom":
		score += 100
	if owner == "neutral":
		score += 70
	if owner == "clan":
		if _ai_city_is_threatened(city_key, city_data):
			score += 90
		else:
			return -999999
	if bool(city_data.get("is_capital", false)) and owner == "kingdom":
		score += 150
	if not _city_has_real_garrison(city_key):
		score += 80
	else:
		var garrison_value: Variant = unit_lookup.get(city_key, null)
		var garrison: UnitMarker = garrison_value as UnitMarker
		if garrison != null and is_instance_valid(garrison):
			var hp_ratio: float = 1.0
			if garrison.max_hp > 0:
				hp_ratio = float(garrison.hp) / float(garrison.max_hp)
			if hp_ratio <= 0.4:
				score += 40

	var defense_hp: int = int(city_data.get("defense_hp", 0))
	var defense_max_hp: int = int(city_data.get("defense_max_hp", maxi(defense_hp, 1)))
	if defense_max_hp > 0 and float(defense_hp) / float(defense_max_hp) <= 0.4:
		score += 30
	score += maxi(0, 80 - distance * 8)
	score += _ai_nearby_unit_balance_score(city_coord)
	score += clampi(int(_city_income_data(city_data).get("gold", 0)), 0, 50)
	return score


func _ai_nearby_unit_balance_score(city_coord: Vector2i) -> int:
	var player_count: int = 0
	var clan_count: int = 0
	for unit_value: Variant in unit_lookup.values():
		var unit: UnitMarker = unit_value as UnitMarker
		if unit == null or not is_instance_valid(unit):
			continue
		if _hex_distance(Vector2i(unit.q, unit.r), city_coord) > 3:
			continue
		if unit.faction == "kingdom":
			player_count += 1
		elif unit.faction == "clan":
			clan_count += 1
	var score: int = 0
	if player_count <= 1:
		score += 20
	if clan_count >= 1:
		score += 20
	return score


func _ai_position_support_score(coord: Vector2i) -> int:
	var score: int = 0
	for unit in _units_for_faction("clan"):
		if _hex_distance(Vector2i(unit.q, unit.r), coord) <= 1:
			score += 2
	return score


func _nearest_enemy_unit(unit: UnitMarker) -> UnitMarker:
	var chosen: UnitMarker = null
	var best_distance: int = 999999

	for candidate_value: Variant in unit_lookup.values():
		var candidate: UnitMarker = candidate_value as UnitMarker
		if candidate == null:
			continue
		if not _is_enemy_faction(unit.faction, candidate.faction):
			continue

		var distance: int = _hex_distance(Vector2i(unit.q, unit.r), Vector2i(candidate.q, candidate.r))
		if distance < best_distance:
			best_distance = distance
			chosen = candidate

	return chosen


func _calculate_ai_movement_range(unit: UnitMarker) -> Dictionary:
	var result: Dictionary = {}
	if unit == null or not StatusEffectManager.can_act(unit.statuses):
		return result
	var best_cost: Dictionary = {}
	var best_river_extra: Dictionary = {}
	var best_bridge_crossing: Dictionary = {}
	var frontier: Array[Vector2i] = []
	var start: Vector2i = Vector2i(unit.q, unit.r)
	var start_key: String = _tile_key(start.x, start.y)
	var move_limit: int = unit.move_points_remaining

	best_cost[start_key] = 0
	best_river_extra[start_key] = 0
	best_bridge_crossing[start_key] = false
	frontier.append(start)

	while not frontier.is_empty():
		var current_index: int = _lowest_cost_frontier_index(frontier, best_cost)
		var current: Vector2i = frontier[current_index]
		frontier.remove_at(current_index)

		var current_key: String = _tile_key(current.x, current.y)
		var current_cost: int = int(best_cost.get(current_key, 0))
		var current_river_extra: int = int(best_river_extra.get(current_key, 0))
		var current_bridge_crossing: bool = bool(best_bridge_crossing.get(current_key, false))
		var current_terrain: String = String(tile_lookup.get(current_key, ""))
		var neighbors: Array[Vector2i] = _neighbors(current)

		for neighbor: Vector2i in neighbors:
			var neighbor_key: String = _tile_key(neighbor.x, neighbor.y)
			if not tile_lookup.has(neighbor_key):
				continue
			if _is_reserved_by_other_unit(neighbor_key, unit):
				continue
			if _is_tile_blocked_by_province_defense_building(neighbor_key):
				continue
			if not _can_unit_enter_city_tile(unit, neighbor_key, unit, false):
				continue
			if not _can_unit_enter_township_tile(unit, neighbor_key, unit):
				continue

			var terrain: String = String(tile_lookup.get(neighbor_key, ""))
			if not _terrain_passable_for_unit(terrain, unit):
				continue

			# AI: allied units can be passed through, opposing units block
			var neighbor_unit_value: Variant = unit_lookup.get(neighbor_key, null)
			if neighbor_unit_value != null:
				var neighbor_unit: UnitMarker = neighbor_unit_value as UnitMarker
				if neighbor_unit != null and is_instance_valid(neighbor_unit):
					if _is_zoc_opposing_faction(unit.faction, neighbor_unit.faction):
						continue
					# Allied unit: pass through, don't stop
					var neighbor_has_road: bool = bool(road_lookup.get(neighbor_key, false))
					var allied_cost: int = current_cost + _terrain_move_cost_between(current_terrain, terrain, neighbor_has_road, unit)
					if not result.has(neighbor_key) or allied_cost < int(result.get(neighbor_key, {}).get("cost", 999999)):
						result[neighbor_key] = {
							"cost": allied_cost,
							"q": neighbor.x,
							"r": neighbor.y,
							"movement_end": false,
							"embark": false,
							"disembark": false,
							"river_extra": current_river_extra,
							"bridge_crossing": current_bridge_crossing
						}
					if not best_cost.has(neighbor_key) or allied_cost < int(best_cost.get(neighbor_key, 0)):
						best_cost[neighbor_key] = allied_cost
						frontier.append(neighbor)
					continue

			var ford_step_type: String = _scenario_ford_step_type(current.x, current.y, neighbor.x, neighbor.y)
			var movement_end: bool = (ford_step_type == "exit") or (ford_step_type.is_empty() and _movement_ends_after_step(current_terrain, terrain, unit))
			var is_embark: bool = ford_step_type.is_empty() and _is_embark_step(current_terrain, terrain, unit)
			var is_disembark: bool = ford_step_type.is_empty() and _is_disembark_step(current_terrain, terrain, unit)
			var neighbor_has_road: bool = bool(road_lookup.get(neighbor_key, false))
			var river_extra_cost: int = _river_extra_move_cost(current.x, current.y, neighbor.x, neighbor.y, unit)
			var bridge_crossing: bool = river_extra_cost == 0 and not _is_navy_unit(unit) and not _is_water_terrain(current_terrain) and not _is_water_terrain(terrain) and _has_bridge_between(current.x, current.y, neighbor.x, neighbor.y)
			var river_extra_total: int = current_river_extra + river_extra_cost
			var bridge_crossing_total: bool = current_bridge_crossing or bridge_crossing
			var new_cost: int = current_cost + _terrain_move_cost_between(current_terrain, terrain, neighbor_has_road, unit) + river_extra_cost + _scenario_ford_extra_cost(ford_step_type)
			if new_cost > move_limit:
				continue
			if best_cost.has(neighbor_key) and new_cost >= int(best_cost.get(neighbor_key, 0)):
				continue

			best_cost[neighbor_key] = new_cost
			result[neighbor_key] = {
				"cost": new_cost,
				"q": neighbor.x,
				"r": neighbor.y,
				"movement_end": movement_end,
				"embark": is_embark,
				"disembark": is_disembark,
				"river_extra": river_extra_total,
				"bridge_crossing": bridge_crossing_total,
				"ford_crossing": not ford_step_type.is_empty()
			}
			if movement_end:
				continue
			best_river_extra[neighbor_key] = river_extra_total
			best_bridge_crossing[neighbor_key] = bridge_crossing_total
			frontier.append(neighbor)

	return result


func _try_counterattack(defender: UnitMarker, attacker: UnitMarker) -> bool:
	if not _can_counterattack(defender, attacker):
		return false
	if _counterattack_is_suppressed(attacker, defender):
		print("COUNTERATTACK_SUPPRESSED attacker=%s defender=%s" % [attacker.unit_id, defender.unit_id])
		return false

	_face_units_towards_each_other(defender, attacker)
	defender.play_unit_temporary_action("attack")

	_try_activate_storm_barrier(attacker)
	var damage_data: Dictionary = _calculate_damage(defender, attacker, true)
	var base_attack: int = int(damage_data.get("base_attack", 0))
	var attack_bonus: float = float(damage_data.get("attack_bonus", 0.0))
	var defense_bonus: float = float(damage_data.get("defense_bonus", 0.0))
	var damage: int = int(damage_data.get("damage", 1))
	_print_garrison_damage_reduction_if_applied(damage_data)

	var attacker_hp_before: int = attacker.hp
	_apply_damage_result_to_unit(attacker, damage_data)
	_print_combat_modifier_breakdown(defender, attacker, damage_data, damage, damage)
	_print_conscript_damage_audit(defender, attacker, damage_data, attacker_hp_before, attacker.hp, 1, 1)
	_apply_combat_post_hit_effects(defender, attacker, damage_data)
	attacker.queue_redraw()
	if selected_unit == attacker:
		_update_unit_info_panel(selected_unit)

	var combat_id: int = randi()
	print("UNIT_COUNTER_EXEC combat_id=%d defender_id=%s target_id=%s damage=%d target_hp_before=%d target_hp_after=%d" % [
		combat_id, defender.unit_name, attacker.unit_name,
		damage, attacker.hp + damage, attacker.hp
	])

	print(
		"Counterattack: %s -> %s base=%d attack_bonus=%.2f defense_bonus=%.2f damage=%d target_hp=%d"
		% [defender.unit_name, attacker.unit_name, base_attack, attack_bonus, defense_bonus, damage, attacker.hp]
	)

	var attacker_city_lookup: Dictionary = _get_city_at_hex_exact(Vector2i(attacker.q, attacker.r))
	if not attacker_city_lookup.is_empty():
		var attacker_city_key: String = String(attacker_city_lookup.get("city_key", ""))
		var attacker_city_data: Dictionary = attacker_city_lookup.get("city_data", {}) as Dictionary
		if String(attacker_city_data.get("owner", "neutral")) == attacker.faction and (int(attacker_city_data.get("wall_hp", 0)) > 0 or int(attacker_city_data.get("defense_hp", 0)) > 0):
			_apply_city_defense_damage(defender, attacker_city_key, attacker_city_data)

	if attacker.hp <= 0:
		var attacker_key: String = _tile_key(attacker.q, attacker.r)
		_begin_unit_death(attacker, attacker_key, "Unit defeated by counterattack: %s" % attacker.unit_name)
		defender.add_experience(15)
		_apply_on_kill_triggers(defender)
		_update_housing_label()
		_check_game_over()
	else:
		defender.add_experience(10)
		# 原攻击方受到反击伤害后，只更新HP和血条，不播放defend
		# defend只用于"被攻击且不能还击"的单位
		pass
	return true


func _counterattack_is_suppressed(attacker: UnitMarker, defender: UnitMarker) -> bool:
	if general_registry != null:
		var general: Dictionary = general_registry.general_for_unit(attacker)
		if combat_resolver.rng.randf() < float(general.get("no_counter_chance", 0.0)):
			return true
	var distance: int = _hex_distance(Vector2i(attacker.q, attacker.r), Vector2i(defender.q, defender.r))
	var profile: Dictionary = attacker.get_attack_profile(distance, false)
	for entry: Variant in attacker.abilities:
		var ability_id: String = AbilityRegistry.ability_id(entry)
		var params: Dictionary = AbilityRegistry.ability_params(entry)
		if ability_id == "suppress_counterattack":
			var required_kind: String = String(params.get("attack_kind", ""))
			if required_kind != "" and required_kind != String(profile.get("kind", "")):
				continue
			if combat_resolver.rng.randf() < float(params.get("chance", 0.0)):
				return true
		elif ability_id == "high_priest_attack":
			if combat_resolver.rng.randf() < float(params.get("no_counter_chance", 0.4)):
				return true
	return false


func _get_city_wall_counterattack_damage_range(attacker: UnitMarker, city_key: String, city_data: Dictionary) -> Dictionary:
	# Encoding-damaged comment removed.
	var result: Dictionary = {
		"can_counter": false,
		"min": 0, "max": 0,
		"reason": ""
	}

	if not _is_city_owned_by_other_faction(city_data, attacker.faction):
		result["reason"] = "same_owner"
		return result

	var wall_level: int = _city_wall_level(city_data)
	if wall_level <= 0:
		result["reason"] = "no_wall"
		return result

	var wall_hp: int = int(city_data.get("wall_hp", 0))
	if wall_hp <= 0:
		result["reason"] = "wall_destroyed"
		return result

	var wall_level_data: Dictionary = _building_level_data("wall", wall_level)
	var wall_attack: int = int(wall_level_data.get("attack", 0))
	var wall_range_min: int = 1
	var wall_range_max: int = 2

	var distance: int = _hex_distance(Vector2i(attacker.q, attacker.r), _coord_from_key(city_key))
	if distance < wall_range_min or distance > wall_range_max:
		result["reason"] = "out_of_range"
		return result

	result["can_counter"] = true
	result["min"] = maxi(1, roundi(float(wall_attack) * 0.95))
	result["max"] = maxi(1, roundi(float(wall_attack) * 1.05))
	result["reason"] = "ok"
	return result


func _get_city_wall_counterattack_damage(attacker: UnitMarker, city_key: String, city_data: Dictionary) -> Dictionary:
	# Encoding-damaged comment removed.
	var result: Dictionary = {
		"can_counter": false,
		"damage": 0,
		"wall_attack": 0,
		"reason": ""
	}

	if not _is_city_owned_by_other_faction(city_data, attacker.faction):
		result["reason"] = "same_owner"
		return result

	var wall_level: int = _city_wall_level(city_data)
	if wall_level <= 0:
		result["reason"] = "no_wall"
		return result

	var wall_hp: int = int(city_data.get("wall_hp", 0))
	if wall_hp <= 0:
		result["reason"] = "wall_destroyed"
		return result

	var wall_level_data: Dictionary = _building_level_data("wall", wall_level)
	var wall_attack: int = int(wall_level_data.get("attack", 0))
	var wall_range_min: int = 1
	var wall_range_max: int = 2

	var distance: int = _hex_distance(Vector2i(attacker.q, attacker.r), _coord_from_key(city_key))
	if distance < wall_range_min or distance > wall_range_max:
		result["reason"] = "out_of_range"
		return result

	result["can_counter"] = true
	result["damage"] = maxi(1, roundi(float(wall_attack) * randf_range(0.95, 1.05)))
	result["wall_attack"] = wall_attack
	result["reason"] = "ok"

	print("CITY_WALL_COUNTER_CHECK city_id=%s city_owner=%s attacker_owner=%s wall_exists=true wall_hp=%d distance=%d range=%d can_counter=true reason=%s" % [
		String(city_data.get("id", "")),
		String(city_data.get("owner", "")),
		attacker.faction,
		wall_hp, distance, wall_range_max,
		result["reason"]
	])

	return result


func _try_city_wall_counterattack(attacker: UnitMarker, city_key: String, city_data: Dictionary) -> void:
	if attacker == null or not is_instance_valid(attacker):
		return

	var counter_data: Dictionary = _get_city_wall_counterattack_damage(attacker, city_key, city_data)
	if not counter_data.get("can_counter", false):
		return

	var city_coord: Vector2i = _coord_from_key(city_key)
	_face_unit_towards_tile(attacker, city_coord.x, city_coord.y)
	var damage: int = int(counter_data.get("damage", 1))
	attacker.apply_hp_damage(damage)
	_try_begin_boss_transition(attacker)
	attacker.queue_redraw()
	if selected_unit == attacker:
		_update_unit_info_panel(selected_unit)

	print("CITY_WALL_COUNTER_EXEC city_id=%s attacker_id=%s damage=%d" % [
		String(city_data.get("id", "")), attacker.unit_name, damage
	])

	if attacker.hp <= 0:
		var attacker_key: String = _tile_key(attacker.q, attacker.r)
		_begin_unit_death(attacker, attacker_key, "Unit defeated by city wall counterattack: %s" % attacker.unit_name)
		_update_housing_label()
		_check_game_over()
	else:
		# 士兵进攻城防，受城市反击后不播放defend
		pass

	print("CITY_COUNTER_ANIMATION_ACTIONS counter_source=city_wall target_attacker_id=%s counter_source_action=none attacker_reaction_action=none damage=%d" % [
		attacker.unit_name,
		damage
	])


func _apply_damage_result_to_unit(target: UnitMarker, damage_data: Dictionary) -> void:
	if target == null or not is_instance_valid(target):
		return
	# A resolved primary result is single-use. This protects the shared damage
	# application boundary from duplicate callbacks without changing damage
	# values or adding a unit-specific damage cap.
	if bool(damage_data.get("_primary_damage_applied", false)):
		print("COMBAT_DAMAGE_DUPLICATE_IGNORED target=%s damage=%d" % [target.unit_id, int(damage_data.get("damage", 0))])
		return
	damage_data["_primary_damage_applied"] = true
	var shield_damage: int = maxi(0, int(damage_data.get("shield_damage", 0)))
	var hp_damage: int = maxi(0, int(damage_data.get("hp_damage", damage_data.get("damage", 0))))
	target.shield = maxi(0, target.shield - shield_damage)
	target.apply_hp_damage(hp_damage)
	_try_begin_boss_transition(target)


func _print_combat_modifier_breakdown(attacker: UnitMarker, target: UnitMarker, damage_data: Dictionary, preview_damage: int, actual_damage: int) -> void:
	if attacker == null or target == null:
		return
	var breakdown: Dictionary = damage_data.get("modifier_breakdown", {}) as Dictionary
	if breakdown.is_empty():
		return
	print("[COMBAT_MODIFIER_BREAKDOWN] attacker_id=%s unit_type=%s general_id=%s base_attack=%.4f general_flat=%.4f general_percent=%.4f unit_modifier=%.4f terrain_modifier=%.4f building_modifier=%.4f faction_modifier=%.4f scenario_modifier=%.4f temporary_modifier=%.4f other_modifier=%.4f raw_multiplier=%.4f final_multiplier=%.4f final_attack=%.4f preview_damage=%d actual_damage=%d" % [
		attacker.runtime_id,
		attacker.unit_id,
		attacker.general_id,
		float(breakdown.get("base_attack", damage_data.get("base_attack", 0.0))),
		float(breakdown.get("general_flat", 0.0)),
		float(breakdown.get("general_percent", 0.0)),
		float(breakdown.get("unit_modifier", 0.0)),
		float(breakdown.get("terrain_modifier", 0.0)),
		float(breakdown.get("building_modifier", 0.0)),
		float(breakdown.get("faction_modifier", 0.0)),
		float(breakdown.get("scenario_modifier", 1.0)),
		float(breakdown.get("temporary_modifier", 0.0)),
		float(breakdown.get("other_modifier", 0.0)),
		float(breakdown.get("raw_multiplier", 1.0)),
		float(breakdown.get("final_multiplier", 1.0)),
		float(breakdown.get("final_attack", 0.0)),
		preview_damage,
		actual_damage,
	])


func _print_conscript_damage_audit(attacker: UnitMarker, target: UnitMarker, damage_data: Dictionary, target_hp_before: int, target_hp_after: int, resolve_count: int, apply_count: int) -> void:
	if attacker == null or target == null or attacker.unit_id != "kingdom_militia":
		return
	var profile: Dictionary = damage_data.get("attack_profile", {}) as Dictionary
	var matchup_modifier := 0.0
	var general_modifier := 0.0
	var terrain_modifier := 0.0
	for record_value: Variant in damage_data.get("modifier_records", []):
		if typeof(record_value) != TYPE_DICTIONARY:
			continue
		var record: Dictionary = record_value as Dictionary
		var source := String(record.get("source", ""))
		var value := float(record.get("value", 0.0))
		if source.begins_with("bonus_vs") or source == "garrison":
			matchup_modifier += value
		elif source.contains("general") or source == "attacker_damage_modifier":
			general_modifier += value
		elif source == "attacker_terrain" or source == "target_terrain":
			terrain_modifier += value
	print("[CONSCRIPT_DAMAGE] attacker_id=%s attacker_type=%s target_id=%s target_type=%s base_attack=%d weapon_damage=%d matchup_modifier=%.4f general_modifier=%.4f skill_modifier=%.4f terrain_modifier=%.4f difficulty_modifier=%.4f critical_modifier=%.4f target_armor=%.4f raw_damage=%.4f final_damage=%d target_hp_before=%d target_hp_after=%d resolve_attack_count=%d apply_damage_count=%d" % [
		attacker.runtime_id, attacker.unit_id, target.runtime_id, target.unit_id,
		int(damage_data.get("base_attack", 0)), int(profile.get("attack", damage_data.get("base_attack", 0))),
		matchup_modifier, general_modifier, float(damage_data.get("skill_multiplier", 1.0)), terrain_modifier,
		float(damage_data.get("scenario_damage_multiplier", 1.0)), float(damage_data.get("crit_multiplier", 1.0)),
		float(damage_data.get("effective_armor", 0.0)), float(damage_data.get("raw_damage", 0.0)),
		int(damage_data.get("damage", 0)), target_hp_before, target_hp_after, resolve_count, apply_count
	])


func _try_begin_boss_transition(unit: UnitMarker) -> void:
	if general_registry == null or unit == null or not is_instance_valid(unit):
		return
	if general_registry.try_start_boss_transition(unit) and battle_panel != null:
		battle_panel.refresh_general_info_for_unit(unit)


func _apply_combat_post_hit_effects(attacker: UnitMarker, target: UnitMarker, damage_data: Dictionary) -> void:
	if attacker == null or target == null or not is_instance_valid(attacker) or not is_instance_valid(target):
		return
	for effect_value: Variant in damage_data.get("post_hit_effects", []):
		if typeof(effect_value) != TYPE_DICTIONARY:
			continue
		var effect: Dictionary = effect_value as Dictionary
		match String(effect.get("type", "")):
			"status":
				if String(effect.get("target", "defender")) == "defender":
					target.apply_status(
						String(effect.get("status_id", "")),
						attacker.unit_id,
						attacker.faction,
						{"duration": int(effect.get("duration", 1))}
					)
			"heal":
				if String(effect.get("target", "")) == "attacker":
					attacker.hp = mini(attacker.max_hp, attacker.hp + maxi(0, int(effect.get("amount", 0))))
					attacker.queue_redraw()
			"damage":
				if String(effect.get("target", "defender")) != "defender":
					continue
				var amount: int = maxi(0, int(effect.get("amount", 0)))
				if String(effect.get("damage_type", "")) == "fixed_physical":
					amount = roundi(float(amount) * (1.0 - clampf(target.physical_armor, 0.0, 1.0)))
				target.apply_hp_damage(amount)
				_try_begin_boss_transition(target)
				target.queue_redraw()
				print("COMBAT_SECONDARY_DAMAGE source=%s target=%s type=%s amount=%d" % [
					attacker.unit_id,
					target.unit_id,
					String(effect.get("damage_type", "")),
					amount,
				])
	if bool(damage_data.get("successful_hit", false)):
		_apply_basic_fire_rules(attacker, target)
	if bool(damage_data.get("displayed_critical_hit", false)):
		print("COMBAT_CRITICAL_HIT attacker=%s target=%s damage=%d" % [
			attacker.unit_id,
			target.unit_id,
			int(damage_data.get("damage", 0)),
		])


func _apply_basic_fire_rules(attacker: UnitMarker, target: UnitMarker) -> void:
	if not _unit_has_ability(attacker, "basic_fire_rules"):
		return
	var tile_key: String = _tile_key(target.q, target.r)
	var terrain: String = String(tile_lookup.get(tile_key, ""))
	var is_water: bool = _is_water_terrain(terrain)
	var is_city: bool = city_lookup.has(tile_key)
	var is_navy: bool = target.categories.has("navy")
	var adjacent_water: bool = _is_tile_adjacent_to_river_or_lake(tile_key)
	var resistance: float = 0.0
	var resistance_params: Dictionary = AbilityRegistry.find_ability(target.abilities, "ignite_resistance")
	if not resistance_params.is_empty():
		resistance = clampf(float(resistance_params.get("percent", 0.75)), 0.0, 1.0)

	var tile_statuses: Array = (environmental_statuses_by_tile.get(tile_key, []) as Array).duplicate(true)
	var has_small: bool = false
	for status_value: Variant in tile_statuses:
		if typeof(status_value) == TYPE_DICTIONARY and String((status_value as Dictionary).get("status_id", "")) == "fire_small":
			has_small = true
			break
	var large_chance: float = 0.005
	var small_chance: float = 0.03
	if adjacent_water:
		large_chance = 0.002
		small_chance = 0.025
	if is_city:
		large_chance = 0.025
		small_chance = 0.05
	if has_small:
		large_chance = 0.075 if is_city else (0.01 if adjacent_water else 0.02)
	if is_navy:
		large_chance = 0.025 if _unit_has_status(target, "fire_small") else 0.01
		small_chance = 0.04
	large_chance *= 1.0 - resistance
	small_chance *= 1.0 - resistance

	var large_triggered: bool = combat_resolver.rng.randf() < large_chance
	var small_triggered: bool = combat_resolver.rng.randf() < small_chance
	if not is_water:
		if large_triggered:
			tile_statuses = StatusEffectManager.apply_status(tile_statuses, "fire_large", attacker.unit_id, attacker.faction).get("statuses", tile_statuses) as Array
		elif small_triggered:
			tile_statuses = StatusEffectManager.apply_status(tile_statuses, "fire_small", attacker.unit_id, attacker.faction).get("statuses", tile_statuses) as Array
		if not tile_statuses.is_empty():
			environmental_statuses_by_tile[tile_key] = tile_statuses
	if is_navy and (is_water or is_city):
		if large_triggered:
			target.apply_status("fire_large", attacker.unit_id, attacker.faction, {"duration": 3})
		elif small_triggered:
			target.apply_status("fire_small", attacker.unit_id, attacker.faction, {"duration": 3})


func _unit_has_status(unit: UnitMarker, status_id: String) -> bool:
	for status_value: Variant in unit.statuses:
		if typeof(status_value) == TYPE_DICTIONARY and String((status_value as Dictionary).get("status_id", "")) == status_id:
			return true
	return false


func _apply_secondary_profile_damage(attacker: UnitMarker, primary_target: UnitMarker, primary_result: Dictionary) -> void:
	if attacker == null or primary_target == null or not is_instance_valid(attacker) or not is_instance_valid(primary_target):
		return
	var profile_value: Variant = primary_result.get("attack_profile", {})
	if typeof(profile_value) != TYPE_DICTIONARY:
		return
	var profile: Dictionary = profile_value as Dictionary
	var secondary_value: Variant = profile.get("secondary_damage", {})
	if typeof(secondary_value) != TYPE_DICTIONARY:
		return
	var secondary: Dictionary = secondary_value as Dictionary
	var chance: float = float(secondary.get("chance", 1.0))
	if chance < 1.0 and combat_resolver.rng.randf() >= chance:
		return
	var target_entries: Array[Dictionary] = []
	var secondary_type: String = String(secondary.get("type", ""))
	var primary_coord := Vector2i(primary_target.q, primary_target.r)
	if secondary_type == "radial":
		var radius: int = maxi(1, int(secondary.get("radius", 1)))
		for dq: int in range(-radius, radius + 1):
			for dr: int in range(-radius, radius + 1):
				var coord := primary_coord + Vector2i(dq, dr)
				if coord != primary_coord and _hex_distance(primary_coord, coord) <= radius:
					target_entries.append({"coord": coord, "ratio": float(secondary.get("ratio", 0.0))})
	elif secondary_type in ["directional", "pierce"]:
		var step: Vector2i = _secondary_direction_step(Vector2i(attacker.q, attacker.r), primary_coord)
		if step == Vector2i.ZERO:
			return
		var ratios: Array = secondary.get("ratios", []) as Array
		var count: int = int(secondary.get("tiles", ratios.size()))
		if count <= 0:
			count = ratios.size()
		for index: int in range(count):
			var ratio: float = float(ratios[index]) if index < ratios.size() else float(secondary.get("ratio", 0.0))
			target_entries.append({"coord": primary_coord + step * (index + 1), "ratio": ratio})
	for entry: Dictionary in target_entries:
		var coord: Vector2i = entry.get("coord", Vector2i.ZERO)
		var target_key: String = _tile_key(coord.x, coord.y)
		var target_value: Variant = unit_lookup.get(target_key, null)
		if target_value == null or not (target_value is UnitMarker):
			continue
		var target: UnitMarker = target_value as UnitMarker
		if target == null or not is_instance_valid(target) or not _is_enemy_faction(attacker.faction, target.faction):
			continue
		var secondary_profile: Dictionary = profile.duplicate(true)
		secondary_profile.erase("secondary_damage")
		secondary_profile["can_crit"] = false
		var context: Dictionary = _build_combat_context(attacker, target, secondary_profile, false)
		context["secondary_damage"] = true
		context["damage_transfer_ratio"] = float(entry.get("ratio", 0.0))
		context["attack_modifier_snapshot"] = primary_result.get("attack_modifier_snapshot", {})
		var result: Dictionary = combat_resolver.resolve(
			attacker.combat_snapshot(),
			target.combat_snapshot(),
			secondary_profile,
			context,
			{
				"random_multiplier": float(primary_result.get("random_multiplier", 1.0)),
				"crit": false,
				"skip_post_hit": true,
			}
		)
		_apply_damage_result_to_unit(target, result)
		if _unit_has_ability(attacker, "guaranteed_ignite"):
			target.apply_status("fire_small", attacker.unit_id, attacker.faction, {"duration": 2})
		target.queue_redraw()
		print("COMBAT_SECONDARY_HIT attacker=%s target=%s type=%s ratio=%.2f damage=%d crit=false random=%.4f" % [
			attacker.unit_id,
			target.unit_id,
			secondary_type,
			float(entry.get("ratio", 0.0)),
			int(result.get("damage", 0)),
			float(result.get("random_multiplier", 1.0)),
		])
		if target.hp <= 0:
			_begin_unit_death(target, target_key, "Unit defeated by secondary damage: %s" % target.unit_name)


func _secondary_direction_step(attacker_coord: Vector2i, target_coord: Vector2i) -> Vector2i:
	var source_pixel: Vector2 = HexMathScript.axial_to_pixel(attacker_coord.x, attacker_coord.y, 1.0)
	var target_pixel: Vector2 = HexMathScript.axial_to_pixel(target_coord.x, target_coord.y, 1.0)
	var attack_direction: Vector2 = (target_pixel - source_pixel).normalized()
	var best_step := Vector2i.ZERO
	var best_dot: float = -2.0
	for neighbor: Vector2i in _neighbors(target_coord):
		if _hex_distance(attacker_coord, neighbor) <= _hex_distance(attacker_coord, target_coord):
			continue
		var neighbor_pixel: Vector2 = HexMathScript.axial_to_pixel(neighbor.x, neighbor.y, 1.0)
		var step_direction: Vector2 = (neighbor_pixel - target_pixel).normalized()
		var dot_value: float = attack_direction.dot(step_direction)
		if dot_value > best_dot:
			best_dot = dot_value
			best_step = neighbor - target_coord
	return best_step


func _unit_has_ability(unit: UnitMarker, ability_id: String) -> bool:
	for entry: Variant in unit.abilities:
		if AbilityRegistry.ability_id(entry) == ability_id:
			return true
	return false


func _try_activate_storm_barrier(unit: UnitMarker) -> bool:
	if unit == null or not is_instance_valid(unit) or int(unit.cooldowns.get("storm_barrier", 0)) > 0:
		return false
	var params: Dictionary = AbilityRegistry.find_ability(unit.abilities, "storm_barrier")
	if params.is_empty():
		return false
	if combat_resolver.rng.randf() >= float(params.get("chance", 0.05)):
		return false
	unit.apply_status("storm_barrier", unit.unit_id, unit.faction, {
		"duration": int(params.get("duration", 2)),
		"damage": int(params.get("damage", 10)),
		"dodge_chance": float(params.get("dodge", 0.10)),
	})
	unit.cooldowns["storm_barrier"] = int(params.get("cooldown", 5))
	print("ABILITY_TRIGGER unit=%s ability=storm_barrier" % unit.unit_id)
	return true


func _apply_on_kill_triggers(attacker: UnitMarker) -> void:
	_apply_on_kill_heal(attacker)
	for entry: Variant in attacker.abilities:
		if AbilityRegistry.ability_id(entry) != "kill_extra_attack":
			continue
		var params: Dictionary = AbilityRegistry.ability_params(entry)
		if combat_resolver.rng.randf() >= float(params.get("chance", 0.0)):
			continue
		attacker.has_attacked = false
		attacker.move_points_remaining = maxi(attacker.move_points_remaining, maxi(0, attacker.move - attacker.tiles_moved_this_turn))
		attacker.moved = attacker.move_points_remaining <= 0
		print("ABILITY_TRIGGER unit=%s ability=kill_extra_attack remaining_move=%d" % [
			attacker.unit_id,
			attacker.move_points_remaining,
		])
		break


func _apply_post_attack_action_unlock(attacker: UnitMarker, damage_data: Dictionary) -> void:
	var profile: Dictionary = damage_data.get("attack_profile", {}) as Dictionary
	if String(profile.get("kind", "")) != "ranged":
		return
	for entry: Variant in attacker.abilities:
		if AbilityRegistry.ability_id(entry) != "extra_ranged_attack":
			continue
		var params: Dictionary = AbilityRegistry.ability_params(entry)
		var cap: int = int(params.get("per_turn_cap", 1))
		if attacker.extra_ranged_attacks_used >= cap:
			continue
		if combat_resolver.rng.randf() >= float(params.get("chance", 0.2)):
			continue
		attacker.extra_ranged_attacks_used += 1
		attacker.has_attacked = false
		print("ABILITY_TRIGGER unit=%s ability=extra_ranged_attack used=%d" % [
			attacker.unit_id,
			attacker.extra_ranged_attacks_used,
		])
		break


func _apply_on_kill_heal(attacker: UnitMarker) -> void:
	if attacker == null or not is_instance_valid(attacker):
		return
	var heal_percent: float = attacker.on_kill_heal_percent
	var kill_heal: Dictionary = AbilityRegistry.find_ability(attacker.abilities, "kill_heal")
	if not kill_heal.is_empty():
		heal_percent = maxf(heal_percent, float(kill_heal.get("max_hp_percent", 0.05)))
	if heal_percent <= 0.0:
		return
	if attacker.max_hp <= 0 or attacker.hp <= 0:
		return

	var heal_amount: int = maxi(1, int(round(float(attacker.max_hp) * heal_percent)))
	var old_hp: int = attacker.hp
	attacker.hp = mini(attacker.max_hp, attacker.hp + heal_amount)
	if attacker.hp == old_hp:
		return
	attacker.queue_redraw()
	if selected_unit == attacker:
		_update_unit_info_panel(selected_unit)
	print("On kill heal: %s +%d hp=%d" % [attacker.unit_name, attacker.hp - old_hp, attacker.hp])


func _can_counterattack(defender: UnitMarker, attacker: UnitMarker) -> bool:
	if defender == null or attacker == null:
		return false
	if not is_instance_valid(defender) or not is_instance_valid(attacker):
		return false
	if defender.hp <= 0 or attacker.hp <= 0:
		return false
	# Morale -3 prevents only active movement and attacks. A defender can still counterattack.
	if defender.stunned:
		return false

	var distance: int = _hex_distance(Vector2i(defender.q, defender.r), Vector2i(attacker.q, attacker.r))
	return not defender.get_attack_profile(distance, true).is_empty()


func _calculate_damage(attacker: UnitMarker, defender: UnitMarker, is_counterattack: bool = false) -> Dictionary:
	if combat_resolver == null:
		combat_resolver = COMBAT_RESOLVER_SCRIPT.new() as CombatResolver
	var distance: int = _hex_distance(Vector2i(attacker.q, attacker.r), Vector2i(defender.q, defender.r))
	var profile: Dictionary = attacker.get_attack_profile(distance, is_counterattack)
	var result: Dictionary = combat_resolver.resolve(
		attacker.combat_snapshot(),
		defender.combat_snapshot(),
		profile,
		_build_combat_context(attacker, defender, profile, is_counterattack)
	)
	result["attack_profile"] = profile.duplicate(true)
	return _combat_result_to_legacy(result, attacker, defender)


func _calculate_damage_range(attacker: UnitMarker, defender: UnitMarker, is_counterattack: bool = false) -> Dictionary:
	if combat_resolver == null:
		combat_resolver = COMBAT_RESOLVER_SCRIPT.new() as CombatResolver
	var distance: int = _hex_distance(Vector2i(attacker.q, attacker.r), Vector2i(defender.q, defender.r))
	var profile: Dictionary = attacker.get_attack_profile(distance, is_counterattack)
	var context: Dictionary = _build_combat_context(attacker, defender, profile, is_counterattack)
	var preview: Dictionary = combat_resolver.preview(attacker.combat_snapshot(), defender.combat_snapshot(), profile, context)
	var garrison_info: Dictionary = _garrison_damage_reduction_info(defender)
	preview["base_attack"] = int(profile.get("attack", 0))
	preview["attack_bonus"] = float(context.get("attacker_terrain_attack", 0.0))
	preview["defense_bonus"] = float(context.get("target_terrain_defense", 0.0)) + float(context.get("garrison_reduction", 0.0))
	preview["garrison_reduction"] = float(context.get("garrison_reduction", 0.0))
	preview["garrison_city_name"] = String(garrison_info.get("city_name", ""))
	preview["garrison_city_level"] = int(garrison_info.get("level", 0))
	return preview


func _calculate_damage_with_roll(attacker: UnitMarker, defender: UnitMarker, random_roll: int) -> Dictionary:
	if combat_resolver == null:
		combat_resolver = COMBAT_RESOLVER_SCRIPT.new() as CombatResolver
	var distance: int = _hex_distance(Vector2i(attacker.q, attacker.r), Vector2i(defender.q, defender.r))
	var profile: Dictionary = attacker.get_attack_profile(distance, false)
	var result: Dictionary = combat_resolver.resolve(
		attacker.combat_snapshot(),
		defender.combat_snapshot(),
		profile,
		_build_combat_context(attacker, defender, profile, false),
		{"random_multiplier": clampf(1.0 + float(random_roll) / 100.0, 0.95, 1.05), "crit": false}
	)
	return _combat_result_to_legacy(result, attacker, defender)


func _combat_result_to_legacy(result: Dictionary, attacker: UnitMarker, defender: UnitMarker) -> Dictionary:
	var garrison_info: Dictionary = _garrison_damage_reduction_info(defender)
	var converted: Dictionary = result.duplicate(true)
	converted["base_attack"] = int(round(float(result.get("base_attack", attacker.attack))))
	converted["attack_bonus"] = float(result.get("tactical_total", 0.0))
	converted["defense_bonus"] = float(result.get("effective_armor", 0.0))
	converted["garrison_reduction"] = float(garrison_info.get("reduction", 0.0))
	converted["garrison_city_name"] = String(garrison_info.get("city_name", ""))
	converted["garrison_city_level"] = int(garrison_info.get("level", 0))
	return converted


func _build_combat_context(attacker: UnitMarker, defender: UnitMarker, profile: Dictionary, is_counterattack: bool) -> Dictionary:
	var attacker_terrain: String = String(tile_lookup.get(_tile_key(attacker.q, attacker.r), ""))
	var defender_terrain: String = String(tile_lookup.get(_tile_key(defender.q, defender.r), ""))
	var garrison_info: Dictionary = _garrison_damage_reduction_info(defender)
	var garrison_reduction: float = float(garrison_info.get("reduction", 0.0))
	garrison_reduction += _township_garrison_damage_reduction(_tile_key(defender.q, defender.r), defender.faction)
	var crit_bonus: float = 0.0
	if String(profile.get("kind", "")) == "ranged" and attacker_terrain in ["hill", "dune", "mountain", "forest_hill", "rainforest_hill"]:
		crit_bonus += 0.05
	if defender.stunned or defender.confused:
		crit_bonus += 0.05
	crit_bonus += MoraleResolver.crit_modifier(attacker.morale)
	var dodge_chance: float = 0.0
	for status_value: Variant in defender.statuses:
		if typeof(status_value) == TYPE_DICTIONARY and String((status_value as Dictionary).get("status_id", "")) == "storm_barrier":
			dodge_chance = maxf(dodge_chance, float(((status_value as Dictionary).get("effect_payload", {}) as Dictionary).get("dodge_chance", 0.10)))
	var navy_vs_land: float = 0.0
	if attacker.categories.has("navy") and not defender.categories.has("navy") and defender_terrain in ["forest", "rainforest", "forest_hill", "rainforest_hill"]:
		navy_vs_land = -0.40
	var general_modifiers: Dictionary = GENERAL_EFFECT_RESOLVER_SCRIPT.collect_attack_context(attacker, general_registry, _units_for_faction(attacker.faction))
	var general_skill_damage: float = _general_skill_damage_modifier(attacker, profile, attacker_terrain)
	var result: Dictionary = {
		"attacker_terrain_attack": _terrain_attack_bonus(attacker_terrain, attacker.unit_class),
		"target_terrain_defense": _terrain_defense_bonus(defender_terrain, defender.unit_class),
		"garrison_reduction": garrison_reduction,
		"tiles_moved": attacker.tiles_moved_this_turn,
		"moved_this_turn": attacker.moved,
		"is_counterattack": is_counterattack,
		"attack_kind": String(profile.get("kind", "")),
		"target_terrain_id": defender_terrain,
		"nearby_base_attack_bonus_percent": _nearby_base_attack_bonus(attacker),
		"base_attack_bonus_percent": _nearby_base_attack_bonus(attacker) + float(general_modifiers.get("base_attack_bonus_percent", 0.0)),
		"general_modifier_records": general_modifiers.get("records", []),
		"fixed_attack": int(general_modifiers.get("general_fixed_attack", 0)),
		"target_armor_bonus_percent": _nearby_armor_bonus(defender),
		"siege_cart_modifier": _siege_cart_modifier(attacker, defender.tags),
		"crit_chance_bonus": crit_bonus,
		"dodge_chance": dodge_chance,
		"navy_vs_land_modifier": navy_vs_land,
		"general_skill_damage_modifier": general_skill_damage,
		"legal_target": true,
	}
	if battle_scenario_director != null and battle_scenario_director.has_method("scenario_damage_context_for_target"):
		result.merge(battle_scenario_director.scenario_damage_context_for_target(Vector2i(defender.q, defender.r), profile), true)
	return result


func _general_skill_damage_modifier(attacker: UnitMarker, profile: Dictionary, terrain: String) -> float:
	if general_registry == null:
		return 0.0
	var general: Dictionary = general_registry.general_for_unit(attacker)
	match String(general.get("general_id", "")):
		"narr_jaye":
			var result := 0.20 if terrain in ["forest", "forest_hill", "rainforest", "rainforest_hill"] else 0.0
			return result + (0.20 if float(attacker.hp) / maxf(1.0, float(attacker.max_hp)) < 0.5 else 0.0)
		"herman_meyers":
			var result := float(general.get("ranged_damage_modifier", 0.0)) if String(profile.get("kind", "")) == "ranged" else 0.0
			return result + (0.20 if terrain in ["forest", "forest_hill", "rainforest", "rainforest_hill"] else 0.0)
		"temimar":
			var result := 0.15 if attacker.categories.has("infantry") else 0.0
			return result + (0.20 if terrain in ["forest", "forest_hill", "rainforest", "rainforest_hill"] else 0.0)
	return 0.0


func _nearby_base_attack_bonus(unit: UnitMarker) -> float:
	var bonus: float = 0.0
	for source: UnitMarker in _units_for_faction(unit.faction):
		if source == null or not is_instance_valid(source):
			continue
		var aura: Dictionary = AbilityRegistry.find_ability(source.abilities, "attack_aura")
		if not aura.is_empty() and _hex_distance(Vector2i(source.q, source.r), Vector2i(unit.q, unit.r)) <= int(aura.get("radius", 1)):
			bonus += float(aura.get("percent", 0.15))
		var flame_aura: Dictionary = AbilityRegistry.find_ability(source.abilities, "flame_knight_aura")
		if unit.unit_id == "flame_knight" and not flame_aura.is_empty() and _hex_distance(Vector2i(source.q, source.r), Vector2i(unit.q, unit.r)) <= int(flame_aura.get("radius", 2)):
			bonus += float(flame_aura.get("attack_percent", 0.2))
	return bonus


func _nearby_armor_bonus(unit: UnitMarker) -> float:
	var bonus: float = 0.0
	for source: UnitMarker in _units_for_faction(unit.faction):
		if source == null or not is_instance_valid(source):
			continue
		var aura: Dictionary = AbilityRegistry.find_ability(source.abilities, "armor_aura")
		if not aura.is_empty() and _hex_distance(Vector2i(source.q, source.r), Vector2i(unit.q, unit.r)) <= int(aura.get("radius", 1)):
			bonus += float(aura.get("percent", 0.1))
	return bonus


func _siege_cart_modifier(attacker: UnitMarker, target_tags: Array) -> float:
	if not attacker.categories.has("infantry") or not target_tags.has("fortification_target"):
		return 0.0
	var auxiliary_value: Variant = engineer_lookup.get(_tile_key(attacker.q, attacker.r), null)
	var auxiliary: UnitMarker = auxiliary_value as UnitMarker
	if auxiliary == null or not is_instance_valid(auxiliary) or auxiliary.faction != attacker.faction:
		return 0.0
	var params: Dictionary = AbilityRegistry.find_ability(auxiliary.abilities, "siege_cart_cooperation")
	return float(params.get("percent", 0.0)) if not params.is_empty() else 0.0


func _township_garrison_damage_reduction(tile_key: String, defender_faction: String) -> float:
	var building_value: Variant = province_building_by_tile_key.get(tile_key, {})
	if typeof(building_value) != TYPE_DICTIONARY:
		return 0.0
	var township: Dictionary = building_value as Dictionary
	if not _is_township_effective(township):
		return 0.0
	return 0.03 if String(township.get("controller_faction", "neutral")) == defender_faction else 0.0


func _calculate_city_defense_damage(attacker: UnitMarker, city_key: String, city_data: Dictionary, random_roll: int, allow_crit: bool = false) -> Dictionary:
	if combat_resolver == null:
		combat_resolver = COMBAT_RESOLVER_SCRIPT.new() as CombatResolver
	var city_coord: Vector2i = _coord_from_key(city_key)
	var distance: int = _hex_distance(Vector2i(attacker.q, attacker.r), city_coord)
	var profile: Dictionary = attacker.get_attack_profile(distance, false)
	var attacker_terrain: String = String(tile_lookup.get(_tile_key(attacker.q, attacker.r), ""))
	var city_terrain: String = String(tile_lookup.get(city_key, ""))
	var garrison_protection: bool = _city_has_friendly_garrison(city_key, city_data)
	var garrison_protection_percent: float = 0.15 if garrison_protection else 0.0
	var context: Dictionary = {
		"attacker_terrain_attack": _terrain_attack_bonus(attacker_terrain, attacker.unit_class),
		"target_terrain_defense": _terrain_defense_bonus(city_terrain, "infantry"),
		"garrison_reduction": garrison_protection_percent,
		"tiles_moved": attacker.tiles_moved_this_turn,
		"moved_this_turn": attacker.moved,
		"attack_kind": String(profile.get("kind", "")),
		"target_terrain_id": city_terrain,
		"base_attack_bonus_percent": _nearby_base_attack_bonus(attacker),
		"siege_cart_modifier": _siege_cart_modifier(attacker, ["fortification_target", "city_defense"]),
		"legal_target": true,
	}
	var target: Dictionary = {
		"unit_id": String(city_data.get("id", city_key)),
		"hp": _city_current_defense_hp(city_data),
		"max_hp": maxi(1, int(city_data.get("defense_max_hp", _city_current_defense_hp(city_data)))),
		"armor_physical": 0.0,
		"armor_magic": 0.0,
		"categories": ["fortification"],
		"tags": ["fortification_target", "city_defense"],
		"abilities": [],
		"statuses": [],
	}
	var forced: Dictionary = {}
	if random_roll >= -5 and random_roll <= 5:
		forced["random_multiplier"] = clampf(1.0 + float(random_roll) / 100.0, 0.95, 1.05)
	if not allow_crit:
		forced["crit"] = false
	var result: Dictionary = combat_resolver.resolve(
		attacker.combat_snapshot(),
		target,
		profile,
		context,
		forced
	)
	result["base_attack"] = int(profile.get("attack", attacker.attack))
	result["attack_bonus"] = float(context.get("attacker_terrain_attack", 0.0))
	result["defense_bonus"] = float(context.get("target_terrain_defense", 0.0)) + garrison_protection_percent
	result["garrison_protection"] = garrison_protection
	result["garrison_protection_percent"] = garrison_protection_percent
	return result


func _damage_from_components(base_attack: int, attack_bonus: float, defense_bonus: float, random_roll: float) -> int:
	var multiplier: float = clamp(1.0 + attack_bonus - defense_bonus, 0.2, 2.0)
	var random_multiplier: float = clampf(1.0 + float(random_roll) / 100.0, 0.95, 1.05)
	var raw_damage: float = float(base_attack) * multiplier * random_multiplier
	return maxi(1, int(round(raw_damage)))


func _build_damage_modifier_records(base_attack: int, attack_bonus: float, defense_bonus: float, random_roll: int, components: Array, final_damage: int) -> Array:
	var records: Array = []
	for component_value: Variant in components:
		if typeof(component_value) != TYPE_DICTIONARY:
			continue
		var component: Dictionary = component_value as Dictionary
		var percent: float = float(component.get("percent", 0.0))
		if is_zero_approx(percent):
			continue
		var kind: String = String(component.get("kind", "defense"))
		var without_attack_bonus: float = attack_bonus
		var without_defense_bonus: float = defense_bonus
		if kind == "attack":
			without_attack_bonus -= percent
		else:
			without_defense_bonus -= percent
		var damage_without_component: int = _damage_from_components(base_attack, without_attack_bonus, without_defense_bonus, random_roll)
		records.append({
			"label": String(component.get("label", "")),
			"percent": percent,
			"delta": final_damage - damage_without_component
		})
	return records


func _merge_damage_modifier_records(min_records_value: Variant, max_records_value: Variant) -> Array:
	var result: Array = []
	if typeof(min_records_value) != TYPE_ARRAY:
		return result

	var min_records: Array = min_records_value as Array
	var max_records: Array = []
	if typeof(max_records_value) == TYPE_ARRAY:
		max_records = max_records_value as Array

	for min_record_value: Variant in min_records:
		if typeof(min_record_value) != TYPE_DICTIONARY:
			continue
		var min_record: Dictionary = min_record_value as Dictionary
		var label: String = String(min_record.get("label", ""))
		var max_record: Dictionary = _find_damage_modifier_record(max_records, label)
		result.append({
			"label": label,
			"percent": float(min_record.get("percent", 0.0)),
			"delta_min": int(min_record.get("delta", 0)),
			"delta_max": int(max_record.get("delta", min_record.get("delta", 0)))
		})
	return result


func _find_damage_modifier_record(records: Array, label: String) -> Dictionary:
	for record_value: Variant in records:
		if typeof(record_value) != TYPE_DICTIONARY:
			continue
		var record: Dictionary = record_value as Dictionary
		if String(record.get("label", "")) == label:
			return record
	return {}


func _garrison_damage_reduction(unit: UnitMarker) -> float:
	var garrison_info: Dictionary = _garrison_damage_reduction_info(unit)
	return float(garrison_info.get("reduction", 0.0))


func _garrison_damage_reduction_info(unit: UnitMarker) -> Dictionary:
	var city_data: Dictionary = _friendly_city_data_for_unit(unit)
	if city_data.is_empty():
		return {
			"reduction": 0.0,
			"city_name": "",
			"level": 0
		}

	var level: int = int(city_data.get("defense_level", 1))
	var reduction: float = _city_garrison_damage_reduction(level)
	var barracks_level_data: Dictionary = _city_operational_province_building_level_data(city_data, "barracks")
	if not barracks_level_data.is_empty():
		reduction += float(barracks_level_data.get("friendly_garrison_damage_reduction_percent", 0)) / 100.0
	return {
		"reduction": reduction,
		"city_name": String(city_data.get("name", "")),
		"level": level
	}


func _print_garrison_damage_reduction_if_applied(damage_data: Dictionary) -> void:
	var reduction: float = float(damage_data.get("garrison_reduction", 0.0))
	if reduction <= 0.0:
		return

	print(
		"Garrison damage reduction applied: %s level=%d reduction=%.2f"
		% [
			String(damage_data.get("garrison_city_name", "")),
			int(damage_data.get("garrison_city_level", 0)),
			reduction
		]
	)


func _hex_distance(a: Vector2i, b: Vector2i) -> int:
	var dq: int = a.x - b.x
	var dr: int = a.y - b.y
	var ds: int = -dq - dr
	return int((abs(dq) + abs(dr) + abs(ds)) / 2)


func _terrain_attack_bonus(terrain: String, unit_class: String) -> float:
	var terrain_value: Variant = terrain_config.get(terrain, {})
	if typeof(terrain_value) != TYPE_DICTIONARY:
		return 0.0

	var terrain_data: Dictionary = terrain_value as Dictionary
	return _terrain_class_bonus(terrain_data, "attack_bonus", unit_class)


func _terrain_defense_bonus(terrain: String, unit_class: String) -> float:
	var terrain_value: Variant = terrain_config.get(terrain, {})
	if typeof(terrain_value) != TYPE_DICTIONARY:
		return 0.0

	var terrain_data: Dictionary = terrain_value as Dictionary
	return _terrain_class_bonus(terrain_data, "defense_bonus", unit_class)


func _terrain_class_bonus(terrain_data: Dictionary, field_name: String, unit_class: String) -> float:
	var bonus_value: Variant = terrain_data.get(field_name, 0.0)
	if typeof(bonus_value) == TYPE_DICTIONARY:
		var bonus_by_class: Dictionary = bonus_value as Dictionary
		return float(bonus_by_class.get(unit_class, 0.0))

	return float(bonus_value)


func _armor_bonus(unit: UnitMarker, attack_type: String) -> float:
	if attack_type == "magic":
		return float(unit.magic_armor)
	return float(unit.physical_armor)


func _occupancy_audit(stage: String) -> void:
	if not DEBUG_OCCUPANCY_AUDIT:
		return
	var occupied: Dictionary = {}
	for child: Node in get_children():
		var unit := child as UnitMarker
		if unit == null or not is_instance_valid(unit) or unit.hp <= 0 or unit.uses_auxiliary_slot:
			continue
		var key := _tile_key(unit.q, unit.r)
		if not occupied.has(key):
			occupied[key] = []
		(occupied[key] as Array).append(unit)
	var duplicates := 0
	for key_value: Variant in occupied.keys():
		var key := String(key_value)
		var units: Array = occupied[key] as Array
		if units.size() <= 1:
			continue
		duplicates += 1
		var details: Array[String] = []
		for item: Variant in units:
			var unit := item as UnitMarker
			details.append("%s(controller=%s,group=%s)" % [unit.runtime_id, String(unit.get_meta("controller", "")), String(unit.get_meta("scenario_group", ""))])
		print("[OccupancyAudit] stage=%s coord=(%s) units=[%s]" % [stage, key, ", ".join(details)])
	print("[OccupancyAudit] stage=%s duplicate_hex=%d live_ground_units=%d reservations=%d" % [stage, duplicates, occupied.size(), reserved_unit_destination_keys.size()])


func _check_game_over() -> bool:
	if game_over:
		return true
	if battle_scenario_director != null:
		if battle_scenario_director.battle_result_locked:
			return true
		var scenario_result: Dictionary = battle_scenario_director.check_scenario_end(turn_number)
		if bool(scenario_result.get("resolved", false)):
			_set_scenario_game_over(bool(scenario_result.get("victory", false)), String(scenario_result.get("reason", "战役结束")), "Game Over: Scenario Result", int(scenario_result.get("star_count", -1)))
			return true
		if battle_scenario_director.is_scenario("chapter1_xuanhe_high_bridge"):
			return false
		var greenwater: Dictionary = city_data_for_id("greenwater_outpost")
		if not greenwater.is_empty() and String(greenwater.get("owner", "")) == "clan":
			_set_scenario_game_over(false, "绿水河前哨已经失守", "Game Over: Greenwater Outpost Captured")
			return true
		# Stage 1 is a deadline/objective mission. The generic annihilation rule
		# is gated below, after the live enemy-city count is known.

	if not victory_check_enabled:
		if not victory_check_skip_logged:
			victory_check_skip_logged = true
			print("VICTORY_CHECK_SKIPPED_EMPTY_MAP_CONTENT path=%s cities=%d initial_units=%d live_units=%d" % [
				map_source_path,
				map_initial_city_count,
				map_initial_unit_count,
				unit_lookup.size() + engineer_lookup.size()
			])
		return false

	var player_city_count: int = _city_count_for_owner("kingdom")
	var enemy_city_count: int = _city_count_for_owner("clan")
	var summary: String = "player cities = %d, enemy cities = %d" % [player_city_count, enemy_city_count]
	if summary != last_victory_check_summary:
		print("Victory check: %s" % summary)
		last_victory_check_summary = summary

	if battle_scenario_director != null and battle_scenario_director.is_scenario("chapter1_greenwater_outpost"):
		var enemy_unit_count := _combat_unit_count_for_faction("clan")
		if turn_number < 12:
			if enemy_city_count <= 0 and enemy_unit_count <= 0:
				battle_scenario_director.scenario_result_star_count = 3
				print("[STAGE1_VICTORY_AUDIT] turn=%d trigger=early_total_annihilation victory_reason=enemy_cities_and_units_zero objective_count=pending calculated_stars=3 saved_stars=pending call_path=_check_game_over>stage1_total_annihilation" % turn_number)
				_set_scenario_game_over(true, "敌军已被完全歼灭", "Game Over: Stage1 Total Annihilation", 3)
				return true
			if enemy_city_count <= 0 or enemy_unit_count <= 0:
				print("[STAGE1_VICTORY_AUDIT] turn=%d trigger=partial_annihilation victory_reason=continue_until_stage1_deadline enemy_city_count=%d enemy_unit_count=%d calculated_stars=pending saved_stars=pending call_path=_check_game_over>stage1_partial_annihilation" % [turn_number, enemy_city_count, enemy_unit_count])
			return false
		# Never fall through to the generic enemy-city rule for Stage 1.
		return false

	if enemy_city_count <= 0:
		if battle_scenario_director != null:
			_set_scenario_game_over(true, "绿水河前哨防线已经守住", "Game Over: Scenario Victory")
		else:
			_set_game_over("王国胜利", "Game Over: Kingdom Victory")
		return true

	if player_city_count <= 0:
		if battle_scenario_director != null:
			_set_scenario_game_over(false, "王国防线已经崩溃", "Game Over: Scenario Defeat")
		else:
			_set_game_over("氏族胜利", "Game Over: Clan Victory")
		return true

	return false


func _settle_stage1_after_full_round() -> bool:
	if game_over or battle_scenario_director == null or not battle_scenario_director.is_scenario("chapter1_greenwater_outpost"):
		return false
	var scenario_result: Dictionary = battle_scenario_director.check_scenario_end(turn_number, true)
	if not bool(scenario_result.get("resolved", false)):
		return false
	print("[STAGE1_ROUND_SETTLEMENT] turn=%d phase=after_ally_ai_and_enemy_ai result=%s stars=%d" % [
		turn_number,
		"victory" if bool(scenario_result.get("victory", false)) else "defeat",
		int(scenario_result.get("star_count", 0)),
	])
	_set_scenario_game_over(
		bool(scenario_result.get("victory", false)),
		String(scenario_result.get("reason", "战役结束")),
		"Game Over: Stage1 Full Round Settlement",
		int(scenario_result.get("star_count", -1))
	)
	return true


func _should_enable_victory_checks(map_data: Dictionary) -> bool:
	var present_factions: Dictionary = {}
	var cities_value: Variant = map_data.get("cities", [])
	if typeof(cities_value) == TYPE_ARRAY:
		for city_value: Variant in cities_value as Array:
			if typeof(city_value) != TYPE_DICTIONARY:
				continue
			var city_data: Dictionary = city_value as Dictionary
			var owner: String = String(city_data.get("owner", "neutral"))
			if owner != "" and owner != "neutral":
				present_factions[owner] = true

	var initial_units_value: Variant = map_data.get("initial_units", [])
	if typeof(initial_units_value) == TYPE_ARRAY:
		for unit_entry_value: Variant in initial_units_value as Array:
			if typeof(unit_entry_value) != TYPE_DICTIONARY:
				continue
			var unit_entry: Dictionary = unit_entry_value as Dictionary
			var unit_id: String = String(unit_entry.get("unit_id", ""))
			var unit_data_value: Variant = unit_config.get(unit_id, {})
			if typeof(unit_data_value) != TYPE_DICTIONARY:
				continue
			var unit_data: Dictionary = unit_data_value as Dictionary
			var faction: String = String(unit_data.get("faction", "neutral"))
			if faction != "" and faction != "neutral":
				present_factions[faction] = true

	return present_factions.size() >= 2


func _city_count_for_owner(owner: String) -> int:
	var count: int = 0
	for city_value: Variant in city_lookup.values():
		if typeof(city_value) != TYPE_DICTIONARY:
			continue

		var city_data: Dictionary = city_value as Dictionary
		if String(city_data.get("owner", "neutral")) == owner:
			count += 1

	return count


func _combat_unit_count_for_faction(faction: String) -> int:
	var count := 0
	for lookup: Dictionary in [unit_lookup, engineer_lookup]:
		for unit_value: Variant in lookup.values():
			var unit := unit_value as UnitMarker
			if unit != null and is_instance_valid(unit) and unit.hp > 0 and unit.faction == faction:
				count += 1
	return count


func _set_game_over(display_text: String, log_text: String) -> void:
	if battle_scenario_director != null and battle_scenario_director.battle_result_locked:
		return
	game_over = true
	_clear_active_battle_save_on_resolution()
	current_phase = "Game Over"
	_clear_undo_move()
	_clear_selection()
	_update_unit_info_panel(null)
	_update_turn_label()
	_update_undo_button()

	if game_over_label != null:
		game_over_label.text = display_text
		game_over_label.visible = true

	print(log_text)


func _set_scenario_game_over(victory: bool, reason: String, log_text: String, star_count: int = -1) -> void:
	if battle_scenario_director != null and battle_scenario_director.battle_result_locked:
		return
	game_over = true
	current_phase = "Game Over"
	_clear_undo_move()
	_clear_selection()
	_update_unit_info_panel(null)
	_update_turn_label()
	_update_undo_button()
	if game_over_label != null:
		game_over_label.hide()
	if battle_scenario_director != null:
		battle_scenario_director.show_scenario_result(victory, reason, star_count)
	print(log_text)


func clear_active_battle_save_after_result() -> void:
	_clear_active_battle_save_on_resolution()


func _clear_active_battle_save_on_resolution() -> void:
	var battle_context := get_node_or_null("/root/BattleContext")
	if battle_context != null and battle_context.has_method("is_debug_stage") and bool(battle_context.call("is_debug_stage")):
		print("BATTLE_SAVE_CLEAR_SKIPPED context=DEBUG_STAGE formal_active_save_untouched=true")
		return
	var chapter_progress: Node = get_node_or_null("/root/ChapterProgress")
	if chapter_progress != null and chapter_progress.has_method("clear_active_battle_save"):
		chapter_progress.call("clear_active_battle_save")
