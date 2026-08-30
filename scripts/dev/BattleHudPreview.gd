extends Node2D

const HUD_METRICS := preload("res://scripts/BattleHudMetrics.gd")

var zoom_mode := 1
const ZOOM_VALUES := [0.4, 1.0, 2.5]
const ZOOM_LABELS := ["far", "normal", "near"]


func _ready() -> void:
	_build_controls()
	queue_redraw()


func _build_controls() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PreviewControls"
	add_child(layer)
	var label := Label.new()
	label.position = Vector2(18.0, 12.0)
	label.text = "Battle HUD V2 Compact Status Layout  |  1 far  2 normal  3 near"
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color("#f2f5fa"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(label)


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("#0d1118"), true)
	draw_string(ThemeDB.fallback_font, Vector2(18.0, 48.0), "Metrics: unit 64x9  city 72x10  defense 58x9  marker 26x18  stack gap 0", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color("#aebaca"))
	var cases := [
		["CASE 1  kingdom infantry", Vector2(18, 70), "kingdom", false, false],
		["CASE 2  clan infantry", Vector2(220, 70), "clan", false, false],
		["CASE 3  cavalry", Vector2(422, 70), "kingdom", false, false],
		["CASE 4  city only", Vector2(624, 70), "kingdom", true, false],
		["CASE 5  city + garrison", Vector2(826, 70), "kingdom", true, true],
		["CASE 6  defense building", Vector2(18, 310), "clan", true, false],
		["CASE 7  adjacent units", Vector2(220, 310), "kingdom", false, false],
		["CASE 8  city + neighbor", Vector2(422, 310), "kingdom", true, true],
		["CASE 9  dense units", Vector2(624, 310), "clan", false, false],
		["CASE 10  zoom clamp", Vector2(826, 310), "kingdom", false, false],
	]
	for item: Array in cases:
		var title: String = item[0]
		var origin: Vector2 = item[1]
		var faction: String = item[2]
		var city_case: bool = item[3]
		var garrison_case: bool = item[4]
		_draw_case(Rect2(origin, Vector2(184, 196)), title)
		if title.begins_with("CASE 10"):
			_draw_zoom_case(origin)
		elif title.begins_with("CASE 6"):
			_draw_defense_case(origin)
		elif title.begins_with("CASE 7") or title.begins_with("CASE 9"):
			_draw_dense_case(origin, faction, title.begins_with("CASE 9"))
		elif title.begins_with("CASE 8"):
			_draw_status_unit(origin + Vector2(92, 118), faction, true, true)
			_draw_status_unit(origin + Vector2(145, 142), "clan", false, false)
		elif city_case and garrison_case:
			_draw_status_unit(origin + Vector2(92, 130), faction, true, true)
		elif city_case:
			_draw_city_only(origin + Vector2(92, 122))
		else:
			_draw_status_unit(origin + Vector2(92, 130), faction, false, false)


func _draw_case(rect: Rect2, title: String) -> void:
	draw_rect(rect, Color("#1b2430"), true)
	draw_rect(rect, Color("#536273"), false, 1.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, 20), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color("#f4f6f8"))


func _draw_status_unit(center: Vector2, faction: String, with_city: bool, with_wall: bool) -> void:
	var body := Rect2(center + Vector2(-23, 10), Vector2(46, 76))
	draw_rect(body, Color("#465568"), true)
	draw_rect(body, Color("#0b1016"), false, 1.0)
	var unit_bar := HUD_METRICS.row_bar_rect(HUD_METRICS.UNIT_BAR_WIDTH, HUD_METRICS.UNIT_BAR_HEIGHT, body.position.y - 4)
	unit_bar.position.x += center.x
	HUD_METRICS.draw_hp_bar(self, unit_bar, 0.72, HUD_METRICS.hp_fill_color(0.72))
	_add_marker(center + Vector2.ZERO, faction, unit_bar)
	if with_city:
		var city_bar_y := unit_bar.position.y - HUD_METRICS.CITY_BAR_HEIGHT
		var city_bar := HUD_METRICS.row_bar_rect(HUD_METRICS.CITY_BAR_WIDTH, HUD_METRICS.CITY_BAR_HEIGHT, city_bar_y)
		city_bar.position.x += center.x
		_draw_badge(HUD_METRICS.badge_rect_for_bar(city_bar, HUD_METRICS.CITY_BADGE_SIZE), "城")
		HUD_METRICS.draw_hp_bar(self, city_bar, 0.84, Color("#42bd62"), Color("#121c22"))
		if with_wall:
			var wall_bar_y := city_bar.position.y - HUD_METRICS.WALL_BAR_HEIGHT
			var wall_bar := HUD_METRICS.row_bar_rect(HUD_METRICS.WALL_BAR_WIDTH, HUD_METRICS.WALL_BAR_HEIGHT, wall_bar_y)
			wall_bar.position.x += center.x
			_draw_badge(HUD_METRICS.badge_rect_for_bar(wall_bar, HUD_METRICS.CITY_BADGE_SIZE), "墙")
			HUD_METRICS.draw_hp_bar(self, wall_bar, 0.55, Color("#4da9f5"), Color("#121c22"))


func _draw_city_only(center: Vector2) -> void:
	draw_rect(Rect2(center + Vector2(-24, 8), Vector2(48, 78)), Color("#575e66"), true)
	var bar := HUD_METRICS.row_bar_rect(HUD_METRICS.CITY_BAR_WIDTH, HUD_METRICS.CITY_BAR_HEIGHT, center.y - 20)
	bar.position.x += center.x
	_draw_badge(HUD_METRICS.badge_rect_for_bar(bar, HUD_METRICS.CITY_BADGE_SIZE), "城")
	HUD_METRICS.draw_hp_bar(self, bar, 1.0, Color("#42bd62"), Color("#121c22"))


func _draw_defense_case(origin: Vector2) -> void:
	var center := origin + Vector2(92, 126)
	draw_circle(center, 34, Color("#343b47"))
	draw_arc(center, 34, 0.0, TAU, 24, Color("#c0a767"), 2.0)
	var bar := HUD_METRICS.row_bar_rect(HUD_METRICS.DEFENSE_BAR_WIDTH, HUD_METRICS.DEFENSE_BAR_HEIGHT, center.y - 45)
	bar.position.x += center.x
	HUD_METRICS.draw_hp_bar(self, bar, 0.36, Color("#ef9e25"), Color("#291b18"))


func _draw_dense_case(origin: Vector2, faction: String, dense: bool) -> void:
	var count := 3 if dense else 2
	for index in range(count):
		_draw_status_unit(origin + Vector2(48 + index * 62, 130 + (index % 2) * 8), faction if index == 0 else "clan", false, false)


func _draw_zoom_case(origin: Vector2) -> void:
	for index in range(ZOOM_VALUES.size()):
		var scale := HUD_METRICS.hud_scale_for_camera_zoom(ZOOM_VALUES[index])
		var center := origin + Vector2(30 + index * 60, 132)
		draw_string(ThemeDB.fallback_font, center + Vector2(-16, -54), ZOOM_LABELS[index], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color("#c7d3df"))
		var bar := HUD_METRICS.row_bar_rect(HUD_METRICS.UNIT_BAR_WIDTH * scale, HUD_METRICS.UNIT_BAR_HEIGHT * scale, center.y - 42)
		bar.position.x += center.x
		HUD_METRICS.draw_hp_bar(self, bar, 0.68, HUD_METRICS.hp_fill_color(0.68))
		_add_marker(center, "kingdom", bar)


func _draw_badge(rect: Rect2, text_value: String) -> void:
	draw_rect(rect, Color("#0d1420"), true)
	draw_rect(rect, Color("#aab5c0"), false, 1.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, rect.size.y - 2), text_value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, Color.WHITE)


func _add_marker(_center: Vector2, faction: String, bar_rect: Rect2) -> void:
	var marker_size := HUD_METRICS.FACTION_MARKER_SIZE
	var marker_rect := Rect2(
		Vector2(bar_rect.position.x - marker_size.x - HUD_METRICS.HUD_BADGE_GAP, bar_rect.position.y + (bar_rect.size.y - marker_size.y) * 0.5),
		marker_size
	)
	var marker_color := Color("#173b6c") if faction == "kingdom" else Color("#284a32")
	draw_rect(marker_rect.grow(1.0), Color("#111923"), true)
	draw_rect(marker_rect, marker_color, true)
	var texture_path := "res://assets/ui/heraldry/limoya/limoya_emblem_runtime.png" if faction == "kingdom" else "res://assets/ui/heraldry/chago/chago_world_tree_emblem_runtime.png"
	var texture := load(texture_path) as Texture2D if ResourceLoader.exists(texture_path) else null
	if texture != null:
		var inner := marker_rect.grow(-2.0)
		draw_texture_rect(texture, inner, false)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_1, KEY_2, KEY_3]:
			zoom_mode = event.keycode - KEY_1
			queue_redraw()
