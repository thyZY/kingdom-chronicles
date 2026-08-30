class_name MapEditorHome
extends Control

signal open_map_requested(map_path: String)
signal new_map_requested
signal rename_map_requested(map_path: String, current_name: String)
signal delete_map_requested(map_path: String, current_name: String)

var list_box: VBoxContainer = null
var empty_label: Label = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_shell()


func _build_shell() -> void:
	var background: ColorRect = ColorRect.new()
	background.color = Color("#111827")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 18)
	margin.add_child(content)

	var title: Label = Label.new()
	title.text = "地图编辑器"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#f8fafc"))
	content.add_child(title)

	var subtitle: Label = Label.new()
	subtitle.text = "我的地图"
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color("#cbd5e1"))
	content.add_child(subtitle)

	var toolbar: HBoxContainer = HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 10)
	content.add_child(toolbar)
	var create_button: Button = Button.new()
	create_button.text = "+ 新建地图"
	create_button.custom_minimum_size = Vector2(140, 42)
	create_button.pressed.connect(func() -> void: new_map_requested.emit())
	toolbar.add_child(create_button)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 10)
	scroll.add_child(list_box)

	empty_label = Label.new()
	empty_label.text = "还没有编辑器地图，请先新建一张。"
	empty_label.add_theme_color_override("font_color", Color("#94a3b8"))
	list_box.add_child(empty_label)


func set_maps(records: Array) -> void:
	if list_box == null:
		return
	for child: Node in list_box.get_children():
		if child != empty_label:
			child.queue_free()
	for record_value: Variant in records:
		if typeof(record_value) != TYPE_DICTIONARY:
			continue
		_add_map_card(record_value as Dictionary)
	if empty_label != null:
		empty_label.visible = records.is_empty()


func _add_map_card(record: Dictionary) -> void:
	var map_path: String = String(record.get("path", ""))
	var map_name: String = String(record.get("name", "未命名地图"))
	var width: int = int(record.get("width", 0))
	var height: int = int(record.get("height", 0))
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(0, 76)
	list_box.add_child(card)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_theme_constant_override("margin_left", 14)
	row.add_theme_constant_override("margin_right", 14)
	card.add_child(row)

	var text_box: VBoxContainer = VBoxContainer.new()
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_box)
	var name_label: Label = Label.new()
	name_label.text = map_name
	name_label.add_theme_font_size_override("font_size", 18)
	text_box.add_child(name_label)
	var detail_label: Label = Label.new()
	detail_label.text = "%d × %d    %s" % [width, height, map_path]
	detail_label.add_theme_color_override("font_color", Color("#64748b"))
	text_box.add_child(detail_label)

	var open_button: Button = Button.new()
	open_button.text = "打开"
	open_button.custom_minimum_size = Vector2(78, 36)
	open_button.pressed.connect(func() -> void: open_map_requested.emit(map_path))
	row.add_child(open_button)
	var rename_button: Button = Button.new()
	rename_button.text = "重命名"
	rename_button.custom_minimum_size = Vector2(78, 36)
	rename_button.pressed.connect(func() -> void: rename_map_requested.emit(map_path, map_name))
	row.add_child(rename_button)
	var delete_button: Button = Button.new()
	delete_button.text = "删除"
	delete_button.custom_minimum_size = Vector2(64, 36)
	delete_button.pressed.connect(func() -> void: delete_map_requested.emit(map_path, map_name))
	row.add_child(delete_button)
