class_name MapBorderOverlay
extends Node2D

# ── 政治染色层 ────────────────────────────────────────────────────────────────
# 覆盖在 HexTile 地形之上，按阵营给地块叠加低透明度色块。
# 位于道路/河流之下（z_index = -1），不遮挡地形细节。

const HexMathScript := preload("res://scripts/HexMath.gd")

const FACTION_TINT_KINGDOM: Color = Color(0.30, 0.40, 0.70, 0.22)
const FACTION_TINT_CLAN: Color = Color(0.70, 0.35, 0.30, 0.22)
const FACTION_TINT_NEUTRAL: Color = Color(0.50, 0.50, 0.50, 0.12)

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


func _get_tint_color(tile_key: String) -> Color:
	if province_manager == null:
		return Color.TRANSPARENT
	var pid: String = province_manager.get_province_id_at_tile_key(tile_key)
	if pid == "":
		return Color.TRANSPARENT
	var pdata: Dictionary = province_manager.get_province_by_id(pid)
	if pdata.is_empty():
		return Color.TRANSPARENT
	var owner: String = str(pdata.get("owner", ""))
	match owner:
		"kingdom":
			return FACTION_TINT_KINGDOM
		"clan":
			return FACTION_TINT_CLAN
		"neutral":
			return FACTION_TINT_NEUTRAL
	return Color.TRANSPARENT


func _draw() -> void:
	if tile_lookup.is_empty():
		return

	var hex_points: PackedVector2Array = HexMathScript.polygon_points(hex_size)

	for key: String in tile_lookup.keys():
		var terrain: String = String(tile_lookup.get(key, ""))
		if terrain == "water":
			continue
		var tint: Color = _get_tint_color(key)
		if tint.a <= 0.0:
			continue
		var center: Vector2 = _get_center(key)
		var translated: PackedVector2Array = []
		for p: Vector2 in hex_points:
			translated.append(center + p)
		draw_colored_polygon(translated, tint)


func _get_center(key: String) -> Vector2:
	if tile_centers.has(key):
		return tile_centers[key] as Vector2
	var parts: PackedStringArray = key.split(",")
	if parts.size() >= 2:
		return HexMathScript.axial_to_pixel(int(parts[0]), int(parts[1]), hex_size)
	return Vector2.ZERO
