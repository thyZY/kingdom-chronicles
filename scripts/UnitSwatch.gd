extends Control
class_name UnitSwatch

var swatch_color: Color = Color("#64748b")
var swatch_texture: Texture2D = null
var placeholder_text: String = "兵"


func _ready() -> void:
	custom_minimum_size = Vector2(42.0, 42.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_swatch_color(color: Color) -> void:
	swatch_color = color
	queue_redraw()


func set_swatch_texture(texture: Texture2D) -> void:
	swatch_texture = texture
	queue_redraw()


func set_placeholder_text(value: String) -> void:
	placeholder_text = value
	queue_redraw()


func _draw() -> void:
	var preview_rect: Rect2 = Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0))
	draw_rect(preview_rect, Color(0.08, 0.08, 0.08, 1.0), true)
	if swatch_texture != null:
		var texture_size: Vector2 = swatch_texture.get_size()
		if texture_size.x > 0.0 and texture_size.y > 0.0:
			var scale_factor: float = minf(preview_rect.size.x / texture_size.x, preview_rect.size.y / texture_size.y)
			var draw_size: Vector2 = texture_size * scale_factor
			var draw_rect_centered: Rect2 = Rect2(preview_rect.get_center() - draw_size * 0.5, draw_size)
			draw_texture_rect(swatch_texture, draw_rect_centered, false)
	else:
		draw_rect(preview_rect, swatch_color, true)
		var font: Font = ThemeDB.fallback_font
		if font != null:
			var text_size: Vector2 = font.get_string_size(placeholder_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16)
			draw_string(font, preview_rect.get_center() - Vector2(text_size.x * 0.5, -text_size.y * 0.35), placeholder_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color.WHITE)
	draw_rect(preview_rect, Color(0.02, 0.02, 0.02, 1.0), false, 1.5, true)

