extends Control
class_name StageObjectiveHud

## Shared objective panel for Chapter 1 stages.
## OBJECTIVE_COUNT preserves Stage 1/2 counting rules; TIME_THRESHOLD is used by Stage 3.
var mode := "OBJECTIVE_COUNT"
var turn_number := 1
var deadline := 12
var controlled_count := 0
var max_objectives := 3
var completion_turn := -1
var title_text := "战略目标"
var star_rules: Array = []
var collapsed := false
var collapse_button: Button = null

const EXPANDED_SIZE := Vector2(248.0, 154.0)
const COLLAPSED_SIZE := Vector2(112.0, 32.0)
const HUD_RIGHT_MARGIN := 12.0
const HUD_TOP_MARGIN := 66.0


func _ready() -> void:
	collapse_button = Button.new()
	collapse_button.name = "ObjectiveCollapseButton"
	collapse_button.focus_mode = Control.FOCUS_NONE
	collapse_button.mouse_filter = Control.MOUSE_FILTER_STOP
	collapse_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	collapse_button.tooltip_text = "折叠/展开任务目标"
	collapse_button.add_theme_font_size_override("font_size", 16)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.11, 0.14, 0.86)
	normal.border_color = Color(0.78, 0.22, 0.20, 0.72)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(4)
	collapse_button.add_theme_stylebox_override("normal", normal)
	collapse_button.add_theme_stylebox_override("hover", normal)
	collapse_button.add_theme_stylebox_override("pressed", normal)
	collapse_button.pressed.connect(_toggle_collapsed)
	collapse_button.add_to_group("ui_blocks_map")
	add_child(collapse_button)
	_apply_layout()

func setup(config: Dictionary) -> void:
	mode = String(config.get("hud_mode", "OBJECTIVE_COUNT"))
	deadline = maxi(1, int(config.get("deadline_round", 12)))
	max_objectives = maxi(1, int(config.get("max_objectives", 3)))
	title_text = String(config.get("hud_title", title_text))
	star_rules = (config.get("star_rules", []) as Array).duplicate(true)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_apply_layout()
	queue_redraw()

func sync_state(current_turn: int, objective_count: int, p_completion_turn: int = -1) -> void:
	turn_number = clampi(current_turn, 1, deadline)
	controlled_count = clampi(objective_count, 0, max_objectives)
	completion_turn = p_completion_turn
	queue_redraw()


func _toggle_collapsed() -> void:
	collapsed = not collapsed
	_apply_layout()
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("_configure_objective_panel_layout"):
		scene.call_deferred("_configure_objective_panel_layout")
	queue_redraw()


func _apply_layout() -> void:
	var target_size := COLLAPSED_SIZE if collapsed else EXPANDED_SIZE
	custom_minimum_size = target_size
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -(target_size.x + HUD_RIGHT_MARGIN)
	offset_right = -HUD_RIGHT_MARGIN
	offset_top = HUD_TOP_MARGIN
	offset_bottom = HUD_TOP_MARGIN + target_size.y
	if collapse_button == null:
		return
	# Keep the toggle on the left edge of the objective panel so the right
	# edge remains clear when the Province Info Panel is docked there.
	collapse_button.position = Vector2(4.0, 2.0)
	collapse_button.size = Vector2(28.0, 28.0)
	collapse_button.text = ">>" if collapsed else "<<"

func _draw() -> void:
	var panel_size := COLLAPSED_SIZE if collapsed else EXPANDED_SIZE
	var panel_rect := Rect2(Vector2.ZERO, panel_size)
	draw_rect(panel_rect, Color(0.035, 0.06, 0.08, 0.92), true)
	draw_rect(panel_rect, Color(0.78, 0.22, 0.20, 0.90), false, 1.0)
	var font := ThemeDB.fallback_font
	var title_color := Color(0.98, 0.90, 0.78)
	var text_color := Color(0.91, 0.91, 0.88)
	var active_color := Color(0.94, 0.30, 0.27)
	var muted_color := Color(0.48, 0.42, 0.40)
	if collapsed:
		draw_string(font, Vector2(12.0, 22.0), "任务目标", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 15, title_color)
		return
	draw_string(font, Vector2(12.0, 24.0), title_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, title_color)
	draw_string(font, Vector2(12.0, 49.0), "目标控制：%d/%d" % [controlled_count, max_objectives], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, text_color)
	if mode == "TIME_THRESHOLD":
		_draw_time_rule(font, "3星", 74.0, 15, active_color if _time_rule_active(15) else muted_color, text_color)
		_draw_time_rule(font, "2星", 96.0, 20, active_color if _time_rule_active(20) else muted_color, text_color)
		_draw_time_rule(font, "1星", 118.0, 30, active_color if _time_rule_active(30) else muted_color, text_color)
	else:
		for index in range(3):
			var required := _count_rule_requirement(index + 1)
			_draw_star_row(font, "%d星" % (index + 1), 74.0 + float(index) * 22.0, required, active_color if controlled_count >= required else muted_color, text_color)
	draw_string(font, Vector2(12.0, 143.0), "回合数 %d/%d" % [turn_number, deadline], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, text_color)

func _count_rule_requirement(stars: int) -> int:
	for rule_value: Variant in star_rules:
		if typeof(rule_value) == TYPE_DICTIONARY and int((rule_value as Dictionary).get("stars", 0)) == stars:
			return int((rule_value as Dictionary).get("required_count", stars))
	return stars

func _time_rule_active(max_turn: int) -> bool:
	if completion_turn > 0:
		return completion_turn <= max_turn
	return turn_number <= max_turn and controlled_count >= max_objectives

func _draw_star_row(font: Font, label: String, y: float, ring_count: int, ring_color: Color, text_color: Color) -> void:
	draw_string(font, Vector2(12.0, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, text_color)
	for index in range(ring_count):
		var center := Vector2(58.0 + float(index) * 17.0, y - 5.0)
		draw_arc(center, 5.0, 0.0, TAU, 20, ring_color, 1.8, true)

func _draw_time_rule(font: Font, label: String, y: float, max_turn: int, rule_color: Color, text_color: Color) -> void:
	draw_string(font, Vector2(12.0, y), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, text_color)
	draw_string(font, Vector2(58.0, y), "全部目标 ≤ %d 回合" % max_turn, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, rule_color)
