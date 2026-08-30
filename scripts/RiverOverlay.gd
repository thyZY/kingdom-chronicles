extends Node2D
class_name RiverOverlay

# Low-saturation river colors used by the existing map style.
const RIVER_BANK_COLOR := Color(0.36, 0.33, 0.28, 0.60)
const RIVER_WATER_COLOR := Color("#4D7A85")
const RIVER_BANK_WIDTH := 6.0
const RIVER_WATER_WIDTH := 3.8

# Each entry is one ordered, continuous river polyline. The old segment API is
# kept as a compatibility shim for maps that still supply ordered points.
var river_polylines: Array[Dictionary] = []


func set_river_polylines(polylines: Array[Dictionary]) -> void:
	river_polylines = polylines
	queue_redraw()


func set_river_segments(segments: Array[Dictionary]) -> void:
	set_river_polylines(segments)


func _draw() -> void:
	if river_polylines.is_empty():
		return

	# A single draw_polyline call per network, plus round disks at canonical
	# vertices, provides stable joins/caps at bends and legal branch junctions.
	for network: Dictionary in river_polylines:
		var points: PackedVector2Array = network.get("points", PackedVector2Array())
		if points.size() < 2:
			continue
		draw_polyline(points, RIVER_BANK_COLOR, RIVER_BANK_WIDTH, true)
		for point: Vector2 in points:
			draw_circle(point, RIVER_BANK_WIDTH * 0.5, RIVER_BANK_COLOR)

	for network: Dictionary in river_polylines:
		var points: PackedVector2Array = network.get("points", PackedVector2Array())
		if points.size() < 2:
			continue
		draw_polyline(points, RIVER_WATER_COLOR, RIVER_WATER_WIDTH, true)
		for point: Vector2 in points:
			draw_circle(point, RIVER_WATER_WIDTH * 0.5, RIVER_WATER_COLOR)
