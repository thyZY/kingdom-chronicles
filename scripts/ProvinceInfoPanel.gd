class_name ProvinceInfoPanel
extends PanelContainer

signal close_requested

# ── 节点引用 ──────────────────────────────────────────────────────────────────
var margin: MarginContainer = null
var root: VBoxContainer = null

var province_name_label: Label = null
var capital_label: Label = null
var owner_label: Label = null
var tile_count_label: Label = null
var town_label: Label = null
var building_label: Label = null
var resource_label: Label = null

var close_button: Button = null

# ── 当前显示状态 ──────────────────────────────────────────────────────────────
var current_province_id: String = ""


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 1200
	add_to_group("ui_blocks_map")

	# 面板样式
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color.html("#16191D")
	panel_style.border_color = Color(0.80, 0.80, 0.76, 0.35)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(6)
	add_theme_stylebox_override("panel", panel_style)

	# 内边距
	margin = MarginContainer.new()
	margin.name = "ProvinceInfoMargin"
	margin.mouse_filter = Control.MOUSE_FILTER_STOP
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	# 主容器
	root = VBoxContainer.new()
	root.name = "ProvinceInfoRoot"
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)

	# Header 行
	var header: HBoxContainer = HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(header)

	province_name_label = Label.new()
	province_name_label.name = "ProvinceNameLabel"
	province_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	province_name_label.add_theme_font_size_override("font_size", 16)
	province_name_label.add_theme_constant_override("outline_size", 1)
	province_name_label.add_theme_color_override("font_outline_color", Color(1.0, 1.0, 1.0, 0.25))
	province_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(province_name_label)

	close_button = Button.new()
	close_button.text = "\u00d7"
	close_button.custom_minimum_size = Vector2(24.0, 24.0)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.add_theme_font_size_override("font_size", 18)
	close_button.pressed.connect(_on_close_pressed)
	header.add_child(close_button)

	# 分隔线
	root.add_child(_make_separator())

	# 首府
	capital_label = _make_info_label()
	root.add_child(capital_label)

	# 所属阵营
	owner_label = _make_info_label()
	root.add_child(owner_label)

	# 地块数量
	tile_count_label = _make_info_label()
	root.add_child(tile_count_label)

	# 分隔线
	root.add_child(_make_separator())

	# 乡镇
	town_label = _make_info_label()
	root.add_child(town_label)

	# 行省建筑
	building_label = _make_info_label()
	root.add_child(building_label)

	# 资源产出
	resource_label = _make_info_label()
	root.add_child(resource_label)


func _make_info_label() -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 13)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


func _make_separator() -> HSeparator:
	var sep := HSeparator.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sep


# ── 公开接口 ──────────────────────────────────────────────────────────────────

func show_province(province_data: Dictionary, city_data: Dictionary, _viewer_owner: String, province_income_desc: String = "") -> void:
	var pid: String = str(province_data.get("province_id", ""))
	if current_province_id == pid and visible and province_income_desc == "":
		return  # 同一行省无强制刷新时不重复更新

	current_province_id = pid

	var province_owner: String = str(province_data.get("owner", "neutral"))
	var is_owned: bool = province_owner == _viewer_owner

	var province_name: String = str(province_data.get("name", ""))
	var capital_name: String = str(city_data.get("name", "")).strip_edges()
	var tile_count: int = (province_data.get("tiles", []) as Array).size()
	var owner_display: String = _owner_display_name(province_owner)

	# 安全处理 + 诊断日志
	var city_key_debug: String = str(province_data.get("city_key", ""))
	var city_found: bool = not capital_name.is_empty()
	if city_found:
		print("PROVINCE_PANEL_CITY_LOOKUP province_id=%s city_key=%s found=true city_name=%s" % [
			pid, city_key_debug, capital_name
		])
	else:
		push_warning("PROVINCE_PANEL_CITY_MISSING city_key=%s province_id=%s" % [
			city_key_debug, pid
		])
		capital_name = "未知"

	# 始终公开
	province_name_label.text = province_name
	capital_label.text = "首府：" + capital_name
	owner_label.text = "所属阵营：" + owner_display
	tile_count_label.text = "地块数量：" + str(tile_count)

	if is_owned:
		# 己方：显示实际数据
		var town_arr: Array = province_data.get("towns", []) as Array
		var town_cap: int = int(province_data.get("town_capacity", 0))
		var building_arr: Array = province_data.get("buildings", []) as Array
		var building_cap: int = int(province_data.get("building_capacity", 0))

		town_label.text = "乡镇：" + str(town_arr.size()) + " / " + str(town_cap)
		building_label.text = "行省建筑：" + str(building_arr.size()) + " / " + str(building_cap)
		if province_income_desc != "":
			resource_label.text = "行省效果：" + province_income_desc
		elif building_arr.is_empty():
			resource_label.text = "资源产出：无"
		else:
			resource_label.text = "资源产出：暂未启用"

		var visibility: String = "full"
		print("PROVINCE_PANEL_SHOW id=%s owner=%s visibility=%s tiles=%d" % [pid, province_owner, visibility, tile_count])
	else:
		# 非己方：显示情报不足
		town_label.text = "乡镇：未知（敌方情报不足）"
		building_label.text = "行省建筑：未知（敌方情报不足）"
		resource_label.text = "资源产出：未知（敌方情报不足）"

		var visibility: String = "unknown"
		print("PROVINCE_PANEL_SHOW id=%s owner=%s visibility=%s tiles=%d" % [pid, province_owner, visibility, tile_count])

	visible = true
	_request_objective_panel_relayout()


func hide_panel() -> void:
	if not visible:
		return
	visible = false
	current_province_id = ""
	print("PROVINCE_PANEL_HIDE")
	_request_objective_panel_relayout()


func _request_objective_panel_relayout() -> void:
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("_configure_objective_panel_layout"):
		scene.call_deferred("_configure_objective_panel_layout")


func get_current_province_id() -> String:
	return current_province_id


# ── 内部方法 ──────────────────────────────────────────────────────────────────

func _owner_display_name(owner: String) -> String:
	match owner:
		"kingdom":
			return "\u738b\u56fd"
		"clan":
			return "\u6c0f\u65cf"
		_:
			return "\u4e2d\u7acb"


func _on_close_pressed() -> void:
	close_requested.emit()
