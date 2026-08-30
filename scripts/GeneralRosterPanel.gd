class_name GeneralRosterPanel
extends Control

signal assign_requested(general_id: String)
signal info_requested(general_id: String)
signal roster_closed

var grid: GridContainer
var status_label: Label
var close_button: Button
var _suppress_next_mouse_release := false
const _UNDERLAY_FILTER_META := &"general_roster_mouse_filter_before_modal"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 1500
	# Let the full-screen backdrop and centered window receive their own input.
	# The backdrop remains STOP, so map input is still blocked while open.
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_to_group("ui_blocks_map")
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.0, 0.0, 0.0, 0.42)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.gui_input.connect(_on_backdrop_gui_input)
	add_child(backdrop)
	var panel := PanelContainer.new()
	panel.name = "RosterWindow"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -340.0
	panel.offset_right = 340.0
	panel.offset_top = -180.0
	panel.offset_bottom = 180.0
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.055, 0.075, 1.0)
	panel_style.border_color = Color(0.30, 0.38, 0.47, 1.0)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(root)
	var title_row := HBoxContainer.new()
	title_row.custom_minimum_size.y = 40
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(title_row)
	var title := Label.new()
	title.text = "可用将领"
	title.add_theme_font_size_override("font_size", 19)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	status_label = Label.new()
	status_label.text = ""
	status_label.add_theme_font_size_override("font_size", 13)
	root.add_child(status_label)
	var scroll := ScrollContainer.new()
	scroll.name = "GeneralScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	var esc_hint := Label.new()
	esc_hint.text = "Esc 关闭"
	esc_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	esc_hint.add_theme_font_size_override("font_size", 11)
	root.add_child(esc_hint)
	# Keep the close control outside the title/content containers.  The window
	# content is intentionally allowed to consume input, but must not own the
	# top-right close hit area.
	close_button = Button.new()
	close_button.name = "RosterCloseButton"
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(48, 48)
	close_button.size = Vector2(48, 48)
	close_button.anchor_left = 1.0
	close_button.anchor_right = 1.0
	close_button.anchor_top = 0.0
	close_button.anchor_bottom = 0.0
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.mouse_filter = Control.MOUSE_FILTER_STOP
	close_button.z_index = 30
	close_button.add_theme_font_size_override("font_size", 24)
	close_button.pressed.connect(_on_roster_close_pressed)
	close_button.gui_input.connect(_on_close_button_gui_input)
	add_child(close_button)
	resized.connect(_layout_close_button)
	call_deferred("_layout_close_button")
	visible = false

func show_roster(cards: Array, unit_has_general: bool) -> void:
	if grid == null:
		return
	for child in grid.get_children():
		child.queue_free()
	status_label.text = "当前部队已有将领，暂不支持换将" if unit_has_general else "选择将领后点击‘出征’"
	for card_data_value: Variant in cards:
		if typeof(card_data_value) != TYPE_DICTIONARY:
			continue
		var card_data: Dictionary = card_data_value as Dictionary
		grid.add_child(_make_card(card_data, unit_has_general))
	visible = true
	_set_underlay_input_blocked(true)
	call_deferred("_layout_close_button")

func _make_card(data: Dictionary, unit_has_general: bool) -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(142, 132)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var card_root := Control.new()
	card_root.name = "CardRoot"
	card_root.custom_minimum_size = Vector2(142, 132)
	card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(card_root)
	var box := VBoxContainer.new()
	box.name = "CardContent"
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 4.0
	box.offset_right = -4.0
	box.offset_top = 4.0
	box.offset_bottom = -4.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	card_root.add_child(box)
	var portrait_button := TextureButton.new()
	portrait_button.custom_minimum_size = Vector2(122, 78)
	portrait_button.ignore_texture_size = true
	portrait_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	portrait_button.texture_normal = data.get("portrait") as Texture2D
	portrait_button.tooltip_text = String(data.get("display_name", ""))
	portrait_button.disabled = bool(data.get("assigned", false)) or unit_has_general
	box.add_child(portrait_button)
	var name_label := Label.new()
	name_label.text = String(data.get("display_name", ""))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 14)
	box.add_child(name_label)
	var state_label := Label.new()
	state_label.text = "已出征" if bool(data.get("assigned", false)) else ("当前已有将领" if unit_has_general else "可出征")
	state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state_label.add_theme_font_size_override("font_size", 11)
	box.add_child(state_label)
	var info_button := Button.new()
	info_button.name = "InfoButton"
	info_button.text = "i"
	info_button.tooltip_text = "查看将领信息"
	info_button.custom_minimum_size = Vector2(28, 28)
	info_button.focus_mode = Control.FOCUS_NONE
	info_button.mouse_filter = Control.MOUSE_FILTER_STOP
	info_button.z_index = 10
	info_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	info_button.offset_left = -34.0
	info_button.offset_right = -4.0
	info_button.offset_top = 4.0
	info_button.offset_bottom = 34.0
	card_root.add_child(info_button)
	portrait_button.pressed.connect(_on_card_selected.bind(card, data, unit_has_general))
	card.gui_input.connect(_on_card_gui_input.bind(card, info_button, data, unit_has_general))
	info_button.pressed.connect(_on_info_button_pressed.bind(data))
	return card

func _on_card_selected(card: PanelContainer, data: Dictionary, unit_has_general: bool) -> void:
	status_label.text = "已选择：%s" % String(data.get("display_name", ""))
	for sibling in grid.get_children():
		if sibling is PanelContainer:
			(sibling as PanelContainer).modulate = Color.WHITE
	card.modulate = Color(1.0, 0.86, 0.45)
	_show_depart_button(card, String(data.get("general_id", "")), unit_has_general)

func _on_card_gui_input(event: InputEvent, card: PanelContainer, info_button: Button, data: Dictionary, unit_has_general: bool) -> void:
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if not info_button.get_global_rect().has_point((event as InputEventMouseButton).position):
			_on_card_selected(card, data, unit_has_general)

func _on_info_button_pressed(data: Dictionary) -> void:
	info_requested.emit(String(data.get("general_id", "")))

func _show_depart_button(card: Control, general_id: String, blocked: bool) -> void:
	var box := card.get_node_or_null("CardRoot/CardContent") as VBoxContainer
	if box == null:
		return
	var old := box.get_node_or_null("DepartButton") as Button
	if old != null:
		old.queue_free()
	var button := Button.new()
	button.name = "DepartButton"
	button.text = "出征"
	button.disabled = blocked or general_id.is_empty()
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void: assign_requested.emit(general_id))
	box.add_child(button)

func _layout_close_button() -> void:
	if close_button == null or not is_instance_valid(close_button):
		return
	var window := get_node_or_null("RosterWindow") as Control
	if window == null:
		return
	var window_rect := window.get_global_rect()
	var button_width := close_button.custom_minimum_size.x
	var button_height := close_button.custom_minimum_size.y
	var desired_position := window_rect.position - global_position + Vector2(window_rect.size.x - button_width - 16.0, 16.0)
	# Anchor to the parent viewport's top-right, while keeping the button at a
	# fixed inset from the roster window's top-right edge.
	var right_anchor_offset := desired_position.x - size.x
	close_button.offset_left = right_anchor_offset
	close_button.offset_right = right_anchor_offset + button_width
	close_button.offset_top = desired_position.y
	close_button.offset_bottom = desired_position.y + button_height


func _on_roster_close_pressed() -> void:
	close_general_roster()


func _on_close_button_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		# Close on the press while the button still owns the hit area.  The
		# following release is consumed in _input after the roster hides so one
		# physical click cannot fall through to the map.
		if (event as InputEventMouseButton).pressed:
			_suppress_next_mouse_release = true
			close_general_roster()
		get_viewport().set_input_as_handled()


func close_general_roster() -> void:
	hide_roster()
	get_viewport().set_input_as_handled()


func hide_roster() -> void:
	var was_visible := visible
	_set_underlay_input_blocked(false)
	visible = false
	if was_visible:
		roster_closed.emit()


func _set_underlay_input_blocked(blocked: bool) -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var underlay_names := ["ProvinceInfoPanel", "Stage1ObjectiveHud", "Stage2ObjectiveHud", "Stage3ObjectiveHud"]
	for node_name: String in underlay_names:
		var underlay := scene.find_child(node_name, true, false) as Control
		if underlay == null:
			continue
		var controls: Array[Node] = [underlay]
		controls.append_array(underlay.find_children("*", "Control", true, false))
		for node: Node in controls:
			var control := node as Control
			if control == null:
				continue
			if blocked:
				if not control.has_meta(_UNDERLAY_FILTER_META):
					control.set_meta(_UNDERLAY_FILTER_META, int(control.mouse_filter))
				control.mouse_filter = Control.MOUSE_FILTER_IGNORE
			elif control.has_meta(_UNDERLAY_FILTER_META):
				control.mouse_filter = int(control.get_meta(_UNDERLAY_FILTER_META))
				control.remove_meta(_UNDERLAY_FILTER_META)


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()


func _has_visible_general_info() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var info_panel := scene.find_child("GeneralPanel", true, false) as Control
	return info_panel != null and info_panel.visible


func _input(event: InputEvent) -> void:
	if _suppress_next_mouse_release:
		if event is InputEventMouseButton and not (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_suppress_next_mouse_release = false
			get_viewport().set_input_as_handled()
			return

	if not visible:
		return
	if _has_visible_general_info():
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		hide_roster()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var window := get_node_or_null("RosterWindow") as Control
		if window == null or not window.get_global_rect().has_point((event as InputEventMouseButton).position):
			get_viewport().set_input_as_handled()
