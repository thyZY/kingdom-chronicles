class_name ProvinceBuildPanel
extends Control

signal close_requested
signal building_placement_requested(province_id: String, building_type: String)

# ── 节点引用 ──────────────────────────────────────────────────────────────────
var screen_mask: ColorRect = null
var build_host: CenterContainer = null
var panel_container: PanelContainer = null
var build_scroll: ScrollContainer = null
var title_label: Label = null
var capacity_label: Label = null
var cards_container: GridContainer = null
var category_row: HBoxContainer = null
var category_buttons: Dictionary = {}
var close_button_top: Button = null
var close_button_bottom: Button = null

# ── 配置 ──────────────────────────────────────────────────────────────────────
var _building_config: Dictionary = {}
var _building_types: Array[String] = []

# ── 状态 ──────────────────────────────────────────────────────────────────────
var current_province_id: String = ""
var current_center_city_level: int = 1

# ── 资源中文名映射 ──────────────────────────────────────────────────────────────
const RESOURCE_DISPLAY_NAMES := {
	"gold": "\u91d1\u5e01",
	"iron": "\u94c1",
	"horse": "\u9a6c",
	"science": "\u79d1\u6280",
	"crystal": "\u9b54\u6676",
	"saltpeter": "\u785d\u77f3",
	"housing": "\u4f4f\u623f"
}

# ── 建筑中文名 fallback ──────────────────────────────────────────────────────
const BUILDING_DISPLAY_NAMES := {
	"province_marketplace": "\u5e02\u96c6",
	"market": "\u5e02\u96c6\uff08\u65e7\u6570\u636e\uff09",
	"farm": "\u519c\u7530",
	"pasture": "\u7267\u573a",
	"iron_mine": "\u94c1\u77ff\u5c71",
	"academy": "\u5b66\u9662",
	"crystal_mine": "\u9b54\u77f3\u77ff\u5c71",
	"saltpeter_mine": "\u785d\u77f3\u77ff\u5c71",
	"township": "\u4e61\u9547"
}
const BUILDING_CATEGORY_LABELS := {
	"all": "全部",
	"resource": "资源",
	"production": "生产",
	"defense": "防御",
	"township": "乡镇"
}
const PRODUCTION_BUILDING_TYPES := ["barracks", "province_stable", "workshop"]
const DEFENSE_BUILDING_TYPES := ["wooden_fort", "bastion"]
const TOWNSHIP_BUILDING_TYPES := ["township"]
var active_category: String = "all"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 1400

	# ── 遮罩 ──────────────────────────────────────────────────────────────────
	screen_mask = ColorRect.new()
	screen_mask.name = "ScreenMask"
	screen_mask.color = Color(0.0, 0.0, 0.0, 0.45)
	screen_mask.mouse_filter = Control.MOUSE_FILTER_STOP
	screen_mask.z_index = 0
	screen_mask.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen_mask.offset_left = 0.0
	screen_mask.offset_top = 0.0
	screen_mask.offset_right = 0.0
	screen_mask.offset_bottom = 0.0
	screen_mask.gui_input.connect(_on_mask_gui_input)
	add_child(screen_mask)

	# The host owns centering; the panel itself must keep its content size.
	build_host = CenterContainer.new()
	build_host.name = "BuildHost"
	build_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_host.z_index = 1
	build_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	build_host.offset_left = 0.0
	build_host.offset_top = 0.0
	build_host.offset_right = 0.0
	build_host.offset_bottom = 0.0
	add_child(build_host)

	# ── 面板本体 ──────────────────────────────────────────────────────────────
	panel_container = PanelContainer.new()
	panel_container.name = "BuildPanelContainer"
	panel_container.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_container.z_index = 1
	panel_container.add_to_group("ui_blocks_map")
	panel_container.size = Vector2(380.0, 0.0)
	panel_container.custom_minimum_size = Vector2(380.0, 0.0)

	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color.html("#16191D")
	panel_style.border_color = Color(0.80, 0.80, 0.76, 0.35)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(6)
	panel_container.add_theme_stylebox_override("panel", panel_style)

	build_host.add_child(panel_container)

	# ── 内边距 ────────────────────────────────────────────────────────────────
	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_STOP
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel_container.add_child(margin)

	var root: VBoxContainer = VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	# ── Header ────────────────────────────────────────────────────────────────
	var header: HBoxContainer = HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(header)

	title_label = Label.new()
	title_label.name = "BuildTitleLabel"
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.add_theme_font_size_override("font_size", 16)
	title_label.add_theme_constant_override("outline_size", 1)
	title_label.add_theme_color_override("font_outline_color", Color(1.0, 1.0, 1.0, 0.25))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)

	close_button_top = Button.new()
	close_button_top.text = "\u00d7"
	close_button_top.custom_minimum_size = Vector2(24.0, 24.0)
	close_button_top.focus_mode = Control.FOCUS_NONE
	close_button_top.add_theme_font_size_override("font_size", 18)
	close_button_top.pressed.connect(_on_close_pressed)
	header.add_child(close_button_top)

	# ── 行省名称与容量 ─────────────────────────────────────────────────────
	capacity_label = _make_label()
	root.add_child(capacity_label)

	category_row = HBoxContainer.new()
	category_row.name = "CategoryChips"
	category_row.mouse_filter = Control.MOUSE_FILTER_STOP
	category_row.add_theme_constant_override("separation", 6)
	category_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(category_row)
	_rebuild_category_chips()

	# ── 分隔线 ────────────────────────────────────────────────────────────────
	root.add_child(_make_separator())

	# ── 可滚动卡片区域 ──────────────────────────────────────────────────────
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.custom_minimum_size = Vector2.ZERO
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.clip_contents = true
	root.add_child(scroll)
	build_scroll = scroll

	cards_container = GridContainer.new()
	cards_container.name = "BuildingGrid"
	cards_container.mouse_filter = Control.MOUSE_FILTER_STOP
	cards_container.columns = 2
	cards_container.add_theme_constant_override("h_separation", 8)
	cards_container.add_theme_constant_override("v_separation", 8)
	cards_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cards_container)

	# ── 底部关闭按钮 ──────────────────────────────────────────────────────────
	root.add_child(_make_separator())
	close_button_bottom = Button.new()
	close_button_bottom.text = "\u5173\u95ed"
	close_button_bottom.custom_minimum_size = Vector2(80.0, 28.0)
	close_button_bottom.focus_mode = Control.FOCUS_NONE
	close_button_bottom.add_theme_font_size_override("font_size", 13)
	close_button_bottom.pressed.connect(_on_close_pressed)
	root.add_child(close_button_bottom)


func set_config(building_config: Dictionary, building_types: Array[String]) -> void:
	_building_config = building_config
	_building_types = building_types


func _make_label() -> Label:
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


func _rebuild_category_chips() -> void:
	if category_row == null:
		return
	for child in category_row.get_children():
		category_row.remove_child(child)
		child.queue_free()
	category_buttons.clear()
	for category_key: String in BUILDING_CATEGORY_LABELS.keys():
		var chip := Button.new()
		chip.name = "Category_%s" % category_key
		chip.text = str(BUILDING_CATEGORY_LABELS[category_key])
		chip.toggle_mode = true
		chip.focus_mode = Control.FOCUS_NONE
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0.0, 28.0)
		chip.add_theme_font_size_override("font_size", 12)
		chip.pressed.connect(_on_category_pressed.bind(category_key))
		category_row.add_child(chip)
		category_buttons[category_key] = chip
	_update_category_chip_state()


func _on_category_pressed(category_key: String) -> void:
	active_category = category_key
	_update_category_chip_state()
	_rebuild_cards()


func _update_category_chip_state() -> void:
	for category_key: String in category_buttons.keys():
		var chip: Button = category_buttons[category_key] as Button
		if chip != null:
			chip.button_pressed = category_key == active_category


func _building_category(building_type: String) -> String:
	if building_type in PRODUCTION_BUILDING_TYPES:
		return "production"
	if building_type in DEFENSE_BUILDING_TYPES:
		return "defense"
	if building_type in TOWNSHIP_BUILDING_TYPES:
		return "township"
	return "resource"


func _building_name(building_type: String) -> String:
	var bdata: Dictionary = _building_config.get(building_type, {}) as Dictionary
	if bdata.has("name") and str(bdata.get("name", "")) != "":
		return str(bdata.get("name", ""))
	return BUILDING_DISPLAY_NAMES.get(building_type, building_type)


func _resource_name(resource_key: String) -> String:
	return RESOURCE_DISPLAY_NAMES.get(resource_key, resource_key)


func _cost_text(building_type: String) -> String:
	var level_data: Dictionary = {}
	if _building_config.has(building_type):
		var bdata: Dictionary = _building_config[building_type] as Dictionary
		level_data = bdata.get("levels", {}).get("1", {}) as Dictionary
	var cost: Dictionary = level_data.get("cost", {}) as Dictionary
	var parts: Array[String] = []
	for key: String in cost.keys():
		var amount: int = int(cost.get(key, 0))
		if amount != 0:
			parts.append("%s %d" % [_resource_name(key), amount])
	if parts.is_empty():
		push_warning("PROVINCE_BUILD_COST_EMPTY building_type=%s config_keys=%s" % [building_type, str(_building_config.keys())])
		return "建造费用：无"
	return "建造费用：" + "，".join(parts)


func _income_text(building_type: String) -> String:
	var level_data: Dictionary = {}
	if _building_config.has(building_type):
		var bdata: Dictionary = _building_config[building_type] as Dictionary
		level_data = bdata.get("levels", {}).get("1", {}) as Dictionary
	var income: Dictionary = level_data.get("income", {}) as Dictionary
	var parts: Array[String] = []
	for key: String in income.keys():
		var amount: int = int(income.get(key, 0))
		var rname: String = _resource_name(key)
		if amount > 0:
			if key == "housing":
				parts.append("%s +%d" % [rname, amount])
			else:
				parts.append("%s +%d/回合" % [rname, amount])
		elif amount < 0:
			if key == "housing":
				parts.append("%s %d" % [rname, amount])
			else:
				parts.append("%s %d/回合" % [rname, amount])

	# 农田河湖加成，直接追加到 parts 同一行
	var bonus: Dictionary = level_data.get("river_or_lake_bonus", {}) as Dictionary
	var housing_bonus: int = int(bonus.get("housing", 0))
	if housing_bonus != 0:
		parts.append("临河/湖 +%d住房" % housing_bonus)

	if parts.is_empty():
		var maintenance: Dictionary = level_data.get("maintenance", {}) as Dictionary
		var maintenance_parts: Array[String] = []
		for key: String in maintenance.keys():
			var amount: int = int(maintenance.get(key, 0))
			if amount > 0:
				maintenance_parts.append("%s -%d/\u56de\u5408" % [_resource_name(key), amount])
		if not maintenance_parts.is_empty():
			return "\u7ef4\u62a4\u8d39\uff1a" + "\uff0c".join(maintenance_parts)
		push_warning("PROVINCE_BUILD_INCOME_EMPTY building_type=%s" % building_type)
		parts.append("无资源收益")
	parts.append_array(_production_effect_parts(level_data))
	return "，".join(parts)


func _production_effect_parts(level_data: Dictionary) -> Array[String]:
	var parts: Array[String] = []
	if bool(level_data.get("unlock_cavalry_production", false)):
		parts.append("解锁骑兵生产")
	if bool(level_data.get("unlock_ranged_production", false)):
		parts.append("解锁远程单位生产")
	var infantry_level: int = int(level_data.get("infantry_start_level_bonus", 0))
	if infantry_level != 0:
		parts.append("步兵初始等级 +%d" % infantry_level)
	var infantry_slots: int = int(level_data.get("infantry_production_slot_bonus", 0))
	if infantry_slots != 0:
		parts.append("步兵生产槽 +%d" % infantry_slots)
	var cavalry_slots: int = int(level_data.get("cavalry_production_slot_bonus", 0))
	if cavalry_slots != 0:
		parts.append("骑兵生产槽 +%d" % cavalry_slots)
	var ranged_slots: int = int(level_data.get("ranged_production_slot_bonus", 0))
	if ranged_slots != 0:
		parts.append("远程生产槽 +%d" % ranged_slots)
	var capacity: int = int(level_data.get("land_unit_capacity_bonus", 0))
	if capacity != 0:
		parts.append("陆军容量 +%d" % capacity)
	var garrison: int = int(level_data.get("friendly_garrison_damage_reduction_percent", 0))
	if garrison != 0:
		parts.append("友军驻军减伤 +%d%%" % garrison)
	var defense: int = int(level_data.get("city_defense_bonus_percent", 0))
	if defense != 0:
		parts.append("城防 +%d%%" % defense)
	return parts


func _rebuild_cards() -> void:
	# 清理旧卡片
	for child in cards_container.get_children():
		cards_container.remove_child(child)
		child.queue_free()

	# 为每个建筑类型创建卡片
	for building_type: String in _building_types:
		if active_category != "all" and _building_category(building_type) != active_category:
			continue
		var card: PanelContainer = _make_building_card(building_type)
		cards_container.add_child(card)
		# 一次性诊断日志
		var level_data: Dictionary = {}
		if _building_config.has(building_type):
			var bd: Dictionary = _building_config[building_type] as Dictionary
			level_data = bd.get("levels", {}).get("1", {}) as Dictionary
		print("PROVINCE_BUILD_CARD_DEBUG building_type=%s has_config=%s level1_keys=%s cost=%s income=%s cost_text=%s income_text=%s" % [
			building_type,
			str(_building_config.has(building_type)),
			str(level_data.keys()),
			str(level_data.get("cost", {})),
			str(level_data.get("income", {})),
			_cost_text(building_type),
			_income_text(building_type)
		])


func _make_building_card(building_type: String) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.name = "BuildingCard_%s" % building_type
	card.custom_minimum_size = Vector2(0.0, 112.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var card_style: StyleBoxFlat = StyleBoxFlat.new()
	card_style.bg_color = Color(0.09, 0.10, 0.12, 1.0)
	card_style.border_color = Color(0.80, 0.80, 0.76, 0.24)
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(5)
	card.add_theme_stylebox_override("panel", card_style)

	var card_margin: MarginContainer = MarginContainer.new()
	card_margin.mouse_filter = Control.MOUSE_FILTER_STOP
	card_margin.add_theme_constant_override("margin_left", 8)
	card_margin.add_theme_constant_override("margin_top", 8)
	card_margin.add_theme_constant_override("margin_right", 8)
	card_margin.add_theme_constant_override("margin_bottom", 8)
	card.add_child(card_margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_STOP
	vbox.add_theme_constant_override("separation", 4)
	card_margin.add_child(vbox)

	var name_label: Label = _make_label()
	name_label.add_theme_font_size_override("font_size", 14)
	name_label.text = _building_name(building_type)
	vbox.add_child(name_label)

	var income_str: String = _income_text(building_type)
	if income_str != "\u6536\u76ca\uff1a\u65e0":
		var effect_label: Label = _make_label()
		effect_label.text = income_str
		vbox.add_child(effect_label)

	var cost_str: String = _cost_text(building_type)
	var cost_label: Label = _make_label()
	cost_label.text = cost_str
	vbox.add_child(cost_label)

	var action_btn: Button = Button.new()
	action_btn.text = "\u9009\u62e9\u5efa\u9020\u4f4d\u7f6e"
	action_btn.disabled = false
	var building_data: Dictionary = _building_config.get(building_type, {}) as Dictionary
	var level_data: Dictionary = building_data.get("levels", {}).get("1", {}) as Dictionary
	var required_city_level: int = int(level_data.get("city_level_required", 0))
	if required_city_level > current_center_city_level:
		action_btn.disabled = true
		action_btn.text = "\u9700\u8981\u57ce\u5e02\u7b49\u7ea7V"
		action_btn.tooltip_text = "\u68f1\u5821\u9700\u8981\u57ce\u5e02\u7b49\u7ea7V"
	action_btn.focus_mode = Control.FOCUS_NONE
	action_btn.add_theme_font_size_override("font_size", 12)
	action_btn.custom_minimum_size = Vector2(0.0, 24.0)
	# 闭包安全：用 building_type 局部变量
	var bt: String = building_type
	action_btn.pressed.connect(_on_placement_requested.bind(bt))
	vbox.add_child(action_btn)

	return card


func _on_placement_requested(building_type: String) -> void:
	if current_province_id != "":
		building_placement_requested.emit(current_province_id, building_type)


# ── 公开接口 ──────────────────────────────────────────────────────────────────

func refresh_layout() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	offset_left = 0.0
	offset_top = 0.0
	offset_right = 0.0
	offset_bottom = 0.0
	if screen_mask != null:
		screen_mask.set_anchors_preset(Control.PRESET_FULL_RECT)
		screen_mask.offset_left = 0.0
		screen_mask.offset_top = 0.0
		screen_mask.offset_right = 0.0
		screen_mask.offset_bottom = 0.0
	var safe_rect: Rect2 = _get_runtime_safe_rect()
	if build_host != null:
		build_host.set_anchors_preset(Control.PRESET_TOP_LEFT)
		build_host.offset_left = safe_rect.position.x
		build_host.offset_top = safe_rect.position.y
		build_host.offset_right = safe_rect.end.x
		build_host.offset_bottom = safe_rect.end.y
	if panel_container != null:
		var desired_width: float = maxf(390.0, minf(500.0, safe_rect.size.x * 0.60))
		var panel_width: float = minf(maxf(1.0, safe_rect.size.x), desired_width)
		# The card list is intentionally taller than the panel and must be hosted by
		# the expanding ScrollContainer.  Deriving the panel height from the
		# current child minimum size makes a second open collapse the scroll area to
		# zero after placement has hidden the panel once.
		var panel_height: float = maxf(1.0, safe_rect.size.y)
		var panel_size := Vector2(panel_width, panel_height)
		panel_container.custom_minimum_size = panel_size
		panel_container.size = panel_size
		if build_scroll != null:
			build_scroll.scroll_vertical = 0


func _get_runtime_safe_rect() -> Rect2:
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("get_runtime_ui_safe_rect"):
		var runtime_rect: Rect2 = scene.call("get_runtime_ui_safe_rect")
		return runtime_rect
	var viewport_size: Vector2 = get_viewport_rect().size
	return Rect2(Vector2(12.0, 70.0), Vector2(maxf(1.0, viewport_size.x - 24.0), maxf(1.0, viewport_size.y - 82.0)))


func show_for_province(province_data: Dictionary, _viewer_owner: String) -> void:
	var pid: String = str(province_data.get("province_id", ""))
	if current_province_id == pid and visible:
		return

	current_province_id = pid
	current_center_city_level = int(province_data.get("center_city_level", 1))

	var province_name: String = str(province_data.get("name", ""))
	var buildings_arr: Array = province_data.get("buildings", []) as Array
	var building_cap: int = int(province_data.get("building_capacity", 0))
	var ordinary_count: int = int(province_data.get("ordinary_building_count", buildings_arr.size()))
	var township_count: int = int(province_data.get("township_count", 0))
	var township_capacity: int = int(province_data.get("township_capacity", 0))

	title_label.text = "\u884c\u7701\u5efa\u8bbe\u2014\u2014" + province_name
	capacity_label.text = "\u884c\u7701\u5efa\u7b51\uff1a%d / %d\n\u4e61\u9547\uff1a%d / %d" % [ordinary_count, building_cap, township_count, township_capacity]

	# 重建卡片
	_rebuild_cards()

	# 显式显示所有层级
	show()
	screen_mask.show()
	screen_mask.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_container.show()
	panel_container.mouse_filter = Control.MOUSE_FILTER_STOP
	refresh_layout()
	call_deferred("refresh_layout")

	var b_count: int = buildings_arr.size()
	print("PROVINCE_BUILD_PANEL_SHOW id=%s buildings=%d capacity=%d types=%d" % [pid, b_count, building_cap, _building_types.size()])


func hide_panel() -> void:
	if not visible:
		return

	# 完整退出模态状态：所有层级逐一隐藏
	screen_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_mask.hide()
	panel_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_container.hide()
	panel_container.custom_minimum_size = Vector2.ZERO
	panel_container.size = Vector2.ZERO
	hide()
	current_province_id = ""

	print("PROVINCE_BUILD_PANEL_HIDE")

	# 诊断：确认所有节点已退出
	var hovered_after: Control = null
	if get_viewport() != null:
		hovered_after = get_viewport().gui_get_hovered_control()
	print("BUILD_UI_CLOSE_STATE root_visible=%s mask_visible=%s mask_filter=%s panel_visible=%s panel_filter=%s hovered=%s" % [
		visible,
		screen_mask.visible,
		screen_mask.mouse_filter,
		panel_container.visible,
		panel_container.mouse_filter,
		hovered_after.name if hovered_after != null else "none"
	])


func get_current_province_id() -> String:
	return current_province_id


# ── 内部方法 ──────────────────────────────────────────────────────────────────

func _on_mask_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close_requested.emit()


func _on_close_pressed() -> void:
	close_requested.emit()
