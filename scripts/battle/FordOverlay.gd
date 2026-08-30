extends Node2D
class_name FordOverlay

const HexMathScript := preload("res://scripts/HexMath.gd")

var hex_size := 36.0
var origin := Vector2.ZERO
var fords: Array = []
var control_zones: Dictionary = {}
var bridge_controller := "neutral"
var emphasized_ford_id := ""
var show_bridge_defense_debug_labels := false


func setup(p_hex_size: float, p_origin: Vector2, p_fords: Array) -> void:
	hex_size = p_hex_size
	origin = p_origin
	fords = p_fords.duplicate(true)
	queue_redraw()


func setup_scenario_tiles(p_hex_size: float, p_origin: Vector2, p_fords: Array, p_control_zones: Dictionary) -> void:
	hex_size = p_hex_size
	origin = p_origin
	fords = p_fords.duplicate(true)
	control_zones = p_control_zones.duplicate(true)
	queue_redraw()


func set_bridge_controller(controller: String) -> void:
	bridge_controller = controller
	queue_redraw()


func set_emphasized_ford(ford_id: String) -> void:
	emphasized_ford_id = ford_id
	queue_redraw()


func _draw() -> void:
	_draw_control_zone("bridge_core", Color(1.0, 0.76, 0.22, 0.72))
	_draw_control_zone("west_bridgehead", Color(0.40, 0.75, 1.0, 0.26))
	# East defense objectives are rendered by the shared objective-ring layer.
	# Do not tint or fill these cells by current faction ownership.
	for ford_value: Variant in fords:
		if typeof(ford_value) != TYPE_DICTIONARY:
			continue
		var ford: Dictionary = ford_value as Dictionary
		var emphasized := String(ford.get("ford_id", "")) == emphasized_ford_id
		_draw_shore(ford.get("north_shore", {}) as Dictionary, emphasized)
		_draw_shore(ford.get("south_shore", {}) as Dictionary, emphasized)
		if emphasized:
			for water_value: Variant in ford.get("water_path", []):
				if typeof(water_value) == TYPE_DICTIONARY:
					_draw_water_hint(water_value as Dictionary)


func _draw_control_zone(zone_id: String, fallback_color: Color) -> void:
	var values: Array = control_zones.get(zone_id, []) as Array
	if values.is_empty():
		return
	var color := fallback_color
	for index: int in range(values.size()):
		var value: Variant = values[index]
		if typeof(value) != TYPE_DICTIONARY:
			continue
		var coord: Dictionary = value as Dictionary
		var center := origin + HexMathScript.axial_to_pixel(int(coord.get("q", 0)), int(coord.get("r", 0)), hex_size)
		# Draw each cell outline separately so overlapping control groups remain readable.
		_draw_cell_outline(center, color)
		if zone_id == "east_bridge_defense_cells" and show_bridge_defense_debug_labels:
			var label := "D%d (%d,%d)" % [index + 1, int(coord.get("q", 0)), int(coord.get("r", 0))]
			draw_string(ThemeDB.fallback_font, center + Vector2(-34.0, 6.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color(1.0, 1.0, 0.88, 1.0))


func _draw_cell_outline(center: Vector2, color: Color) -> void:
	var points := HexMathScript.polygon_points(hex_size * 0.84)
	for index: int in points.size():
		points[index] += center
	points.append(points[0])
	draw_polyline(points, color, 2.4, true)


func _draw_shore(coord: Dictionary, emphasized: bool) -> void:
	if coord.is_empty():
		return
	var center := origin + HexMathScript.axial_to_pixel(int(coord.get("q", 0)), int(coord.get("r", 0)), hex_size)
	var points := HexMathScript.polygon_points(hex_size * 0.91)
	for index: int in points.size():
		points[index] += center
	points.append(points[0])
	var color := Color(1.0, 0.73, 0.22, 0.95 if emphasized else 0.46)
	draw_polyline(points, color, 4.0 if emphasized else 2.2, true)


func _draw_water_hint(coord: Dictionary) -> void:
	var center := origin + HexMathScript.axial_to_pixel(int(coord.get("q", 0)), int(coord.get("r", 0)), hex_size)
	draw_arc(center, hex_size * 0.38, 0.0, TAU, 20, Color(1.0, 0.80, 0.30, 0.66), 2.0, true)
