class_name ProvinceBoundaryTool
extends RefCounted

const ProvinceBoundaryGeometryScript := preload("res://scripts/ProvinceBoundaryGeometry.gd")
const AXIAL_DIRECTIONS: Array[Vector2i] = ProvinceBoundaryGeometryScript.AXIAL_DIRECTIONS


static func tile_key(q: int, r: int) -> String:
	return "%d,%d" % [q, r]


static func parse_tile(value: Variant) -> Vector2i:
	if typeof(value) == TYPE_DICTIONARY:
		var tile: Dictionary = value as Dictionary
		return Vector2i(int(tile.get("q", 0)), int(tile.get("r", 0)))
	if typeof(value) == TYPE_STRING:
		var parts: PackedStringArray = String(value).split(",")
		if parts.size() == 2:
			return Vector2i(int(parts[0]), int(parts[1]))
	return Vector2i.ZERO


static func normalized_edge(a: Vector2i, b: Vector2i) -> String:
	var first: String = tile_key(a.x, a.y)
	var second: String = tile_key(b.x, b.y)
	return "%s|%s" % [first, second] if first < second else "%s|%s" % [second, first]


static func neighbors(coord: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for direction: Vector2i in AXIAL_DIRECTIONS:
		result.append(coord + direction)
	return result


static func flood_fill(start: Vector2i, allowed_tiles: Dictionary, blocked_tiles: Dictionary = {}) -> Dictionary:
	var visited: Dictionary = {}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()
		var current_key: String = tile_key(current.x, current.y)
		if visited.has(current_key) or not allowed_tiles.has(current_key) or blocked_tiles.has(current_key):
			continue
		visited[current_key] = true
		for next: Vector2i in neighbors(current):
			var next_key: String = tile_key(next.x, next.y)
			if not visited.has(next_key) and allowed_tiles.has(next_key) and not blocked_tiles.has(next_key):
				queue.append(next)
	return visited


static func are_tiles_connected(tile_values: Array) -> bool:
	if tile_values.is_empty():
		return false
	var allowed: Dictionary = {}
	for value: Variant in tile_values:
		var tile: Vector2i = parse_tile(value)
		allowed[tile_key(tile.x, tile.y)] = true
	var start: Vector2i = parse_tile(tile_values[0])
	return flood_fill(start, allowed).size() == allowed.size()


static func external_edges(tile_values: Array) -> Array[Dictionary]:
	return ProvinceBoundaryGeometryScript.external_edges(tile_values)


static func province_templates() -> Array[Dictionary]:
	return [
		{"template_id": "seven_provinces", "name": "七行省", "count": 7},
		{"template_id": "nineteen_provinces", "name": "十九行省", "count": 19}
	]
