class_name TabletopViewPrototype
extends Node3D

@export var camera_pitch_degrees := 55.0
@export var camera_fov := 35.0
@export var camera_margin := 0.06
@export_range(1.0, 2.0, 0.25) var subviewport_render_scale := 1.0

var map_viewport: SubViewport = null
var map_plane: MeshInstance3D = null
var tabletop_camera: Camera3D = null
var input_bridge: TabletopInputBridge = null
var fixed_hud: CanvasLayer = null
var screen_facing_canvas: CanvasLayer = null
var modal_canvas: CanvasLayer = null
var hud_root: Control = null
var right_dock_root: Control = null
var city_panel_host: Control = null
var bottom_info_root: Control = null
var bottom_hud_dock: PanelContainer = null
var bottom_hud_end_turn_area: CenterContainer = null
var bottom_hud_battle_area: Control = null
var floating_tooltip_root: Control = null
var modal_root: Control = null
var top_bar_root: Control = null
var plane_material: StandardMaterial3D = null
var table_slab: MeshInstance3D = null
var population_hover_area: Control = null
var population_tooltip: PanelContainer = null
var _hover_active := false
var _viewport_resize_queued := false
var _last_runtime_window_size := Vector2i.ZERO
var _last_map_viewport_size := Vector2i.ZERO
var screen_facing_unit_layer: ScreenFacingUnitLayer = null
var entry_curtain: ColorRect = null
var _entry_curtain_released := false
var _frame_pre_draw_connected := false
var _last_province_panel_visible := false

# 一次性初始化标志：首次相机/MapPlane 适配完成后设为 true
var _initial_fit_done := false

# Horizontal flip for SubViewport display and input
# true → U = 1.0 - U (mirror left-right to match 2D mode orientation)
const TABLETOP_FLIP_X := true

const GAME_WORLD: PackedScene = preload("res://scenes/GameWorld2D.tscn")
const SCREEN_FACING_UNIT_LAYER := preload("res://scripts/ScreenFacingUnitLayer.gd")
const RUNTIME_LOAD_TIMING := preload("res://scripts/RuntimeLoadTiming.gd")

# 调试标签开关
const SHOW_TABLETOP_PROTOTYPE_LABEL := false
const HUD_SAFE_MARGIN: float = 12.0
const PROVINCE_BUILD_SHORTCUT_GAP: float = 10.0


func _current_runtime_window_size() -> Vector2i:
	var window_size: Vector2i = get_window().size
	if window_size.x <= 0 or window_size.y <= 0:
		window_size = DisplayServer.window_get_size()
	if window_size.x <= 0 or window_size.y <= 0:
		window_size = Vector2i(get_viewport().get_visible_rect().size)
	return Vector2i(maxi(window_size.x, 1), maxi(window_size.y, 1))


func _enter_tree() -> void:
	RUNTIME_LOAD_TIMING.mark("T_TABLETOP_ENTER_TREE")
	var cache_stats := UnitMarker.visual_cache_stats()
	print("BATTLE_CACHE_AT_TABLETOP_ENTER texture_cache_entries=%d spriteframes_cache_entries=%d" % [int(cache_stats["texture_cache_entries"]), int(cache_stats["spriteframes_cache_entries"])])


func _ready() -> void:
	RUNTIME_LOAD_TIMING.mark("T_TABLETOP_READY_BEGIN")
	DisplayServer.window_set_title("TABLETOP PROTOTYPE")
	print("TABLETOP_SCENE_ACTUALLY_RUNNING")
	var bgm_manager := get_node_or_null("/root/BGMManager")
	if bgm_manager != null and bgm_manager.has_method("play_battle_music"):
		bgm_manager.call("play_battle_music")
	var battle_context := get_node_or_null("/root/BattleContext")
	if battle_context != null and battle_context.has_method("is_campaign_session") and bool(battle_context.call("is_campaign_session")):
		print("[STAGE_RESTART] step=battle_scene_ready chapter_id=%s stage_id=%s difficulty=%s launch_context=%s" % [String(battle_context.get("chapter_id")), String(battle_context.get("stage_id")), String(battle_context.get("difficulty_id")), String(battle_context.get("launch_context"))])

	var win_size: Vector2i = _current_runtime_window_size()

	# ── FixedHUD — created first so HUD is always above other layers ─────
	fixed_hud = CanvasLayer.new()
	fixed_hud.name = "FixedHUD"
	# The map is rendered below these overlays.  Keep screen-facing unit cards
	# above the map but below fixed HUD controls and modal UI.
	fixed_hud.layer = 100
	add_child(fixed_hud)
	screen_facing_canvas = CanvasLayer.new()
	screen_facing_canvas.name = "ScreenFacingCanvas"
	screen_facing_canvas.layer = 20
	add_child(screen_facing_canvas)
	modal_canvas = CanvasLayer.new()
	modal_canvas.name = "ModalCanvas"
	modal_canvas.layer = 200
	add_child(modal_canvas)
	entry_curtain = ColorRect.new()
	entry_curtain.name = "BattleEntryCurtain"
	entry_curtain.color = Color.BLACK
	entry_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	entry_curtain.z_index = 2047
	entry_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_canvas.add_child(entry_curtain)
	if not RenderingServer.frame_pre_draw.is_connected(_on_frame_pre_draw):
		RenderingServer.frame_pre_draw.connect(_on_frame_pre_draw)
		_frame_pre_draw_connected = true

	# ── SubViewport (map world, no HUD rendered into it) ─────────────────
	var logical_size: Vector2i = win_size
	var render_size: Vector2i = Vector2i(
		roundi(logical_size.x * subviewport_render_scale),
		roundi(logical_size.y * subviewport_render_scale)
	)
	print("TABLETOP_VIEWPORT logical=%dx%d render=%dx%d scale=%.1f" % [
		logical_size.x, logical_size.y, render_size.x, render_size.y, subviewport_render_scale
	])
	map_viewport = SubViewport.new()
	map_viewport.name = "MapViewport"
	map_viewport.size = render_size
	map_viewport.size_2d_override = logical_size
	map_viewport.size_2d_override_stretch = true
	map_viewport.transparent_bg = true
	map_viewport.physics_object_picking = true
	map_viewport.physics_object_picking_sort = true
	map_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	map_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	map_viewport.msaa_2d = Viewport.MSAA_2X
	add_child(map_viewport)

	var world: Node2D = GAME_WORLD.instantiate() as Node2D
	if world == null:
			push_error("Failed to instantiate GameWorld2D")
			return
	var gameplay_hex_grid: HexGrid = world.get_node_or_null("HexGrid") as HexGrid
	if gameplay_hex_grid == null:
		push_error("TABLETOP_HEX_GRID_NOT_FOUND")
		return
	gameplay_hex_grid.create_turn_ui = true
	print("TABLETOP_GAMEPLAY_UI_MODE create_turn_ui=%s hex_grid_scene=%s" % [
		gameplay_hex_grid.create_turn_ui, gameplay_hex_grid.scene_file_path
	])
	map_viewport.add_child(world)
	RUNTIME_LOAD_TIMING.mark("T_MAP_DATA_READY")

	# ── MapPlane ──────────────────────────────────────────────────────────
	var aspect: float = float(win_size.x) / float(win_size.y)
	map_plane = MeshInstance3D.new()
	map_plane.name = "MapPlane"
	map_plane.position = Vector3(0.0, 0.04, 0.0)
	var plane_mesh: PlaneMesh = PlaneMesh.new()
	plane_mesh.size = Vector2(10.0 * aspect, 10.0)
	plane_mesh.subdivide_width = 0
	plane_mesh.subdivide_depth = 0
	map_plane.mesh = plane_mesh

	var viewport_tex: ViewportTexture = map_viewport.get_texture()
	plane_material = StandardMaterial3D.new()
	plane_material.albedo_texture = viewport_tex
	plane_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	plane_material.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	plane_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	plane_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plane_material.uv1_scale = Vector3(-1.0, -1.0, 1.0)
	plane_material.uv1_offset = Vector3(1.0, 1.0, 0.0)
	plane_material.set_flag(BaseMaterial3D.FLAG_USE_TEXTURE_REPEAT, false)
	map_plane.material_override = plane_material
	add_child(map_plane)

	var static_body := StaticBody3D.new()
	static_body.name = "MapCollision"
	var collision := CollisionShape3D.new()
	collision.shape = plane_mesh.create_trimesh_shape()
	static_body.add_child(collision)
	map_plane.add_child(static_body)

	# ── Camera3D (fixed, does NOT respond to scroll) ─────────────────────
	tabletop_camera = Camera3D.new()
	tabletop_camera.name = "TabletopCamera"
	tabletop_camera.current = true
	add_child(tabletop_camera)

	var light := DirectionalLight3D.new()
	light.name = "TabletopLight"
	light.position = Vector3(5.0, 15.0, 10.0)
	light.look_at_from_position(light.position, Vector3.ZERO)
	add_child(light)

	var env := WorldEnvironment.new()
	env.name = "WorldEnvironment"
	var environment := Environment.new()
	environment.background_color = Color(0.08, 0.08, 0.10, 1.0)
	environment.background_mode = Environment.BG_COLOR
	env.environment = environment
	add_child(env)

	# ── Input bridge (forwards all map events to SubViewport) ────────────
	input_bridge = TabletopInputBridge.new()
	input_bridge.name = "InputBridge"
	var map_cam: Camera2D = map_viewport.get_node_or_null("GameWorld2D/MapCamera") as Camera2D
	var hex_ref: Node = map_viewport.get_node_or_null("GameWorld2D/HexGrid") as Node
	input_bridge.setup(map_viewport, map_plane, tabletop_camera, map_cam, hex_ref)
	input_bridge.camera_repositioned.connect(_fit_visible_surfaces)
	add_child(input_bridge)
	screen_facing_unit_layer = SCREEN_FACING_UNIT_LAYER.new()
	screen_facing_unit_layer.name = "ScreenFacingUnitLayer"
	screen_facing_canvas.add_child(screen_facing_unit_layer)
	screen_facing_unit_layer.setup(self, gameplay_hex_grid)
	RUNTIME_LOAD_TIMING.mark("T_SCREEN_VISUAL_READY")
	input_bridge.camera_repositioned.connect(screen_facing_unit_layer.refresh_positions)

	_add_table_slab(aspect)
	_add_prototype_label()

	print("TABLETOP_READY window=%dx%d" % [win_size.x, win_size.y])
	# Wait one frame for HexGrid to create TurnUI, then migrate HUD
	get_tree().process_frame.connect(_on_after_first_frame, CONNECT_ONE_SHOT)
	if not get_viewport().size_changed.is_connected(_on_window_resized):
		get_viewport().size_changed.connect(_on_window_resized)
	if not map_viewport.size_changed.is_connected(_on_map_subviewport_size_changed):
		map_viewport.size_changed.connect(_on_map_subviewport_size_changed)


func _on_after_first_frame() -> void:
	RUNTIME_LOAD_TIMING.mark("T_FIRST_FRAME")
	var turn_ui: CanvasLayer = _find_turn_ui_in_subviewport()
	if turn_ui != null:
		var prev_parent: String = turn_ui.get_parent().name if turn_ui.get_parent() != null else "none"
		turn_ui.reparent(fixed_hud, false)
		print("TABLETOP_HUD_MIGRATED from=%s to=FixedHUD nodes=%d" % [prev_parent, turn_ui.get_child_count()])
		# Build the top bar container
		_build_top_hud_bar(turn_ui)
		_create_tabletop_hud_root(turn_ui)
		var runtime_hex_grid: HexGrid = map_viewport.get_node_or_null("GameWorld2D/HexGrid") as HexGrid
		var scenario_director: Node = runtime_hex_grid.get_node_or_null("BattleScenarioDirector") if runtime_hex_grid != null else null
		if scenario_director != null and scenario_director.has_method("configure_presentation"):
			scenario_director.call("configure_presentation", modal_root, hud_root)
	else:
		push_error("TABLETOP_HUD_MIGRATE_FAILED TurnUI not found")

	call_deferred("_setup_camera")
	call_deferred("_refresh_viewport_dependent_state")
	# The first camera fit is deferred; resync overlays after that projection settles.
	call_deferred("_refresh_screen_facing_after_initial_fit")
	get_tree().process_frame.connect(_on_first_stable_frame, CONNECT_ONE_SHOT)
	_initial_fit_done = true
	var hex_grid := map_viewport.get_node_or_null("GameWorld2D/HexGrid") as HexGrid
	if hex_grid != null:
		hex_grid.record_load_profile_stage("hud_first_frame_ready")


func _refresh_screen_facing_after_initial_fit() -> void:
	if screen_facing_unit_layer != null:
		screen_facing_unit_layer.refresh_positions()


func _on_first_stable_frame() -> void:
	RUNTIME_LOAD_TIMING.mark("T_FIRST_STABLE_FRAME")
	call_deferred("_wait_for_entry_ready")


func _wait_for_entry_ready() -> void:
	if _entry_curtain_released:
		return
	var grid := map_viewport.get_node_or_null("GameWorld2D/HexGrid") as HexGrid if map_viewport != null else null
	if grid == null or screen_facing_unit_layer == null or not grid.is_visual_initialization_ready(screen_facing_unit_layer):
		call_deferred("_wait_for_entry_ready")
		return
	screen_facing_unit_layer.sync_all_unit_proxies()
	_entry_curtain_released = true
	if entry_curtain != null:
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_QUAD)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(entry_curtain, "modulate:a", 0.0, 0.18)
		tween.tween_callback(func() -> void:
			entry_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
			entry_curtain.hide()
		)


func _on_frame_pre_draw() -> void:
	if screen_facing_unit_layer != null:
		screen_facing_unit_layer.sync_all_unit_proxies()


func _process(_delta: float) -> void:
	# ProvinceInfoPanel visibility can change from HexGrid after the normal HUD
	# layout pass. Keep the objective dock avoidance synchronized without
	# touching any objective or province data.
	var province := right_dock_root.get_node_or_null("ProvinceInfoPanel") as Control if right_dock_root != null else null
	var is_visible := province != null and province.is_visible_in_tree()
	if is_visible != _last_province_panel_visible:
		_last_province_panel_visible = is_visible
		_configure_objective_panel_layout()


func _create_tabletop_hud_root(turn_ui: CanvasLayer) -> void:
	hud_root = Control.new()
	hud_root.name = "HUDRoot"
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.clip_contents = false
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_root.offset_left = 0.0
	hud_root.offset_top = 0.0
	hud_root.offset_right = 0.0
	hud_root.offset_bottom = 0.0
	fixed_hud.add_child(hud_root)

	while turn_ui.get_child_count() > 0:
		turn_ui.get_child(0).reparent(hud_root, false)

	right_dock_root = _create_hud_layout_root("RightDockRoot")
	city_panel_host = _create_hud_layout_root_under("CityPanelHost", right_dock_root)
	bottom_info_root = _create_hud_layout_root("BottomInfoRoot")
	floating_tooltip_root = _create_hud_layout_root("FloatingTooltipRoot")
	modal_root = Control.new()
	modal_root.name = "ModalRoot"
	modal_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_root.clip_contents = false
	modal_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_canvas.add_child(modal_root)

	_move_hud_node("CityPanel", city_panel_host)
	_move_hud_node("ProvinceInfoPanel", right_dock_root)
	_move_hud_node("BattlePreviewPanel", bottom_info_root)
	_move_hud_node("UndoMoveButton", bottom_info_root)
	_move_hud_node("TileTooltip", floating_tooltip_root)
	var terrain_tooltip := floating_tooltip_root.get_node_or_null("TileTooltip") as Control
	if terrain_tooltip != null:
		print("TERRAIN_TOOLTIP_PARENT parent=%s parent_class=%s parent_is_container=%s anchors=(%.2f,%.2f,%.2f,%.2f) position=%s global_position=%s size_flags=(%d,%d) layout_mode=%d" % [
			terrain_tooltip.get_parent().get_path(), terrain_tooltip.get_parent().get_class(),
			terrain_tooltip.get_parent() is Container,
			terrain_tooltip.anchor_left, terrain_tooltip.anchor_top,
			terrain_tooltip.anchor_right, terrain_tooltip.anchor_bottom,
			terrain_tooltip.position, terrain_tooltip.global_position,
			terrain_tooltip.size_flags_horizontal, terrain_tooltip.size_flags_vertical,
			terrain_tooltip.layout_mode
		])
	_move_hud_node("HousingTooltip", floating_tooltip_root)
	_move_hud_node("ProvinceBuildShortcut", floating_tooltip_root)
	_move_hud_node("UnitPillageButton", floating_tooltip_root)
	var province_panel := right_dock_root.get_node_or_null("ProvinceInfoPanel") as Control
	if province_panel != null and not province_panel.visibility_changed.is_connected(_on_province_panel_visibility_changed):
		province_panel.visibility_changed.connect(_on_province_panel_visibility_changed)
	_move_hud_node("EngineerRoadButton", floating_tooltip_root)
	_move_hud_node("EngineerRepairButton", floating_tooltip_root)
	_move_hud_node("PauseOverlay", modal_root)
	_move_hud_node("TurnIncomeOverlay", modal_root)
	_move_hud_node("BuildingUpgradeOverlay", modal_root)
	_move_hud_node("BuildingInfoOverlay", modal_root)
	_move_hud_node("CityUpgradeOverlay", modal_root)
	_move_hud_node("ProvinceBuildPanel", modal_root)
	_move_hud_node("ProvinceBuildConfirmPanel", modal_root)
	_move_hud_node("ProvinceBuildingActionPanel", modal_root)
	_move_hud_node("GameOverLabel", modal_root)
	# BattlePreviewPanel creates its GeneralPanel before the tabletop HUD is
	# migrated.  Move it into the dedicated modal layer once that host exists.
	var general_panel := hud_root.find_child("GeneralPanel", true, false) as Control
	if general_panel != null and general_panel.get_parent() != modal_root:
		general_panel.reparent(modal_root, false)
		_set_full_rect(general_panel)

	if is_instance_valid(population_tooltip) and population_tooltip.get_parent() != floating_tooltip_root:
		population_tooltip.reparent(floating_tooltip_root, false)

	var hex: Node = _find_hex_grid_in_subviewport()
	var end_turn: BaseButton = turn_ui.get_node_or_null("EndTurnButton") as BaseButton
	if end_turn == null:
		end_turn = hud_root.get_node_or_null("EndTurnButton") as BaseButton
	if end_turn != null:
		end_turn.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		end_turn.offset_left = 16.0
		end_turn.offset_top = -end_turn.size.y - 16.0
		end_turn.offset_right = end_turn.offset_left + end_turn.size.x
		end_turn.offset_bottom = -16.0
		if hex != null and hex.has_method("set_end_turn_button_external_layout"):
			hex.call("set_end_turn_button_external_layout", true)
		print("TABLETOP_END_TURN_LAYOUT parent=%s anchors=(%.1f,%.1f,%.1f,%.1f) offsets=(%.1f,%.1f,%.1f,%.1f)" % [
			end_turn.get_parent().get_path(), end_turn.anchor_left, end_turn.anchor_top,
			end_turn.anchor_right, end_turn.anchor_bottom, end_turn.offset_left,
			end_turn.offset_top, end_turn.offset_right, end_turn.offset_bottom
		])

	_refresh_runtime_ui_layout()
	# Unit spawning finishes after the initial UI construction.  Refresh once
	# after the migrated HUD has a stable tree so HousingLabel cannot retain 0/100.
	if hex != null and hex.has_method("refresh_housing_hud"):
		hex.call_deferred("refresh_housing_hud")
	get_tree().process_frame.connect(_audit_tabletop_overlay_layout, CONNECT_ONE_SHOT)


func _create_hud_layout_root(root_name: String) -> Control:
	return _create_hud_layout_root_under(root_name, hud_root)


func _create_hud_layout_root_under(root_name: String, parent: Control) -> Control:
	var root := Control.new()
	root.name = root_name
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.clip_contents = false
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 0.0
	root.offset_top = 0.0
	root.offset_right = 0.0
	root.offset_bottom = 0.0
	parent.add_child(root)
	return root


func _move_hud_node(node_name: String, destination: Control) -> Node:
	if destination == null:
		return null
	var node: Node = hud_root.get_node_or_null(node_name)
	if node != null:
		node.reparent(destination, false)
	return node


func _set_full_rect(control: Control) -> void:
	if control == null:
		return
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.offset_left = 0.0
	control.offset_top = 0.0
	control.offset_right = 0.0
	control.offset_bottom = 0.0


func _set_centered_panel(panel: Control) -> void:
	if panel == null:
		return
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -panel.size.x * 0.5
	panel.offset_top = -panel.size.y * 0.5
	panel.offset_right = panel.size.x * 0.5
	panel.offset_bottom = panel.size.y * 0.5


func _configure_modal_overlay(overlay: Control, panel_name: String, mask_name: String) -> void:
	if overlay == null:
		return
	_set_full_rect(overlay)
	var mask := overlay.get_node_or_null(mask_name) as Control
	_set_full_rect(mask)
	var panel := overlay.get_node_or_null(panel_name) as Control
	_set_centered_panel(panel)


func _configure_generic_modal_overlay(overlay: Control) -> void:
	if overlay == null:
		return
	_set_full_rect(overlay)
	for child: Node in overlay.get_children():
		var control := child as Control
		if control == null:
			continue
		if control is PanelContainer:
			_set_centered_panel(control)
		elif child == overlay.get_child(0):
			_set_full_rect(control)


func _configure_right_docked_panel(panel: Control, fill_safe_height: bool = true) -> void:
	if panel == null:
		return
	var safe_rect: Rect2 = get_runtime_ui_safe_rect()
	var available_width: float = maxf(1.0, safe_rect.size.x)
	var max_width: float = minf(520.0, available_width * 0.46)
	var panel_width: float = maxf(1.0, minf(440.0, max_width))
	var panel_height: float = safe_rect.size.y
	if not fill_safe_height:
		panel_height = minf(safe_rect.size.y, maxf(1.0, panel.get_combined_minimum_size().y))
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = safe_rect.end.x - hud_root.size.x - panel_width
	panel.offset_top = safe_rect.position.y
	panel.offset_right = safe_rect.end.x - hud_root.size.x
	# PRESET_TOP_RIGHT has top/bottom anchors at 0, so Y offsets are local
	# coordinates. Only the right-anchored X offsets are relative to HUD width.
	panel.offset_bottom = safe_rect.position.y + panel_height
	if fill_safe_height:
		var city_margin := panel.get_node_or_null("CityPanelMargin") as Control
		if city_margin != null:
			city_margin.custom_minimum_size = Vector2(
				maxf(1.0, panel_width - 20.0),
				maxf(1.0, panel_height - 20.0)
			)


func get_runtime_ui_safe_rect() -> Rect2:
	if not is_instance_valid(hud_root):
		return Rect2(Vector2.ZERO, Vector2.ONE)
	var hud_size: Vector2 = hud_root.size
	var top_bar_bottom: float = 0.0
	if is_instance_valid(top_bar_root):
		top_bar_bottom = top_bar_root.get_global_rect().end.y - hud_root.global_position.y
	var local_top: float = maxf(HUD_SAFE_MARGIN, top_bar_bottom + HUD_SAFE_MARGIN)
	return Rect2(
		Vector2(HUD_SAFE_MARGIN, local_top),
		Vector2(
			maxf(1.0, hud_size.x - HUD_SAFE_MARGIN * 2.0),
			maxf(1.0, hud_size.y - local_top - HUD_SAFE_MARGIN)
		)
	)


func is_pointer_over_top_hud() -> bool:
	if not is_instance_valid(top_bar_root):
		return false
	var local_mouse: Vector2 = top_bar_root.get_local_mouse_position()
	return Rect2(Vector2.ZERO, top_bar_root.size).has_point(local_mouse)


func _refresh_top_hud_layout() -> void:
	if top_bar_root == null:
		return
	var layout := top_bar_root.get_node_or_null("TopHUDLayout") as Control
	if layout == null:
		return
	top_bar_root.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar_root.offset_left = 0.0
	top_bar_root.offset_top = 0.0
	top_bar_root.offset_right = 0.0
	top_bar_root.offset_bottom = 58.0
	layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 0.0
	layout.offset_top = 0.0
	layout.offset_right = 0.0
	layout.offset_bottom = 0.0
	var right_area := layout.get_node_or_null("RightArea") as Control
	if right_area != null:
		right_area.anchor_left = 1.0
		right_area.anchor_right = 1.0
		right_area.anchor_top = 0.0
		right_area.anchor_bottom = 1.0
		right_area.offset_left = -70.0
		right_area.offset_top = 0.0
		right_area.offset_right = -12.0
		right_area.offset_bottom = 0.0
		var right_cc := right_area.get_node_or_null("RightCC") as Control
		if right_cc != null:
			right_cc.set_anchors_preset(Control.PRESET_FULL_RECT)
			var pause := right_cc.get_node_or_null("PauseButton") as Control
			if pause != null:
				pause.set_anchors_preset(Control.PRESET_CENTER)
				pause.custom_minimum_size = Vector2(54.0, 54.0)
				pause.size = Vector2(54.0, 54.0)


func _configure_bottom_info_layout() -> void:
	if bottom_info_root == null:
		return
	_ensure_bottom_hud_dock()
	if bottom_hud_dock == null:
		_configure_province_build_shortcut_layout()
		return
	var battle := bottom_hud_battle_area.get_node_or_null("BattlePreviewPanel") as Control if bottom_hud_battle_area != null else null
	if battle != null:
		var dock_height: float = battle.call("dock_preferred_height") if battle.has_method("dock_preferred_height") else 132.0
		bottom_hud_dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		bottom_hud_dock.offset_left = 16.0
		bottom_hud_dock.offset_right = -16.0
		bottom_hud_dock.offset_bottom = -12.0
		bottom_hud_dock.offset_top = -12.0 - dock_height
		battle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		battle.custom_minimum_size = Vector2.ZERO
	var undo := bottom_info_root.get_node_or_null("UndoMoveButton") as Control
	if undo != null:
		undo.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		undo.anchor_left = 0.5
		undo.anchor_right = 0.5
		undo.offset_left = -48.0
		undo.offset_top = -180.0
		undo.offset_right = 48.0
		undo.offset_bottom = -150.0
	var context_bar := hud_root.get_node_or_null("ContextActionBar") as Control if hud_root != null else null
	if context_bar != null and context_bar.has_method("set_battle_hud_top"):
		context_bar.call("set_battle_hud_top", bottom_hud_dock.get_global_rect().position.y)
	_configure_province_build_shortcut_layout()


func _configure_province_build_shortcut_layout() -> void:
	if floating_tooltip_root == null or not is_instance_valid(floating_tooltip_root):
		return
	var shortcut := floating_tooltip_root.get_node_or_null("ProvinceBuildShortcut") as Control
	if shortcut == null or not is_instance_valid(shortcut):
		return
	var root_rect := floating_tooltip_root.get_global_rect()
	var shortcut_width := maxf(64.0, shortcut.size.x)
	var shortcut_height := maxf(64.0, shortcut.size.y)
	var bottom_local := floating_tooltip_root.size.y - HUD_SAFE_MARGIN
	if bottom_hud_dock != null and is_instance_valid(bottom_hud_dock) and bottom_hud_dock.visible:
		var dock_rect := bottom_hud_dock.get_global_rect()
		if dock_rect.size.y > 0.0:
			bottom_local = dock_rect.position.y - root_rect.position.y - PROVINCE_BUILD_SHORTCUT_GAP
	shortcut.anchor_left = 0.5
	shortcut.anchor_right = 0.5
	shortcut.anchor_top = 1.0
	shortcut.anchor_bottom = 1.0
	shortcut.offset_left = -shortcut_width * 0.5
	shortcut.offset_right = shortcut_width * 0.5
	var bottom_offset := bottom_local - floating_tooltip_root.size.y
	shortcut.offset_top = bottom_offset - shortcut_height
	shortcut.offset_bottom = bottom_offset
	print("PROVINCE_BUILD_SHORTCUT_LAYOUT shortcut_bottom=%.1f hud_top=%.1f gap=%.1f visible=%s" % [
		bottom_local, bottom_local + PROVINCE_BUILD_SHORTCUT_GAP, PROVINCE_BUILD_SHORTCUT_GAP, shortcut.visible
	])


func _ensure_bottom_hud_dock() -> void:
	if bottom_hud_dock != null and is_instance_valid(bottom_hud_dock):
		return
	var battle := bottom_info_root.get_node_or_null("BattlePreviewPanel") as Control
	var end_turn := hud_root.get_node_or_null("EndTurnButton") as BaseButton
	var fast_forward := hud_root.get_node_or_null("FastForwardButton") as BaseButton
	if battle == null or end_turn == null:
		return
	bottom_hud_dock = PanelContainer.new()
	bottom_hud_dock.name = "BottomHUDDock"
	bottom_hud_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	bottom_hud_dock.clip_contents = true
	bottom_hud_dock.add_to_group("tabletop_map_input_blocker")
	bottom_hud_dock.set_meta("blocks_tabletop_map_input", true)
	bottom_hud_dock.add_theme_stylebox_override("panel", _make_bottom_hud_dock_style())
	hud_root.add_child(bottom_hud_dock)
	var margin := MarginContainer.new()
	margin.name = "ContentMargin"
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	bottom_hud_dock.add_child(margin)
	var content := HBoxContainer.new()
	content.name = "HBox"
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)
	bottom_hud_end_turn_area = CenterContainer.new()
	bottom_hud_end_turn_area.name = "EndTurnSlot"
	bottom_hud_end_turn_area.custom_minimum_size = Vector2(145.0, 0.0)
	content.add_child(bottom_hud_end_turn_area)
	var button_column := VBoxContainer.new()
	button_column.name = "BattleControlButtonColumn"
	button_column.alignment = BoxContainer.ALIGNMENT_CENTER
	button_column.add_theme_constant_override("separation", 8)
	button_column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom_hud_end_turn_area.add_child(button_column)
	end_turn.reparent(button_column, false)
	if fast_forward != null:
		fast_forward.reparent(button_column, false)
	var separator := VSeparator.new()
	separator.name = "Separator"
	separator.modulate = Color(0.43, 0.51, 0.61, 0.48)
	content.add_child(separator)
	bottom_hud_battle_area = Control.new()
	bottom_hud_battle_area.name = "BattlePreviewArea"
	bottom_hud_battle_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_hud_battle_area.clip_contents = true
	content.add_child(bottom_hud_battle_area)
	battle.reparent(bottom_hud_battle_area, false)
	if battle.has_signal("bottom_dock_layout_changed"):
		battle.connect("bottom_dock_layout_changed", _configure_bottom_info_layout)


func _make_bottom_hud_dock_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.031, 0.051, 0.075, 0.96)
	style.border_color = Color(0.30, 0.38, 0.47, 0.90)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	return style


func _refresh_runtime_ui_layout() -> void:
	if not is_instance_valid(hud_root):
		return
	_set_full_rect(hud_root)
	_set_full_rect(right_dock_root)
	_set_full_rect(bottom_info_root)
	_set_full_rect(floating_tooltip_root)
	_set_full_rect(modal_root)
	_refresh_top_hud_layout()

	_configure_city_panel_host()
	_configure_right_docked_panel(right_dock_root.get_node_or_null("ProvinceInfoPanel") as Control, false)
	_configure_objective_panel_layout()
	_configure_bottom_info_layout()
	_configure_province_build_shortcut_layout()

	_configure_modal_overlay(modal_root.get_node_or_null("PauseOverlay") as Control, "PausePanel", "PauseMask")
	_configure_modal_overlay(modal_root.get_node_or_null("TurnIncomeOverlay") as Control, "TurnIncomePanel", "ModalMask")
	_configure_generic_modal_overlay(modal_root.get_node_or_null("BuildingUpgradeOverlay") as Control)
	_configure_generic_modal_overlay(modal_root.get_node_or_null("BuildingInfoOverlay") as Control)
	_configure_generic_modal_overlay(modal_root.get_node_or_null("CityUpgradeOverlay") as Control)

	for node_name in ["ProvinceBuildPanel", "ProvinceBuildConfirmPanel", "ProvinceBuildingActionPanel"]:
		var node := modal_root.get_node_or_null(node_name) as Control
		if node != null and node.has_method("refresh_layout"):
			node.call("refresh_layout")

	var game_over := modal_root.get_node_or_null("GameOverLabel") as Control
	_set_full_rect(game_over)

	var hex := _find_hex_grid_in_subviewport()
	if hex != null:
		if hex.has_method("set_housing_external_layout"):
			hex.call("set_housing_external_layout", true)
		if hex.has_method("set_right_dock_external_layout"):
			hex.call("set_right_dock_external_layout", true)

	if is_instance_valid(population_tooltip) and population_tooltip.visible:
		population_tooltip.position = _clamp_panel_to_hud(population_tooltip.position, population_tooltip.size)

	for entry: Array in [
		["TerrainTooltip", floating_tooltip_root.get_node_or_null("TileTooltip")],
		["CityPanelHost", city_panel_host],
		["CityPanel", city_panel_host.get_node_or_null("CityPanel") if city_panel_host != null else null],
		["ProvincePanel", right_dock_root.get_node_or_null("ProvinceInfoPanel")],
		["ProvinceBuildPanel", modal_root.get_node_or_null("ProvinceBuildPanel")],
		["ProvinceBuildConfirmPanel", modal_root.get_node_or_null("ProvinceBuildConfirmPanel")],
		["BuildingDetailPanel", modal_root.get_node_or_null("ProvinceBuildingActionPanel")],
		["BattlePreviewPanel", bottom_info_root.get_node_or_null("BattlePreviewPanel")],
		["PausePanel", modal_root.get_node_or_null("PauseOverlay/PausePanel")],
		["TurnStartPanel", modal_root.get_node_or_null("TurnIncomeOverlay/TurnIncomePanel")]
	]:
		_audit_ui_control(String(entry[0]), entry[1] as Control)

	_audit_nested_ui_sizes("CityPanel", city_panel_host.get_node_or_null("CityPanel") as Control if city_panel_host != null else null)
	_audit_nested_ui_sizes("ProvinceBuildPanel", modal_root.get_node_or_null("ProvinceBuildPanel") as Control)
	_audit_nested_ui_sizes("BuildingDetailPanel", modal_root.get_node_or_null("ProvinceBuildingActionPanel") as Control)
	_audit_top_right_dock()
	call_deferred("_audit_nested_ui_sizes_after_frame")


func _on_province_panel_visibility_changed() -> void:
	call_deferred("_configure_objective_panel_layout")


func _configure_objective_panel_layout() -> void:
	if not is_instance_valid(hud_root):
		return
	var objective: Control = null
	for objective_name: String in ["StageObjectiveHud", "Stage1ObjectiveHud", "Stage2ObjectiveHud", "Stage3ObjectiveHud", "ScenarioObjectivePanel"]:
		objective = hud_root.find_child(objective_name, true, false) as Control
		if objective != null:
			break
	if objective == null:
		return
	var province := right_dock_root.get_node_or_null("ProvinceInfoPanel") as Control if right_dock_root != null else null
	var safe_rect := get_runtime_ui_safe_rect()
	var objective_size := objective.size
	if objective_size.x <= 1.0:
		objective_size.x = 248.0
	if objective_size.y <= 1.0:
		objective_size.y = 154.0
	objective.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	if province != null and province.is_visible_in_tree():
		# Reserve the right dock and keep the full objective panel, including
		# its left-side toggle, in the free area immediately to its left.
		var gap := 12.0
		var right_edge := safe_rect.end.x - province.size.x - gap
		objective.offset_right = right_edge - hud_root.size.x
		objective.offset_left = objective.offset_right - objective_size.x
	else:
		objective.offset_left = -objective_size.x - 12.0
		objective.offset_right = -12.0
	objective.queue_redraw()


func _screen_to_hud(screen_pos: Vector2) -> Vector2:
	if not is_instance_valid(hud_root):
		return screen_pos
	return hud_root.get_global_transform_with_canvas().affine_inverse() * screen_pos


func _clamp_panel_to_hud(local_pos: Vector2, panel_size: Vector2, margin: float = 8.0) -> Vector2:
	if not is_instance_valid(hud_root):
		return local_pos
	var max_x: float = maxf(margin, hud_root.size.x - panel_size.x - margin)
	var max_y: float = maxf(margin, hud_root.size.y - panel_size.y - margin)
	return Vector2(clampf(local_pos.x, margin, max_x), clampf(local_pos.y, margin, max_y))


func _audit_ui_control(tag: String, control: Control) -> void:
	if control == null or not is_instance_valid(control):
		return
	var parent_control := control.get_parent() as Control
	var parent_rect := parent_control.get_global_rect() if parent_control != null else Rect2()
	var panel_rect := control.get_global_rect()
	var hud_rect := hud_root.get_global_rect() if is_instance_valid(hud_root) else Rect2()
	print("UI_AUDIT tag=%s path=%s parent=%s parent_rect=(%.0f,%.0f,%.0f,%.0f) panel_rect=(%.0f,%.0f,%.0f,%.0f) hud_rect=(%.0f,%.0f,%.0f,%.0f) visible=%s" % [
		tag, control.get_path(), control.get_parent().get_path() if control.get_parent() != null else "none",
		parent_rect.position.x, parent_rect.position.y, parent_rect.size.x, parent_rect.size.y,
		panel_rect.position.x, panel_rect.position.y, panel_rect.size.x, panel_rect.size.y,
		hud_rect.position.x, hud_rect.position.y, hud_rect.size.x, hud_rect.size.y,
		control.is_visible_in_tree()
	])


func _audit_nested_ui_sizes(tag: String, root: Control) -> void:
	if root == null or not is_instance_valid(root):
		return
	var window := root.find_child("ActionPanelContainer", true, false) as Control
	if window == null:
		window = root.find_child("BuildPanelContainer", true, false) as Control
	if window == null:
		window = root.find_child("CityPanel", true, false) as Control
	if window == null and tag.begins_with("CityPanel"):
		window = root
	var center := root.find_child("ActionCenter", true, false) as Control
	if center == null:
		center = root.find_child("BuildHost", true, false) as Control
	var scroll := _find_first_scroll_container(root)
	var margin := root.find_child("CityPanelMargin", true, false) as Control
	var content: Control = null
	if scroll != null and scroll.get_child_count() > 0:
		content = scroll.get_child(0) as Control
	var window_minimum := window.get_combined_minimum_size() if window != null else Vector2.ZERO
	var scroll_size := scroll.size if scroll != null else Vector2.ZERO
	var margin_size := margin.size if margin != null else Vector2.ZERO
	var content_minimum := content.get_combined_minimum_size() if content != null else Vector2.ZERO
	var safe_rect: Rect2 = get_runtime_ui_safe_rect()
	print("UI_SIZE_DETAIL tag=%s root=%s window=%s window_size=%s window_min=%s center_size=%s margin_size=%s scroll_size=%s content_min=%s safe_rect=%s" % [
		tag,
		root.get_path(),
		window.get_path() if window != null else "none",
		window.size if window != null else Vector2.ZERO,
		window_minimum,
		center.size if center != null else Vector2.ZERO,
		margin_size,
		scroll_size,
		content_minimum,
		safe_rect
	])


func _find_first_scroll_container(node: Node) -> ScrollContainer:
	for child: Node in node.get_children():
		if child is ScrollContainer:
			return child as ScrollContainer
		var nested := _find_first_scroll_container(child)
		if nested != null:
			return nested
	return null


func _audit_top_right_dock() -> void:
	if right_dock_root == null:
		return
	var city := city_panel_host.get_node_or_null("CityPanel") as Control if city_panel_host != null else null
	var province := right_dock_root.get_node_or_null("ProvinceInfoPanel") as Control
	var visible_target: Control = city if city != null and city.is_visible_in_tree() else province
	if visible_target == null or not visible_target.is_visible_in_tree():
		print("TOP_RIGHT_BAR_TARGET path=none visible=false right_dock=%s" % right_dock_root.get_path())
		return
	print("TOP_RIGHT_BAR_TARGET path=%s class=%s visible=%s rect=%s parent=%s parent_class=%s" % [
		visible_target.get_path(), visible_target.get_class(), visible_target.visible,
		visible_target.get_global_rect(), visible_target.get_parent().get_path(),
		visible_target.get_parent().get_class()
	])


func _audit_nested_ui_sizes_after_frame() -> void:
	if not is_instance_valid(hud_root):
		return
	_audit_nested_ui_sizes("CityPanel_AFTER_FRAME", city_panel_host.get_node_or_null("CityPanel") as Control if city_panel_host != null else null)


func _configure_city_panel_host() -> void:
	if city_panel_host == null or not is_instance_valid(city_panel_host):
		return
	var safe_rect: Rect2 = get_runtime_ui_safe_rect()
	var panel_width: float = minf(440.0, maxf(320.0, safe_rect.size.x - 24.0))
	panel_width = minf(panel_width, safe_rect.size.x)
	city_panel_host.anchor_left = 0.0
	city_panel_host.anchor_top = 0.0
	city_panel_host.anchor_right = 0.0
	city_panel_host.anchor_bottom = 0.0
	city_panel_host.offset_left = safe_rect.end.x - panel_width
	city_panel_host.offset_top = safe_rect.position.y
	city_panel_host.offset_right = safe_rect.end.x
	city_panel_host.offset_bottom = safe_rect.end.y
	city_panel_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := city_panel_host.get_node_or_null("CityPanel") as Control
	if panel == null:
		return
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 0.0
	panel.offset_top = 0.0
	panel.offset_right = 0.0
	panel.offset_bottom = 0.0
	print("CITY_PANEL_HOST_LAYOUT host=%s host_class=%s rect=%s panel=%s panel_class=%s panel_rect=%s safe_rect=%s" % [
		city_panel_host.get_path(), city_panel_host.get_class(), city_panel_host.get_global_rect(),
		panel.get_path(), panel.get_class(), panel.get_global_rect(), safe_rect
	])


func _audit_tabletop_overlay_layout() -> void:
	if not is_instance_valid(hud_root):
		return
	var root_rect: Rect2 = hud_root.get_global_rect()
	print("HUD_ROOT_LAYOUT rect=(%.1f,%.1f,%.1f,%.1f)" % [
		root_rect.position.x, root_rect.position.y, root_rect.size.x, root_rect.size.y
	])
	if bottom_hud_dock != null and is_instance_valid(bottom_hud_dock):
		var dock_rect := bottom_hud_dock.get_global_rect()
		print("BOTTOM_HUD_DOCK_LAYOUT rect=(%.1f,%.1f,%.1f,%.1f) end_turn_parent=%s battle_parent=%s" % [
			dock_rect.position.x, dock_rect.position.y, dock_rect.size.x, dock_rect.size.y,
			bottom_hud_end_turn_area.get_path() if bottom_hud_end_turn_area != null else "missing",
			bottom_hud_battle_area.get_path() if bottom_hud_battle_area != null else "missing"
		])
	for node_name in ["PausePanel", "TurnIncomePanel"]:
		var panel_root_name: String = "PauseOverlay" if node_name == "PausePanel" else "TurnIncomeOverlay"
		var panel := modal_root.get_node_or_null("%s/%s" % [panel_root_name, node_name]) as Control
		if panel == null:
			print("%s_LAYOUT missing=true" % node_name.to_upper())
			continue
		var panel_rect: Rect2 = panel.get_global_rect()
		var panel_center: Vector2 = panel_rect.get_center()
		var expected_center: Vector2 = root_rect.get_center()
		var delta: Vector2 = panel_center - expected_center
		print("%s_LAYOUT panel_rect=(%.1f,%.1f,%.1f,%.1f) panel_center=(%.1f,%.1f) expected_center=(%.1f,%.1f) center_delta=(%.1f,%.1f)" % [
			node_name.to_upper(), panel_rect.position.x, panel_rect.position.y, panel_rect.size.x, panel_rect.size.y,
			panel_center.x, panel_center.y, expected_center.x, expected_center.y, delta.x, delta.y
		])


func _build_top_hud_bar(turn_ui: CanvasLayer) -> void:
	var gold_label: Label = turn_ui.get_node_or_null("GoldLabel") as Label
	var housing_box: PanelContainer = turn_ui.get_node_or_null("HousingBox") as PanelContainer
	var housing_tip: PanelContainer = turn_ui.get_node_or_null("HousingTooltip") as PanelContainer
	var pause_btn: Button = turn_ui.get_node_or_null("PauseButton") as Button

	if gold_label == null: return

	# Mark interactive HUD controls so InputBridge knows they block map input
	var end_turn_btn: Button = turn_ui.get_node_or_null("EndTurnButton") as Button
	if end_turn_btn != null:
		end_turn_btn.set_meta("blocks_tabletop_map_input", true)

	gold_label.add_theme_font_size_override("font_size", 12)
	gold_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gold_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	gold_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# ── TopHUDBar (PanelContainer, full-width, no rounded corners) ───────
	var bar := PanelContainer.new()
	bar.name = "TopHUDBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 0.0
	bar.anchor_bottom = 0.0
	bar.offset_left = 0.0
	bar.offset_right = 0.0
	bar.offset_top = 0.0
	bar.size.y = 58.0
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0.08, 0.08, 0.12, 0.97)
	bs.set_border_width_all(0)
	bs.corner_radius_top_left = 0
	bs.corner_radius_top_right = 0
	bs.corner_radius_bottom_left = 0
	bs.corner_radius_bottom_right = 0
	bar.add_theme_stylebox_override("panel", bs)
	turn_ui.add_child(bar)
	top_bar_root = bar

	# ── TopHUDLayout: plain Control, NOT a Container. Buffer from PanelContainer.
	var layout := Control.new()
	layout.name = "TopHUDLayout"
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 0
	layout.offset_top = 0
	layout.offset_right = 0
	layout.offset_bottom = 0
	bar.add_child(layout)

	# ── LEFT: 12px from left edge ────────────────────────────────────────
	var left_area := Control.new()
	left_area.name = "LeftArea"
	left_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_area.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_area.offset_left = 12.0
	left_area.offset_right = 420.0
	left_area.offset_top = 0.0
	left_area.offset_bottom = 0.0
	layout.add_child(left_area)

	var resource_row := turn_ui.get_node_or_null("ResourceHUDRow") as HBoxContainer
	if resource_row != null:
		if resource_row.get_parent() != null:
			resource_row.reparent(left_area, false)
		resource_row.set_anchors_preset(Control.PRESET_LEFT_WIDE)
		resource_row.offset_left = 0
		resource_row.offset_right = 0
		resource_row.offset_top = 0
		resource_row.offset_bottom = 0
		resource_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		resource_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	# ── CENTER: screen center ────────────────────────────────────────────
	var center_area := Control.new()
	center_area.name = "CenterArea"
	center_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_area.anchor_left = 0.5
	center_area.anchor_right = 0.5
	center_area.anchor_top = 0.0
	center_area.anchor_bottom = 1.0
	center_area.offset_left = -70.0
	center_area.offset_right = 70.0
	center_area.offset_top = 0.0
	center_area.offset_bottom = 0.0
	layout.add_child(center_area)

	var center_vbox := VBoxContainer.new()
	center_vbox.name = "CenterVBox"
	center_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_vbox.offset_left = 0
	center_vbox.offset_top = 6
	center_vbox.offset_right = 0
	center_vbox.offset_bottom = 6
	center_vbox.add_theme_constant_override("separation", 2)
	center_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center_area.add_child(center_vbox)

	if housing_box != null and housing_box.get_parent() != null:
		housing_box.reparent(center_vbox, false)
		housing_box.mouse_filter = Control.MOUSE_FILTER_STOP
		housing_box.custom_minimum_size = Vector2.ZERO
		housing_box.size = Vector2.ZERO
		var hl: Label = housing_box.get_node_or_null("HousingLabel") as Label
		if hl != null:
			hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			hl.add_theme_font_size_override("font_size", 11)
			hl.mouse_filter = Control.MOUSE_FILTER_IGNORE

		# ── Population hover tooltip ────────────────────────────────
		var hex := _find_hex_grid_in_subviewport()
		if hex != null:
			if housing_box.mouse_entered.is_connected(Callable(hex, "_show_housing_tooltip")):
				housing_box.mouse_entered.disconnect(Callable(hex, "_show_housing_tooltip"))
			if housing_box.mouse_exited.is_connected(Callable(hex, "_hide_housing_tooltip")):
				housing_box.mouse_exited.disconnect(Callable(hex, "_hide_housing_tooltip"))

		housing_box.mouse_entered.connect(_on_population_hover_entered)
		housing_box.mouse_exited.connect(_on_population_hover_exited)
		population_hover_area = housing_box

	# Reparent tooltip to FixedHUD so it stays in screen space
	if housing_tip != null and housing_tip.get_parent() != null:
		housing_tip.reparent(fixed_hud, false)
		housing_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		housing_tip.z_index = 100
		housing_tip.visible = false
		population_tooltip = housing_tip

	# Tax modifier shown via tooltip on hover; static label hidden
	var tax_label := Label.new()
	tax_label.name = "HousingModifierLabel"
	tax_label.visible = false
	tax_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tax_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tax_label.add_theme_font_size_override("font_size", 11)
	tax_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.65))
	if housing_tip != null:
		var src: Label = _find_label_recursive(housing_tip)
		if src != null:
			tax_label.text = src.text
	center_vbox.add_child(tax_label)

	# ── RIGHT: 12px from right edge, 54×54 button ────────────────────────
	var right_area := Control.new()
	right_area.name = "RightArea"
	right_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_area.anchor_left = 1.0
	right_area.anchor_right = 1.0
	right_area.anchor_top = 0.0
	right_area.anchor_bottom = 1.0
	right_area.offset_left = -70.0
	right_area.offset_right = -12.0
	right_area.offset_top = 0.0
	right_area.offset_bottom = 0.0
	layout.add_child(right_area)

	var right_cc := CenterContainer.new()
	right_cc.name = "RightCC"
	right_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	right_area.add_child(right_cc)

	if pause_btn != null and pause_btn.get_parent() != null:
		pause_btn.reparent(right_cc, false)
		pause_btn.set_anchors_preset(Control.PRESET_CENTER)
		pause_btn.custom_minimum_size = Vector2(54.0, 54.0)
		pause_btn.size = Vector2(54.0, 54.0)
		pause_btn.add_theme_font_size_override("font_size", 17)
		pause_btn.set_meta("blocks_tabletop_map_input", true)
		var ps := pause_btn.get_theme_stylebox("normal") as StyleBoxFlat
		if ps != null: ps.set_corner_radius_all(27)
		var ps_hover := pause_btn.get_theme_stylebox("hover") as StyleBoxFlat
		if ps_hover != null: ps_hover.set_corner_radius_all(27)
		var ps_pressed := pause_btn.get_theme_stylebox("pressed") as StyleBoxFlat
		if ps_pressed != null: ps_pressed.set_corner_radius_all(27)
		# Notify HexGrid not to override position
		var hex: Node = _find_hex_grid_in_subviewport()
		if hex != null and hex.has_method("set_pause_button_external_layout"):
			hex.set_pause_button_external_layout(true)

	# ── Cleanup ──────────────────────────────────────────────────────────
	var turn_lbl: Label = turn_ui.get_node_or_null("TurnLabel") as Label
	if turn_lbl != null: turn_lbl.visible = false
	var phase_lbl: Label = turn_ui.get_node_or_null("PhaseLabel") as Label
	if phase_lbl != null: phase_lbl.visible = false

	print("TABLETOP_HUD_BAR_CREATED")
	_setup_housing_modifier_sync(turn_ui)

	# Runtime diagnostics after one frame
	get_tree().process_frame.connect(_diagnose_top_hud.bind(turn_ui), CONNECT_ONE_SHOT)


func _diagnose_top_hud(turn_ui: CanvasLayer) -> void:
	var layout_root: Node = hud_root if is_instance_valid(hud_root) else turn_ui
	var pause := layout_root.get_node_or_null("TopHUDBar/TopHUDLayout/RightArea/RightCC/PauseButton") as Button
	var pop := layout_root.get_node_or_null("TopHUDBar/TopHUDLayout/CenterArea/CenterVBox") as VBoxContainer
	var right_area := layout_root.get_node_or_null("TopHUDBar/TopHUDLayout/RightArea") as Control
	var left_area := layout_root.get_node_or_null("TopHUDBar/TopHUDLayout/LeftArea") as Control
	var center_area := layout_root.get_node_or_null("TopHUDBar/TopHUDLayout/CenterArea") as Control

	var pause_pos := Vector2(-1, -1)
	var pop_pos := Vector2(-1, -1)
	var ra_rect := Rect2()
	if pause != null: pause_pos = pause.global_position
	if pop != null: pop_pos = pop.global_position
	if right_area != null: ra_rect = Rect2(right_area.global_position, right_area.size)

	print("TOP_HUD_RUNTIME layout_parent=%s left_parent=%s center_parent=%s right_parent=%s pause_parent=%s pop_parent=%s pause_pos=(%.0f,%.0f) pop_pos=(%.0f,%.0f) right_rect=(%.0f,%.0f,%.0f,%.0f) viewport=%dx%d external_layout=true" % [
		layout_root.get_node_or_null("TopHUDBar/TopHUDLayout").get_parent().name if layout_root.get_node_or_null("TopHUDBar/TopHUDLayout") != null else "?",
		left_area.get_parent().name if left_area != null else "?",
		center_area.get_parent().name if center_area != null else "?",
		right_area.get_parent().name if right_area != null else "?",
		pause.get_parent().get_parent().name if pause != null else "?",
		pop.get_parent().name if pop != null else "?",
		pause_pos.x, pause_pos.y, pop_pos.x, pop_pos.y,
		ra_rect.position.x, ra_rect.position.y, ra_rect.size.x, ra_rect.size.y,
		get_viewport().size.x, get_viewport().size.y
	])


func _on_population_hover_entered() -> void:
	if not is_instance_valid(population_tooltip):
		return
	if not is_instance_valid(population_hover_area):
		return

	_hover_active = true

	# Update tooltip text via HexGrid's existing tax calculation
	var hex := _find_hex_grid_in_subviewport()
	if hex != null and hex.has_method("_update_housing_tooltip_text"):
		hex._update_housing_tooltip_text()

	# Show and wait for layout to settle
	population_tooltip.visible = true
	population_tooltip.reset_size()
	await get_tree().process_frame

	# Guard: exited was called during await
	if not _hover_active:
		return

	# Position below population bar, centered
	var population_rect: Rect2 = population_hover_area.get_global_rect()
	var tooltip_size: Vector2 = population_tooltip.size

	var desired_screen_position := Vector2(
		population_rect.get_center().x - tooltip_size.x * 0.5,
		population_rect.end.y + 8.0
	)
	population_tooltip.position = _clamp_panel_to_hud(_screen_to_hud(desired_screen_position), tooltip_size)


func _on_population_hover_exited() -> void:
	_hover_active = false
	if is_instance_valid(population_tooltip):
		population_tooltip.visible = false


func _find_label_recursive(parent: Node) -> Label:
	for c: Node in parent.get_children():
		var lbl := c as Label
		if lbl != null: return lbl
		var found := _find_label_recursive(c)
		if found != null: return found
	return null


func _setup_housing_modifier_sync(turn_ui: CanvasLayer) -> void:
	# Link the HousingModifierLabel to the HexGrid's tooltip text
	# Find the migrated housing_tooltip_label and copy its text
	var mod_lbl: Label = turn_ui.get_node_or_null("PopulationBlock/HousingModifierLabel") as Label
	var hex: Node = _find_hex_grid_in_subviewport()
	if mod_lbl != null and hex != null and hex.has_method("get_housing_tooltip_label"):
		var src: Label = hex.get_housing_tooltip_label() as Label
		if src != null:
			mod_lbl.text = src.text
		# Future: connect to a signal or override _update_housing_tooltip_text


func _find_hex_grid_in_subviewport() -> Node:
	if map_viewport == null: return null
	var w: Node = map_viewport.get_node_or_null("GameWorld2D")
	if w == null: return null
	return w.get_node_or_null("HexGrid")


func _find_turn_ui_in_subviewport() -> CanvasLayer:
	if map_viewport == null:
		return null
	var world: Node = map_viewport.get_node_or_null("GameWorld2D")
	if world == null:
		return null
	var hg: Node = world.get_node_or_null("HexGrid")
	if hg == null:
		return null
	var ui: Node = hg.get_node_or_null("TurnUI")
	if ui != null and ui is CanvasLayer:
		return ui as CanvasLayer
	return null


func _on_window_resized() -> void:
	if _viewport_resize_queued:
		return
	_viewport_resize_queued = true
	call_deferred("_refresh_viewport_dependent_state")
	return


func _on_map_subviewport_size_changed() -> void:
	var hex_grid := _find_hex_grid_in_subviewport()
	if hex_grid != null and hex_grid.has_method("notify_tabletop_viewport_resized"):
		hex_grid.call("notify_tabletop_viewport_resized")
	if screen_facing_unit_layer != null:
		screen_facing_unit_layer.refresh_positions()


func project_map_canvas_to_screen(map_canvas_position: Vector2) -> Dictionary:
	if input_bridge == null:
		return {"valid": false}
	return input_bridge.map_viewport_to_screen(map_canvas_position)


func unit_marker_to_map_viewport_pixel(unit: UnitMarker) -> Vector2:
	if map_viewport == null or unit == null:
		return Vector2(-1.0, -1.0)
	return map_world_to_viewport_pixel(unit.global_position)


func map_world_to_viewport_pixel(world_position: Vector2) -> Vector2:
	if map_viewport == null:
		return Vector2(-1.0, -1.0)
	return map_viewport.get_canvas_transform() * world_position


func screen_to_unit_layer_position(screen_position: Vector2) -> Vector2:
	if screen_facing_unit_layer == null:
		return screen_position
	return screen_facing_unit_layer.get_global_transform_with_canvas().affine_inverse() * screen_position


func _refresh_viewport_dependent_state() -> void:
	_viewport_resize_queued = false
	if map_viewport == null or not is_instance_valid(map_viewport):
		return
	var window_size := _current_runtime_window_size()
	var render_size := Vector2i(
		maxi(1, roundi(float(window_size.x) * subviewport_render_scale)),
		maxi(1, roundi(float(window_size.y) * subviewport_render_scale))
	)
	var size_changed := window_size != _last_runtime_window_size or render_size != _last_map_viewport_size
	if map_viewport.size != render_size:
		map_viewport.size = render_size
	if map_viewport.size_2d_override != window_size:
		map_viewport.size_2d_override = window_size
	map_viewport.size_2d_override_stretch = true
	_refresh_runtime_ui_layout()
	if size_changed:
		_last_runtime_window_size = window_size
		_last_map_viewport_size = render_size
		print("TABLETOP_VIEWPORT_RESIZE window=%dx%d subviewport=%dx%d logical=%dx%d" % [
			window_size.x, window_size.y, render_size.x, render_size.y,
			window_size.x, window_size.y
		])
	_fit_visible_surfaces()
	var hex_grid := _find_hex_grid_in_subviewport()
	if hex_grid != null and hex_grid.has_method("notify_tabletop_viewport_resized"):
		hex_grid.call("notify_tabletop_viewport_resized")


func _find_collision() -> CollisionShape3D:
	if map_plane == null: return null
	for c: Node in map_plane.get_children():
		var sb := c as StaticBody3D
		if sb == null: continue
		for cc: Node in sb.get_children():
			var cs := cc as CollisionShape3D
			if cs != null: return cs
	return null


func _setup_camera() -> void:
	if tabletop_camera == null or input_bridge == null: return
	_fit_camera_to_map()
	_log_map_state()
	print("TABLETOP_RENDER_STABLE window=%dx%d dist=%.1f" % [
		get_viewport().size.x, get_viewport().size.y, input_bridge.camera_distance
	])


func _fit_camera_to_map() -> void:
	if tabletop_camera == null or input_bridge == null or map_plane == null: return
	var pm: PlaneMesh = map_plane.mesh as PlaneMesh
	if pm == null: return
	var pr: float = deg_to_rad(input_bridge.pitch_degrees)
	var fr: float = deg_to_rad(input_bridge.camera_fov * 0.5)
	var hh: float = pm.size.y * 0.5 * (1.0 + camera_margin)
	var dist: float = hh / (tan(fr) * sin(pr))
	dist = clamp(dist, 3.0, 40.0)
	input_bridge.camera_distance = dist
	input_bridge._update_camera_position()


func _add_table_slab(aspect: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.08, 0.10, 1.0)
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	var slab := MeshInstance3D.new()
	slab.name = "TableSlab"
	slab.position = Vector3(0.0, -0.1, 0.0)
	var m := BoxMesh.new()
	m.size = Vector3(20.0, 0.2, 20.0)
	slab.mesh = m
	slab.material_override = mat
	add_child(slab)
	table_slab = slab
	# Fit to camera after a short delay so camera is ready
	call_deferred("_fit_visible_surfaces")


func _compute_camera_cover_rect() -> Rect2:
	"""Return XZ bounding box (pos=center, size=extent) of visible area on Y=0 plane."""
	if tabletop_camera == null:
		return Rect2(0.0, 0.0, 20.0, 20.0)

	var viewport_size: Vector2 = get_viewport().size
	if viewport_size.x <= 0 or viewport_size.y <= 0:
		return Rect2(0.0, 0.0, 20.0, 20.0)

	var plane_y: float = 0.0
	var corners: Array = [
		Vector2(0.0, 0.0),
		Vector2(viewport_size.x, 0.0),
		Vector2(0.0, viewport_size.y),
		Vector2(viewport_size.x, viewport_size.y)
	]

	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF

	for corner in corners:
		var origin: Vector3 = tabletop_camera.project_ray_origin(corner)
		var normal: Vector3 = tabletop_camera.project_ray_normal(corner)
		if abs(normal.y) < 0.0001:
			continue
		var t: float = (plane_y - origin.y) / normal.y
		var hit: Vector3 = origin + normal * t
		min_x = min(min_x, hit.x)
		max_x = max(max_x, hit.x)
		min_z = min(min_z, hit.z)
		max_z = max(max_z, hit.z)

	var cx: float = (min_x + max_x) * 0.5
	var cz: float = (min_z + max_z) * 0.5
	var sw: float = max_x - min_x
	var sd: float = max_z - min_z

	# Safety: clamp to reasonable bounds
	sw = max(sw, 0.1)
	sd = max(sd, 0.1)

	return Rect2(cx, cz, sw, sd)


func _fit_visible_surfaces() -> void:
	if tabletop_camera == null:
		return

	var visible: Rect2 = _compute_camera_cover_rect()
	var cx: float = visible.position.x
	var cz: float = visible.position.y
	var sw: float = visible.size.x
	var sd: float = visible.size.y

	# ── TableSlab: 20% overscan, at Y = -0.1 ─────────────────────────────
	if is_instance_valid(table_slab):
		var bm: BoxMesh = table_slab.mesh as BoxMesh
		if bm != null:
			var slab_sw: float = sw * 1.20
			var slab_sd: float = sd * 1.20
			bm.size = Vector3(slab_sw, 0.2, slab_sd)
			table_slab.position = Vector3(cx, -0.1, cz)

	# ── MapPlane: 10% overscan, at Y = 0.04 — UV stays fixed ──────────
	if not is_instance_valid(map_plane):
		return
	var pm: PlaneMesh = map_plane.mesh as PlaneMesh
	if pm == null:
		return

	var plane_sw: float = sw * 1.10
	var plane_sd: float = sd * 1.10
	pm.size = Vector2(plane_sw, plane_sd)

	# Update collision shape to match
	var col: CollisionShape3D = _find_collision()
	if col != null:
		col.shape = pm.create_trimesh_shape()

	# UV is NOT overridden here — fixed UV from _ready() handles the entire PlaneMesh uniformly.
	# Texture repeat is disabled, so UV outside [0,1] shows transparent → TableSlab.
	# The fixed UV with disabled repeat means the SubViewport texture appears exactly once.

	# Emit diagnostic once
	print("TABLETOP_SURFACE_DIAG slab_size=(%.1f,%.1f) plane_size=(%.1f,%.1f) visible=(%.1f,%.1f)" % [
		sw * 1.20, sd * 1.20,
		plane_sw, plane_sd,
		sw, sd
	])
	_log_map_state()


func _transform_tabletop_uv(hit_world: Vector3) -> Vector2:
	"""Convert a 3D hit position on MapPlane to SubViewport UV.
	Uses MapPlane AABB — must match material uv1_scale=(-1,-1,1) uv1_offset=(1,1,0).
	"""
	if map_plane == null:
		return Vector2(-1, -1)
	var local_hit: Vector3 = map_plane.to_local(hit_world)
	var bounds: AABB = map_plane.get_aabb()
	if bounds.size.x <= 0.001 or bounds.size.z <= 0.001:
		return Vector2(-1, -1)

	# Raw PlaneMesh UV: (0,0) at (-sw/2, -sd/2), (1,1) at (sw/2, sd/2)
	var u_raw: float = (local_hit.x - bounds.position.x) / bounds.size.x
	var v_raw: float = (local_hit.z - bounds.position.z) / bounds.size.z

	# Apply same transforms as fixed material UV: uv1_scale=(-1,-1,1), uv1_offset=(1,1,0)
	# display U = 1 - u_raw, display V = 1 - v_raw
	var u: float = u_raw
	var v: float = v_raw
	if TABLETOP_FLIP_X:
		u = 1.0 - u_raw
	v = 1.0 - v_raw
	return Vector2(u, v)


func _log_map_state() -> void:
	var flip_x := "false"
	var flip_y := "false"
	var zp := "null"
	var cd := "null"
	var c3_unchanged := "true"

	if plane_material != null:
		var su: float = plane_material.uv1_scale.x
		var sv: float = plane_material.uv1_scale.y
		flip_x = "true" if su < 0 else "false"
		flip_y = "true" if sv < 0 else "false"

	if is_instance_valid(map_viewport):
		zp = "%dx%d" % [map_viewport.size.x, map_viewport.size.y]

	# Try to read the 2D MapCamera zoom from SubViewport
	var hex_node: Node = _find_hex_grid_in_subviewport()
	if hex_node != null:
		var cam: Node = hex_node.get_node_or_null("../../MapCamera") as Node
		if cam != null and cam is Camera2D:
			var c2d := cam as Camera2D
			cd = "%.2f" % c2d.zoom.x

	print("TABLETOP_MAP_STATE uv_flip_x=%s uv_flip_y=%s subviewport_size=%s camera2d_zoom=%s camera3d_unchanged=%s" % [
		flip_x, flip_y, zp, cd, c3_unchanged
	])


func _diagnose_surfaces() -> void:
	"""Print current surface state for debugging."""
	var slab_s := "null"
	var slab_b := "null"
	var plane_s := "null"
	var viewport_t := "null"
	var bg := "null"

	if is_instance_valid(table_slab):
		var bm := table_slab.mesh as BoxMesh
		if bm != null:
			slab_s = "(%.1f,%.1f,%.1f)" % [bm.size.x, bm.size.y, bm.size.z]
			slab_b = "visible"
			if table_slab.material_override is StandardMaterial3D:
				var mat := table_slab.material_override as StandardMaterial3D
				if mat.albedo_color == Color(0.08, 0.08, 0.10, 1.0):
					slab_b = "dark_grey"
				elif mat.albedo_color == Color(1.0, 0.0, 0.0, 1.0):
					slab_b = "RED_DIAG"

	if is_instance_valid(map_plane):
		var pm := map_plane.mesh as PlaneMesh
		if pm != null:
			plane_s = "(%.1f,%.1f)" % [pm.size.x, pm.size.y]

	if is_instance_valid(map_viewport):
		viewport_t = "transparent_bg=%s" % ["true" if map_viewport.transparent_bg else "false"]

	if plane_material != null:
		bg = "uv_scale=(%.4f,%.4f) uv_offset=(%.4f,%.4f)" % [
			plane_material.uv1_scale.x, plane_material.uv1_scale.y,
			plane_material.uv1_offset.x, plane_material.uv1_offset.y
		]

	print("TABLETOP_SURFACE_DIAG slab_visible=%s slab_size=%s map_plane_size=%s viewport_transparent=%s uv=%s" % [
		slab_b, slab_s, plane_s, viewport_t, bg
	])


func _add_prototype_label() -> void:
	if not SHOW_TABLETOP_PROTOTYPE_LABEL:
		return
	var canvas := CanvasLayer.new()
	canvas.name = "PrototypeUI"
	canvas.layer = 10
	add_child(canvas)
	var label := Label.new()
	label.name = "PrototypeLabel"
	label.position = Vector2(16.0, 12.0)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.6))
	label.text = "TABLETOP PROTOTYPE"
	canvas.add_child(label)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_ESCAPE:
				if _has_open_interaction_modal():
					return
				get_tree().quit()
			KEY_F2:
				if input_bridge != null:
					input_bridge.toggle_top_down()
					_fit_camera_to_map()
					_fit_visible_surfaces()

	# Runtime surface diagnostic on F2
	if event is InputEventKey and event.pressed and event.keycode == KEY_F3:
		_diagnose_surfaces()


func _has_open_interaction_modal() -> bool:
	var roster := find_child("GeneralRosterPanel", true, false) as Control
	if roster != null and roster.visible:
		return true
	var general_info := find_child("GeneralPanel", true, false) as Control
	return general_info != null and general_info.visible
