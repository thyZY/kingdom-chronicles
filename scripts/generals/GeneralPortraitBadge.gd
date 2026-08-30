class_name GeneralPortraitBadge
extends Node2D

const CARD_SIZE := Vector2(58, 72)

var display_name := ""
var portrait_path := ""
var _portrait: TextureRect


func _ready() -> void:
	_ensure_card()


func configure(new_portrait_path: String, new_display_name: String) -> void:
	portrait_path = new_portrait_path
	display_name = new_display_name
	_ensure_card()
	var texture: Texture2D = load(portrait_path) as Texture2D if not portrait_path.is_empty() and ResourceLoader.exists(portrait_path) else null
	_portrait.texture = texture
	queue_redraw()


func _ensure_card() -> void:
	if _portrait != null:
		return
	var frame := PanelContainer.new()
	frame.name = "PortraitFrame"
	frame.position = -CARD_SIZE * 0.5
	frame.size = CARD_SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	frame.add_theme_stylebox_override("panel", _style(Color(0.035, 0.055, 0.09, 0.98), Color(0.88, 0.67, 0.28, 1.0), 2, 7))
	add_child(frame)
	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_portrait)


func _draw() -> void:
	if _portrait == null or _portrait.texture != null:
		return
	var rect := Rect2(-CARD_SIZE * 0.5, CARD_SIZE)
	draw_rect(rect.grow(-3), Color(0.12, 0.18, 0.28, 1.0), true)
	draw_circle(Vector2(0, -8), 12.0, Color(0.92, 0.82, 0.65))
	draw_circle(Vector2(0, 18), 20.0, Color(0.48, 0.35, 0.24))


func _style(fill: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	return style
