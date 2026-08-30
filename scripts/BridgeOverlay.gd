extends Node2D
class_name BridgeOverlay

var bridge_starts: Array[Vector2] = []
var bridge_ends: Array[Vector2] = []
var bridge_color: Color = Color.html("#7A5540")  # 暗木棕
var bridge_width: float = 6.8


func set_bridge_segments(starts: Array[Vector2], ends: Array[Vector2]) -> void:
	bridge_starts = starts
	bridge_ends = ends
	queue_redraw()


func _draw() -> void:
	var count: int = mini(bridge_starts.size(), bridge_ends.size())
	for index: int in range(count):
		draw_line(bridge_starts[index], bridge_ends[index], bridge_color, bridge_width, true)
