extends Area2D
class_name EditorHexTile

const HexMathScript := preload("res://scripts/HexMath.gd")

var q: int = 0
var r: int = 0
var terrain: String = ""
var terrain_config: Dictionary = {}
var hex_size: float = 18.0
var empty_fill_color: Color = Color(0.08, 0.09, 0.10, 0.35)
var border_color: Color = Color.BLACK
static var terrain_texture_cache: Dictionary = {}

var collision_polygon: CollisionPolygon2D = null


func _ready() -> void:
	_ensure_collision_polygon()
	_apply_collision_shape()


func setup(tile_q: int, tile_r: int, tile_terrain: String, config: Dictionary, size: float) -> void:
	q = tile_q
	r = tile_r
	terrain = tile_terrain
	terrain_config = config
	hex_size = size
	_apply_collision_shape()
	queue_redraw()


func set_terrain(tile_terrain: String) -> void:
	terrain = tile_terrain
	queue_redraw()


func _ensure_collision_polygon() -> void:
	if collision_polygon != null:
		return
	collision_polygon = CollisionPolygon2D.new()
	collision_polygon.name = "CollisionPolygon2D"
	add_child(collision_polygon)


func _apply_collision_shape() -> void:
	_ensure_collision_polygon()
	collision_polygon.polygon = HexMathScript.polygon_points(hex_size)


func _draw() -> void:
	var points: PackedVector2Array = HexMathScript.polygon_points(hex_size)
	if terrain != "":
		var texture: Texture2D = _terrain_texture()
		if texture != null:
			_draw_terrain_texture(points, texture)
		else:
			draw_colored_polygon(points, _terrain_color())
	else:
		draw_colored_polygon(points, empty_fill_color)

	var closed_points: PackedVector2Array = PackedVector2Array(points)
	closed_points.append(points[0])
	draw_polyline(closed_points, border_color, 1.5, true)


func _terrain_texture() -> Texture2D:
	var entry: Variant = terrain_config.get(terrain, {})
	if typeof(entry) != TYPE_DICTIONARY:
		return null
	var texture_path: String = String((entry as Dictionary).get("texture_path", ""))
	if texture_path.is_empty():
		return null
	if terrain_texture_cache.has(texture_path):
		return terrain_texture_cache[texture_path] as Texture2D
	var texture: Texture2D = load(texture_path) as Texture2D
	terrain_texture_cache[texture_path] = texture
	if texture == null:
		push_warning("EDITOR_HEX_TERRAIN_TEXTURE_FAILED terrain=%s path=%s" % [terrain, texture_path])
	return texture


func _draw_terrain_texture(points: PackedVector2Array, texture: Texture2D) -> void:
	# Map the complete terrain image into the hex polygon. draw_polygon clips
	# the image to the tile boundary without creating a TextureRect per tile.
	var min_x: float = INF
	var max_x: float = -INF
	var min_y: float = INF
	var max_y: float = -INF
	for point: Vector2 in points:
		min_x = minf(min_x, point.x)
		max_x = maxf(max_x, point.x)
		min_y = minf(min_y, point.y)
		max_y = maxf(max_y, point.y)

	var uv_points: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	var width: float = maxf(max_x - min_x, 0.001)
	var height: float = maxf(max_y - min_y, 0.001)
	for point: Vector2 in points:
		uv_points.append(Vector2((point.x - min_x) / width, (point.y - min_y) / height))
		colors.append(Color.WHITE)
	draw_polygon(points, colors, uv_points, texture)


func _terrain_color() -> Color:
	var entry: Variant = terrain_config.get(terrain, {})
	if typeof(entry) == TYPE_DICTIONARY:
		var terrain_data: Dictionary = entry as Dictionary
		if terrain_data.has("color"):
			return Color.html(String(terrain_data["color"]))
	return Color.MAGENTA
