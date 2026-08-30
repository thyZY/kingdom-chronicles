class_name ProvinceOverlay
extends Node2D

const ProvinceBoundaryGeometryScript := preload("res://scripts/ProvinceBoundaryGeometry.gd")
const HexMathScript := preload("res://scripts/HexMath.gd")

const BORDER_COLOR_NORMAL: Color = Color(1.0, 1.0, 1.0, 0.35)
const BORDER_WIDTH_NORMAL: float = 2.0
const BORDER_COLOR_SELECTED: Color = Color(1.0, 1.0, 1.0, 0.8)
const BORDER_WIDTH_SELECTED: float = 4.0

const HIGHLIGHT_COLOR_KINGDOM: Color = Color(0.4, 0.6, 1.0, 0.15)
const HIGHLIGHT_COLOR_CLAN: Color = Color(1.0, 0.4, 0.4, 0.15)
const HIGHLIGHT_COLOR_NEUTRAL: Color = Color(0.7, 0.7, 0.7, 0.15)

var province_manager: ProvinceManager = null
var hex_size: float = 36.0
var selected_province_id: String = ""
var tile_centers: Dictionary = {}
var strategic_mode: bool = false


func setup(manager: ProvinceManager, size: float, centers: Dictionary) -> void:
	province_manager = manager
	hex_size = size
	tile_centers = centers
	queue_redraw()


func select_province(province_id: String) -> void:
	if selected_province_id == province_id:
		return
	selected_province_id = province_id
	queue_redraw()


func clear_selection() -> void:
	if selected_province_id == "":
		return
	selected_province_id = ""
	queue_redraw()


func get_selected_province_id() -> String:
	return selected_province_id


func _draw() -> void:
	if province_manager == null:
		return
	var all_provinces: Array = province_manager.get_all_provinces()
	if all_provinces.is_empty():
		return

	# Normal boundaries are drawn once per loop. A selected province is drawn
	# last so its white outline remains visible over a shared province edge.
	var selected_data: Dictionary = province_manager.get_province_by_id(selected_province_id)
	for province_value: Variant in all_provinces:
		if typeof(province_value) != TYPE_DICTIONARY:
			continue
		var province_data: Dictionary = province_value as Dictionary
		var province_id := String(province_data.get("province_id", ""))
		if province_id.is_empty() or province_id == selected_province_id:
			continue
		_draw_province_loops(province_data, BORDER_COLOR_NORMAL, BORDER_WIDTH_NORMAL, {})

	if not selected_data.is_empty():
		_draw_province_highlight(selected_data)
		_draw_province_loops(selected_data, BORDER_COLOR_SELECTED, BORDER_WIDTH_SELECTED, {})


func _draw_province_loops(province_data: Dictionary, color: Color, width: float, _drawn_edges: Dictionary) -> void:
	var tiles_value: Variant = province_data.get("tiles", [])
	if typeof(tiles_value) != TYPE_ARRAY:
		return
	var audit: Dictionary = ProvinceBoundaryGeometryScript.build_loops(tiles_value as Array, tile_centers, hex_size)
	if int(audit.get("open_vertex_count", 0)) > 0 \
		or int(audit.get("branch_vertex_count", 0)) > 0 \
		or int(audit.get("loop_count", 0)) != int(audit.get("closed_loop_count", 0)):
		return
	var loops: Array = audit.get("loops", []) as Array
	for loop_value: Variant in loops:
		if typeof(loop_value) != TYPE_PACKED_VECTOR2_ARRAY:
			continue
		var loop: PackedVector2Array = loop_value as PackedVector2Array
		if loop.size() >= 2:
			draw_polyline(loop, color, width, true)


func _draw_province_highlight(province_data: Dictionary) -> void:
	var owner := String(province_data.get("owner", "neutral"))
	var highlight_color := HIGHLIGHT_COLOR_NEUTRAL
	match owner:
		"kingdom":
			highlight_color = HIGHLIGHT_COLOR_KINGDOM
		"clan":
			highlight_color = HIGHLIGHT_COLOR_CLAN

	var tiles_value: Variant = province_data.get("tiles", [])
	if typeof(tiles_value) != TYPE_ARRAY:
		return
	var hex_points: PackedVector2Array = HexMathScript.polygon_points(hex_size)
	for tile_value: Variant in tiles_value as Array:
		var tile := ProvinceBoundaryGeometryScript.parse_tile(tile_value)
		var center := _get_tile_center(tile.x, tile.y)
		var translated_polygon := PackedVector2Array()
		for point: Vector2 in hex_points:
			translated_polygon.append(center + point)
		draw_colored_polygon(translated_polygon, highlight_color)


func _get_tile_center(q: int, r: int) -> Vector2:
	var key := "%d,%d" % [q, r]
	if tile_centers.has(key):
		return tile_centers[key] as Vector2
	return HexMathScript.axial_to_pixel(q, r, hex_size)
