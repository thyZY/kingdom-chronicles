class_name ContextActionBar
extends Control

signal province_build_requested(province_id: String)
signal general_requested

const BUTTON_SIZE := Vector2(64.0, 64.0)
const GAP := 8.0
const BAR_HEIGHT := 64.0
const BATTLE_HUD_GAP := 12.0
const HAMMER_ICON_PATH := "res://assets/ui/icons/province_build/province_build_hammer_00_master.png"
const MEDAL_ICON_PATH := "res://assets/ui/icons/general/general_medal_badge.svg"

var province_button: Button
var general_button: Button
var _province_id := ""
var _show_province := false
var _show_general := false
var _battle_hud_top := -1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# The bar visually overlaps the dynamically-built BottomHUDDock.  Make it
	# a top-level Control so the dock's nested preview controls cannot win GUI
	# hit testing merely because they were created later in the scene tree.
	top_level = true
	add_to_group("ui_blocks_map")
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -80.0
	offset_right = 80.0
	offset_top = -BAR_HEIGHT - BATTLE_HUD_GAP
	offset_bottom = -BATTLE_HUD_GAP
	z_index = 1250
	province_button = _make_button("ProvinceBuildButton", "锤", "行省建设", HAMMER_ICON_PATH)
	province_button.pressed.connect(_on_province_pressed)
	general_button = _make_button("GeneralBadgeButton", "徽", "将领", MEDAL_ICON_PATH)
	general_button.pressed.connect(func() -> void: general_requested.emit())
	add_child(province_button)
	add_child(general_button)
	refresh()

func _make_button(node_name: String, fallback_text: String, tooltip: String, icon_path: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = BUTTON_SIZE
	button.size = BUTTON_SIZE
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.tooltip_text = tooltip
	button.add_to_group("ui_blocks_map")
	button.text = fallback_text
	button.add_theme_font_size_override("font_size", 24)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.10, 0.12, 0.94)
	style.border_color = Color(0.80, 0.80, 0.76, 0.45)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 8.0
	icon.offset_top = 8.0
	icon.offset_right = -8.0
	icon.offset_bottom = -8.0
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = load(icon_path) as Texture2D if ResourceLoader.exists(icon_path) else null
	button.add_child(icon)
	button.text = fallback_text if icon.texture == null else ""
	return button

func set_province_context(province_id: String, enabled: bool) -> void:
	_province_id = province_id
	_show_province = enabled and not province_id.is_empty()
	refresh()

func set_general_context(enabled: bool) -> void:
	_show_general = enabled
	refresh()


func set_battle_hud_top(screen_y: float) -> void:
	# This is screen-space layout only.  The tabletop view supplies the current
	# Battle HUD top edge whenever its dynamically-sized dock is laid out.
	_battle_hud_top = screen_y
	_layout_above_battle_hud()


func _layout_above_battle_hud() -> void:
	if _battle_hud_top < 0.0:
		return
	var viewport_size := get_viewport_rect().size
	var bottom_y := _battle_hud_top - BATTLE_HUD_GAP
	var bottom_offset := bottom_y - viewport_size.y
	offset_bottom = bottom_offset
	offset_top = bottom_offset - BAR_HEIGHT

func refresh() -> void:
	if province_button == null or general_button == null:
		return
	province_button.visible = _show_province
	general_button.visible = _show_general
	var count := int(_show_province) + int(_show_general)
	var bar_width := maxf(0.0, float(count) * BUTTON_SIZE.x + maxf(0.0, float(count - 1)) * GAP)
	size = Vector2(bar_width, BAR_HEIGHT)
	if count > 0:
		offset_left = -bar_width * 0.5
		offset_right = bar_width * 0.5
	else:
		offset_left = 0.0
		offset_right = 0.0
	var x := 0.0
	if _show_province:
		province_button.position = Vector2(x, 0.0)
		x += BUTTON_SIZE.x + GAP
	if _show_general:
		general_button.position = Vector2(x, 0.0)
	visible = count > 0
	_layout_above_battle_hud()

func _on_province_pressed() -> void:
	if not _province_id.is_empty():
		province_build_requested.emit(_province_id)
