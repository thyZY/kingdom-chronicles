extends Node2D

const HEX_MATH := preload("res://scripts/HexMath.gd")
var hex_size: float = 64.0
var origin := Vector2.ZERO
var objective_points: Array[Vector2] = []
var ring_color := Color(0.88, 0.15, 0.13, 0.96)
var ring_radius_scale := 0.40

func setup(p_hex_size: float, p_origin: Vector2, cities: Array) -> void:
	hex_size = p_hex_size
	origin = p_origin
	objective_points.clear()
	for city_value: Variant in cities:
		if typeof(city_value) != TYPE_DICTIONARY:
			continue
		var city: Dictionary = city_value as Dictionary
		var q := int(city.get("q", -1))
		var r := int(city.get("r", -1))
		if q < 0 or r < 0:
			continue
		objective_points.append(origin + HEX_MATH.axial_to_pixel(q, r, hex_size))
	queue_redraw()

func setup_coords(p_hex_size: float, p_origin: Vector2, coords: Array, p_ring_color: Color) -> void:
	hex_size = p_hex_size
	origin = p_origin
	ring_color = p_ring_color
	objective_points.clear()
	for value: Variant in coords:
		var coord := Vector2i(-1, -1)
		if value is Vector2i:
			coord = value as Vector2i
		elif typeof(value) == TYPE_DICTIONARY:
			var data := value as Dictionary
			coord = Vector2i(int(data.get("q", -1)), int(data.get("r", -1)))
		if coord.x < 0 or coord.y < 0:
			continue
		objective_points.append(origin + HEX_MATH.axial_to_pixel(coord.x, coord.y, hex_size))
	queue_redraw()

func _draw() -> void:
	var radius := hex_size * ring_radius_scale
	for center: Vector2 in objective_points:
		draw_arc(center, radius + 1.5, 0.0, TAU, 32, Color(0.03, 0.03, 0.03, 0.90), 4.0, true)
		draw_arc(center, radius, 0.0, TAU, 32, ring_color, 2.2, true)
