extends Control

var turn_number: int = 1
var controlled_count: int = 0
var deadline: int = 10
var title_text := "※守住悬河高桥"

func setup(config: Dictionary) -> void:
	deadline = maxi(1, int(config.get("deadline_round", 10)))
	title_text = String(config.get("hud_title", title_text))
	custom_minimum_size = Vector2(248.0, 154.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func sync_state(current_turn: int, objective_count: int) -> void:
	turn_number = clampi(current_turn, 1, deadline)
	controlled_count = clampi(objective_count, 0, 4)
	queue_redraw()

func _draw() -> void:
	var panel_rect := Rect2(Vector2.ZERO, Vector2(248.0, 154.0))
	draw_rect(panel_rect, Color(0.035, 0.06, 0.08, 0.92), true)
	draw_rect(panel_rect, Color(0.78, 0.22, 0.20, 0.90), false, 1.0)
	var font := ThemeDB.fallback_font
	var title_color := Color(0.98, 0.90, 0.78)
	var text_color := Color(0.91, 0.91, 0.88)
	var active_color := Color(0.28, 0.92, 0.55)
	var muted_color := Color(0.48, 0.42, 0.40)
	draw_string(font, Vector2(12.0, 24.0), title_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, title_color)
	draw_string(font, Vector2(12.0, 49.0), "目标控制：%d/4" % controlled_count, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, text_color)
	_draw_star_row(font, "1星", 74.0, 1, controlled_count >= 1, active_color, muted_color, text_color)
	_draw_star_row(font, "2星", 96.0, 2, controlled_count >= 2, active_color, muted_color, text_color)
	_draw_star_row(font, "3星", 118.0, 4, controlled_count >= 4, active_color, muted_color, text_color)
	draw_string(font, Vector2(12.0, 143.0), "回合数 %d/%d" % [turn_number, deadline], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, text_color)

func _draw_star_row(font: Font, label: String, y: float, ring_count: int, active: bool, active_color: Color, muted_color: Color, text_color: Color) -> void:
	draw_string(font, Vector2(12.0, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, text_color)
	var ring_color := active_color if active else muted_color
	var spacing := 17.0 if ring_count <= 2 else 15.0
	for index in range(ring_count):
		var center := Vector2(58.0 + float(index) * spacing, y - 5.0)
		draw_arc(center, 5.0, 0.0, TAU, 20, ring_color, 1.8, true)
		if active:
			draw_circle(center, 2.3, Color(ring_color, 0.92))
