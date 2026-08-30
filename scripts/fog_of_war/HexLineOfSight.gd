class_name HexLineOfSight
extends RefCounted

const CUBE_NUDGE := Vector3(0.000001, 0.000001, -0.000002)

var _intermediate_cache: Dictionary = {}

func get_intermediate_offsets(relative_target: Vector2i) -> Array:
	if _intermediate_cache.has(relative_target):
		return _intermediate_cache[relative_target] as Array
	var source_cube := Vector3(0.0, 0.0, 0.0)
	var target_cube := _axial_to_cube(relative_target)
	var distance := _cube_distance(source_cube, target_cube)
	var intermediate_offsets: Array = []
	for step in range(1, distance):
		var progress := float(step) / float(distance)
		var cube_position := source_cube.lerp(target_cube, progress) + CUBE_NUDGE
		intermediate_offsets.append(_cube_to_axial(_cube_round(cube_position)))
	_intermediate_cache[relative_target] = intermediate_offsets
	return intermediate_offsets

func get_cached_line_count() -> int:
	return _intermediate_cache.size()

func _axial_to_cube(axial: Vector2i) -> Vector3:
	return Vector3(float(axial.x), float(-axial.x - axial.y), float(axial.y))

func _cube_to_axial(cube: Vector3) -> Vector2i:
	return Vector2i(int(cube.x), int(cube.z))

func _cube_distance(a: Vector3, b: Vector3) -> int:
	return int(maxf(maxf(absf(a.x - b.x), absf(a.y - b.y)), absf(a.z - b.z)))

func _cube_round(cube: Vector3) -> Vector3:
	var rounded := Vector3(round(cube.x), round(cube.y), round(cube.z))
	var x_difference := absf(rounded.x - cube.x)
	var y_difference := absf(rounded.y - cube.y)
	var z_difference := absf(rounded.z - cube.z)
	if x_difference > y_difference and x_difference > z_difference:
		rounded.x = -rounded.y - rounded.z
	elif y_difference > z_difference:
		rounded.y = -rounded.x - rounded.z
	else:
		rounded.z = -rounded.x - rounded.y
	return rounded
