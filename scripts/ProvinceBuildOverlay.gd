class_name ProvinceBuildOverlay
extends Node2D

const HexMathScript := preload("res://scripts/HexMath.gd")

# ── 样式常量 ──────────────────────────────────────────────────────────────────
const VALID_COLOR: Color = Color(1.0, 0.7, 0.0, 0.35)  # 半透明橙色
const VALID_BORDER_COLOR: Color = Color(1.0, 0.85, 0.3, 0.7)
const VALID_BORDER_WIDTH: float = 2.0

const SELECTED_COLOR: Color = Color(1.0, 0.7, 0.0, 0.5)
const SELECTED_BORDER_COLOR: Color = Color(1.0, 1.0, 0.4, 1.0)
const SELECTED_BORDER_WIDTH: float = 4.0

# ── 状态 ──────────────────────────────────────────────────────────────────────
var hex_size: float = 36.0
var tile_centers: Dictionary = {}
var valid_tile_keys: Dictionary = {}
var selected_tile_key: String = ""


func setup(size: float, centers: Dictionary) -> void:
	hex_size = size
	tile_centers = centers


func set_valid_tiles(keys: Dictionary) -> void:
	valid_tile_keys = keys
	selected_tile_key = ""
	queue_redraw()


func select_tile(key: String) -> void:
	if valid_tile_keys.has(key):
		selected_tile_key = key
		queue_redraw()


func clear_all() -> void:
	valid_tile_keys.clear()
	selected_tile_key = ""
	queue_redraw()


func _draw() -> void:
	if valid_tile_keys.is_empty():
		return

	var hex_points: PackedVector2Array = HexMathScript.polygon_points(hex_size)

	for key: String in valid_tile_keys.keys():
		if not tile_centers.has(key):
			continue
		var center: Vector2 = tile_centers[key] as Vector2

		var translated: PackedVector2Array = []
		for point: Vector2 in hex_points:
			translated.append(center + point)

		var is_selected: bool = key == selected_tile_key
		var fill_color: Color = SELECTED_COLOR if is_selected else VALID_COLOR
		var border_color: Color = SELECTED_BORDER_COLOR if is_selected else VALID_BORDER_COLOR
		var border_width: float = SELECTED_BORDER_WIDTH if is_selected else VALID_BORDER_WIDTH

		draw_colored_polygon(translated, fill_color)
		# 绘制外边框
		for i: int in range(6):
			var c1: Vector2 = HexMathScript.corner_offset(i, hex_size)
			var c2: Vector2 = HexMathScript.corner_offset((i + 1) % 6, hex_size)
			draw_line(center + c1, center + c2, border_color, border_width, true)
