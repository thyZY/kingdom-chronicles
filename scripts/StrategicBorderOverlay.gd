class_name StrategicBorderOverlay
extends Node2D

const HexMathScript := preload("res://scripts/HexMath.gd")

const AXIAL_DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(0, 1),
	Vector2i(-1, 1),
	Vector2i(-1, 0),
	Vector2i(0, -1),
	Vector2i(1, -1)
]

const COAST_SHADOW_COLOR: Color = Color(0.15, 0.15, 0.20, 0.35)
const COAST_SHADOW_WIDTH: float = 2.0
const COAST_SHADOW_OFFSET: float = 3.0

const COASTLINE_COLOR: Color = Color(0.35, 0.40, 0.50, 0.60)
const COASTLINE_WIDTH: float = 2.0

var tile_lookup: Dictionary = {}
var province_manager: ProvinceManager = null
var hex_size: float = 36.0
var tile_centers: Dictionary = {}


func setup(p_tile_lookup: Dictionary, p_manager: ProvinceManager, p_size: float, p_centers: Dictionary) -> void:
	tile_lookup = p_tile_lookup
	province_manager = p_manager
	hex_size = p_size
	tile_centers = p_centers
	queue_redraw()


func _draw() -> void:
	if tile_lookup.is_empty():
		return

	var drawn_edges: Dictionary = {}

	for key: String in tile_lookup.keys():
		var parts: PackedStringArray = key.split(",")
		if parts.size() < 2:
			continue
		var q: int = int(parts[0])
		var r: int = int(parts[1])
		var terrain: String = String(tile_lookup.get(key, ""))
		var is_water: bool = terrain in ["water", "lake"]
		var is_land: bool = not is_water
		var center: Vector2 = _get_center(key)

		for dir_index: int in range(6):
			var nq: int = q + AXIAL_DIRECTIONS[dir_index].x
			var nr: int = r + AXIAL_DIRECTIONS[dir_index].y
			var nkey: String = "%d,%d" % [nq, nr]

			var edge_a: String = key
			var edge_b: String = nkey
			if edge_a > edge_b:
				var tmp: String = edge_a
				edge_a = edge_b
				edge_b = tmp
			var edge_key: String = edge_a + "|" + edge_b
			if drawn_edges.has(edge_key):
				continue
			drawn_edges[edge_key] = true

			var neighbor_terrain: Variant = tile_lookup.get(nkey, null)
			if neighbor_terrain == null:
				continue
			var is_nwater: bool = String(neighbor_terrain) in ["water", "lake"]

			var c1: Vector2 = HexMathScript.corner_offset(dir_index, hex_size)
			var c2: Vector2 = HexMathScript.corner_offset((dir_index + 1) % 6, hex_size)

			if is_land and is_nwater:
				var edge_mid: Vector2 = (c1 + c2) * 0.5
				var outward: Vector2 = edge_mid.normalized()
				if outward.length_squared() > 0.001:
					var shadow_offset: Vector2 = outward * COAST_SHADOW_OFFSET
					draw_line(center + c1 + shadow_offset, center + c2 + shadow_offset, COAST_SHADOW_COLOR, COAST_SHADOW_WIDTH, true)
				draw_line(center + c1, center + c2, COASTLINE_COLOR, COASTLINE_WIDTH, true)
				continue
			if is_water and not is_nwater:
				continue

			# ProvinceOverlay is the sole owner of province-to-province boundaries.


func _get_center(key: String) -> Vector2:
	if tile_centers.has(key):
		return tile_centers[key] as Vector2
	var parts: PackedStringArray = key.split(",")
	if parts.size() >= 2:
		return HexMathScript.axial_to_pixel(int(parts[0]), int(parts[1]), hex_size)
	return Vector2.ZERO
