extends Control

const MAIN_SCENE_PATH: String = "res://scenes/TabletopViewPrototype.tscn"
const CHAPTER_SELECT_PATH: String = "res://scenes/ChapterSelect.tscn"
const STAGE_DATA_PATH: String = "res://data/stages.json"
const GENERAL_REGISTRY := preload("res://scripts/generals/GeneralRegistry.gd")
const PORTRAIT_RESOLVER := preload("res://scripts/generals/GeneralPortraitResolver.gd")
const GENERAL_PORTRAIT_PLACEHOLDER := preload("res://assets/generals/portraits/general_placeholder.svg")
const RUNTIME_LOAD_TIMING := preload("res://scripts/RuntimeLoadTiming.gd")
const BATTLE_ASSET_PREWARMER := preload("res://scripts/BattleAssetPrewarmer.gd")
const CONTENT_SCALE: float = 1.5
const DRAG_THRESHOLD: float = 4.0
const DEBUG_MOUSE_TRACE := false
const MAIN_STAGE_POINT_SIZE: Vector2 = Vector2(112.0, 112.0)
const TUTORIAL_POINT_SIZE: Vector2 = MAIN_STAGE_POINT_SIZE
const BONADESK_STAGE_CENTER: Vector2 = Vector2(1090.0, 900.0)

@onready var map_viewport: ColorRect = $MapViewport
@onready var map_content: Control = $MapViewport/MapContent
@onready var map_drag_surface: ColorRect = $MapViewport/MapDragSurface
@onready var main_stage_point: Button = $MapViewport/MapContent/StageMarkerLayer/MainStagePoint
@onready var screen_mask: ColorRect = $HUDLayer/ScreenMask
@onready var stage_info_panel: PanelContainer = $HUDLayer/StageInfoPanel
@onready var stage_portrait_box: VBoxContainer = $HUDLayer/StageInfoPanel/InfoHBox/PortraitBox
@onready var stage_portrait: TextureRect = $HUDLayer/StageInfoPanel/InfoHBox/PortraitBox/PortraitFrame/Portrait
@onready var stage_general_name: Label = $HUDLayer/StageInfoPanel/InfoHBox/PortraitBox/GeneralName
@onready var start_button: Button = $HUDLayer/StageInfoPanel/InfoHBox/RightBox/StartButton
@onready var exit_button: Button = $HUDLayer/ExitButton

var is_dragging_map: bool = false
var drag_start_mouse: Vector2 = Vector2.ZERO
var drag_start_content_pos: Vector2 = Vector2.ZERO
var drag_moved: bool = false
var _setup_done: bool = false
var stage_definitions: Dictionary = {}
var general_registry: GeneralRegistry
var battle_asset_prewarmer: BattleAssetPrewarmer
var _start_switch_pending := false

func _ready() -> void:
	_load_stage_definitions()
	general_registry = GENERAL_REGISTRY.new()
	general_registry.load_registry()
	if map_viewport != null and not map_viewport.gui_input.is_connected(_on_map_viewport_gui_input):
		map_viewport.gui_input.connect(_on_map_viewport_gui_input)
	if screen_mask != null and not screen_mask.gui_input.is_connected(_on_screen_mask_gui_input):
		screen_mask.gui_input.connect(_on_screen_mask_gui_input)
	if main_stage_point != null and not main_stage_point.pressed.is_connected(_on_main_stage_point_pressed):
		main_stage_point.pressed.connect(_on_main_stage_point_pressed)
	if main_stage_point != null:
		main_stage_point.add_to_group("tutorial_stage_button")
	_connect_tutorial_points()
	if start_button != null and not start_button.pressed.is_connected(_on_start_button_pressed):
		start_button.pressed.connect(_on_start_button_pressed)
	if exit_button != null and not exit_button.pressed.is_connected(_on_exit_button_pressed):
		exit_button.pressed.connect(_on_exit_button_pressed)

	# UI mouse_filter
	if exit_button != null:
		exit_button.mouse_filter = Control.MOUSE_FILTER_STOP
		exit_button.z_index = 200
		exit_button.disabled = false
	if start_button != null:
		start_button.mouse_filter = Control.MOUSE_FILTER_STOP
	if stage_info_panel != null:
		stage_info_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	if map_viewport != null:
		map_viewport.mouse_filter = Control.MOUSE_FILTER_PASS
	if map_drag_surface != null:
		map_drag_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE

	call_deferred("_setup_map")

func _input(event: InputEvent) -> void:
	# 仅记录 GUI 命中目标，不在全局输入中处理、拦截或移动地图。
	if event is InputEventMouseButton:
		var mouse_button: InputEventMouseButton = event as InputEventMouseButton
		if mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_LEFT:
			_debug_print_click_target()

func _debug_print_click_target() -> void:
	var hovered: Control = get_viewport().gui_get_hovered_control()
	if hovered != null:
		print(
			"GUI_CLICK_TARGET=", hovered.get_path(),
			" class=", hovered.get_class(),
			" filter=", hovered.get_mouse_filter_with_override(),
			" recursive=", hovered.mouse_behavior_recursive
		)
	else:
		print("GUI_CLICK_TARGET=null")

func _setup_map() -> void:
	if not is_inside_tree():
		call_deferred("_setup_map")
		return
	if _setup_done:
		return
	_setup_done = true

	var vp_size: Vector2 = map_viewport.size
	if map_drag_surface != null:
		map_drag_surface.global_position = map_viewport.global_position + Vector2(0.0, 64.0)
		map_drag_surface.size = Vector2(vp_size.x, maxf(vp_size.y - 64.0, 0.0))

	var min_content: float = maxf(vp_size.x, 1400.0) * 1.5
	var mc_size: Vector2 = Vector2(min_content, min_content) if vp_size.x > 0 else Vector2(2000, 2000)
	map_content.size = mc_size
	map_content.position = (vp_size - mc_size) * 0.5

	# UI z_index 层级
	map_viewport.z_index = 0
	if map_drag_surface != null:
		map_drag_surface.z_index = 10
	screen_mask.z_index = 80
	stage_info_panel.z_index = 100
	exit_button.z_index = 200

	_layout_map_points()
	_debug_audit_stage_buttons()

	print("TUTORIAL_MAP_SIZE viewport=", vp_size, " content=", mc_size, " min=", vp_size - mc_size)

	if mc_size.x <= vp_size.x or mc_size.y <= vp_size.y:
		push_warning("Map content is not larger than viewport! content=", mc_size, " viewport=", vp_size)

func _layout_map_points() -> void:
	var center: Vector2 = map_content.size * 0.5
	var spacing: float = 110.0
	var tutorial_half: Vector2 = TUTORIAL_POINT_SIZE * 0.5

	var tps: Array = [
		$MapViewport/MapContent/StageMarkerLayer/TutorialPoint_01,
		$MapViewport/MapContent/StageMarkerLayer/TutorialPoint_02,
		$MapViewport/MapContent/StageMarkerLayer/TutorialPoint_03,
		$MapViewport/MapContent/StageMarkerLayer/TutorialPoint_04,
		$MapViewport/MapContent/StageMarkerLayer/TutorialPoint_05
	]
	for i in range(tps.size()):
		var tp: Button = tps[i] as Button
		if tp == null:
			continue
		tp.mouse_filter = Control.MOUSE_FILTER_STOP
		tp.disabled = true
		tp.mouse_default_cursor_shape = Control.CURSOR_ARROW
		var offset_x: float = float(i - 2) * spacing
		var vertical_offsets: Array[float] = [12.0, -6.0, 0.0, 6.0, -8.0]
		tp.position = center + Vector2(offset_x, vertical_offsets[i]) - tutorial_half

	if main_stage_point != null:
		main_stage_point.mouse_filter = Control.MOUSE_FILTER_STOP
		# Keep the flag anchored to the Bonadesk city position in the cropped world-map region.
		var main_center: Vector2 = BONADESK_STAGE_CENTER
		main_stage_point.position = main_center - MAIN_STAGE_POINT_SIZE * 0.5

func _connect_tutorial_points() -> void:
	for index in range(1, 6):
		var tutorial_point: Button = get_node_or_null("MapViewport/MapContent/StageMarkerLayer/TutorialPoint_%02d" % index) as Button
		if tutorial_point == null:
			continue
		tutorial_point.add_to_group("tutorial_stage_button")
		var callback: Callable = _on_tutorial_point_pressed.bind(tutorial_point, index)
		if not tutorial_point.pressed.is_connected(callback):
			tutorial_point.pressed.connect(callback)

func _clamp_map_content() -> void:
	if map_viewport == null or map_content == null:
		return
	var vp_size: Vector2 = map_viewport.size
	var mc_size: Vector2 = map_content.size
	var min_x: float = vp_size.x - mc_size.x
	var max_x: float = 0.0
	var min_y: float = vp_size.y - mc_size.y
	var max_y: float = 0.0
	var pos: Vector2 = map_content.position
	pos.x = clampf(pos.x, min_x, max_x)
	pos.y = clampf(pos.y, min_y, max_y)
	map_content.position = pos

func _on_map_viewport_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			is_dragging_map = true
			drag_start_mouse = mb.global_position
			drag_start_content_pos = map_content.position
			drag_moved = false
			if DEBUG_MOUSE_TRACE:
				print("MAP_DRAG_DOWN mouse=", mb.global_position)
			map_viewport.accept_event()
		elif not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if is_dragging_map:
				print("MAP_DRAG_UP moved=", drag_moved)
				is_dragging_map = false
			map_viewport.accept_event()

	if event is InputEventMouseMotion and is_dragging_map:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var delta: Vector2 = mm.global_position - drag_start_mouse
		if delta.length() > DRAG_THRESHOLD:
			drag_moved = true
			map_content.position = drag_start_content_pos + delta
			_clamp_map_content()
			if DEBUG_MOUSE_TRACE:
				print("MAP_DRAG_MOVE delta=", delta, " content_pos=", map_content.position)
		map_viewport.accept_event()

func _debug_audit_stage_buttons() -> void:
	var stage_buttons: Array[Button] = [main_stage_point]
	for index in range(1, 6):
		var tutorial_point: Button = get_node_or_null("MapViewport/MapContent/StageMarkerLayer/TutorialPoint_%02d" % index) as Button
		if tutorial_point != null:
			stage_buttons.append(tutorial_point)
	for button in stage_buttons:
		if button == null:
			continue
		print(
			"STAGE_BUTTON_AUDIT path=", button.get_path(),
			" rect=", button.get_global_rect(),
			" visible=", button.is_visible_in_tree(),
			" disabled=", button.disabled,
			" filter=", button.get_mouse_filter_with_override()
		)

func _on_main_stage_point_pressed() -> void:
	print("TUTORIAL_STAGE_PRESSED stage_id=0")
	_show_stage_info("tutorial_test")

func _on_tutorial_point_pressed(tutorial_point: Button, stage_id: int) -> void:
	if tutorial_point.disabled:
		return
	print("TUTORIAL_STAGE_PRESSED stage_id=", stage_id, " name=", tutorial_point.name)
	_show_stage_info("tutorial_test")

func _show_stage_info(stage_id: String) -> void:
	if battle_asset_prewarmer == null:
		battle_asset_prewarmer = BATTLE_ASSET_PREWARMER.new()
		add_child(battle_asset_prewarmer)
	battle_asset_prewarmer.prewarm_test_stage()
	_refresh_stage_featured_general(stage_id)
	if map_drag_surface != null:
		map_drag_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if screen_mask != null:
		screen_mask.show()
	if stage_info_panel != null:
		stage_info_panel.show()


func _load_stage_definitions() -> void:
	var file := FileAccess.open(STAGE_DATA_PATH, FileAccess.READ)
	if file == null:
		push_warning("TutorialMap: cannot read stage data %s" % STAGE_DATA_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		stage_definitions = (parsed as Dictionary).get("stages", {}) as Dictionary


func _refresh_stage_featured_general(stage_id: String) -> void:
	if stage_portrait_box == null:
		return
	var stage: Dictionary = stage_definitions.get(stage_id, {}) as Dictionary
	var featured_general_id := String(stage.get("featured_general_id", ""))
	if featured_general_id.is_empty() or general_registry == null:
		stage_portrait_box.hide()
		return
	var general := general_registry.general_for_id(featured_general_id)
	if general.is_empty():
		stage_portrait_box.hide()
		push_warning("TutorialMap: featured general is not registered: %s" % featured_general_id)
		return
	var portrait := PORTRAIT_RESOLVER.texture_for(general)
	if portrait == null:
		push_warning("TutorialMap: featured general portrait is missing: %s" % featured_general_id)
		portrait = GENERAL_PORTRAIT_PLACEHOLDER
	stage_portrait.texture = portrait
	stage_general_name.text = String(general.get("display_name", featured_general_id))
	stage_portrait_box.show()

func _on_screen_mask_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if screen_mask != null:
			screen_mask.hide()
		if stage_info_panel != null:
			stage_info_panel.hide()

func _on_start_button_pressed() -> void:
	if _start_switch_pending:
		return
	# Tutorial intentionally uses HexGrid's legacy fallback map, even after a
	# previous chapter battle has populated the shared context.
	var battle_context: Node = get_node_or_null("/root/BattleContext")
	if battle_context != null and battle_context.has_method("clear"):
		battle_context.call("clear")
	print("TUTORIAL_START_PRESSED")
	RUNTIME_LOAD_TIMING.begin()
	_start_switch_pending = true
	var tabletop_scene := battle_asset_prewarmer.cached_tabletop_scene() if battle_asset_prewarmer != null else null
	if tabletop_scene == null and battle_asset_prewarmer != null:
		start_button.disabled = true
		start_button.text = "正在部署部队…"
		tabletop_scene = await battle_asset_prewarmer.tabletop_scene_ready
	if tabletop_scene == null:
		push_error("TutorialMap: Tabletop prewarm is unavailable")
		_start_switch_pending = false
		return
	print("BATTLE_START_CACHE_STATE textures_ready=true packed_scene_ready=true")
	RUNTIME_LOAD_TIMING.mark("T_BEFORE_TREE_SWITCH")
	RUNTIME_LOAD_TIMING.mark("T_SCENE_CHANGE_REQUEST")
	get_tree().change_scene_to_packed(tabletop_scene)

func _on_exit_button_pressed() -> void:
	print("EXIT_BUTTON_PRESSED")
	if ResourceLoader.exists(CHAPTER_SELECT_PATH):
		var result: Error = get_tree().change_scene_to_file(CHAPTER_SELECT_PATH)
		if result != OK:
			push_error("Tutorial exit scene change failed: ", result)
	else:
		push_error("Tutorial exit target scene does not exist: ", CHAPTER_SELECT_PATH)


func _exit_tree() -> void:
	RUNTIME_LOAD_TIMING.mark("T_TUTORIAL_EXIT_TREE_BEGIN")


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		RUNTIME_LOAD_TIMING.mark("T_TUTORIAL_PREDELETE")
