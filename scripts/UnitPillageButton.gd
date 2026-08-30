class_name UnitPillageButton
extends Control

signal pillage_requested()

var tooltip_panel: PanelContainer = null
var tooltip_label: Label = null
var is_hovered: bool = false
var _road_build_mode: bool = false
var _repair_build_mode: bool = false

const BUTTON_SIZE: Vector2 = Vector2(36.0, 36.0)


func set_repair_build_mode(enabled: bool) -> void:
	if _repair_build_mode == enabled:
		return
	_repair_build_mode = enabled
	if enabled:
		_road_build_mode = false
	queue_redraw()
	if tooltip_label != null:
		if enabled:
			tooltip_label.text = "\u4fee\u590d\u5efa\u7b51\n\u514d\u8d39\n\u4e0d\u6d88\u8017\u5de5\u7a0b\u6b21\u6570\n\u4fee\u590d\u540e\u7ed3\u675f\u672c\u56de\u5408\u884c\u52a8"
		else:
			tooltip_label.text = "\u63a0\u593a\u4ea7\u751f60\u91d1\u5e01"


func set_road_build_mode(enabled: bool) -> void:
	if _road_build_mode == enabled:
		return
	_road_build_mode = enabled
	if enabled:
		_repair_build_mode = false
	queue_redraw()
	if tooltip_label != null:
		if enabled:
			tooltip_label.text = "\u4fee\u5efa\u9053\u8def"
		else:
			tooltip_label.text = "\u63a0\u593a\u4ea7\u751f60\u91d1\u5e01"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = BUTTON_SIZE
	size = BUTTON_SIZE

	# Tooltip panel (initially hidden)
	tooltip_panel = PanelContainer.new()
	tooltip_panel.name = "PillageTooltip"
	tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_panel.visible = false
	tooltip_panel.z_index = 1
	var tooltip_style: StyleBoxFlat = StyleBoxFlat.new()
	tooltip_style.bg_color = Color(1.0, 1.0, 1.0, 1.0)
	tooltip_style.border_color = Color(0.0, 0.0, 0.0, 1.0)
	tooltip_style.set_border_width_all(1)
	tooltip_style.set_corner_radius_all(3)
	tooltip_panel.add_theme_stylebox_override("panel", tooltip_style)
	add_child(tooltip_panel)

	var tooltip_margin: MarginContainer = MarginContainer.new()
	tooltip_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_margin.add_theme_constant_override("margin_left", 6)
	tooltip_margin.add_theme_constant_override("margin_top", 4)
	tooltip_margin.add_theme_constant_override("margin_right", 6)
	tooltip_margin.add_theme_constant_override("margin_bottom", 4)
	tooltip_panel.add_child(tooltip_margin)

	tooltip_label = Label.new()
	tooltip_label.name = "PillageTooltipLabel"
	tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tooltip_label.add_theme_font_size_override("font_size", 13)
	tooltip_label.add_theme_color_override("font_color", Color(0.0, 0.0, 0.0, 1.0))
	tooltip_label.text = "\u63a0\u593a\u4ea7\u751f60\u91d1\u5e01"
	tooltip_margin.add_child(tooltip_label)

	# Start hidden
	visible = false


func show_at(center_pos: Vector2) -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var desired_position: Vector2 = center_pos - BUTTON_SIZE * 0.5
	var max_x: float = maxf(8.0, viewport_size.x - BUTTON_SIZE.x - 8.0)
	var max_y: float = maxf(8.0, viewport_size.y - BUTTON_SIZE.y - 8.0)
	position = Vector2(
		clampf(desired_position.x, 8.0, max_x),
		clampf(desired_position.y, 8.0, max_y)
	)
	size = BUTTON_SIZE
	visible = true
	_update_tooltip_position()


func hide_button() -> void:
	visible = false
	tooltip_panel.visible = false
	is_hovered = false


func _update_tooltip_position() -> void:
	if tooltip_panel == null:
		return
	tooltip_panel.position = Vector2(0.0, -tooltip_panel.size.y - 4.0)


func _draw() -> void:
	if not visible:
		return
	var center: Vector2 = BUTTON_SIZE * 0.5
	var radius: float = BUTTON_SIZE.x * 0.5 - 1.0
	if _repair_build_mode:
		draw_circle(center, radius, Color(0.15, 0.45, 0.75, 0.9))
		draw_string(get_theme_default_font(), center - Vector2(5.0, -6.0), "\u4fee", HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(1.0, 1.0, 1.0, 1.0))
	elif _road_build_mode:
		draw_circle(center, radius, Color(0.15, 0.55, 0.15, 0.9))
		draw_string(get_theme_default_font(), center - Vector2(5.0, -6.0), "\u8def", HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(1.0, 1.0, 1.0, 1.0))
	else:
		draw_circle(center, radius, Color(0.7, 0.15, 0.15, 0.9))
		draw_arc(center, radius, 0.0, TAU, 36, Color(0.0, 0.0, 0.0, 0.6), 2.0, true)
		draw_string(get_theme_default_font(), center - Vector2(5.0, -6.0), "\u63a0", HORIZONTAL_ALIGNMENT_CENTER, -1, 16, Color(1.0, 1.0, 1.0, 1.0))


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventMouseMotion:
		var local_pos: Vector2 = event.position
		var hit: bool = Rect2(0, 0, BUTTON_SIZE.x, BUTTON_SIZE.y).has_point(local_pos)

		if hit and not is_hovered:
			is_hovered = true
			tooltip_panel.visible = true
			_update_tooltip_position()
		elif not hit and is_hovered:
			is_hovered = false
			tooltip_panel.visible = false

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var local_pos: Vector2 = event.position
		if Rect2(0, 0, BUTTON_SIZE.x, BUTTON_SIZE.y).has_point(local_pos):
			pillage_requested.emit()
