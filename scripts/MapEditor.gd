extends Control

const HexMathScript := preload("res://scripts/HexMath.gd")
const EDITOR_HEX_TILE_SCRIPT := preload("res://scripts/EditorHexTile.gd")
const TERRAIN_SWATCH_SCRIPT := preload("res://scripts/TerrainSwatch.gd")
const UNIT_SWATCH_SCRIPT := preload("res://scripts/UnitSwatch.gd")
const MAP_EDITOR_DOCUMENT_SCRIPT := preload("res://scripts/map_editor/MapEditorDocument.gd")
const MAP_EDITOR_HOME_SCRIPT := preload("res://scripts/map_editor/MapEditorHome.gd")
const MAP_EDITOR_VALIDATOR_SCRIPT := preload("res://scripts/map_editor/MapEditorValidator.gd")

const START_MENU_SCENE_PATH: String = "res://scenes/StartMenu.tscn"
const UNITS_PATH: String = "res://data/units.json"
const UNIT_DATABASE_SCRIPT := preload("res://scripts/unit_system/UnitDatabase.gd")
const GENERAL_REGISTRY_SCRIPT := preload("res://scripts/generals/GeneralRegistry.gd")
const TERRAINS_PATH: String = "res://data/terrains.json"
const EDITOR_MAP_PATH: String = "res://data/maps/editor_test_map.json"
const EDITOR_MAP_DIRECTORY: String = "res://data/maps/editor_maps"
const DEFAULT_EDITOR_MAP_WIDTH: int = 50
const DEFAULT_EDITOR_MAP_HEIGHT: int = 50
const MIN_EDITOR_MAP_DIMENSION: int = 10
const MAX_EDITOR_MAP_DIMENSION: int = 120
const MIN_EDITOR_ZOOM: float = 0.4
const MAX_EDITOR_ZOOM: float = 2.5
const EDITOR_ZOOM_STEP: float = 1.12
const EDITOR_DRAG_THRESHOLD: float = 5.0
const EDITOR_WORKSPACE_MARGIN_RATIO: float = 0.25
const HEX_RADIUS: float = 18.0
const LEFT_TERRAIN_PANEL_WIDTH: float = 224.0
const LEFT_TERRAIN_BUTTON_WIDTH: float = 208.0
const LEFT_TERRAIN_BUTTON_HEIGHT: float = 52.0
const LEFT_TERRAIN_PANEL_PADDING: float = 8.0
const FALLBACK_TOOLBAR_HEIGHT: float = 64.0

# Display-only wording; terrain definitions and ordering still come from
# data/terrains.json.
const TERRAIN_DISPLAY_NAME_OVERRIDES := {
	"plain": "平原",
	"sand": "沙地",
	"dune": "沙丘",
	"oasis": "绿洲",
	"forest": "森林",
	"rainforest": "雨林",
	"hill": "丘陵",
	"forest_hill": "丘陵森林",
	"rainforest_hill": "丘陵雨林",
	"mountain": "山地",
	"high_mountain": "高耸山脉",
	"water": "水域",
	"lake": "湖泊",
	"ocean_shallow": "近海",
	"ocean_deep": "深海"
}

const NEW_MAP_PRESETS := [
	{"label": "小型", "width": 30, "height": 30},
	{"label": "标准", "width": 50, "height": 50},
	{"label": "大型", "width": 75, "height": 60},
	{"label": "超大型", "width": 100, "height": 75},
	{"label": "巨型", "width": 100, "height": 100},
	{"label": "正式测试", "width": 69, "height": 54}
]
@onready var back_button: Button = $Root/Toolbar/MarginContainer/ToolbarRow/BackButton
@onready var root_box: VBoxContainer = $Root
@onready var toolbar_panel: PanelContainer = $Root/Toolbar
@onready var toolbar_row: HBoxContainer = $Root/Toolbar/MarginContainer/ToolbarRow
@onready var editor_area: Panel = $Root/EditorArea

var terrain_config: Dictionary = {}
var unit_config: Dictionary = {}
var general_config: Dictionary = {}
var general_registry: GeneralRegistry = null
var editor_map_data: Dictionary = {}
var editor_document: MapEditorDocument = null
var editor_validator: MapEditorValidator = null
var editor_tiles: Dictionary = {}
var editor_valid_tile_keys: Dictionary = {}
var editor_units: Array[Dictionary] = []
var editor_cities: Dictionary = {}
var editor_provinces: Array[Dictionary] = []
var hex_nodes: Dictionary = {}
var unit_markers: Dictionary = {}
var terrain_palette_ids: Array[String] = []
var current_mode: String = "terrain"
var current_terrain: String = ""
var faction_option: OptionButton = null
var unit_option: OptionButton = null
var general_option: OptionButton = null
var city_type_option: OptionButton = null
var city_owner_option: OptionButton = null
var province_option: OptionButton = null
var province_new_button: Button = null
var province_template_button: Button = null
var province_building_option: OptionButton = null
var province_building_button: Button = null
var active_province_index: int = 0
var delete_unit_button: Button = null
var delete_city_button: Button = null
var status_label: Label = null
var validate_button: Button = null
var terrain_palette_panel: PanelContainer = null
var terrain_palette_scroll: ScrollContainer = null
var terrain_palette_panel_margin: MarginContainer = null
var terrain_palette_margin: MarginContainer = null
var terrain_palette_box: VBoxContainer = null
var inspector_panel: PanelContainer = null
var inspector_title: Label = null
var inspector_body: Label = null
var terrain_option_buttons: Dictionary = {}
var unit_option_buttons: Dictionary = {}
var terrain_preview_cache: Dictionary = {}
var unit_preview_cache: Dictionary = {}
var unit_faction_filter: OptionButton = null
var selected_unit_palette_id: String = ""
var palette_title_label: Label = null
var palette_kind: String = "terrain"
var map_root: Node2D = null
var new_map_button: Button = null
var new_map_dialog: Window = null
var new_map_name_edit: LineEdit = null
var new_map_preset_option: OptionButton = null
var new_map_width_spin: SpinBox = null
var new_map_height_spin: SpinBox = null
var new_map_initial_terrain_option: OptionButton = null
var new_map_warning_label: Label = null
var home_page: MapEditorHome = null
var rename_dialog: Window = null
var rename_map_edit: LineEdit = null
var rename_map_path: String = ""
var delete_confirmation: ConfirmationDialog = null
var delete_map_path: String = ""
var delete_map_name: String = ""
var validation_dialog: AcceptDialog = null
var city_delete_confirmation: ConfirmationDialog = null
var pending_city_delete_q: int = 0
var pending_city_delete_r: int = 0
var unit_delete_confirmation: ConfirmationDialog = null
var pending_unit_delete_q: int = 0
var pending_unit_delete_r: int = 0
var editor_map_width: int = DEFAULT_EDITOR_MAP_WIDTH
var editor_map_height: int = DEFAULT_EDITOR_MAP_HEIGHT
var current_map_path: String = EDITOR_MAP_PATH
var editor_zoom: float = 1.0
var is_editor_panning: bool = false
var last_pan_mouse_position: Vector2 = Vector2.ZERO
var left_press_pending: bool = false
var left_press_start_mouse: Vector2 = Vector2.ZERO
var terrain_palette_open: bool = false


func _ready() -> void:
	back_button.pressed.connect(_on_back_button_pressed)
	_apply_editor_layout_bounds()
	get_viewport().size_changed.connect(_apply_editor_layout_bounds)
	_load_terrain_config()
	_load_unit_config()
	editor_validator = MAP_EDITOR_VALIDATOR_SCRIPT.new() as MapEditorValidator
	editor_validator.load_reference_data(TERRAINS_PATH, UNITS_PATH)
	general_registry = GENERAL_REGISTRY_SCRIPT.new() as GeneralRegistry
	general_registry.load_registry()
	general_registry.name = "MapEditorGeneralRegistry"
	add_child(general_registry)
	general_config = general_registry.generals.duplicate(true)
	_setup_toolbar()
	_create_terrain_palette()
	_create_inspector()
	_setup_hex_editor_map()
	_load_editor_map()
	_set_mode("terrain")
	_create_home_page()
	_show_home_page()


func _create_home_page() -> void:
	home_page = MAP_EDITOR_HOME_SCRIPT.new() as MapEditorHome
	home_page.name = "MapEditorHome"
	home_page.open_map_requested.connect(_open_editor_map_from_home)
	home_page.new_map_requested.connect(_show_new_map_dialog)
	home_page.rename_map_requested.connect(_show_rename_map_dialog)
	home_page.delete_map_requested.connect(_show_delete_map_confirmation)
	add_child(home_page)
	home_page.move_to_front()


func _show_home_page() -> void:
	if root_box != null:
		root_box.visible = false
	if terrain_palette_panel != null:
		terrain_palette_panel.visible = false
	if inspector_panel != null:
		inspector_panel.visible = false
	if home_page != null:
		home_page.visible = true
		home_page.move_to_front()
		home_page.set_maps(_scan_editor_maps())


func _show_workspace_page() -> void:
	if home_page != null:
		home_page.visible = false
	if root_box != null:
		root_box.visible = true
	if inspector_panel != null:
		inspector_panel.visible = true
	_set_mode(current_mode)


func _scan_editor_maps() -> Array:
	var records: Array = []
	var paths: Array[String] = []
	var directory: DirAccess = DirAccess.open(EDITOR_MAP_DIRECTORY)
	if directory != null:
		for file_name: String in directory.get_files():
			if file_name.to_lower().ends_with(".json"):
				paths.append("%s/%s" % [EDITOR_MAP_DIRECTORY, file_name])
	if FileAccess.file_exists(EDITOR_MAP_PATH) and not paths.has(EDITOR_MAP_PATH):
		paths.append(EDITOR_MAP_PATH)
	paths.sort()
	for map_path: String in paths:
		var document: MapEditorDocument = MAP_EDITOR_DOCUMENT_SCRIPT.new() as MapEditorDocument
		if not document.load_from_path(map_path):
			continue
		records.append({
			"path": map_path,
			"name": document.map_display_name(),
			"width": int(document.data.get("width", 0)),
			"height": int(document.data.get("height", 0))
		})
	return records


func _open_editor_map_from_home(map_path: String) -> void:
	_load_editor_map(map_path)
	_show_workspace_page()
	_update_status("已打开地图：%s" % String(editor_map_data.get("name", map_path)))


func _show_rename_map_dialog(map_path: String, current_name: String) -> void:
	if rename_dialog == null:
		rename_dialog = Window.new()
		rename_dialog.name = "RenameMapDialog"
		rename_dialog.title = "重命名地图"
		rename_dialog.size = Vector2i(420, 190)
		rename_dialog.min_size = Vector2i(420, 190)
		rename_dialog.exclusive = true
		rename_dialog.transient = true
		rename_dialog.close_requested.connect(rename_dialog.hide)
		var margin: MarginContainer = MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 20)
		margin.add_theme_constant_override("margin_top", 18)
		margin.add_theme_constant_override("margin_right", 20)
		margin.add_theme_constant_override("margin_bottom", 18)
		rename_dialog.add_child(margin)
		var content: VBoxContainer = VBoxContainer.new()
		content.add_theme_constant_override("separation", 12)
		margin.add_child(content)
		var label: Label = Label.new()
		label.text = "地图名称"
		content.add_child(label)
		rename_map_edit = LineEdit.new()
		rename_map_edit.custom_minimum_size = Vector2(0, 34)
		content.add_child(rename_map_edit)
		var buttons: HBoxContainer = HBoxContainer.new()
		buttons.alignment = BoxContainer.ALIGNMENT_END
		buttons.add_theme_constant_override("separation", 8)
		content.add_child(buttons)
		var cancel: Button = Button.new()
		cancel.text = "取消"
		cancel.pressed.connect(rename_dialog.hide)
		buttons.add_child(cancel)
		var confirm: Button = Button.new()
		confirm.text = "确定"
		confirm.pressed.connect(_confirm_rename_map)
		buttons.add_child(confirm)
		add_child(rename_dialog)
	rename_map_path = map_path
	rename_map_edit.text = current_name
	rename_dialog.popup_centered()


func _confirm_rename_map() -> void:
	if rename_dialog == null or rename_map_edit == null:
		return
	var next_name: String = rename_map_edit.text.strip_edges()
	if next_name.is_empty():
		return
	var document: MapEditorDocument = MAP_EDITOR_DOCUMENT_SCRIPT.new() as MapEditorDocument
	if document.load_from_path(rename_map_path):
		document.data["name"] = next_name
		document.save_to_path(rename_map_path)
	rename_dialog.hide()
	if home_page != null and home_page.visible:
		home_page.set_maps(_scan_editor_maps())


func _show_delete_map_confirmation(map_path: String, map_name: String) -> void:
	delete_map_path = map_path
	delete_map_name = map_name
	if delete_confirmation == null:
		delete_confirmation = ConfirmationDialog.new()
		delete_confirmation.name = "DeleteMapConfirmation"
		delete_confirmation.title = "删除地图"
		delete_confirmation.confirmed.connect(_confirm_delete_map)
		add_child(delete_confirmation)
	delete_confirmation.dialog_text = "确定删除地图“%s”吗？此操作不可恢复。" % map_name
	delete_confirmation.popup_centered()


func _confirm_delete_map() -> void:
	if delete_map_path.is_empty() or not delete_map_path.begins_with(EDITOR_MAP_DIRECTORY + "/"):
		return
	var absolute_path: String = ProjectSettings.globalize_path(delete_map_path)
	if FileAccess.file_exists(delete_map_path):
		DirAccess.remove_absolute(absolute_path)
	delete_map_path = ""
	delete_map_name = ""
	if home_page != null and home_page.visible:
		home_page.set_maps(_scan_editor_maps())


func _apply_editor_layout_bounds() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0

	if root_box != null:
		root_box.set_anchors_preset(Control.PRESET_FULL_RECT)
		root_box.offset_left = 0.0
		root_box.offset_top = 0.0
		root_box.offset_right = 0.0
		root_box.offset_bottom = 0.0
	_position_left_terrain_palette()
	_position_inspector()


func _on_back_button_pressed() -> void:
	_show_home_page()


func _unhandled_input(event: InputEvent) -> void:
	if map_root == null:
		return

	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if _is_mouse_over_editor_ui(mouse_event.position):
			return
		if _handle_editor_mouse_button(mouse_event):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var motion_event: InputEventMouseMotion = event as InputEventMouseMotion
		if _is_mouse_over_editor_ui(motion_event.position):
			return
		if is_editor_panning:
			var mouse_position: Vector2 = motion_event.position
			map_root.position += mouse_position - last_pan_mouse_position
			_clamp_editor_map_position()
			last_pan_mouse_position = mouse_position
			get_viewport().set_input_as_handled()
		elif _is_mouse_in_editor_area(motion_event.position):
			_update_hover_status_at_position(motion_event.position)


func _load_terrain_config() -> void:
	var file: FileAccess = FileAccess.open(TERRAINS_PATH, FileAccess.READ)
	if file == null:
		push_warning("Could not open terrain config: %s" % TERRAINS_PATH)
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Invalid terrain config JSON: %s" % TERRAINS_PATH)
		return
	terrain_config = parsed as Dictionary

	terrain_palette_ids = []
	for terrain_id_value: Variant in terrain_config.keys():
		var terrain_id: String = String(terrain_id_value)
		if not _is_palette_excluded_terrain(terrain_id, terrain_config.get(terrain_id, {}) as Dictionary):
			terrain_palette_ids.append(terrain_id)
	print("Loaded terrain buttons: ", terrain_palette_ids.size(), " ids=", terrain_palette_ids)


func _load_unit_config() -> void:
	var database: UnitDatabase = UNIT_DATABASE_SCRIPT.new()
	database.load_database(UNITS_PATH)
	unit_config = database.all_units()
	for validation_error: Dictionary in database.validation_errors:
		push_error("Unit data error: %s" % str(validation_error))


func _setup_toolbar() -> void:
	root_box.mouse_filter = Control.MOUSE_FILTER_PASS
	toolbar_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	toolbar_panel.z_index = 100
	toolbar_row.mouse_filter = Control.MOUSE_FILTER_PASS
	var toolbar_margin: MarginContainer = toolbar_panel.get_node_or_null("MarginContainer") as MarginContainer
	if toolbar_margin != null:
		toolbar_margin.add_theme_constant_override("margin_left", 20)
		toolbar_margin.add_theme_constant_override("margin_right", 12)
	var title_label: Label = toolbar_row.get_node_or_null("TitleLabel") as Label
	if title_label != null:
		title_label.text = "\u5730\u56fe\u7f16\u8f91\u5668"
		title_label.custom_minimum_size = Vector2(170.0, 36.0)
	back_button.text = "地图列表"
	back_button.disabled = false
	back_button.mouse_filter = Control.MOUSE_FILTER_STOP
	var terrain_button: Button = toolbar_row.get_node_or_null("TerrainButton") as Button
	if terrain_button != null:
		terrain_button.text = "地形"
	var city_button: Button = toolbar_row.get_node_or_null("CityButton") as Button
	if city_button != null:
		city_button.text = "城市"
	var road_button: Button = toolbar_row.get_node_or_null("RoadButton") as Button
	if road_button != null:
		road_button.text = "道路"
	var river_button: Button = toolbar_row.get_node_or_null("RiverButton") as Button
	if river_button != null:
		river_button.text = "河流"
	var save_button_label: Button = toolbar_row.get_node_or_null("SaveButton") as Button
	if save_button_label != null:
		save_button_label.text = "保存"
	var load_button_label: Button = toolbar_row.get_node_or_null("LoadButton") as Button
	if load_button_label != null:
		load_button_label.text = "读取"
	_connect_terrain_tool_button()
	_connect_mode_button("CityButton", "city")
	_set_disabled_toolbar_button("RoadButton", "道路编辑暂未开放")
	_set_disabled_toolbar_button("RiverButton", "河流编辑暂未开放")

	var unit_button: Button = _get_or_create_toolbar_button("UnitButton", "单位")
	unit_button.disabled = false
	unit_button.mouse_filter = Control.MOUSE_FILTER_STOP
	unit_button.pressed.connect(_on_mode_button_pressed.bind("unit"))

	var province_button: Button = _get_or_create_toolbar_button("ProvinceButton", "行省")
	province_button.disabled = false
	province_button.mouse_filter = Control.MOUSE_FILTER_STOP
	province_button.pressed.connect(_on_mode_button_pressed.bind("province"))

	var save_button: Button = toolbar_row.get_node_or_null("SaveButton") as Button
	if save_button != null:
		save_button.disabled = false
		save_button.mouse_filter = Control.MOUSE_FILTER_STOP
		save_button.pressed.connect(_save_editor_map)

	var load_button: Button = toolbar_row.get_node_or_null("LoadButton") as Button
	if load_button != null:
		load_button.disabled = false
		load_button.mouse_filter = Control.MOUSE_FILTER_STOP
		load_button.pressed.connect(_on_load_map_button_pressed)

	new_map_button = _get_or_create_toolbar_button("NewMapButton", "新建地图")
	new_map_button.disabled = false
	new_map_button.mouse_filter = Control.MOUSE_FILTER_STOP
	new_map_button.pressed.connect(_show_new_map_dialog)

	validate_button = _get_or_create_toolbar_button("ValidateButton", "校验")
	validate_button.disabled = false
	validate_button.mouse_filter = Control.MOUSE_FILTER_STOP
	validate_button.pressed.connect(_validate_current_map)

	faction_option = OptionButton.new()
	faction_option.name = "FactionOption"
	faction_option.custom_minimum_size = Vector2(92.0, 36.0)
	faction_option.add_item("王国")
	faction_option.set_item_metadata(0, "kingdom")
	faction_option.add_item("氏族")
	faction_option.set_item_metadata(1, "clan")
	faction_option.item_selected.connect(_on_faction_selected)
	toolbar_row.add_child(faction_option)

	unit_option = OptionButton.new()
	unit_option.name = "UnitOption"
	unit_option.custom_minimum_size = Vector2(160.0, 36.0)
	toolbar_row.add_child(unit_option)

	general_option = OptionButton.new()
	general_option.name = "GeneralOption"
	general_option.custom_minimum_size = Vector2(150.0, 36.0)
	general_option.visible = false
	toolbar_row.add_child(general_option)
	_rebuild_general_options()

	delete_unit_button = Button.new()
	delete_unit_button.name = "DeleteUnitButton"
	delete_unit_button.text = "删除单位"
	delete_unit_button.custom_minimum_size = Vector2(92.0, 36.0)
	delete_unit_button.disabled = false
	delete_unit_button.mouse_filter = Control.MOUSE_FILTER_STOP
	delete_unit_button.pressed.connect(_on_mode_button_pressed.bind("unit_delete"))
	toolbar_row.add_child(delete_unit_button)

	province_option = OptionButton.new()
	province_option.name = "ProvinceOption"
	province_option.custom_minimum_size = Vector2(150.0, 36.0)
	province_option.visible = false
	province_option.item_selected.connect(_on_province_selected)
	toolbar_row.add_child(province_option)
	province_new_button = Button.new()
	province_new_button.name = "NewProvinceButton"
	province_new_button.text = "新行省"
	province_new_button.custom_minimum_size = Vector2(84.0, 36.0)
	province_new_button.visible = false
	province_new_button.pressed.connect(_create_editor_province)
	toolbar_row.add_child(province_new_button)
	province_template_button = Button.new()
	province_template_button.name = "ProvinceTemplateButton"
	province_template_button.text = "行省模板"
	province_template_button.custom_minimum_size = Vector2(92.0, 36.0)
	province_template_button.visible = false
	province_template_button.pressed.connect(_show_province_template_dialog)
	toolbar_row.add_child(province_template_button)
	province_building_option = OptionButton.new()
	province_building_option.name = "ProvinceBuildingOption"
	province_building_option.custom_minimum_size = Vector2(150.0, 36.0)
	province_building_option.visible = false
	toolbar_row.add_child(province_building_option)
	province_building_button = Button.new()
	province_building_button.name = "ProvinceBuildingButton"
	province_building_button.text = "放置建筑"
	province_building_button.custom_minimum_size = Vector2(92.0, 36.0)
	province_building_button.visible = false
	province_building_button.pressed.connect(_on_mode_button_pressed.bind("province_building"))
	toolbar_row.add_child(province_building_button)
	_rebuild_province_building_options()
	delete_city_button = Button.new()
	delete_city_button.name = "DeleteCityButton"
	delete_city_button.text = "删除城市"
	delete_city_button.custom_minimum_size = Vector2(92.0, 36.0)
	delete_city_button.visible = false
	delete_city_button.pressed.connect(_on_mode_button_pressed.bind("city_delete"))
	toolbar_row.add_child(delete_city_button)
	city_type_option = OptionButton.new()
	city_type_option.name = "CityTypeOption"
	city_type_option.custom_minimum_size = Vector2(140.0, 36.0)
	city_type_option.visible = false
	for city_type: Dictionary in [
		{"id": "neutral_town", "name": "中立城镇", "max": 3},
		{"id": "kingdom_capital", "name": "王国首都", "max": 6},
		{"id": "clan_stronghold", "name": "氏族据点", "max": 4}
	]:
		var city_type_index: int = city_type_option.item_count
		city_type_option.add_item(String(city_type["name"]))
		city_type_option.set_item_metadata(city_type_index, city_type)
	toolbar_row.add_child(city_type_option)
	city_owner_option = OptionButton.new()
	city_owner_option.name = "CityOwnerOption"
	city_owner_option.custom_minimum_size = Vector2(100.0, 36.0)
	city_owner_option.visible = false
	city_owner_option.add_item("中立")
	city_owner_option.set_item_metadata(0, "neutral")
	city_owner_option.add_item("王国")
	city_owner_option.set_item_metadata(1, "kingdom")
	city_owner_option.add_item("氏族")
	city_owner_option.set_item_metadata(2, "clan")
	toolbar_row.add_child(city_owner_option)

	status_label = Label.new()
	status_label.name = "EditorStatusLabel"
	status_label.custom_minimum_size = Vector2(260.0, 36.0)
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toolbar_row.add_child(status_label)

	_rebuild_unit_options()


func _connect_mode_button(button_name: String, mode: String) -> void:
	var button: Button = toolbar_row.get_node(button_name) as Button
	if button != null:
		button.disabled = false
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.pressed.connect(_on_mode_button_pressed.bind(mode))


func _set_disabled_toolbar_button(button_name: String, tooltip: String) -> void:
	var button: Button = toolbar_row.get_node_or_null(button_name) as Button
	if button != null:
		button.disabled = true
		button.tooltip_text = tooltip
		button.mouse_filter = Control.MOUSE_FILTER_STOP


func _connect_terrain_tool_button() -> void:
	var button: Button = toolbar_row.get_node("TerrainButton") as Button
	if button != null:
		button.disabled = false
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.pressed.connect(_on_terrain_tool_pressed)


func _on_mode_button_pressed(mode: String) -> void:
	print("%s tool button pressed" % _mode_display_name(mode))
	_set_mode(mode)


func _on_load_map_button_pressed() -> void:
	print("Load map button pressed")
	_load_editor_map()


func _show_new_map_dialog() -> void:
	if new_map_dialog == null:
		_new_map_dialog_setup()
	new_map_name_edit.text = "新地图"
	new_map_preset_option.select(1)
	_on_new_map_preset_selected(1)
	new_map_initial_terrain_option.select(maxi(0, _terrain_palette_index("plain")))
	new_map_dialog.popup_centered()


func _new_map_dialog_setup() -> void:
	new_map_dialog = Window.new()
	new_map_dialog.name = "NewMapDialog"
	new_map_dialog.title = "新建地图"
	new_map_dialog.size = Vector2i(460, 420)
	new_map_dialog.min_size = Vector2i(460, 420)
	new_map_dialog.exclusive = true
	new_map_dialog.transient = true
	new_map_dialog.close_requested.connect(new_map_dialog.hide)
	add_child(new_map_dialog)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 18)
	new_map_dialog.add_child(margin)

	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)

	var title: Label = Label.new()
	title.text = "新建地图"
	title.add_theme_font_size_override("font_size", 22)
	content.add_child(title)

	var form: GridContainer = GridContainer.new()
	form.columns = 2
	form.add_theme_constant_override("h_separation", 14)
	form.add_theme_constant_override("v_separation", 10)
	content.add_child(form)

	new_map_name_edit = LineEdit.new()
	new_map_name_edit.custom_minimum_size = Vector2(280, 34)
	_add_new_map_form_row(form, "地图名称", new_map_name_edit)

	new_map_preset_option = OptionButton.new()
	new_map_preset_option.custom_minimum_size = Vector2(280, 34)
	for preset: Dictionary in NEW_MAP_PRESETS:
		var preset_index: int = new_map_preset_option.item_count
		new_map_preset_option.add_item("%s  %d × %d" % [preset["label"], int(preset["width"]), int(preset["height"])])
		new_map_preset_option.set_item_metadata(preset_index, preset)
	var custom_index: int = new_map_preset_option.item_count
	new_map_preset_option.add_item("自定义")
	new_map_preset_option.set_item_metadata(custom_index, {"custom": true})
	new_map_preset_option.item_selected.connect(_on_new_map_preset_selected)
	_add_new_map_form_row(form, "地图尺寸", new_map_preset_option)

	new_map_width_spin = _create_map_dimension_spin()
	_add_new_map_form_row(form, "宽度", new_map_width_spin)
	new_map_height_spin = _create_map_dimension_spin()
	_add_new_map_form_row(form, "高度", new_map_height_spin)
	new_map_width_spin.value_changed.connect(_on_new_map_dimension_changed)
	new_map_height_spin.value_changed.connect(_on_new_map_dimension_changed)

	new_map_initial_terrain_option = OptionButton.new()
	new_map_initial_terrain_option.custom_minimum_size = Vector2(280, 34)
	for terrain_id: String in terrain_palette_ids:
		var terrain_index: int = new_map_initial_terrain_option.item_count
		new_map_initial_terrain_option.add_item(_terrain_display_name(terrain_id))
		new_map_initial_terrain_option.set_item_metadata(terrain_index, terrain_id)
	_add_new_map_form_row(form, "初始地形", new_map_initial_terrain_option)

	new_map_warning_label = Label.new()
	new_map_warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	new_map_warning_label.add_theme_color_override("font_color", Color(0.85, 0.58, 0.12, 1.0))
	content.add_child(new_map_warning_label)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 10)
	content.add_child(buttons)

	var cancel_button: Button = Button.new()
	cancel_button.text = "取消"
	cancel_button.custom_minimum_size = Vector2(88, 36)
	cancel_button.pressed.connect(new_map_dialog.hide)
	buttons.add_child(cancel_button)

	var create_button: Button = Button.new()
	create_button.text = "创建"
	create_button.custom_minimum_size = Vector2(88, 36)
	create_button.pressed.connect(_create_new_map_from_dialog)
	buttons.add_child(create_button)


func _add_new_map_form_row(form: GridContainer, label_text: String, control: Control) -> void:
	var label: Label = Label.new()
	label.text = label_text
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	form.add_child(label)
	form.add_child(control)


func _create_map_dimension_spin() -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = MIN_EDITOR_MAP_DIMENSION
	spin.max_value = MAX_EDITOR_MAP_DIMENSION
	spin.step = 1.0
	spin.value = DEFAULT_EDITOR_MAP_WIDTH
	spin.custom_minimum_size = Vector2(280, 34)
	spin.allow_greater = false
	spin.allow_lesser = false
	spin.editable = false
	return spin


func _on_new_map_preset_selected(index: int) -> void:
	if new_map_preset_option == null:
		return
	var metadata: Variant = new_map_preset_option.get_item_metadata(index)
	var is_custom: bool = typeof(metadata) == TYPE_DICTIONARY and bool((metadata as Dictionary).get("custom", false))
	if is_custom:
		new_map_width_spin.editable = true
		new_map_height_spin.editable = true
	else:
		new_map_width_spin.editable = false
		new_map_height_spin.editable = false
		if typeof(metadata) == TYPE_DICTIONARY:
			new_map_width_spin.value = int((metadata as Dictionary).get("width", DEFAULT_EDITOR_MAP_WIDTH))
			new_map_height_spin.value = int((metadata as Dictionary).get("height", DEFAULT_EDITOR_MAP_HEIGHT))
	_update_new_map_warning()


func _on_new_map_dimension_changed(_value: float) -> void:
	_update_new_map_warning()


func _update_new_map_warning() -> void:
	if new_map_warning_label == null or new_map_width_spin == null or new_map_height_spin == null:
		return
	var area: int = int(new_map_width_spin.value) * int(new_map_height_spin.value)
	new_map_warning_label.text = "较大的地图可能降低编辑和运行性能。" if area >= 7500 else ""


func _terrain_palette_index(terrain_id: String) -> int:
	var index: int = terrain_palette_ids.find(terrain_id)
	return index if index >= 0 else 0


func _create_new_map_from_dialog() -> void:
	if new_map_dialog == null:
		return
	var map_name: String = new_map_name_edit.text.strip_edges()
	if map_name.is_empty():
		map_name = "新地图"
	var width: int = _sanitize_map_dimension(new_map_width_spin.value)
	var height: int = _sanitize_map_dimension(new_map_height_spin.value)
	var terrain_index: int = new_map_initial_terrain_option.selected
	var initial_terrain: String = String(new_map_initial_terrain_option.get_item_metadata(terrain_index))
	_create_new_editor_map(map_name, width, height, initial_terrain)
	new_map_dialog.hide()
	_save_editor_map()
	_show_workspace_page()


func _create_new_editor_map(map_name: String, width: int, height: int, initial_terrain: String) -> void:
	editor_document = MAP_EDITOR_DOCUMENT_SCRIPT.new() as MapEditorDocument
	editor_document.create_new(map_name, width, height, initial_terrain)
	editor_map_data = editor_document.data.duplicate(true)
	editor_map_width = int(editor_map_data.get("width", DEFAULT_EDITOR_MAP_WIDTH))
	editor_map_height = int(editor_map_data.get("height", DEFAULT_EDITOR_MAP_HEIGHT))
	editor_tiles.clear()
	editor_valid_tile_keys.clear()
	editor_units.clear()
	editor_cities.clear()
	editor_provinces.clear()
	_load_tiles_from_map_data()
	current_map_path = _make_editor_map_path(map_name)
	editor_document.path = current_map_path
	_rebuild_editor_hex_nodes()
	_refresh_unit_markers()
	_update_status("新建地图：%s %d×%d 初始地形=%s" % [map_name, editor_map_width, editor_map_height, _terrain_display_name(initial_terrain)])


func _make_editor_map_path(map_name: String) -> String:
	var safe_name: String = map_name.strip_edges().replace("/", "_").replace("\\", "_")
	if safe_name.is_empty():
		safe_name = "新地图"
	var base_path: String = "%s/%s.json" % [EDITOR_MAP_DIRECTORY, safe_name]
	var suffix: int = 2
	while FileAccess.file_exists(base_path):
		base_path = "%s/%s_%d.json" % [EDITOR_MAP_DIRECTORY, safe_name, suffix]
		suffix += 1
	return base_path


func _get_or_create_toolbar_button(button_name: String, text: String) -> Button:
	var existing: Button = toolbar_row.get_node_or_null(button_name) as Button
	if existing != null:
		existing.text = text
		return existing

	var button: Button = Button.new()
	button.name = button_name
	button.text = text
	button.custom_minimum_size = Vector2(92.0, 36.0)
	toolbar_row.add_child(button)
	return button


func _create_terrain_palette() -> void:
	terrain_palette_panel = PanelContainer.new()
	terrain_palette_panel.name = "LeftTerrainPalette"
	terrain_palette_panel.custom_minimum_size = Vector2(LEFT_TERRAIN_PANEL_WIDTH, 0.0)
	terrain_palette_panel.z_index = 90
	terrain_palette_panel.z_as_relative = false
	terrain_palette_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	terrain_palette_panel.visible = false
	var palette_style: StyleBoxFlat = StyleBoxFlat.new()
	palette_style.bg_color = Color(0.02, 0.02, 0.02, 1.0)
	palette_style.border_color = Color(0.02, 0.02, 0.02, 1.0)
	palette_style.set_border_width_all(0)
	palette_style.set_corner_radius_all(0)
	terrain_palette_panel.add_theme_stylebox_override("panel", palette_style)
	add_child(terrain_palette_panel)
	terrain_palette_panel.move_to_front()
	_position_left_terrain_palette()

	terrain_palette_panel_margin = MarginContainer.new()
	terrain_palette_panel_margin.name = "LeftTerrainPanelMargin"
	terrain_palette_panel_margin.add_theme_constant_override("margin_left", 0)
	terrain_palette_panel_margin.add_theme_constant_override("margin_right", 0)
	terrain_palette_panel_margin.add_theme_constant_override("margin_top", 0)
	terrain_palette_panel_margin.add_theme_constant_override("margin_bottom", 0)
	terrain_palette_panel_margin.mouse_filter = Control.MOUSE_FILTER_PASS
	terrain_palette_panel_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	terrain_palette_panel_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	terrain_palette_panel.add_child(terrain_palette_panel_margin)

	terrain_palette_scroll = ScrollContainer.new()
	terrain_palette_scroll.name = "TerrainPaletteScroll"
	terrain_palette_scroll.custom_minimum_size = Vector2(LEFT_TERRAIN_PANEL_WIDTH, 0.0)
	terrain_palette_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	terrain_palette_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	terrain_palette_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	terrain_palette_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	terrain_palette_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	terrain_palette_scroll.visible = true
	terrain_palette_panel_margin.add_child(terrain_palette_scroll)

	terrain_palette_margin = MarginContainer.new()
	terrain_palette_margin.name = "TerrainPaletteMargin"
	terrain_palette_margin.add_theme_constant_override("margin_left", 6)
	terrain_palette_margin.add_theme_constant_override("margin_right", 6)
	terrain_palette_margin.add_theme_constant_override("margin_top", 8)
	terrain_palette_margin.add_theme_constant_override("margin_bottom", 8)
	terrain_palette_margin.mouse_filter = Control.MOUSE_FILTER_PASS
	terrain_palette_margin.custom_minimum_size = Vector2(LEFT_TERRAIN_PANEL_WIDTH - LEFT_TERRAIN_PANEL_PADDING * 2.0, 0.0)
	terrain_palette_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	terrain_palette_margin.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	terrain_palette_scroll.add_child(terrain_palette_margin)

	terrain_palette_box = VBoxContainer.new()
	terrain_palette_box.name = "TerrainPaletteVBox"
	terrain_palette_box.add_theme_constant_override("separation", 5)
	terrain_palette_box.custom_minimum_size = Vector2(LEFT_TERRAIN_BUTTON_WIDTH, 0.0)
	terrain_palette_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	terrain_palette_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	terrain_palette_box.mouse_filter = Control.MOUSE_FILTER_PASS
	terrain_palette_margin.add_child(terrain_palette_box)

	palette_title_label = Label.new()
	palette_title_label.name = "PaletteTitle"
	palette_title_label.text = "地形"
	palette_title_label.add_theme_font_size_override("font_size", 18)
	palette_title_label.add_theme_color_override("font_color", Color.WHITE)
	palette_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	terrain_palette_box.add_child(palette_title_label)

	var terrain_record_count: int = terrain_palette_ids.size()
	var excluded_count: int = 0
	for terrain_id: String in terrain_palette_ids:
		if not terrain_config.has(terrain_id):
			continue
		var terrain_data: Dictionary = terrain_config.get(terrain_id, {}) as Dictionary
		if _is_palette_excluded_terrain(terrain_id, terrain_data):
			excluded_count += 1
			continue

		var terrain_button: Button = _create_terrain_option_button(terrain_id)
		terrain_palette_box.add_child(terrain_button)
		terrain_option_buttons[terrain_id] = terrain_button
	print("Terrain records total: ", terrain_record_count)
	print("Terrain palette excluded count: ", excluded_count)
	print("Terrain palette button count: ", terrain_option_buttons.size())
	print("Terrain palette buttons shown: ", terrain_option_buttons.size())
	print("Terrain palette excluded non-base items: ", excluded_count)
	call_deferred("_print_terrain_palette_layout_stats")


func _print_terrain_palette_layout_stats() -> void:
	if terrain_palette_panel == null or terrain_palette_scroll == null or terrain_palette_box == null:
		return
	print("Left terrain panel width: ", terrain_palette_panel.size.x)
	print("Terrain scroll width: ", terrain_palette_scroll.size.x)
	print("Terrain button container min width: ", terrain_palette_box.custom_minimum_size.x)


func _position_left_terrain_palette() -> void:
	if terrain_palette_panel == null:
		return

	var viewport_size: Vector2 = get_viewport_rect().size
	var toolbar_height: float = FALLBACK_TOOLBAR_HEIGHT
	if toolbar_panel != null:
		toolbar_height = maxf(toolbar_panel.size.y, toolbar_panel.custom_minimum_size.y)
		if toolbar_height <= 0.0:
			toolbar_height = FALLBACK_TOOLBAR_HEIGHT

	terrain_palette_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	terrain_palette_panel.position = Vector2(0.0, toolbar_height)
	terrain_palette_panel.size = Vector2(LEFT_TERRAIN_PANEL_WIDTH, maxf(0.0, viewport_size.y - toolbar_height))
	terrain_palette_panel.custom_minimum_size = Vector2(LEFT_TERRAIN_PANEL_WIDTH, 0.0)
	terrain_palette_panel.move_to_front()

	if terrain_palette_scroll != null:
		terrain_palette_scroll.custom_minimum_size = Vector2(LEFT_TERRAIN_PANEL_WIDTH, maxf(0.0, viewport_size.y - toolbar_height))
	if terrain_palette_margin != null:
		terrain_palette_margin.custom_minimum_size = Vector2(LEFT_TERRAIN_PANEL_WIDTH - LEFT_TERRAIN_PANEL_PADDING * 2.0, 0.0)
	if terrain_palette_box != null:
		terrain_palette_box.custom_minimum_size = Vector2(LEFT_TERRAIN_BUTTON_WIDTH, 0.0)
	_clamp_editor_map_position()


func _is_palette_excluded_terrain(terrain_id: String, _terrain_data: Dictionary) -> bool:
	# City placement and the road overlay have separate editor tools. They are
	# intentionally not ordinary terrain brushes.
	return terrain_id == "city" or terrain_id.begins_with("road_")


func _create_terrain_option_button(terrain_id: String) -> Button:
	var terrain_button: Button = Button.new()
	terrain_button.name = "Terrain_%s" % terrain_id
	terrain_button.text = ""
	terrain_button.focus_mode = Control.FOCUS_NONE
	terrain_button.mouse_filter = Control.MOUSE_FILTER_STOP
	terrain_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	terrain_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	terrain_button.pressed.connect(_select_terrain.bind(terrain_id))

	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.anchor_right = 1.0
	row.anchor_bottom = 1.0
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.offset_left = 6.0
	row.offset_top = 6.0
	row.offset_right = -6.0
	row.offset_bottom = -6.0
	row.add_theme_constant_override("separation", 5)
	terrain_button.add_child(row)

	var swatch: TerrainSwatch = TERRAIN_SWATCH_SCRIPT.new() as TerrainSwatch
	swatch.custom_minimum_size = Vector2(42.0, 42.0)
	swatch.set_swatch_texture(_terrain_preview_texture(terrain_id))
	swatch.set_swatch_color(_terrain_color(terrain_id))
	row.add_child(swatch)

	var name_label: Label = Label.new()
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.text = _terrain_display_name(terrain_id)
	name_label.tooltip_text = "%s\nterrain_id: %s" % [_terrain_display_name(terrain_id), terrain_id]
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.custom_minimum_size = Vector2(0.0, 42.0)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", Color(0.05, 0.05, 0.05))
	row.add_child(name_label)

	terrain_button.custom_minimum_size = Vector2(LEFT_TERRAIN_BUTTON_WIDTH, LEFT_TERRAIN_BUTTON_HEIGHT)
	_apply_terrain_option_style(terrain_button, terrain_id, false)
	return terrain_button


func _clear_palette_contents() -> void:
	if terrain_palette_box == null:
		return
	for child: Node in terrain_palette_box.get_children():
		child.queue_free()
	terrain_option_buttons.clear()
	unit_option_buttons.clear()
	palette_title_label = null
	unit_faction_filter = null


func _create_palette_title(text: String) -> void:
	palette_title_label = Label.new()
	palette_title_label.name = "PaletteTitle"
	palette_title_label.text = text
	palette_title_label.add_theme_font_size_override("font_size", 18)
	palette_title_label.add_theme_color_override("font_color", Color.WHITE)
	palette_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	terrain_palette_box.add_child(palette_title_label)


func _rebuild_terrain_palette() -> void:
	if terrain_palette_box == null:
		return
	_clear_palette_contents()
	palette_kind = "terrain"
	_create_palette_title("地形")
	for terrain_id: String in terrain_palette_ids:
		if not terrain_config.has(terrain_id):
			continue
		var terrain_data: Dictionary = terrain_config.get(terrain_id, {}) as Dictionary
		if _is_palette_excluded_terrain(terrain_id, terrain_data):
			continue
		var terrain_button: Button = _create_terrain_option_button(terrain_id)
		terrain_palette_box.add_child(terrain_button)
		terrain_option_buttons[terrain_id] = terrain_button
	_update_terrain_palette_highlight()


func _rebuild_unit_palette() -> void:
	if terrain_palette_box == null:
		return
	_clear_palette_contents()
	palette_kind = "unit"
	_create_palette_title("单位")
	unit_faction_filter = OptionButton.new()
	unit_faction_filter.name = "UnitFactionFilter"
	unit_faction_filter.custom_minimum_size = Vector2(LEFT_TERRAIN_BUTTON_WIDTH, 32.0)
	unit_faction_filter.add_item("全部阵营")
	unit_faction_filter.set_item_metadata(0, "all")
	unit_faction_filter.add_item("王国")
	unit_faction_filter.set_item_metadata(1, "kingdom")
	unit_faction_filter.add_item("氏族")
	unit_faction_filter.set_item_metadata(2, "clan")
	unit_faction_filter.add_item("部落")
	unit_faction_filter.set_item_metadata(3, "tribal")
	unit_faction_filter.item_selected.connect(_on_unit_faction_filter_selected)
	terrain_palette_box.add_child(unit_faction_filter)
	_add_unit_palette_items("all")


func _on_unit_faction_filter_selected(index: int) -> void:
	if unit_faction_filter == null:
		return
	var metadata: Variant = unit_faction_filter.get_item_metadata(index)
	_clear_unit_palette_items()
	_add_unit_palette_items(String(metadata) if metadata != null else "all")


func _clear_unit_palette_items() -> void:
	for unit_id_value: Variant in unit_option_buttons.keys():
		var button: Button = unit_option_buttons[unit_id_value] as Button
		if button != null:
			button.queue_free()
	unit_option_buttons.clear()


func _add_unit_palette_items(faction_filter: String) -> void:
	var unit_ids: Array[String] = []
	for unit_id_value: Variant in unit_config.keys():
		var unit_id: String = String(unit_id_value)
		var unit: Dictionary = unit_config.get(unit_id, {}) as Dictionary
		var faction: String = String(unit.get("faction", "neutral"))
		if faction_filter != "all" and faction != faction_filter:
			continue
		unit_ids.append(unit_id)
	unit_ids.sort()
	for unit_id: String in unit_ids:
		var unit_button: Button = _create_unit_option_button(unit_id)
		terrain_palette_box.add_child(unit_button)
		unit_option_buttons[unit_id] = unit_button
	_update_unit_palette_highlight()


func _create_unit_option_button(unit_id: String) -> Button:
	var unit_button: Button = Button.new()
	unit_button.name = "Unit_%s" % unit_id
	unit_button.text = ""
	unit_button.focus_mode = Control.FOCUS_NONE
	unit_button.mouse_filter = Control.MOUSE_FILTER_STOP
	unit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unit_button.pressed.connect(_select_unit.bind(unit_id))
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.anchor_right = 1.0
	row.anchor_bottom = 1.0
	row.offset_left = 6.0
	row.offset_top = 5.0
	row.offset_right = -6.0
	row.offset_bottom = -5.0
	row.add_theme_constant_override("separation", 6)
	unit_button.add_child(row)
	var unit_data: Dictionary = unit_config.get(unit_id, {}) as Dictionary
	var swatch: UnitSwatch = UNIT_SWATCH_SCRIPT.new() as UnitSwatch
	swatch.custom_minimum_size = Vector2(42.0, 42.0)
	swatch.set_swatch_color(_faction_color(String(unit_data.get("faction", "neutral"))))
	swatch.set_placeholder_text(String(unit_data.get("placeholder_symbol", "兵")))
	swatch.set_swatch_texture(_unit_preview_texture(unit_id))
	row.add_child(swatch)
	var name_label: Label = Label.new()
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_label.text = String(unit_data.get("name", unit_data.get("display_name", unit_id)))
	name_label.tooltip_text = "%s\nunit_id: %s" % [name_label.text, unit_id]
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.custom_minimum_size = Vector2(0.0, 42.0)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.add_theme_color_override("font_color", Color(0.05, 0.05, 0.05))
	row.add_child(name_label)
	unit_button.custom_minimum_size = Vector2(LEFT_TERRAIN_BUTTON_WIDTH, LEFT_TERRAIN_BUTTON_HEIGHT)
	_apply_unit_option_style(unit_button, false)
	return unit_button


func _unit_preview_texture(unit_id: String) -> Texture2D:
	if unit_preview_cache.has(unit_id):
		return unit_preview_cache[unit_id] as Texture2D
	var texture_path: String = UnitMarker.idle_texture_path_for_unit_id(unit_id)
	var texture: Texture2D = load(texture_path) as Texture2D if not texture_path.is_empty() else null
	unit_preview_cache[unit_id] = texture
	return texture


func _select_unit(unit_id: String) -> void:
	current_mode = "unit"
	current_terrain = ""
	if selected_unit_palette_id == unit_id:
		selected_unit_palette_id = ""
	else:
		selected_unit_palette_id = unit_id
	_update_unit_palette_highlight()
	_set_terrain_palette_visible(true)
	_update_status_for_mode()


func _update_unit_palette_highlight() -> void:
	for unit_id_value: Variant in unit_option_buttons.keys():
		var unit_id: String = String(unit_id_value)
		var button: Button = unit_option_buttons[unit_id] as Button
		if button != null:
			_apply_unit_option_style(button, unit_id == selected_unit_palette_id)


func _apply_unit_option_style(button: Button, selected: bool) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.93, 0.93, 0.88, 1.0) if selected else Color(0.78, 0.78, 0.74, 1.0)
	style.border_color = Color(0.95, 0.75, 0.18, 1.0) if selected else Color(0.18, 0.18, 0.18, 1.0)
	style.set_border_width_all(3 if selected else 1)
	style.set_corner_radius_all(5)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)


func _create_inspector() -> void:
	inspector_panel = PanelContainer.new()
	inspector_panel.name = "RightInspector"
	inspector_panel.custom_minimum_size = Vector2(250.0, 170.0)
	inspector_panel.z_index = 90
	inspector_panel.z_as_relative = false
	inspector_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(inspector_panel)
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 12)
	inspector_panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	inspector_title = Label.new()
	inspector_title.text = "检查器"
	inspector_title.add_theme_font_size_override("font_size", 18)
	box.add_child(inspector_title)
	inspector_body = Label.new()
	inspector_body.text = "将鼠标移到地图格上查看地形、城市、单位和行省信息。"
	inspector_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inspector_body.custom_minimum_size = Vector2(210.0, 110.0)
	box.add_child(inspector_body)
	_position_inspector()


func _position_inspector() -> void:
	if inspector_panel == null:
		return
	var viewport_size: Vector2 = get_viewport_rect().size
	var top: float = FALLBACK_TOOLBAR_HEIGHT + 12.0
	if toolbar_panel != null and toolbar_panel.size.y > 0.0:
		top = toolbar_panel.size.y + 12.0
	inspector_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	inspector_panel.position = Vector2(viewport_size.x - 270.0, top)
	inspector_panel.size = Vector2(250.0, 178.0)
	inspector_panel.move_to_front()


func _setup_hex_editor_map() -> void:
	editor_area.mouse_filter = Control.MOUSE_FILTER_STOP
	editor_area.z_index = 0
	var editor_input_callable: Callable = Callable(self, "_on_editor_area_gui_input")
	if not editor_area.gui_input.is_connected(editor_input_callable):
		editor_area.gui_input.connect(editor_input_callable)
	map_root = Node2D.new()
	map_root.name = "EditorHexMap"
	editor_area.add_child(map_root)


func _rebuild_editor_hex_nodes() -> void:
	if map_root == null:
		return
	for child: Node in map_root.get_children():
		child.queue_free()
	hex_nodes.clear()

	for key_value: Variant in editor_valid_tile_keys.keys():
		var key: String = String(key_value)
		if not editor_tiles.has(key):
			continue
		var tile_value: Variant = editor_tiles.get(key, {})
		if typeof(tile_value) != TYPE_DICTIONARY:
			continue
		var tile_data: Dictionary = tile_value as Dictionary
		var q: int = int(tile_data.get("q", 0))
		var r: int = int(tile_data.get("r", 0))
		var hex_tile: EditorHexTile = EDITOR_HEX_TILE_SCRIPT.new() as EditorHexTile
		hex_tile.name = "Hex_%d_%d" % [q, r]
		hex_tile.input_pickable = false
		hex_tile.position = HexMathScript.axial_to_pixel(q, r, HEX_RADIUS)
		hex_tile.setup(q, r, String(tile_data.get("terrain", "")), terrain_config, HEX_RADIUS)
		map_root.add_child(hex_tile)
		hex_nodes[key] = hex_tile
	_center_editor_map(true)


func _on_editor_area_gui_input(event: InputEvent) -> void:
	if map_root == null:
		return

	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		var mouse_position: Vector2 = _editor_area_event_to_viewport_position(mouse_event.position)
		if _is_mouse_over_editor_ui(mouse_position):
			return
		if _handle_editor_mouse_button_at_position(mouse_event, mouse_position):
			editor_area.accept_event()
	elif event is InputEventMouseMotion:
		var motion_event: InputEventMouseMotion = event as InputEventMouseMotion
		var mouse_position: Vector2 = _editor_area_event_to_viewport_position(motion_event.position)
		if _is_mouse_over_editor_ui(mouse_position):
			return
		if left_press_pending and mouse_position.distance_to(left_press_start_mouse) >= EDITOR_DRAG_THRESHOLD:
			left_press_pending = false
			is_editor_panning = true
			map_root.position += mouse_position - last_pan_mouse_position
			_clamp_editor_map_position()
			last_pan_mouse_position = mouse_position
			editor_area.accept_event()
		elif is_editor_panning:
			map_root.position += mouse_position - last_pan_mouse_position
			_clamp_editor_map_position()
			last_pan_mouse_position = mouse_position
			editor_area.accept_event()
		else:
			_update_hover_status_at_position(mouse_position)


func _editor_area_event_to_viewport_position(local_position: Vector2) -> Vector2:
	return editor_area.get_global_rect().position + local_position


func _set_mode(mode: String) -> void:
	current_mode = mode
	if mode == "terrain":
		selected_unit_palette_id = ""
		terrain_palette_open = true
		_rebuild_terrain_palette()
	elif mode == "unit":
		current_terrain = ""
		terrain_palette_open = true
		_rebuild_unit_palette()
	else:
		current_terrain = ""
		terrain_palette_open = false
		selected_unit_palette_id = ""
	var show_unit_tools: bool = false
	var show_province_tools: bool = mode == "province" or mode == "province_building"
	if faction_option != null:
		faction_option.visible = show_unit_tools
	if unit_option != null:
		unit_option.visible = show_unit_tools
	if delete_unit_button != null:
		delete_unit_button.visible = show_unit_tools
	if delete_city_button != null:
		delete_city_button.visible = mode == "city" or mode == "city_delete"
	if general_option != null:
		general_option.visible = show_unit_tools
	if city_type_option != null:
		city_type_option.visible = mode == "city"
	if city_owner_option != null:
		city_owner_option.visible = mode == "city"
	if province_option != null:
		province_option.visible = show_province_tools
	if province_new_button != null:
		province_new_button.visible = show_province_tools
	if province_template_button != null:
		province_template_button.visible = show_province_tools
	if province_building_option != null:
		province_building_option.visible = mode == "province_building"
	if province_building_button != null:
		province_building_button.visible = mode == "province"
	if show_province_tools:
		_rebuild_province_options()
	_set_terrain_palette_visible((mode == "terrain" or mode == "unit") and terrain_palette_open)
	if mode == "terrain":
		_update_terrain_palette_highlight()
	elif mode == "unit":
		_update_unit_palette_highlight()
	_update_status_for_mode()


func _on_terrain_tool_pressed() -> void:
	print("Terrain tool button pressed")
	if current_mode == "terrain":
		terrain_palette_open = not terrain_palette_open
	else:
		_set_mode("terrain")
		return

	if faction_option != null:
		faction_option.visible = false
	if unit_option != null:
		unit_option.visible = false
	if delete_unit_button != null:
		delete_unit_button.visible = false
	if general_option != null:
		general_option.visible = false
	if city_type_option != null:
		city_type_option.visible = false
	if city_owner_option != null:
		city_owner_option.visible = false
	_set_terrain_palette_visible(terrain_palette_open)
	_update_terrain_palette_highlight()
	_update_status_for_mode()


func _mode_display_name(mode: String) -> String:
	match mode:
		"terrain":
			return "地形"
		"city":
			return "城市"
		"road":
			return "道路"
		"river":
			return "河流"
		"unit":
			return "单位"
		"unit_delete":
			return "删除单位"
		"province":
			return "行省"
		"province_building":
			return "行省建筑"
		"city_delete":
			return "删除城市"
		_:
			return mode


func _update_status_for_mode() -> void:
	if status_label == null:
		return
	if current_mode == "terrain":
		var terrain_name: String = _terrain_display_name(current_terrain) if current_terrain != "" else "无"
		status_label.text = "当前工具：地形 当前地形：%s" % terrain_name
	elif current_mode == "unit":
		status_label.text = "当前工具：单位 阵营：%s 类型：%s" % [_faction_display_name(_selected_faction()), _unit_name(_selected_unit_id())]
	elif current_mode == "province":
		var province_name: String = "无"
		if active_province_index >= 0 and active_province_index < editor_provinces.size():
			province_name = String(editor_provinces[active_province_index].get("name", "行省"))
		status_label.text = "当前工具：行省 当前：%s（左绘制/右擦除，Shift填充）" % province_name
	else:
		status_label.text = "当前工具：%s" % _mode_display_name(current_mode)


func _select_terrain(terrain_id: String) -> void:
	current_mode = "terrain"
	terrain_palette_open = true
	selected_unit_palette_id = ""
	if current_terrain == terrain_id:
		current_terrain = ""
		print("Terrain unselected")
	else:
		current_terrain = terrain_id
		print("Terrain selected:", current_terrain)
	_set_terrain_palette_visible(true)
	_update_terrain_palette_highlight()
	_update_status_for_mode()


func _set_terrain_palette_visible(is_visible: bool) -> void:
	if terrain_palette_panel != null:
		terrain_palette_panel.visible = is_visible
	if terrain_palette_scroll != null:
		terrain_palette_scroll.visible = true


func _update_terrain_palette_highlight() -> void:
	for terrain_id_value: Variant in terrain_option_buttons.keys():
		var terrain_id: String = String(terrain_id_value)
		var button: Button = terrain_option_buttons.get(terrain_id) as Button
		if button != null:
			_apply_terrain_option_style(button, terrain_id, terrain_id == current_terrain)


func _apply_terrain_option_style(button: Button, terrain_id: String, selected: bool) -> void:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.90, 0.90, 0.86, 1.0) if selected else Color(0.78, 0.78, 0.74, 1.0)
	style.border_color = Color(1.0, 0.92, 0.25, 1.0) if selected else Color(0.12, 0.12, 0.12, 1.0)
	style.set_border_width_all(3 if selected else 1)
	style.set_corner_radius_all(5)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)


func _on_faction_selected(_index: int) -> void:
	_rebuild_unit_options()
	_update_status_for_mode()


func _rebuild_unit_options() -> void:
	if unit_option == null:
		return

	unit_option.clear()
	var faction: String = _selected_faction()
	for unit_id_value: Variant in unit_config.keys():
		var unit_id: String = String(unit_id_value)
		var unit_value: Variant = unit_config.get(unit_id, {})
		if typeof(unit_value) != TYPE_DICTIONARY:
			continue

		var unit_data: Dictionary = unit_value as Dictionary
		if String(unit_data.get("faction", "")) != faction:
			continue

		var unit_name: String = String(unit_data.get("name", unit_id))
		var index: int = unit_option.get_item_count()
		unit_option.add_item(unit_name)
		unit_option.set_item_metadata(index, unit_id)


func _selected_faction() -> String:
	if faction_option == null:
		return "kingdom"

	var index: int = faction_option.selected
	var metadata: Variant = faction_option.get_item_metadata(index)
	return String(metadata) if metadata != null else "kingdom"


func _selected_unit_id() -> String:
	if current_mode == "unit":
		return selected_unit_palette_id
	if unit_option == null or unit_option.get_item_count() == 0:
		return ""

	var index: int = unit_option.selected
	var metadata: Variant = unit_option.get_item_metadata(index)
	return String(metadata) if metadata != null else ""


func _rebuild_general_options() -> void:
	if general_option == null:
		return
	general_option.clear()
	general_option.add_item("无将领")
	general_option.set_item_metadata(0, "")
	for general_id_value: Variant in general_config.keys():
		var general_id: String = String(general_id_value)
		var general: Dictionary = general_config[general_id] as Dictionary
		var index: int = general_option.item_count
		general_option.add_item(String(general.get("display_name", general_id)))
		general_option.set_item_metadata(index, general_id)
	general_option.select(0)


func _selected_general_id() -> String:
	if general_option == null or general_option.selected < 0:
		return ""
	var metadata: Variant = general_option.get_item_metadata(general_option.selected)
	return String(metadata) if metadata != null else ""


func _general_is_bound(general_id: String) -> bool:
	if general_id.is_empty():
		return false
	for unit_data: Dictionary in editor_units:
		if String(unit_data.get("general_id", "")) == general_id:
			return true
	return false


func _is_engineer_unit(unit_id: String) -> bool:
	var unit_value: Variant = unit_config.get(unit_id, {})
	if typeof(unit_value) != TYPE_DICTIONARY:
		return unit_id == "engineer"
	return bool((unit_value as Dictionary).get("is_engineer", unit_id == "engineer"))


func _on_hex_input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int, q: int, r: int) -> void:
	if not (event is InputEventMouseButton):
		return

	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if not mouse_event.pressed:
		return

	if mouse_event.button_index == MOUSE_BUTTON_LEFT:
		if current_mode == "terrain":
			_paint_terrain(q, r)
		elif current_mode == "city":
			_place_editor_city(q, r)
		elif current_mode == "city_delete":
			_request_delete_editor_city(q, r)
		elif current_mode == "unit":
			_place_editor_unit(q, r)
		elif current_mode == "unit_delete":
			_delete_editor_unit(q, r)
		elif current_mode == "province":
			_paint_province_boundary(q, r, false, Input.is_key_pressed(KEY_SHIFT))
		elif current_mode == "province_building":
			_place_province_building(q, r)
		else:
			_update_status("当前模式预留：%s q=%d r=%d" % [_mode_display_name(current_mode), q, r])
		get_viewport().set_input_as_handled()
	elif mouse_event.button_index == MOUSE_BUTTON_RIGHT:
		_delete_editor_unit(q, r)
		get_viewport().set_input_as_handled()


func _on_hex_mouse_entered(q: int, r: int) -> void:
	_update_inspector(q, r)
	var names: Array[String] = []
	for unit_data: Dictionary in editor_units:
		if int(unit_data.get("q", 0)) == q and int(unit_data.get("r", 0)) == r:
			var unit_id: String = String(unit_data.get("unit_id", ""))
			names.append(_unit_name(unit_id))
	if not names.is_empty():
		_update_status("单位：%s q=%d r=%d" % ["、".join(names), q, r])
	else:
		_update_status("空格 q=%d r=%d" % [q, r])


func _update_inspector(q: int, r: int) -> void:
	if inspector_body == null:
		return
	var key: String = _tile_key(q, r)
	var tile: Dictionary = editor_tiles.get(key, {}) as Dictionary
	var lines: Array[String] = ["坐标：q=%d, r=%d" % [q, r], "地形：%s" % _terrain_display_name(String(tile.get("terrain", "")))]
	var city_value: Variant = editor_cities.get(key, null)
	if typeof(city_value) == TYPE_DICTIONARY:
		var city: Dictionary = city_value as Dictionary
		lines.append("城市：%s（%s）" % [String(city.get("name", "未命名")), String(city.get("city_type", ""))])
	for unit_data: Dictionary in editor_units:
		if int(unit_data.get("q", 0)) == q and int(unit_data.get("r", 0)) == r:
			var general_id: String = String(unit_data.get("general_id", ""))
			lines.append("单位：%s%s" % [_unit_name(String(unit_data.get("unit_id", ""))), " / " + general_id if not general_id.is_empty() else ""])
	for province: Dictionary in editor_provinces:
		var tiles_value: Variant = province.get("tiles", [])
		if typeof(tiles_value) != TYPE_ARRAY:
			continue
		for tile_value: Variant in tiles_value as Array:
			var coord: Vector2i = ProvinceBoundaryTool.parse_tile(tile_value)
			if coord == Vector2i(q, r):
				lines.append("行省：%s" % String(province.get("name", province.get("province_id", ""))))
				break
	inspector_title.text = "检查器 · %d,%d" % [q, r]
	inspector_body.text = "\n".join(lines)


func _handle_editor_mouse_button(event: InputEventMouseButton) -> bool:
	return _handle_editor_mouse_button_at_position(event, event.position)


func _handle_editor_mouse_button_at_position(event: InputEventMouseButton, mouse_position: Vector2) -> bool:
	if is_editor_panning:
		if not event.pressed and (event.button_index == MOUSE_BUTTON_MIDDLE or event.button_index == MOUSE_BUTTON_LEFT):
			is_editor_panning = false
			left_press_pending = false
			return true
		return false

	if not _is_mouse_in_editor_area(mouse_position):
		return false

	if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
		_zoom_editor_map(mouse_position, EDITOR_ZOOM_STEP)
		return true
	if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
		_zoom_editor_map(mouse_position, 1.0 / EDITOR_ZOOM_STEP)
		return true

	if event.button_index == MOUSE_BUTTON_MIDDLE:
		if event.pressed:
			is_editor_panning = true
			left_press_pending = false
			last_pan_mouse_position = mouse_position
		return true

	if event.button_index == MOUSE_BUTTON_LEFT and Input.is_key_pressed(KEY_SPACE):
		if event.pressed:
			is_editor_panning = true
			left_press_pending = false
			last_pan_mouse_position = mouse_position
		return true

	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			left_press_pending = true
			left_press_start_mouse = mouse_position
			last_pan_mouse_position = mouse_position
			return true
		if left_press_pending:
			left_press_pending = false
			return _handle_editor_tile_click(mouse_position, MOUSE_BUTTON_LEFT)
		return true

	if event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		return _handle_editor_tile_click(mouse_position, event.button_index)

	return false


func _zoom_editor_map(mouse_position: Vector2, zoom_factor: float) -> void:
	var next_zoom: float = clampf(editor_zoom * zoom_factor, MIN_EDITOR_ZOOM, MAX_EDITOR_ZOOM)
	if is_equal_approx(editor_zoom, next_zoom):
		return

	var local_before: Vector2 = map_root.to_local(mouse_position)
	editor_zoom = next_zoom
	map_root.scale = Vector2(editor_zoom, editor_zoom)
	var global_after: Vector2 = map_root.to_global(local_before)
	map_root.global_position += mouse_position - global_after
	_clamp_editor_map_position()


func _handle_editor_tile_click(mouse_position: Vector2, button_index: int) -> bool:
	var coord: Vector2i = _screen_position_to_editor_axial(mouse_position)
	var local_position: Vector2 = map_root.to_local(mouse_position)
	print("Map click local=", local_position, " q=", coord.x, " r=", coord.y)
	if not _is_in_editor_bounds(coord.x, coord.y):
		return false

	if button_index == MOUSE_BUTTON_LEFT:
		if current_mode == "terrain":
			_paint_terrain(coord.x, coord.y)
		elif current_mode == "city":
			_place_editor_city(coord.x, coord.y)
		elif current_mode == "city_delete":
			_request_delete_editor_city(coord.x, coord.y)
		elif current_mode == "unit":
			_place_editor_unit(coord.x, coord.y)
		elif current_mode == "unit_delete":
			_delete_editor_unit(coord.x, coord.y)
		elif current_mode == "province":
			_paint_province_boundary(coord.x, coord.y, false, Input.is_key_pressed(KEY_SHIFT))
		elif current_mode == "province_building":
			_place_province_building(coord.x, coord.y)
		else:
			_update_status("当前模式预留：%s q=%d r=%d" % [_mode_display_name(current_mode), coord.x, coord.y])
	elif button_index == MOUSE_BUTTON_RIGHT:
		if current_mode == "province":
			_paint_province_boundary(coord.x, coord.y, true, false)
		elif current_mode == "city_delete":
			_request_delete_editor_city(coord.x, coord.y)
		else:
			_delete_editor_unit(coord.x, coord.y)
	return true


func _update_hover_status_at_position(mouse_position: Vector2) -> void:
	var coord: Vector2i = _screen_position_to_editor_axial(mouse_position)
	if _is_in_editor_bounds(coord.x, coord.y):
		_on_hex_mouse_entered(coord.x, coord.y)


func _screen_position_to_editor_axial(mouse_position: Vector2) -> Vector2i:
	var local_position: Vector2 = map_root.to_local(mouse_position)
	return HexMathScript.pixel_to_axial_round(local_position, HEX_RADIUS)


func _is_mouse_in_editor_area(mouse_position: Vector2) -> bool:
	if editor_area == null:
		return false
	if _is_mouse_over_editor_ui(mouse_position):
		return false
	return editor_area.get_global_rect().has_point(mouse_position)


func _is_mouse_over_editor_ui(mouse_position: Vector2) -> bool:
	if toolbar_panel != null and toolbar_panel.get_global_rect().has_point(mouse_position):
		return true
	if terrain_palette_panel != null and terrain_palette_panel.visible and terrain_palette_panel.get_global_rect().has_point(mouse_position):
		return true
	if inspector_panel != null and inspector_panel.visible and inspector_panel.get_global_rect().has_point(mouse_position):
		return true
	return false


func _is_mouse_over_terrain_palette(mouse_position: Vector2) -> bool:
	if terrain_palette_panel != null and terrain_palette_panel.visible:
		return terrain_palette_panel.get_global_rect().has_point(mouse_position)
	if terrain_palette_scroll != null and terrain_palette_scroll.visible:
		return terrain_palette_scroll.get_global_rect().has_point(mouse_position)
	return false


func _paint_terrain(q: int, r: int) -> void:
	if current_terrain == "" or not terrain_config.has(current_terrain):
		_update_status("请先选择地形")
		return

	var key: String = _tile_key(q, r)
	var tile_data: Dictionary = _ensure_tile_data(q, r)
	tile_data["terrain"] = current_terrain
	var hex_tile: EditorHexTile = hex_nodes.get(key) as EditorHexTile
	if hex_tile != null:
		hex_tile.set_terrain(current_terrain)
	_update_status("设置地形：%s q=%d r=%d" % [_terrain_display_name(current_terrain), q, r])
	print("Paint terrain: q=", q, " r=", r, " terrain=", current_terrain)


func _place_editor_city(q: int, r: int) -> void:
	"""Place a city on a plain or hill tile, recording the base terrain."""
	var key: String = _tile_key(q, r)
	var tile_value: Variant = editor_tiles.get(key, {})
	var tile_data: Dictionary = tile_value as Dictionary if typeof(tile_value) == TYPE_DICTIONARY else {}
	var current_terrain_str: String = String(tile_data.get("terrain", ""))

	# 只允许在plain或hill上放置城市
	if current_terrain_str != "plain" and current_terrain_str != "hill":
		_update_status("只能在平原或丘陵上放置城市：当前地形 %s q=%d r=%d" % [_terrain_display_name(current_terrain_str), q, r])
		return

	var base_terrain: String = current_terrain_str
	tile_data["terrain"] = "city"
	var city_id: String = _next_editor_city_id()
	var city_type_data: Dictionary = _selected_city_type_data()
	var city_type: String = String(city_type_data.get("id", "neutral_town"))
	var city_owner: String = _selected_city_owner()
	var max_city_level: int = int(city_type_data.get("max", 3))
	var defense_hp: int = 80 if city_type == "neutral_town" else 120

	# 更新编辑器城市数据
	editor_cities[key] = {
		"id": city_id,
		"name": "新城市",
		"q": q,
		"r": r,
		"owner": city_owner,
		"base_terrain": base_terrain,
		"is_capital": city_type == "kingdom_capital",
		"city_type": city_type,
		"max_city_level": max_city_level,
		"city_level": 1,
		"defense_level": 1,
		"defense_hp": defense_hp,
		"defense_max_hp": defense_hp,
		"is_besieged": false,
		"income": {"gold": 0, "iron": 0, "horse": 0, "crystal": 0},
		"buildings": {}
	}

	var hex_tile: EditorHexTile = hex_nodes.get(key) as EditorHexTile
	if hex_tile != null:
		hex_tile.set_terrain("city")

	_update_status("放置城市：%s 基底=%s q=%d r=%d" % [city_type, _terrain_display_name(base_terrain), q, r])
	print("Place city: q=", q, " r=", r, " base_terrain=", base_terrain)


func _selected_city_type_data() -> Dictionary:
	if city_type_option == null or city_type_option.selected < 0:
		return {"id": "neutral_town", "max": 3}
	var value: Variant = city_type_option.get_item_metadata(city_type_option.selected)
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {"id": "neutral_town", "max": 3}


func _selected_city_owner() -> String:
	if city_owner_option == null or city_owner_option.selected < 0:
		return "neutral"
	var value: Variant = city_owner_option.get_item_metadata(city_owner_option.selected)
	return String(value) if value != null else "neutral"


func _next_editor_city_id() -> String:
	var index: int = editor_cities.size() + 1
	var candidate: String = "editor_city_%03d" % index
	while _city_id_exists(candidate):
		index += 1
		candidate = "editor_city_%03d" % index
	return candidate


func _city_id_exists(city_id: String) -> bool:
	for city_value: Variant in editor_cities.values():
		if typeof(city_value) == TYPE_DICTIONARY and String((city_value as Dictionary).get("id", "")) == city_id:
			return true
	return false


func _request_delete_editor_city(q: int, r: int) -> void:
	var key: String = _tile_key(q, r)
	if not editor_cities.has(key):
		_update_status("该格没有城市 q=%d r=%d" % [q, r])
		return
	pending_city_delete_q = q
	pending_city_delete_r = r
	if city_delete_confirmation == null:
		city_delete_confirmation = ConfirmationDialog.new()
		city_delete_confirmation.name = "DeleteCityConfirmation"
		city_delete_confirmation.title = "删除城市"
		city_delete_confirmation.confirmed.connect(_confirm_delete_editor_city)
		add_child(city_delete_confirmation)
	city_delete_confirmation.dialog_text = "确定删除该城市吗？城市建筑和属性也会从编辑数据中移除。"
	city_delete_confirmation.popup_centered()


func _confirm_delete_editor_city() -> void:
	var key: String = _tile_key(pending_city_delete_q, pending_city_delete_r)
	var city_value: Variant = editor_cities.get(key, {})
	var city_data: Dictionary = city_value as Dictionary if typeof(city_value) == TYPE_DICTIONARY else {}
	editor_cities.erase(key)
	var base_terrain: String = String(city_data.get("base_terrain", "plain"))
	var tile_data: Dictionary = _ensure_tile_data(pending_city_delete_q, pending_city_delete_r)
	if not tile_data.is_empty():
		tile_data["terrain"] = base_terrain
		var hex_tile: EditorHexTile = hex_nodes.get(key) as EditorHexTile
		if hex_tile != null:
			hex_tile.set_terrain(base_terrain)
	_update_status("已删除城市 q=%d r=%d" % [pending_city_delete_q, pending_city_delete_r])


func _place_editor_unit(q: int, r: int) -> void:
	var unit_id: String = _selected_unit_id()
	if unit_id == "":
		_update_status("请先选择单位类型")
		return
	var general_id: String = _selected_general_id()
	if not general_id.is_empty() and _general_is_bound(general_id):
		_update_status("将领已绑定到其他单位：%s" % general_id)
		return

	var engineer: bool = _is_engineer_unit(unit_id)
	for existing: Dictionary in editor_units:
		if int(existing.get("q", 0)) != q or int(existing.get("r", 0)) != r:
			continue
		if _is_engineer_unit(String(existing.get("unit_id", ""))) == engineer:
			_update_status("该格已经有%s单位" % ("工程" if engineer else "战斗"))
			return
	editor_units.append({
		"unit_id": unit_id,
		"q": q,
		"r": r,
		"general_id": general_id,
		"faction": _selected_faction()
	})
	_refresh_unit_markers()
	_update_status("放置单位：%s q=%d r=%d" % [_unit_name(unit_id), q, r])


func _delete_editor_unit(q: int, r: int) -> void:
	var found: bool = false
	for unit_data: Dictionary in editor_units:
		if int(unit_data.get("q", 0)) == q and int(unit_data.get("r", 0)) == r:
			found = true
			break
	if not found:
		_update_status("该格没有单位 q=%d r=%d" % [q, r])
		return
	pending_unit_delete_q = q
	pending_unit_delete_r = r
	if unit_delete_confirmation == null:
		unit_delete_confirmation = ConfirmationDialog.new()
		unit_delete_confirmation.name = "DeleteUnitConfirmation"
		unit_delete_confirmation.title = "删除单位"
		unit_delete_confirmation.confirmed.connect(_confirm_delete_editor_unit)
		add_child(unit_delete_confirmation)
	unit_delete_confirmation.dialog_text = "确定删除该格单位吗？"
	unit_delete_confirmation.popup_centered()


func _confirm_delete_editor_unit() -> void:
	var q: int = pending_unit_delete_q
	var r: int = pending_unit_delete_r
	for index: int in range(editor_units.size() - 1, -1, -1):
		var unit_data: Dictionary = editor_units[index]
		if int(unit_data.get("q", 0)) == q and int(unit_data.get("r", 0)) == r:
			editor_units.remove_at(index)
			_refresh_unit_markers()
			_update_status("删除单位 q=%d r=%d" % [q, r])
			return


func _refresh_unit_markers() -> void:
	for marker_value: Variant in unit_markers.values():
		var marker: Node = marker_value as Node
		if marker != null and is_instance_valid(marker):
			marker.queue_free()
	unit_markers.clear()

	if map_root == null:
		return

	for unit_index: int in range(editor_units.size()):
		var unit_data: Dictionary = editor_units[unit_index]
		var q: int = int(unit_data.get("q", 0))
		var r: int = int(unit_data.get("r", 0))
		var unit_id: String = String(unit_data.get("unit_id", ""))
		var owner: String = String(unit_data.get("faction", unit_data.get("owner", "neutral")))
		var marker: Node2D = _create_editor_unit_marker(_unit_short_label(unit_id), _faction_color(owner))
		marker.position = HexMathScript.axial_to_pixel(q, r, HEX_RADIUS)
		map_root.add_child(marker)
		unit_markers["%s#%d" % [_tile_key(q, r), unit_index]] = marker


func _create_editor_unit_marker(text: String, color: Color) -> Node2D:
	var marker: Node2D = Node2D.new()
	marker.name = "EditorUnitMarker"
	marker.z_index = 20

	var circle: Polygon2D = Polygon2D.new()
	var points: PackedVector2Array = PackedVector2Array()
	var radius: float = 14.0
	for index: int in range(20):
		var angle: float = TAU * float(index) / 20.0
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	circle.polygon = points
	circle.color = color
	marker.add_child(circle)

	var label: Label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	label.size = Vector2(28.0, 24.0)
	label.position = Vector2(-14.0, -12.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color.WHITE)
	marker.add_child(label)
	return marker


func _load_editor_map(map_path: String = EDITOR_MAP_PATH) -> void:
	editor_document = MAP_EDITOR_DOCUMENT_SCRIPT.new() as MapEditorDocument
	var loaded: bool = editor_document.load_from_path(map_path)
	if loaded:
		editor_map_data = editor_document.data.duplicate(true)
		current_map_path = map_path
	else:
		editor_document.create_new("editor_test_map", DEFAULT_EDITOR_MAP_WIDTH, DEFAULT_EDITOR_MAP_HEIGHT, "plain")
		editor_map_data = editor_document.data.duplicate(true)
		current_map_path = map_path
	editor_map_width = int(editor_map_data.get("width", DEFAULT_EDITOR_MAP_WIDTH))
	editor_map_height = int(editor_map_data.get("height", DEFAULT_EDITOR_MAP_HEIGHT))
	editor_tiles.clear()
	editor_valid_tile_keys.clear()
	editor_units.clear()
	editor_cities.clear()
	editor_provinces.clear()
	_load_tiles_from_map_data()
	_load_cities_from_map_data()
	_load_units_from_map_data()
	_load_provinces_from_map_data()
	_rebuild_editor_hex_nodes()
	_refresh_unit_markers()
	_update_status("读取地图：tiles=%d cities=%d units=%d" % [editor_tiles.size(), editor_cities.size(), editor_units.size()])


func _load_tiles_from_map_data() -> void:
	var tiles_value: Variant = editor_map_data.get("tiles", [])
	if typeof(tiles_value) == TYPE_ARRAY and not (tiles_value as Array).is_empty():
		for item: Variant in tiles_value as Array:
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var tile_data: Dictionary = item as Dictionary
			var q: int = int(tile_data.get("q", 0))
			var r: int = int(tile_data.get("r", 0))
			var terrain_value: Variant = tile_data.get("terrain", "")
			var terrain_id: String = "" if terrain_value == null else String(terrain_value)
			if terrain_id != "" and not terrain_config.has(terrain_id):
				terrain_id = ""
			var key: String = _tile_key(q, r)
			editor_valid_tile_keys[key] = true
			editor_tiles[key] = {
				"q": q,
				"r": r,
				"terrain": terrain_id,
				"road": bool(tile_data.get("road", false))
			}
	else:
		for row: int in range(editor_map_height):
			for col: int in range(editor_map_width):
				var axial: Vector2i = MapEditorDocument.offset_to_axial(col, row)
				editor_valid_tile_keys[_tile_key(axial.x, axial.y)] = true
				editor_tiles[_tile_key(axial.x, axial.y)] = {
					"q": axial.x,
					"r": axial.y,
					"terrain": "plain",
					"road": false
				}


func _load_cities_from_map_data() -> void:
	editor_cities.clear()
	var cities_value: Variant = editor_map_data.get("cities", [])
	if typeof(cities_value) != TYPE_ARRAY:
		return

	var cities_array: Array = cities_value as Array
	for item: Variant in cities_array:
		if typeof(item) != TYPE_DICTIONARY:
			continue

		var city_data: Dictionary = item as Dictionary
		var q: int = int(city_data.get("q", 0))
		var r: int = int(city_data.get("r", 0))
		if not _is_in_editor_bounds(q, r):
			continue

		# 确保base_terrain合法
		var base_terrain: String = String(city_data.get("base_terrain", "plain"))
		if base_terrain != "plain" and base_terrain != "hill":
			base_terrain = "plain"
		city_data["base_terrain"] = base_terrain
		editor_cities[_tile_key(q, r)] = city_data


func _load_units_from_map_data() -> void:
	editor_units.clear()
	var units_value: Variant = editor_map_data.get("units", null)
	var should_load_initial_units: bool = editor_map_data.has("initial_units") and (typeof(units_value) != TYPE_ARRAY or (units_value as Array).is_empty())
	if should_load_initial_units:
		units_value = editor_map_data.get("initial_units", [])

	if typeof(units_value) != TYPE_ARRAY:
		return

	var units_array: Array = units_value as Array
	for item: Variant in units_array:
		if typeof(item) != TYPE_DICTIONARY:
			continue

		var unit_data: Dictionary = item as Dictionary
		var q: int = int(unit_data.get("q", 0))
		var r: int = int(unit_data.get("r", 0))
		if not _is_in_editor_bounds(q, r):
			continue

		var unit_id: String = String(unit_data.get("unit_id", unit_data.get("unit_type", "")))
		if not unit_config.has(unit_id):
			push_warning("Editor map unit id not found, skipped: %s" % unit_id)
			continue

		var normalized: Dictionary = {
			"unit_id": unit_id,
			"general_id": String(unit_data.get("general_id", "")),
			"q": q,
			"r": r,
			"faction": String(unit_data.get("faction", unit_data.get("owner", "kingdom")))
		}
		editor_units.append(normalized)


func _load_provinces_from_map_data() -> void:
	editor_provinces.clear()
	var provinces_value: Variant = editor_map_data.get("provinces", [])
	if typeof(provinces_value) != TYPE_ARRAY:
		return
	for province_value: Variant in provinces_value as Array:
		if typeof(province_value) != TYPE_DICTIONARY:
			continue
		editor_provinces.append((province_value as Dictionary).duplicate(true))
	active_province_index = clampi(active_province_index, 0, maxi(0, editor_provinces.size() - 1))


func _rebuild_province_options() -> void:
	if province_option == null:
		return
	province_option.clear()
	for province: Dictionary in editor_provinces:
		var index: int = province_option.item_count
		province_option.add_item(String(province.get("name", province.get("province_id", "行省"))))
		province_option.set_item_metadata(index, index)
	if editor_provinces.is_empty():
		province_option.add_item("暂无行省")
		province_option.disabled = true
	else:
		province_option.disabled = false
		active_province_index = clampi(active_province_index, 0, editor_provinces.size() - 1)
		province_option.select(active_province_index)


func _rebuild_province_building_options() -> void:
	if province_building_option == null or editor_validator == null:
		return
	province_building_option.clear()
	var allowed_ids: Array[String] = ProvinceBuildingRules.allowed_building_ids(editor_validator.building_config)
	for building_id: String in allowed_ids:
		var building: Dictionary = editor_validator.building_config.get(building_id, {}) as Dictionary
		var index: int = province_building_option.item_count
		province_building_option.add_item(String(building.get("name", building_id)))
		province_building_option.set_item_metadata(index, building_id)


func _selected_province_building_id() -> String:
	if province_building_option == null or province_building_option.selected < 0:
		return ""
	var metadata: Variant = province_building_option.get_item_metadata(province_building_option.selected)
	return String(metadata) if metadata != null else ""


func _on_province_selected(index: int) -> void:
	active_province_index = index
	_update_status("当前行省：%s（左键绘制，右键擦除，Shift+左键填充）" % String(editor_provinces[index].get("name", "行省")) if index >= 0 and index < editor_provinces.size() else "暂无行省")


func _create_editor_province() -> void:
	var province_id: String = "editor_province_%02d" % (editor_provinces.size() + 1)
	var city_key: String = ""
	var owner: String = "neutral"
	if not editor_cities.is_empty():
		var first_city: Dictionary = editor_cities.values()[0] as Dictionary
		city_key = String(first_city.get("id", first_city.get("city_id", "")))
		owner = String(first_city.get("owner", "neutral"))
	editor_provinces.append({
		"province_id": province_id,
		"name": "新行省 %d" % editor_provinces.size(),
		"city_key": city_key,
		"owner": owner,
		"tiles": [],
		"building_capacity": 0,
		"town_capacity": 0,
		"towns": [],
		"buildings": [],
		"status": "normal"
	})
	active_province_index = editor_provinces.size() - 1
	_rebuild_province_options()
	_update_status("已创建行省，请在地图上绘制边界")


func _show_province_template_dialog() -> void:
	var dialog: Window = Window.new()
	dialog.name = "ProvinceTemplateDialog"
	dialog.title = "生成行省模板"
	dialog.size = Vector2i(360, 190)
	dialog.min_size = Vector2i(360, 190)
	dialog.exclusive = true
	dialog.transient = true
	dialog.close_requested.connect(dialog.queue_free)
	add_child(dialog)
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 18)
	dialog.add_child(margin)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)
	var label: Label = Label.new()
	label.text = "模板会按当前有效地图格划分初始边界，之后仍可手工修改。"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(label)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 8)
	content.add_child(buttons)
	for count: int in [7, 19]:
		var button: Button = Button.new()
		button.text = "%d 行省" % count
		button.custom_minimum_size = Vector2(100, 36)
		button.pressed.connect(func() -> void:
			_generate_province_template(count)
			dialog.queue_free()
		)
		buttons.add_child(button)
	dialog.popup_centered()


func _generate_province_template(count: int) -> void:
	var tile_records: Array[Dictionary] = []
	for tile_value: Variant in editor_tiles.values():
		if typeof(tile_value) == TYPE_DICTIONARY:
			tile_records.append(tile_value as Dictionary)
	tile_records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("r", 0)) == int(b.get("r", 0)):
			return int(a.get("q", 0)) < int(b.get("q", 0))
		return int(a.get("r", 0)) < int(b.get("r", 0))
	)
	if tile_records.is_empty():
		_update_status("没有有效地图格，无法生成行省模板")
		return
	editor_provinces.clear()
	var safe_count: int = clampi(count, 1, tile_records.size())
	var cities: Array = editor_cities.values()
	for province_index: int in range(safe_count):
		var start: int = int(floor(float(tile_records.size() * province_index) / float(safe_count)))
		var end: int = int(floor(float(tile_records.size() * (province_index + 1)) / float(safe_count)))
		var tiles: Array = []
		for tile_index: int in range(start, end):
			var tile: Dictionary = tile_records[tile_index]
			tiles.append({"q": int(tile.get("q", 0)), "r": int(tile.get("r", 0))})
		var city_key: String = ""
		var owner: String = "neutral"
		if province_index < cities.size() and typeof(cities[province_index]) == TYPE_DICTIONARY:
			var city: Dictionary = cities[province_index] as Dictionary
			city_key = String(city.get("id", city.get("city_id", "")))
			owner = String(city.get("owner", "neutral"))
		editor_provinces.append({
			"province_id": "editor_province_%02d" % (province_index + 1),
			"name": "模板行省 %d" % (province_index + 1),
			"city_key": city_key,
			"owner": owner,
			"tiles": tiles,
			"building_capacity": 0,
			"town_capacity": 0,
			"towns": [],
			"buildings": [],
			"status": "normal"
		})
	active_province_index = 0
	_rebuild_province_options()
	_update_status("已生成 %d 行省模板，可继续用左键绘制/右键擦除边界" % safe_count)


func _paint_province_boundary(q: int, r: int, erase: bool, flood: bool) -> void:
	if editor_provinces.is_empty():
		_create_editor_province()
	if active_province_index < 0 or active_province_index >= editor_provinces.size():
		return
	var province: Dictionary = editor_provinces[active_province_index]
	var tile_values: Array = province.get("tiles", []) as Array
	var target_key: String = ProvinceBoundaryTool.tile_key(q, r)
	if erase:
		for index: int in range(tile_values.size() - 1, -1, -1):
			if ProvinceBoundaryTool.tile_key(ProvinceBoundaryTool.parse_tile(tile_values[index]).x, ProvinceBoundaryTool.parse_tile(tile_values[index]).y) == target_key:
				tile_values.remove_at(index)
		province["tiles"] = tile_values
		_update_status("擦除行省边界：%s" % target_key)
		return
	var to_add: Dictionary = {target_key: true}
	if flood:
		var allowed: Dictionary = editor_valid_tile_keys.duplicate()
		var blocked: Dictionary = {}
		for other_index: int in range(editor_provinces.size()):
			if other_index == active_province_index:
				continue
			var other_tiles: Variant = editor_provinces[other_index].get("tiles", [])
			if typeof(other_tiles) == TYPE_ARRAY:
				for other_tile: Variant in other_tiles as Array:
					var other_coord: Vector2i = ProvinceBoundaryTool.parse_tile(other_tile)
					blocked[ProvinceBoundaryTool.tile_key(other_coord.x, other_coord.y)] = true
			to_add = ProvinceBoundaryTool.flood_fill(Vector2i(q, r), allowed, blocked)
	for key_value: Variant in to_add.keys():
		var key: String = String(key_value)
		var exists: bool = false
		for tile_value: Variant in tile_values:
			var coord: Vector2i = ProvinceBoundaryTool.parse_tile(tile_value)
			if ProvinceBoundaryTool.tile_key(coord.x, coord.y) == key:
				exists = true
				break
		if not exists:
			var coord_to_add: Vector2i = ProvinceBoundaryTool.parse_tile(key)
			tile_values.append({"q": coord_to_add.x, "r": coord_to_add.y})
	province["tiles"] = tile_values
	_update_status("绘制行省边界：%s（%d 格）" % [String(province.get("name", "行省")), tile_values.size()])


func _place_province_building(q: int, r: int) -> void:
	if active_province_index < 0 or active_province_index >= editor_provinces.size():
		_update_status("请先创建或选择行省")
		return
	var building_id: String = _selected_province_building_id()
	var building: Dictionary = editor_validator.building_config.get(building_id, {}) as Dictionary if editor_validator != null else {}
	var province: Dictionary = editor_provinces[active_province_index]
	var placement: Dictionary = ProvinceBuildingRules.can_place(building, province, q, r)
	if not bool(placement.get("ok", false)):
		_update_status(String(placement.get("reason", "不能放置建筑")))
		return
	var buildings: Array = province.get("buildings", []) as Array
	buildings.append({
		"building_type": building_id,
		"tile_key": "%d,%d" % [q, r],
		"q": q,
		"r": r,
		"level": 1
	})
	province["buildings"] = buildings
	_update_status("放置行省建筑：%s q=%d r=%d" % [String(building.get("name", building_id)), q, r])


func _save_editor_map() -> void:
	print("Save map button pressed")
	_sync_editor_map_data_from_state()
	if not _validate_current_map(false):
		_update_status("地图校验未通过，未保存")
		return
	var tiles_array: Array[Dictionary] = []
	for tile_value: Variant in editor_tiles.values():
		if typeof(tile_value) != TYPE_DICTIONARY:
			continue
		var tile_data: Dictionary = tile_value as Dictionary
		var terrain_id: String = String(tile_data.get("terrain", ""))
		if terrain_id == "":
			continue
		tiles_array.append({
			"q": int(tile_data.get("q", 0)),
			"r": int(tile_data.get("r", 0)),
			"terrain": terrain_id,
			"road": bool(tile_data.get("road", false))
		})

	var units_array: Array[Dictionary] = []
	for unit_value: Dictionary in editor_units:
		var formal_unit: Dictionary = {
			"unit_id": String(unit_value.get("unit_id", "")),
			"q": int(unit_value.get("q", 0)),
			"r": int(unit_value.get("r", 0)),
			"general_id": String(unit_value.get("general_id", ""))
		}
		if formal_unit["general_id"] == "":
			formal_unit.erase("general_id")
		units_array.append(formal_unit)

	var cities_array: Array[Dictionary] = []
	for city_value: Variant in editor_cities.values():
		if typeof(city_value) == TYPE_DICTIONARY:
			cities_array.append(city_value as Dictionary)

	editor_map_data["width"] = editor_map_width
	editor_map_data["height"] = editor_map_height
	editor_map_data["layout"] = "pointy_top"
	editor_map_data["coordinate_system"] = "axial"
	editor_map_data["tiles"] = tiles_array
	editor_map_data["cities"] = cities_array
	editor_map_data["initial_units"] = units_array
	editor_map_data.erase("units")

	if editor_document == null:
		editor_document = MAP_EDITOR_DOCUMENT_SCRIPT.new() as MapEditorDocument
	editor_document.data = editor_map_data
	var target_path: String = current_map_path if not current_map_path.is_empty() else EDITOR_MAP_PATH
	if not editor_document.save_to_path(target_path):
		push_warning("Could not save editor map: %s" % target_path)
		return
	editor_map_data = editor_document.data.duplicate(true)
	_update_status("保存地图：tiles=%d units=%d" % [tiles_array.size(), units_array.size()])
	print("Map editor saved: tiles=%d units=%d" % [tiles_array.size(), units_array.size()])


func _validate_current_map(show_dialog: bool = true) -> bool:
	if editor_validator == null:
		return true
	_sync_editor_map_data_from_state()
	var result: Dictionary = editor_validator.validate_map(editor_map_data)
	var errors: Array = result.get("errors", []) as Array
	var warnings: Array = result.get("warnings", []) as Array
	if errors.is_empty():
		_update_status("地图校验通过%s" % ("（有 %d 条提示）" % warnings.size() if not warnings.is_empty() else ""))
	else:
		_update_status("地图校验失败：%d 个错误" % errors.size())
	if show_dialog:
		if validation_dialog == null:
			validation_dialog = AcceptDialog.new()
			validation_dialog.name = "MapValidationDialog"
			validation_dialog.title = "地图校验"
			add_child(validation_dialog)
		var lines: Array[String] = []
		if errors.is_empty():
			lines.append("校验通过")
		else:
			lines.append("错误：")
			for error_value: Variant in errors:
				lines.append("• %s" % String(error_value))
		if not warnings.is_empty():
			lines.append("提示：")
			for warning_value: Variant in warnings:
				lines.append("• %s" % String(warning_value))
		validation_dialog.dialog_text = "\n".join(lines)
		validation_dialog.popup_centered()
	return errors.is_empty()


func _sync_editor_map_data_from_state() -> void:
	var tiles_array: Array = []
	for tile_value: Variant in editor_tiles.values():
		if typeof(tile_value) == TYPE_DICTIONARY:
			tiles_array.append((tile_value as Dictionary).duplicate(true))
	var units_array: Array = []
	for unit_value: Dictionary in editor_units:
		var formal_unit: Dictionary = {
			"unit_id": String(unit_value.get("unit_id", "")),
			"q": int(unit_value.get("q", 0)),
			"r": int(unit_value.get("r", 0))
		}
		var general_id: String = String(unit_value.get("general_id", ""))
		if not general_id.is_empty():
			formal_unit["general_id"] = general_id
		units_array.append(formal_unit)
	var cities_array: Array = []
	for city_value: Variant in editor_cities.values():
		if typeof(city_value) == TYPE_DICTIONARY:
			cities_array.append((city_value as Dictionary).duplicate(true))
	var provinces_array: Array = []
	for province_value: Dictionary in editor_provinces:
		provinces_array.append(province_value.duplicate(true))
	editor_map_data["tiles"] = tiles_array
	editor_map_data["initial_units"] = units_array
	editor_map_data["cities"] = cities_array
	editor_map_data["provinces"] = provinces_array
	editor_map_data["width"] = editor_map_width
	editor_map_data["height"] = editor_map_height
	editor_map_data["layout"] = "pointy_top"
	editor_map_data["coordinate_system"] = "axial"


func _refresh_all_hex_tiles() -> void:
	for key_value: Variant in hex_nodes.keys():
		var key: String = String(key_value)
		var hex_tile: EditorHexTile = hex_nodes.get(key) as EditorHexTile
		if hex_tile == null:
			continue
		var tile_value: Variant = editor_tiles.get(key, {})
		if typeof(tile_value) != TYPE_DICTIONARY:
			continue
		var tile_data: Dictionary = tile_value as Dictionary
		var q: int = int(tile_data.get("q", 0))
		var r: int = int(tile_data.get("r", 0))
		var terrain_id: String = String(tile_data.get("terrain", ""))
		hex_tile.setup(q, r, terrain_id, terrain_config, HEX_RADIUS)


func _ensure_tile_data(q: int, r: int) -> Dictionary:
	var key: String = _tile_key(q, r)
	if not editor_valid_tile_keys.has(key):
		return {}
	if not editor_tiles.has(key):
		editor_tiles[key] = {"q": q, "r": r, "terrain": "", "road": false}
	return editor_tiles[key] as Dictionary


func _sanitize_map_dimension(value: Variant) -> int:
	return clampi(int(value), MIN_EDITOR_MAP_DIMENSION, MAX_EDITOR_MAP_DIMENSION)


func _editor_map_local_bounds() -> Rect2:
	if editor_tiles.is_empty():
		return Rect2(-Vector2.ONE * HEX_RADIUS, Vector2.ONE * HEX_RADIUS * 2.0)
	var min_x: float = INF
	var max_x: float = -INF
	var min_y: float = INF
	var max_y: float = -INF
	for tile_value: Variant in editor_tiles.values():
		if typeof(tile_value) != TYPE_DICTIONARY:
			continue
		var tile: Dictionary = tile_value as Dictionary
		var center: Vector2 = HexMathScript.axial_to_pixel(int(tile.get("q", 0)), int(tile.get("r", 0)), HEX_RADIUS)
		min_x = minf(min_x, center.x)
		max_x = maxf(max_x, center.x)
		min_y = minf(min_y, center.y)
		max_y = maxf(max_y, center.y)
	min_x -= HEX_RADIUS
	max_x += HEX_RADIUS
	min_y -= HEX_RADIUS
	max_y += HEX_RADIUS
	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x, max_y - min_y))


func _center_editor_map(fit_zoom: bool = false) -> void:
	if map_root == null or editor_area == null:
		return
	var map_bounds: Rect2 = _editor_map_local_bounds()
	if fit_zoom:
		var viewport_size: Vector2 = editor_area.size
		if viewport_size.x > 0.0 and viewport_size.y > 0.0:
			var usable_size: Vector2 = viewport_size * 0.9
			var fit_factor: float = minf(usable_size.x / map_bounds.size.x, usable_size.y / map_bounds.size.y)
			editor_zoom = clampf(minf(1.0, fit_factor), MIN_EDITOR_ZOOM, MAX_EDITOR_ZOOM)
			map_root.scale = Vector2(editor_zoom, editor_zoom)

	var map_center: Vector2 = map_bounds.get_center() * editor_zoom
	map_root.position = editor_area.size * 0.5 - map_center
	_clamp_editor_map_position()


func _clamp_editor_map_position() -> void:
	if map_root == null or editor_area == null:
		return
	var map_bounds: Rect2 = _editor_map_local_bounds()
	var scaled_min: Vector2 = map_bounds.position * editor_zoom
	var scaled_max: Vector2 = map_bounds.end * editor_zoom
	var workspace_margin: Vector2 = editor_area.size * EDITOR_WORKSPACE_MARGIN_RATIO
	var min_position: Vector2 = Vector2(-workspace_margin.x - scaled_max.x, -workspace_margin.y - scaled_max.y)
	var max_position: Vector2 = editor_area.size + workspace_margin - scaled_min
	map_root.position.x = clampf(map_root.position.x, min_position.x, max_position.x)
	map_root.position.y = clampf(map_root.position.y, min_position.y, max_position.y)


func _is_in_editor_bounds(q: int, r: int) -> bool:
	return editor_valid_tile_keys.has(_tile_key(q, r))


func _tile_key(q: int, r: int) -> String:
	return "%d,%d" % [q, r]


func _terrain_display_name(terrain_id: String) -> String:
	if TERRAIN_DISPLAY_NAME_OVERRIDES.has(terrain_id):
		return String(TERRAIN_DISPLAY_NAME_OVERRIDES[terrain_id])
	var terrain_value: Variant = terrain_config.get(terrain_id, {})
	if typeof(terrain_value) == TYPE_DICTIONARY:
		var terrain_data: Dictionary = terrain_value as Dictionary
		return String(terrain_data.get("name", terrain_id))
	return terrain_id


func _terrain_preview_texture(terrain_id: String) -> Texture2D:
	if terrain_preview_cache.has(terrain_id):
		return terrain_preview_cache[terrain_id] as Texture2D

	var terrain_value: Variant = terrain_config.get(terrain_id, {})
	var terrain_data: Dictionary = terrain_value as Dictionary if typeof(terrain_value) == TYPE_DICTIONARY else {}
	var texture_path: String = String(terrain_data.get("texture_path", ""))
	if texture_path.is_empty():
		push_warning("No terrain texture_path configured for: %s" % terrain_id)
		return null

	var texture: Texture2D = load(texture_path) as Texture2D
	if texture == null:
		push_warning("Could not load terrain preview texture: %s" % texture_path)
		return null
	terrain_preview_cache[terrain_id] = texture
	return texture


func _terrain_color(terrain_id: String) -> Color:
	var terrain_value: Variant = terrain_config.get(terrain_id, {})
	if typeof(terrain_value) == TYPE_DICTIONARY:
		var terrain_data: Dictionary = terrain_value as Dictionary
		if terrain_data.has("color"):
			return Color.html(String(terrain_data["color"]))
	return Color.MAGENTA


func _unit_name(unit_id: String) -> String:
	var unit_value: Variant = unit_config.get(unit_id, {})
	if typeof(unit_value) == TYPE_DICTIONARY:
		var unit_data: Dictionary = unit_value as Dictionary
		return String(unit_data.get("name", unit_id))
	return unit_id


func _unit_short_label(unit_id: String) -> String:
	var unit_value: Variant = unit_config.get(unit_id, {})
	if typeof(unit_value) != TYPE_DICTIONARY:
		return "兵"

	var unit_data: Dictionary = unit_value as Dictionary
	var unit_class: String = String(unit_data.get("class", ""))
	var faction: String = String(unit_data.get("faction", ""))
	if unit_class == "cavalry":
		return "骑"
	if unit_class == "ranged":
		return "弓"
	if faction == "clan":
		return "战"
	return "民"


func _faction_display_name(faction: String) -> String:
	if faction == "kingdom":
		return "王国"
	if faction == "clan":
		return "氏族"
	if faction == "neutral":
		return "中立"
	return faction


func _faction_color(faction: String) -> Color:
	if faction == "kingdom":
		return Color(0.12, 0.35, 0.95, 1.0)
	if faction == "clan":
		return Color(0.86, 0.13, 0.12, 1.0)
	return Color(0.45, 0.45, 0.45, 1.0)


func _update_status(text: String) -> void:
	if status_label != null:
		status_label.text = text
