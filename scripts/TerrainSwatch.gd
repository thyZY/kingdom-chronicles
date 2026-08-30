extends Control
class_name TerrainSwatch

var swatch_color: Color = Color.WHITE
var swatch_texture: Texture2D = null


func _ready() -> void:
	custom_minimum_size = Vector2(42.0, 42.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_swatch_color(color: Color) -> void:
	swatch_color = color
	queue_redraw()


func set_swatch_texture(texture: Texture2D) -> void:
	swatch_texture = texture
	queue_redraw()


func _draw() -> void:
	var preview_rect := Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0))
	draw_rect(preview_rect, Color(0.08, 0.08, 0.08, 1.0), true)
	if swatch_texture != null:
		draw_texture_rect(swatch_texture, preview_rect, false)
	else:
		# Defensive fallback only; normal entries resolve to formal runtime PNGs.
		draw_rect(preview_rect, swatch_color, true)
	draw_rect(preview_rect, Color(0.02, 0.02, 0.02, 1.0), false, 1.5, true)
