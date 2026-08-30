extends RefCounted
class_name HexMath

const SQRT_3 := 1.7320508075688772

## Pointy-top regular hex geometry.
## `size` is always the circumradius / HEX_RADIUS.  All tile rendering,
## collision and hit testing use this same radius and the same axial spacing.
static func hex_width(radius: float) -> float:
	return SQRT_3 * radius


static func hex_height(radius: float) -> float:
	return 2.0 * radius


static func hex_vertices(center: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in range(6):
		var angle_radians: float = deg_to_rad(-90.0 + 60.0 * float(index))
		points.append(center + Vector2(cos(angle_radians), sin(angle_radians)) * radius)
	return points

static func axial_to_pixel(q: int, r: int, size: float) -> Vector2:
	return Vector2(
		size * SQRT_3 * (float(q) + float(r) * 0.5),
		size * 1.5 * float(r)
	)


static func pixel_to_axial_round(position: Vector2, size: float) -> Vector2i:
	var q_float: float = ((SQRT_3 / 3.0) * position.x - (1.0 / 3.0) * position.y) / size
	var r_float: float = ((2.0 / 3.0) * position.y) / size
	return axial_round(q_float, r_float)


static func axial_round(q_float: float, r_float: float) -> Vector2i:
	var x: float = q_float
	var z: float = r_float
	var y: float = -x - z

	var rx: int = int(round(x))
	var ry: int = int(round(y))
	var rz: int = int(round(z))

	var x_diff: float = abs(float(rx) - x)
	var y_diff: float = abs(float(ry) - y)
	var z_diff: float = abs(float(rz) - z)

	if x_diff > y_diff and x_diff > z_diff:
		rx = -ry - rz
	elif y_diff > z_diff:
		ry = -rx - rz
	else:
		rz = -rx - ry

	return Vector2i(rx, rz)


static func corner_offset(index: int, size: float) -> Vector2:
	var angle_degrees := -90.0 + 60.0 * float(index)
	var angle_radians := deg_to_rad(angle_degrees)
	return Vector2(size * cos(angle_radians), size * sin(angle_radians))


static func polygon_points(size: float) -> PackedVector2Array:
	return hex_vertices(Vector2.ZERO, size)
