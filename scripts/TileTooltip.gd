extends PanelContainer
class_name TileTooltip

var current_key: String = ""
var details_expanded: bool = false
var terrain_value_label: Label = null
var road_value_label: Label = null
var river_value_label: Label = null
var bridge_value_label: Label = null
var info_button: Button = null
var detail_container: VBoxContainer = null
var details_label: Label = null
var last_trace_mouse: Vector2 = Vector2.INF
var last_trace_position: Vector2 = Vector2.INF

const TOOLTIP_MIN_WIDTH: float = 132.0
const TOOLTIP_MAX_WIDTH: float = 170.0
const INFO_BUTTON_SIZE: float = 22.0
const BASE_PADDING_Y: float = 14.0
const BASE_LINE_HEIGHT: float = 16.0
const BASE_LINE_GAP: float = 2.0
const BASE_MIN_HEIGHT: float = 36.0
const BASE_MAX_HEIGHT: float = 140.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	z_index = 1000
	anchor_left = 0.0
	anchor_top = 0.0
	anchor_right = 0.0
	anchor_bottom = 0.0
	custom_minimum_size = Vector2(TOOLTIP_MIN_WIDTH, 0.0)

	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color.html("#FFFFFF")
	panel_style.border_color = Color.html("#C8C8C8")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(5)
	add_theme_stylebox_override("panel", panel_style)

	var margin: MarginContainer = MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_STOP
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_bottom", 7)
	add_child(margin)

	var root: VBoxContainer = VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_theme_constant_override("separation", 5)
	margin.add_child(root)

	var header: HBoxContainer = HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	header.add_theme_constant_override("separation", 4)
	root.add_child(header)

	var fields: VBoxContainer = VBoxContainer.new()
	fields.mouse_filter = Control.MOUSE_FILTER_STOP
	fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fields.add_theme_constant_override("separation", 2)
	header.add_child(fields)

	terrain_value_label = _make_field_label()
	road_value_label = _make_field_label()
	river_value_label = _make_field_label()
	bridge_value_label = _make_field_label()
	fields.add_child(terrain_value_label)
	fields.add_child(road_value_label)
	fields.add_child(river_value_label)
	fields.add_child(bridge_value_label)

	info_button = Button.new()
	info_button.text = "i"
	info_button.toggle_mode = true
	info_button.custom_minimum_size = Vector2(INFO_BUTTON_SIZE, INFO_BUTTON_SIZE)
	info_button.size = Vector2(INFO_BUTTON_SIZE, INFO_BUTTON_SIZE)
	info_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	info_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	info_button.focus_mode = Control.FOCUS_NONE
	info_button.add_theme_font_size_override("font_size", 10)
	info_button.toggled.connect(_on_info_toggled)
	_apply_info_button_style()
	header.add_child(info_button)

	detail_container = VBoxContainer.new()
	detail_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail_container.visible = false
	root.add_child(detail_container)

	details_label = Label.new()
	details_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details_label.add_theme_font_size_override("font_size", 12)
	details_label.add_theme_color_override("font_color", Color.html("#000000"))
	detail_container.add_child(details_label)


func show_tile_info(info: Dictionary) -> void:
	_reset_transient_size()

	var next_key: String = String(info.get("key", ""))
	if current_key != next_key:
		current_key = next_key
		details_expanded = false
		if info_button != null:
			info_button.button_pressed = false

	visible = true

	if terrain_value_label != null:
		terrain_value_label.text = String(info.get("terrain_name", "未知地形"))
		terrain_value_label.visible = true
	if road_value_label != null:
		road_value_label.text = "道路"
		road_value_label.visible = bool(info.get("has_road", false))
	if river_value_label != null:
		river_value_label.text = "河流"
		river_value_label.visible = bool(info.get("has_river", false))
	if bridge_value_label != null:
		bridge_value_label.text = "桥梁"
		bridge_value_label.visible = bool(info.get("has_bridge", false))

	if details_label != null:
		var attack_bonus: Dictionary = {}
		var defense_bonus: Dictionary = {}
		var city_effect: Dictionary = {}
		var attack_value: Variant = info.get("attack_bonus", {})
		var defense_value: Variant = info.get("defense_bonus", {})
		var city_effect_value: Variant = info.get("city_effect", {})
		if typeof(attack_value) == TYPE_DICTIONARY:
			attack_bonus = attack_value as Dictionary
		if typeof(defense_value) == TYPE_DICTIONARY:
			defense_bonus = defense_value as Dictionary
		if typeof(city_effect_value) == TYPE_DICTIONARY:
			city_effect = city_effect_value as Dictionary
		details_label.text = _detail_text(
			String(info.get("move_text", "0")),
			String(info.get("cavalry_move_text", "0")),
			city_effect,
			attack_bonus,
			defense_bonus
		)

	if detail_container != null:
		detail_container.visible = details_expanded

	_resize_to_content()
	_position_at_current_mouse()
	call_deferred("_refresh_layout")


func update_screen_position() -> void:
	"""Update the tooltip's position from its direct Control parent mouse coordinates."""
	_position_at_current_mouse()


func hide_tooltip() -> void:
	visible = false
	current_key = ""
	details_expanded = false
	if info_button != null:
		info_button.button_pressed = false
	if detail_container != null:
		detail_container.visible = false
	_resize_to_content()


func is_pointer_over_tooltip() -> bool:
	if not visible:
		return false
	return get_global_rect().has_point(get_viewport().get_mouse_position())


func _on_info_toggled(toggled_on: bool) -> void:
	details_expanded = toggled_on
	if detail_container != null:
		detail_container.visible = details_expanded
	_resize_to_content()
	_position_at_current_mouse()
	call_deferred("_refresh_layout")


func _make_field_label() -> Label:
	var label: Label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color.html("#000000"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _apply_info_button_style() -> void:
	var normal_style: StyleBoxFlat = StyleBoxFlat.new()
	normal_style.bg_color = Color.html("#F7F7F7")
	normal_style.border_color = Color.html("#C8C8C8")
	normal_style.set_border_width_all(1)
	normal_style.set_corner_radius_all(int(INFO_BUTTON_SIZE * 0.5))
	info_button.add_theme_stylebox_override("normal", normal_style)
	info_button.add_theme_stylebox_override("hover", normal_style)
	info_button.add_theme_stylebox_override("pressed", normal_style)
	info_button.add_theme_color_override("font_color", Color.html("#000000"))


func _detail_text(move_text: String, cavalry_move_text: String, city_effect: Dictionary, attack_bonus: Dictionary, defense_bonus: Dictionary) -> String:
	var class_ids: Array[String] = ["infantry", "cavalry", "ranged"]
	var lines: PackedStringArray = PackedStringArray()
	lines.append("\u79fb\u52a8\u4ee3\u4ef7\uff1a")
	if move_text == "\u4e0d\u53ef\u901a\u884c":
		lines.append("\u4e0d\u53ef\u901a\u884c")
	else:
		lines.append("\u666e\u901a\uff1a%s" % move_text)
		lines.append("\u9a91\u5175\uff1a%s" % cavalry_move_text)

	if not city_effect.is_empty():
		lines.append("")
		lines.append("\u57ce\u5e02\u6548\u679c\uff1a")
		lines.append("\u57ce\u9632\u7b49\u7ea7\uff1a%d" % int(city_effect.get("level", 1)))
		lines.append(
			"\u57ce\u9632\u751f\u547d\uff1a%d / %d"
			% [
				int(city_effect.get("defense_hp", 0)),
				int(city_effect.get("defense_max_hp", 0))
			]
		)
		lines.append("\u9a7b\u519b\u51cf\u4f24\uff1a%s" % _format_percent(float(city_effect.get("garrison_damage_reduction", 0.0))))
		lines.append("\u9a7b\u519b\u56de\u8840\uff1a%s" % _format_percent(float(city_effect.get("garrison_heal_percent", 0.0))))
		lines.append("\u72b6\u6001\uff1a%s" % ("\u88ab\u5305\u56f4" if bool(city_effect.get("is_besieged", false)) else "\u6b63\u5e38"))

	lines.append("")
	lines.append("\u8fdb\u653b\u4fee\u6b63\uff1a")
	for class_id: String in class_ids:
		lines.append("%s\uff1a%s" % [_class_display_name(class_id), _format_percent(float(attack_bonus.get(class_id, 0.0)))])

	lines.append("")
	lines.append("\u9632\u5fa1\u4fee\u6b63\uff1a")
	for class_id: String in class_ids:
		lines.append("%s\uff1a%s" % [_class_display_name(class_id), _format_percent(float(defense_bonus.get(class_id, 0.0)))])

	return "\n".join(lines)


func _class_display_name(class_id: String) -> String:
	if class_id == "infantry":
		return "\u6b65\u5175"
	if class_id == "cavalry":
		return "\u9a91\u5175"
	if class_id == "ranged":
		return "\u8fdc\u7a0b"
	return class_id


func _format_percent(value: float) -> String:
	var percent: int = int(round(value * 100.0))
	if percent > 0:
		return "+%d%%" % percent
	return "%d%%" % percent


func _clamped_position(raw_position: Vector2) -> Vector2:
	var parent_control := get_parent() as Control
	var root_size: Vector2 = parent_control.size if parent_control != null else get_viewport_rect().size
	var panel_size: Vector2 = size
	if panel_size.x <= 0.0 or panel_size.y <= 0.0:
		panel_size = get_combined_minimum_size()
	if panel_size.x <= 0.0 or panel_size.y <= 0.0:
		panel_size = custom_minimum_size

	var result: Vector2 = raw_position
	var margin: float = 8.0
	if result.x + panel_size.x > root_size.x - margin:
		result.x = root_size.x - panel_size.x - margin
	if result.y + panel_size.y > root_size.y - margin:
		result.y = root_size.y - panel_size.y - margin
	if result.x < margin:
		result.x = margin
	if result.y < margin:
		result.y = margin

	return result


func _position_at_current_mouse() -> void:
	var parent_control := get_parent() as Control
	var mouse_local: Vector2 = parent_control.get_local_mouse_position() if parent_control != null else get_viewport().get_mouse_position()
	var gap := 14.0
	var raw_position := mouse_local + Vector2(gap, gap)
	var panel_size := size
	if panel_size.x <= 0.0 or panel_size.y <= 0.0:
		panel_size = get_combined_minimum_size()
	var root_size: Vector2 = parent_control.size if parent_control != null else get_viewport_rect().size
	if raw_position.x + panel_size.x > root_size.x - 8.0:
		raw_position.x = mouse_local.x - panel_size.x - gap
	if raw_position.y + panel_size.y > root_size.y - 8.0:
		raw_position.y = mouse_local.y - panel_size.y - gap
	position = _clamped_position(raw_position)
	if mouse_local != last_trace_mouse or position != last_trace_position:
		print("TERRAIN_TOOLTIP_TRACE mouse=%s tooltip=%s size=%s root_size=%s parent=%s parent_class=%s parent_is_container=%s anchors=(%.2f,%.2f,%.2f,%.2f)" % [
			mouse_local, position, panel_size, root_size,
			get_parent().get_path() if get_parent() != null else "none",
			get_parent().get_class() if get_parent() != null else "none",
			get_parent() is Container if get_parent() != null else false,
			anchor_left, anchor_top, anchor_right, anchor_bottom
		])
		last_trace_mouse = mouse_local
		last_trace_position = position


func _resize_to_content() -> void:
	var target_size: Vector2 = get_combined_minimum_size()
	target_size.x = clamp(target_size.x, TOOLTIP_MIN_WIDTH, TOOLTIP_MAX_WIDTH)
	if not details_expanded:
		target_size.y = _base_content_height()
	custom_minimum_size = target_size
	size = target_size
	_position_info_button()


func _refresh_layout() -> void:
	_resize_to_content()
	if visible:
		_position_at_current_mouse()


func _reset_transient_size() -> void:
	custom_minimum_size = Vector2(TOOLTIP_MIN_WIDTH, 0.0)
	size = Vector2(TOOLTIP_MIN_WIDTH, 0.0)


func _base_content_height() -> float:
	var visible_lines: int = 0
	for label: Label in [terrain_value_label, road_value_label, river_value_label, bridge_value_label]:
		if label != null and label.visible:
			visible_lines += 1
	if visible_lines <= 0:
		visible_lines = 1
	var text_height: float = BASE_PADDING_Y + float(visible_lines) * BASE_LINE_HEIGHT + float(maxi(visible_lines - 1, 0)) * BASE_LINE_GAP
	return clampf(maxf(text_height, BASE_PADDING_Y + INFO_BUTTON_SIZE), BASE_MIN_HEIGHT, BASE_MAX_HEIGHT)


func _position_info_button() -> void:
	if info_button == null:
		return
	info_button.size = Vector2(INFO_BUTTON_SIZE, INFO_BUTTON_SIZE)
