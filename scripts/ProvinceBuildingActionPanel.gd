class_name ProvinceBuildingActionPanel
extends Control

signal building_action_requested(action: String, province_id: String, tile_key: String)
signal panel_closed()

var screen_mask: ColorRect = null
var action_center: CenterContainer = null
var panel_container: PanelContainer = null
var title_label: Label = null
var info_label: Label = null
var occ_warning_label: Label = null
var remove_button: Button = null
var close_button: Button = null
var confirm_container: Control = null
var confirm_title: Label = null
var confirm_info: Label = null
var confirm_remove_button: Button = null
var confirm_cancel_button: Button = null

var current_province_id: String = ""
var current_tile_key: String = ""
var current_building_type: String = ""
var is_confirm_mode: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 1500

	# ── 遮罩 ──
	screen_mask = ColorRect.new()
	screen_mask.name = "ActionScreenMask"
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

	# Keep the full-screen dimmer separate from the centered action window.
	action_center = CenterContainer.new()
	action_center.name = "ActionCenter"
	action_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_center.z_index = 1
	action_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	action_center.offset_left = 0.0
	action_center.offset_top = 0.0
	action_center.offset_right = 0.0
	action_center.offset_bottom = 0.0
	add_child(action_center)

	# ── 主面板 ──
	panel_container = PanelContainer.new()
	panel_container.name = "ActionPanelContainer"
	panel_container.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_container.z_index = 1
	panel_container.add_to_group("ui_blocks_map")
	panel_container.size = Vector2(360.0, 0.0)
	panel_container.custom_minimum_size = Vector2(360.0, 0.0)
	panel_container.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel_container.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color.html("#16191D")
	panel_style.border_color = Color(0.80, 0.80, 0.76, 0.35)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(6)
	panel_container.add_theme_stylebox_override("panel", panel_style)

	action_center.add_child(panel_container)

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

	# ── 标题 ──
	title_label = Label.new()
	title_label.name = "ActionTitle"
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.add_theme_font_size_override("font_size", 16)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(title_label)

	root.add_child(HSeparator.new())

	# ── 信息 ──
	info_label = Label.new()
	info_label.name = "ActionInfo"
	info_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_label.add_theme_font_size_override("font_size", 13)
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(info_label)

	# ── 占领警告 ──
	occ_warning_label = Label.new()
	occ_warning_label.name = "OccupationWarningLabel"
	occ_warning_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	occ_warning_label.add_theme_font_size_override("font_size", 13)
	occ_warning_label.add_theme_color_override("font_color", Color.html("#E05858"))
	occ_warning_label.text = "\u8be5\u5efa\u7b51\u88ab\u5360\u9886"
	occ_warning_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	occ_warning_label.visible = false
	root.add_child(occ_warning_label)

	root.add_child(HSeparator.new())

	# ── 按钮行 ──
	var button_row: HBoxContainer = HBoxContainer.new()
	button_row.mouse_filter = Control.MOUSE_FILTER_STOP
	button_row.alignment = BoxContainer.ALIGNMENT_END
	button_row.add_theme_constant_override("separation", 8)
	root.add_child(button_row)

	close_button = Button.new()
	close_button.text = "\u5173\u95ed"
	close_button.custom_minimum_size = Vector2(80.0, 28.0)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.add_theme_font_size_override("font_size", 13)
	close_button.pressed.connect(_on_close_pressed)
	button_row.add_child(close_button)

	remove_button = Button.new()
	remove_button.text = "\u79fb\u9664\u5efa\u7b51"
	remove_button.custom_minimum_size = Vector2(100.0, 28.0)
	remove_button.focus_mode = Control.FOCUS_NONE
	remove_button.add_theme_font_size_override("font_size", 13)
	remove_button.pressed.connect(_on_remove_pressed)
	button_row.add_child(remove_button)

	# ── 确认容器（初始隐藏） ──
	confirm_container = Control.new()
	confirm_container.name = "ConfirmContainer"
	confirm_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confirm_container.visible = false
	add_child(confirm_container)

	var confirm_panel: PanelContainer = PanelContainer.new()
	confirm_panel.name = "ConfirmSubPanel"
	confirm_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	confirm_panel.z_index = 2
	confirm_panel.size = Vector2(360.0, 0.0)
	confirm_panel.custom_minimum_size = Vector2(360.0, 0.0)
	confirm_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	confirm_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var confirm_style: StyleBoxFlat = StyleBoxFlat.new()
	confirm_style.bg_color = Color.html("#16191D")
	confirm_style.border_color = Color(0.80, 0.80, 0.76, 0.35)
	confirm_style.set_border_width_all(1)
	confirm_style.set_corner_radius_all(6)
	confirm_panel.add_theme_stylebox_override("panel", confirm_style)
	confirm_container.add_child(confirm_panel)

	var confirm_margin: MarginContainer = MarginContainer.new()
	confirm_margin.mouse_filter = Control.MOUSE_FILTER_STOP
	confirm_margin.add_theme_constant_override("margin_left", 12)
	confirm_margin.add_theme_constant_override("margin_top", 12)
	confirm_margin.add_theme_constant_override("margin_right", 12)
	confirm_margin.add_theme_constant_override("margin_bottom", 12)
	confirm_panel.add_child(confirm_margin)

	var confirm_root: VBoxContainer = VBoxContainer.new()
	confirm_root.mouse_filter = Control.MOUSE_FILTER_STOP
	confirm_root.add_theme_constant_override("separation", 8)
	confirm_margin.add_child(confirm_root)

	confirm_title = Label.new()
	confirm_title.name = "ConfirmTitle"
	confirm_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confirm_title.add_theme_font_size_override("font_size", 16)
	confirm_root.add_child(confirm_title)

	confirm_root.add_child(HSeparator.new())

	confirm_info = Label.new()
	confirm_info.name = "ConfirmInfo"
	confirm_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confirm_info.add_theme_font_size_override("font_size", 13)
	confirm_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_root.add_child(confirm_info)

	confirm_root.add_child(HSeparator.new())

	var confirm_button_row: HBoxContainer = HBoxContainer.new()
	confirm_button_row.mouse_filter = Control.MOUSE_FILTER_STOP
	confirm_button_row.alignment = BoxContainer.ALIGNMENT_END
	confirm_button_row.add_theme_constant_override("separation", 8)
	confirm_root.add_child(confirm_button_row)

	confirm_cancel_button = Button.new()
	confirm_cancel_button.text = "\u53d6\u6d88"
	confirm_cancel_button.custom_minimum_size = Vector2(80.0, 28.0)
	confirm_cancel_button.focus_mode = Control.FOCUS_NONE
	confirm_cancel_button.add_theme_font_size_override("font_size", 13)
	confirm_cancel_button.pressed.connect(_on_confirm_cancel_pressed)
	confirm_button_row.add_child(confirm_cancel_button)

	confirm_remove_button = Button.new()
	confirm_remove_button.text = "\u786e\u5b9a"
	confirm_remove_button.custom_minimum_size = Vector2(80.0, 28.0)
	confirm_remove_button.focus_mode = Control.FOCUS_NONE
	confirm_remove_button.add_theme_font_size_override("font_size", 13)
	confirm_remove_button.pressed.connect(_on_confirm_remove_pressed)
	confirm_button_row.add_child(confirm_remove_button)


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
	if action_center != null:
		action_center.set_anchors_preset(Control.PRESET_TOP_LEFT)
		action_center.offset_left = safe_rect.position.x
		action_center.offset_top = safe_rect.position.y
		action_center.offset_right = safe_rect.end.x
		action_center.offset_bottom = safe_rect.end.y
	if confirm_container != null:
		confirm_container.set_anchors_preset(Control.PRESET_FULL_RECT)
		confirm_container.offset_left = 0.0
		confirm_container.offset_top = 0.0
		confirm_container.offset_right = 0.0
		confirm_container.offset_bottom = 0.0
	if panel_container != null:
		var minimum_size: Vector2 = panel_container.get_combined_minimum_size()
		panel_container.size.x = minf(maxf(1.0, safe_rect.size.x), maxf(360.0, minimum_size.x))
		panel_container.size.y = minf(maxf(1.0, safe_rect.size.y), maxf(1.0, minimum_size.y))
		panel_container.custom_minimum_size = Vector2(panel_container.size.x, 0.0)
	if confirm_container != null:
		var confirm_panel := confirm_container.get_node_or_null("ConfirmSubPanel") as PanelContainer
		if confirm_panel != null:
			var confirm_minimum: Vector2 = confirm_panel.get_combined_minimum_size()
			confirm_panel.size.x = minf(maxf(1.0, safe_rect.size.x), maxf(360.0, confirm_minimum.x))
			confirm_panel.size.y = minf(maxf(1.0, safe_rect.size.y), maxf(1.0, confirm_minimum.y))
			confirm_panel.custom_minimum_size = Vector2(confirm_panel.size.x, 0.0)
			confirm_panel.set_anchors_preset(Control.PRESET_CENTER)
			confirm_panel.offset_left = -confirm_panel.size.x * 0.5
			confirm_panel.offset_top = -confirm_panel.size.y * 0.5
			confirm_panel.offset_right = confirm_panel.size.x * 0.5
			confirm_panel.offset_bottom = confirm_panel.size.y * 0.5


func _get_runtime_safe_rect() -> Rect2:
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("get_runtime_ui_safe_rect"):
		var runtime_rect: Rect2 = scene.call("get_runtime_ui_safe_rect")
		return runtime_rect
	var viewport_size: Vector2 = get_viewport_rect().size
	return Rect2(Vector2(12.0, 70.0), Vector2(maxf(1.0, viewport_size.x - 24.0), maxf(1.0, viewport_size.y - 82.0)))


func show_panel(province_id: String, tile_key: String, building_type: String, province_name: String, q: int, r: int, income_desc: String, can_remove: bool, is_occupied: bool = false, display_name: String = "") -> void:
	current_province_id = province_id
	current_tile_key = tile_key
	current_building_type = building_type
	is_confirm_mode = false

	var building_name: String = display_name if not display_name.is_empty() else _province_building_display_name(building_type)
	title_label.text = building_name

	info_label.text = "\u6240\u5c5e\u884c\u7701\uff1a" + province_name + "\n"
	info_label.text += "\u4f4d\u7f6e\uff1aq=" + str(q) + ", r=" + str(r) + "\n\n"
	info_label.text += income_desc

	# 占领警告
	occ_warning_label.visible = is_occupied

	# 被占领时按钮变为禁用（不可用灰色），不隐藏
	remove_button.disabled = not can_remove
	remove_button.visible = true
	confirm_container.visible = false

	show()
	screen_mask.show()
	screen_mask.mouse_filter = Control.MOUSE_FILTER_STOP
	action_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_container.show()
	panel_container.mouse_filter = Control.MOUSE_FILTER_STOP
	refresh_layout()
	call_deferred("refresh_layout")
	call_deferred("_audit_layout")


func hide_panel() -> void:
	if not visible:
		return
	screen_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_mask.hide()
	action_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_container.hide()
	confirm_container.visible = false
	hide()
	current_province_id = ""
	current_tile_key = ""
	current_building_type = ""
	is_confirm_mode = false


func _audit_layout() -> void:
	if not visible or action_center == null or panel_container == null:
		return
	print("PROVINCE_BUILDING_ACTION_LAYOUT root_rect=%s center_rect=%s window_rect=%s window_min=%s safe_rect=%s root_visible=%s" % [
		get_global_rect(), action_center.get_global_rect(), panel_container.get_global_rect(),
		panel_container.get_combined_minimum_size(), _get_runtime_safe_rect(), is_visible_in_tree()
	])


func get_current_province_id() -> String:
	return current_province_id


func get_current_tile_key() -> String:
	return current_tile_key


func _province_building_display_name(building_type: String) -> String:
	match building_type:
		"province_marketplace":
			return "市集"
		"market":
			return "市集（旧数据）"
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
		"barracks":
			return "军营"
		"province_stable":
			return "马厩"
		"workshop":
			return "工坊"
		_:
			return building_type


func _on_close_pressed() -> void:
	hide_panel()
	panel_closed.emit()


func _on_remove_pressed() -> void:
	# 切换到确认模式
	is_confirm_mode = true
	confirm_title.text = "\u786e\u5b9a\u79fb\u9664" + _province_building_display_name(current_building_type) + "\uff1f"
	confirm_info.text = "\u62c6\u9664\u4e0d\u4f1a\u8fd4\u8fd8\u5efa\u9020\u8d39\u7528\u3002\n"
	confirm_info.text += "\u62c6\u9664\u540e\u4e0d\u518d\u4ea7\u751f\u6bcf\u56de\u5408\u6536\u76ca\u3002\n"
	confirm_info.text += "\u5730\u5f62\u4e0d\u4f1a\u6062\u590d\u4e3a\u68ee\u6797\u6216\u96e8\u6797\u3002"
	confirm_container.visible = true


func _on_confirm_remove_pressed() -> void:
	if current_province_id != "" and current_tile_key != "" and is_confirm_mode:
		building_action_requested.emit("remove", current_province_id, current_tile_key)
		hide_panel()


func _on_confirm_cancel_pressed() -> void:
	# 回到主面板
	confirm_container.visible = false
	is_confirm_mode = false


func _on_mask_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if is_confirm_mode:
			_on_confirm_cancel_pressed()
		else:
			hide_panel()
			panel_closed.emit()
