class_name ProvinceBoundaryGeometry
extends RefCounted

const HexMathScript := preload("res://scripts/HexMath.gd")

# Axial pointy-top neighbors. The direction index is intentionally not used
# as a corner index: the shared edge for neighbor d is corners d+1 -> d+2.
const AXIAL_DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1),
	Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1)
]

# World-space values from equivalent axial paths can differ by a few millionths
# because of floating-point evaluation order. This key-only quantization is
# 0.01 world units and never changes the points sent to the renderer.
# Float32 Vector2 arithmetic can put two mathematically identical corners on
# opposite sides of a 0.01-unit rounding boundary at large axial distances.
# Ten-unit quantization is still far below one hex edge and only stabilizes
# the topology key; it does not change the vertices sent to the renderer.
const VERTEX_QUANTIZATION: float = 10.0


static func tile_key(q: int, r: int) -> String:
	return "%d,%d" % [q, r]


static func parse_tile(value: Variant) -> Vector2i:
	if typeof(value) == TYPE_DICTIONARY:
		var tile: Dictionary = value as Dictionary
		return Vector2i(int(tile.get("q", 0)), int(tile.get("r", 0)))
	if typeof(value) == TYPE_STRING:
		var parts := String(value).split(",")
		if parts.size() == 2:
			return Vector2i(int(parts[0]), int(parts[1]))
	return Vector2i.ZERO


static func normalized_edge(a: Vector2i, b: Vector2i) -> String:
	var first := tile_key(a.x, a.y)
	var second := tile_key(b.x, b.y)
	return "%s|%s" % [first, second] if first < second else "%s|%s" % [second, first]


static func neighbors(coord: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for direction: Vector2i in AXIAL_DIRECTIONS:
		result.append(coord + direction)
	return result


static func external_edges(tile_values: Array) -> Array[Dictionary]:
	var tile_set := _tile_set(tile_values)
	var result: Array[Dictionary] = []
	var seen: Dictionary = {}
	for tile_value: Variant in tile_values:
		var tile := parse_tile(tile_value)
		for direction_index: int in range(AXIAL_DIRECTIONS.size()):
			var neighbor := tile + AXIAL_DIRECTIONS[direction_index]
			var neighbor_key := tile_key(neighbor.x, neighbor.y)
			if tile_set.has(neighbor_key):
				continue
			var edge_key := normalized_edge(tile, neighbor)
			if seen.has(edge_key):
				continue
			seen[edge_key] = true
			result.append({
				"from": tile,
				"to": neighbor,
				"direction": direction_index,
				"edge_key": edge_key
			})
	return result


static func build_loops(tile_values: Array, tile_centers: Dictionary = {}, hex_size: float = 36.0) -> Dictionary:
	var tile_set := _tile_set(tile_values)
	var edges: Array[Dictionary] = []
	var vertex_points: Dictionary = {}
	var adjacency: Dictionary = {}
	var edge_keys: Dictionary = {}

	for tile_value: Variant in tile_values:
		var tile := parse_tile(tile_value)
		var tile_id := tile_key(tile.x, tile.y)
		if not tile_set.has(tile_id):
			continue
		var center := _center_for(tile, tile_centers, hex_size)
		for direction_index: int in range(AXIAL_DIRECTIONS.size()):
			var neighbor := tile + AXIAL_DIRECTIONS[direction_index]
			if tile_set.has(tile_key(neighbor.x, neighbor.y)):
				continue
			var corner_a := (direction_index + 1) % 6
			var corner_b := (direction_index + 2) % 6
			var point_a := center + HexMathScript.corner_offset(corner_a, hex_size)
			var point_b := center + HexMathScript.corner_offset(corner_b, hex_size)
			var key_a := canonical_vertex_key(point_a)
			var key_b := canonical_vertex_key(point_b)
			var physical_edge_key := key_a + "|" + key_b if key_a < key_b else key_b + "|" + key_a
			if edge_keys.has(physical_edge_key):
				continue
			edge_keys[physical_edge_key] = true
			vertex_points[key_a] = point_a
			vertex_points[key_b] = point_b
			var edge_index := edges.size()
			edges.append({
				"start_key": key_a,
				"end_key": key_b,
				"start": point_a,
				"end": point_b,
				"edge_key": physical_edge_key,
				"tile": tile,
				"neighbor": neighbor,
				"direction": direction_index
			})
			if not adjacency.has(key_a):
				adjacency[key_a] = []
			if not adjacency.has(key_b):
				adjacency[key_b] = []
			(adjacency[key_a] as Array).append(edge_index)
			(adjacency[key_b] as Array).append(edge_index)

	var open_vertex_count := 0
	var branch_vertex_count := 0
	var open_vertex_keys: Array[String] = []
	var branch_vertex_keys: Array[String] = []
	for vertex_key: String in adjacency.keys():
		var degree := (adjacency[vertex_key] as Array).size()
		if degree < 2:
			open_vertex_count += 1
			open_vertex_keys.append(vertex_key)
		elif degree > 2:
			branch_vertex_count += 1
			branch_vertex_keys.append(vertex_key)

	var loops: Array[PackedVector2Array] = []
	var visited_edges: Dictionary = {}
	for edge_index: int in range(edges.size()):
		if visited_edges.has(edge_index):
			continue
		var first_edge: Dictionary = edges[edge_index] as Dictionary
		var start_key := String(first_edge.get("start_key", ""))
		var current_key := String(first_edge.get("end_key", ""))
		var loop := PackedVector2Array()
		loop.append(vertex_points[start_key] as Vector2)
		loop.append(vertex_points[current_key] as Vector2)
		visited_edges[edge_index] = true
		var closed := false
		var guard := 0
		while guard <= edges.size() + 1:
			guard += 1
			if current_key == start_key:
				closed = true
				break
			var next_edge_index := -1
			for candidate_value: Variant in adjacency.get(current_key, []) as Array:
				var candidate_index := int(candidate_value)
				if not visited_edges.has(candidate_index):
					next_edge_index = candidate_index
					break
			if next_edge_index < 0:
				break
			var next_edge: Dictionary = edges[next_edge_index] as Dictionary
			var next_key := ""
			if String(next_edge.get("start_key", "")) == current_key:
				next_key = String(next_edge.get("end_key", ""))
			else:
				next_key = String(next_edge.get("start_key", ""))
			visited_edges[next_edge_index] = true
			loop.append(vertex_points[next_key] as Vector2)
			current_key = next_key
		if closed and not loop.is_empty():
			loop[loop.size() - 1] = loop[0]
		loops.append(loop)

	return {
		"edges": edges,
		"loops": loops,
		"vertex_points": vertex_points,
		"boundary_edge_count": edges.size(),
		"boundary_vertex_count": adjacency.size(),
		"open_vertex_count": open_vertex_count,
		"branch_vertex_count": branch_vertex_count,
		"open_vertex_keys": open_vertex_keys,
		"branch_vertex_keys": branch_vertex_keys,
		"loop_count": loops.size(),
		"closed_loop_count": _closed_loop_count(loops)
	}


static func validate_topology(tile_values: Array) -> Dictionary:
	var tile_set := _tile_set(tile_values)
	var connected := _tiles_connected(tile_set)
	var audit := build_loops(tile_values)
	audit["tile_count"] = tile_set.size()
	audit["contiguous"] = connected
	audit["valid"] = connected and int(audit.get("boundary_edge_count", 0)) > 0 \
		and int(audit.get("open_vertex_count", 0)) == 0 \
		and int(audit.get("branch_vertex_count", 0)) == 0 \
		and int(audit.get("loop_count", 0)) == int(audit.get("closed_loop_count", 0))
	return audit


static func canonical_vertex_key(point: Vector2) -> String:
	return "%d,%d" % [roundi(point.x * VERTEX_QUANTIZATION), roundi(point.y * VERTEX_QUANTIZATION)]


static func _tile_set(tile_values: Array) -> Dictionary:
	var result: Dictionary = {}
	for tile_value: Variant in tile_values:
		var tile := parse_tile(tile_value)
		result[tile_key(tile.x, tile.y)] = tile
	return result


static func _center_for(tile: Vector2i, tile_centers: Dictionary, hex_size: float) -> Vector2:
	var key := tile_key(tile.x, tile.y)
	if tile_centers.has(key):
		return tile_centers[key] as Vector2
	return HexMathScript.axial_to_pixel(tile.x, tile.y, hex_size)


static func _tiles_connected(tile_set: Dictionary) -> bool:
	if tile_set.is_empty():
		return false
	var start_key := String(tile_set.keys()[0])
	var visited: Dictionary = {}
	var queue: Array[String] = [start_key]
	while not queue.is_empty():
		var current_key: String = String(queue.pop_front())
		if visited.has(current_key):
			continue
		visited[current_key] = true
		var current: Vector2i = tile_set[current_key] as Vector2i
		for direction: Vector2i in AXIAL_DIRECTIONS:
			var next_key := tile_key(current.x + direction.x, current.y + direction.y)
			if tile_set.has(next_key) and not visited.has(next_key):
				queue.append(next_key)
	return visited.size() == tile_set.size()


static func _closed_loop_count(loops: Array[PackedVector2Array]) -> int:
	var count := 0
	for loop: PackedVector2Array in loops:
		if loop.size() >= 2 and canonical_vertex_key(loop[0]) == canonical_vertex_key(loop[loop.size() - 1]):
			count += 1
	return count
