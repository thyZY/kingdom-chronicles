class_name ProvinceBuildConfirmPanel
extends Control

signal confirm_build(province_id: String, tile_key: String)
signal cancel_build()

var screen_mask: ColorRect = null
var panel_container: PanelContainer = null
var title_label: Label = null
var info_label: Label = null
var error_label: Label = null
var confirm_button: Button = null
var cancel_button: Button = null

var current_province_id: String = ""
var current_tile_key: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 1500

	# 遮罩
	screen_mask = ColorRect.new()
	screen_mask.name = "ConfirmScreenMask"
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

	# 面板
	panel_container = PanelContainer.new()
	panel_container.name = "ConfirmPanelContainer"
	panel_container.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_container.z_index = 1
	panel_container.add_to_group("ui_blocks_map")
	panel_container.size = Vector2(360.0, 0.0)

	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color.html("#16191D")
	panel_style.border_color = Color(0.80, 0.80, 0.76, 0.35)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(6)
	panel_container.add_theme_stylebox_override("panel", panel_style)

	add_child(panel_container)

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

	title_label = Label.new()
	title_label.name = "ConfirmTitle"
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.add_theme_font_size_override("font_size", 16)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(title_label)

	root.add_child(HSeparator.new())

	info_label = Label.new()
	info_label.name = "ConfirmInfo"
	info_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_label.add_theme_font_size_override("font_size", 13)
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# A wrapped Label reports its minimum height at its current width.  During
	# the first Container measurement that width is still zero, so the minimum
	# height can explode and force the confirmation panel into a tall strip.
	# Give the label a bounded content height until the panel assigns its width.
	info_label.custom_minimum_size = Vector2(0.0, 96.0)
	info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(info_label)

	root.add_child(HSeparator.new())

	error_label = Label.new()
	error_label.name = "ConfirmError"
	error_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	error_label.add_theme_font_size_override("font_size", 12)
	error_label.add_theme_color_override("font_color", Color.html("#E05858"))
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.custom_minimum_size = Vector2(0.0, 40.0)
	error_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	error_label.visible = false
	root.add_child(error_label)

	var button_row: HBoxContainer = HBoxContainer.new()
	button_row.mouse_filter = Control.MOUSE_FILTER_STOP
	button_row.alignment = BoxContainer.ALIGNMENT_END
	button_row.add_theme_constant_override("separation", 8)
	root.add_child(button_row)

	cancel_button = Button.new()
	cancel_button.text = "\u53d6\u6d88"
	cancel_button.custom_minimum_size = Vector2(80.0, 28.0)
	cancel_button.focus_mode = Control.FOCUS_NONE
	cancel_button.add_theme_font_size_override("font_size", 13)
	cancel_button.pressed.connect(_on_cancel_pressed)
	button_row.add_child(cancel_button)

	confirm_button = Button.new()
	confirm_button.text = "\u786e\u5b9a"
	confirm_button.custom_minimum_size = Vector2(80.0, 28.0)
	confirm_button.focus_mode = Control.FOCUS_NONE
	confirm_button.add_theme_font_size_override("font_size", 13)
	confirm_button.pressed.connect(_on_confirm_pressed)
	button_row.add_child(confirm_button)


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
	if panel_container != null:
		# Do not derive the panel height from the current minimum size.  When the
		# label is measured before its width is assigned, its wrapped minimum height
		# feeds back into the container and creates a giant dark strip.
		var viewport_size: Vector2 = get_viewport_rect().size
		var safe_rect := Rect2(Vector2(12.0, 70.0), Vector2(maxf(1.0, viewport_size.x - 24.0), maxf(1.0, viewport_size.y - 82.0)))
		var scene := get_tree().current_scene
		if scene != null and scene.has_method("get_runtime_ui_safe_rect"):
			safe_rect = scene.call("get_runtime_ui_safe_rect")
		var panel_size := Vector2(
			minf(360.0, maxf(1.0, safe_rect.size.x - 32.0)),
			minf(260.0, maxf(1.0, safe_rect.size.y - 32.0))
		)
		var panel_position := safe_rect.position + (safe_rect.size - panel_size) * 0.5
		panel_container.custom_minimum_size = panel_size
		panel_container.size = panel_size
		panel_container.set_anchors_preset(Control.PRESET_TOP_LEFT)
		panel_container.offset_left = panel_position.x
		panel_container.offset_top = panel_position.y
		panel_container.offset_right = panel_position.x + panel_size.x
		panel_container.offset_bottom = panel_position.y + panel_size.y


func show_confirm(province_id: String, tile_key: String, province_name: String, building_type: String, q: int, r: int, cost_desc: String, income_desc: String, display_name: String = "") -> void:
	current_province_id = province_id
	current_tile_key = tile_key

	clear_error()

	var building_name: String = display_name if not display_name.is_empty() else _province_building_display_name(building_type)
	title_label.text = "建造" + building_name

	info_label.text = "行省：" + province_name + "\n"
	info_label.text += "位置：q=" + str(q) + ", r=" + str(r) + "\n\n"
	info_label.text += cost_desc + "\n"
	info_label.text += income_desc

	show()
	screen_mask.show()
	screen_mask.mouse_filter = Control.MOUSE_FILTER_STOP
	panel_container.show()
	panel_container.mouse_filter = Control.MOUSE_FILTER_STOP
	refresh_layout()
	call_deferred("refresh_layout")


func show_error(message: String) -> void:
	error_label.text = message
	error_label.visible = true


func clear_error() -> void:
	error_label.visible = false


func hide_panel() -> void:
	if not visible:
		return
	error_label.visible = false
	screen_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_mask.hide()
	panel_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel_container.hide()
	hide()
	current_province_id = ""
	current_tile_key = ""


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


func _on_confirm_pressed() -> void:
	if current_province_id != "" and current_tile_key != "":
		confirm_build.emit(current_province_id, current_tile_key)


func _on_cancel_pressed() -> void:
	cancel_build.emit()


func _on_mask_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		cancel_build.emit()
