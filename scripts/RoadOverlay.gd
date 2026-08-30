extends Node2D
class_name RoadOverlay

# ── 道路颜色 ─────────────────────────────────────────────────────────────────
# 风格：柔和暖灰褐色压实土路，低饱和，无车辙
const ROAD_EDGE_COLOR := Color("#5F5447")          # 路缘/压实土壤过渡
const ROAD_SURFACE_COLOR := Color("#927247")        # 主路面暖灰褐

const ROAD_EDGE_WIDTH := 4.8
const ROAD_SURFACE_WIDTH := 3.0

var road_starts: Array[Vector2] = []
var road_ends: Array[Vector2] = []


func set_road_segments(starts: Array[Vector2], ends: Array[Vector2]) -> void:
	road_starts = starts
	road_ends = ends
	queue_redraw()


func _draw() -> void:
	var segment_count: int = mini(road_starts.size(), road_ends.size())
	if segment_count < 1:
		return

	# 第一步：收集去重的连接点（所有 segment 的起点和终点）
	var junction_set: Dictionary = {}
	for index: int in range(segment_count):
		_junction_add_or_mark(junction_set, road_starts[index])
		_junction_add_or_mark(junction_set, road_ends[index])

	# 第二步：绘制所有路缘 segment
	for index: int in range(segment_count):
		draw_line(road_starts[index], road_ends[index], ROAD_EDGE_COLOR, ROAD_EDGE_WIDTH, true)

	# 第三步：绘制所有路缘连接圆
	for jkey: String in junction_set.keys():
		var jpos: Vector2 = _junction_key_to_pos(jkey)
		draw_circle(jpos, ROAD_EDGE_WIDTH * 0.48, ROAD_EDGE_COLOR)

	# 第四步：绘制所有主路面 segment
	for index: int in range(segment_count):
		draw_line(road_starts[index], road_ends[index], ROAD_SURFACE_COLOR, ROAD_SURFACE_WIDTH, true)

	# 第五步：绘制所有主路面连接圆
	for jkey: String in junction_set.keys():
		var jpos: Vector2 = _junction_key_to_pos(jkey)
		draw_circle(jpos, ROAD_SURFACE_WIDTH * 0.48, ROAD_SURFACE_COLOR)


# 辅助：以像素千分位量化坐标作为唯一 junction key
func _junction_key(pos: Vector2) -> String:
	var rx: int = roundi(pos.x * 1000.0)
	var ry: int = roundi(pos.y * 1000.0)
	return "%d,%d" % [rx, ry]


func _junction_key_to_pos(key: String) -> Vector2:
	var parts: PackedStringArray = key.split(",")
	if parts.size() >= 2:
		return Vector2(float(int(parts[0])) * 0.001, float(int(parts[1])) * 0.001)
	return Vector2.ZERO


func _junction_add_or_mark(set_dict: Dictionary, pos: Vector2) -> void:
	var k: String = _junction_key(pos)
	set_dict[k] = pos
