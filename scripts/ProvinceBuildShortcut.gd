class_name ProvinceBuildShortcut
extends Control

signal build_pressed(province_id: String)

const SHORTCUT_SIZE: float = 64.0
const SHORTCUT_ICON_PATH := "res://assets/ui/icons/province_build/province_build_hammer_00_master.png"

var build_button: Button = null
var texture_rect: TextureRect = null
var current_province_id: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 1250

	# 锚点：底部居中
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -SHORTCUT_SIZE * 0.5
	offset_right = SHORTCUT_SIZE * 0.5
	offset_top = -SHORTCUT_SIZE - 24.0
	offset_bottom = -24.0

	# 按钮本体
	build_button = Button.new()
	build_button.name = "BuildShortcutButton"
	build_button.mouse_filter = Control.MOUSE_FILTER_STOP
	build_button.custom_minimum_size = Vector2(SHORTCUT_SIZE, SHORTCUT_SIZE)
	build_button.size = Vector2(SHORTCUT_SIZE, SHORTCUT_SIZE)
	build_button.focus_mode = Control.FOCUS_NONE
	build_button.tooltip_text = "\u884c\u7701\u5efa\u8bbe"
	build_button.add_to_group("ui_blocks_map")

	# 样式
	var btn_style: StyleBoxFlat = StyleBoxFlat.new()
	btn_style.bg_color = Color(0.09, 0.10, 0.12, 0.9)
	btn_style.border_color = Color(0.80, 0.80, 0.76, 0.35)
	btn_style.set_border_width_all(1)
	btn_style.set_corner_radius_all(6)
	build_button.add_theme_stylebox_override("normal", btn_style)

	var hover_style: StyleBoxFlat = StyleBoxFlat.new()
	hover_style.bg_color = Color(0.14, 0.15, 0.18, 0.9)
	hover_style.border_color = Color(0.90, 0.90, 0.86, 0.50)
	hover_style.set_border_width_all(1)
	hover_style.set_corner_radius_all(6)
	build_button.add_theme_stylebox_override("hover", hover_style)

	build_button.pressed.connect(_on_button_pressed)
	add_child(build_button)

	# 图标占位
	texture_rect = TextureRect.new()
	texture_rect.name = "ShortcutIcon"
	texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	texture_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	texture_rect.custom_minimum_size = Vector2(46.0, 46.0)
	texture_rect.size = Vector2(46.0, 46.0)
	texture_rect.position = Vector2(
		(SHORTCUT_SIZE - 46.0) * 0.5,
		(SHORTCUT_SIZE - 46.0) * 0.5
	)

	var icon_texture: Texture2D = load(SHORTCUT_ICON_PATH) if ResourceLoader.exists(SHORTCUT_ICON_PATH) else null
	if icon_texture != null:
		texture_rect.texture = icon_texture

	build_button.add_child(texture_rect)


func show_for_province(province_id: String) -> void:
	if current_province_id == province_id and visible:
		return
	current_province_id = province_id
	visible = true
	print("PROVINCE_BUILD_SHORTCUT_SHOW id=%s" % province_id)


func hide_shortcut() -> void:
	if not visible:
		return
	visible = false
	current_province_id = ""
	print("PROVINCE_BUILD_SHORTCUT_HIDE")


func get_current_province_id() -> String:
	return current_province_id


func _on_button_pressed() -> void:
	if current_province_id != "":
		print("PROVINCE_BUILD_SHORTCUT_CLICK id=%s" % current_province_id)
		build_pressed.emit(current_province_id)
