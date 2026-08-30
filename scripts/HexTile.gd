extends Area2D
class_name HexTile

const HexMathScript := preload("res://scripts/HexMath.gd")

# 地形视觉素材
const TERRAIN_TEX_PLAIN: Texture2D = preload("res://assets/terrains/plain/plain_01_runtime.png")
const TERRAIN_TEX_HILL: Texture2D = preload("res://assets/terrains/hill/hill_01_runtime.png")
const TERRAIN_TEX_FOREST: Texture2D = preload("res://assets/terrains/forest_plain/forest_plain_01_runtime.png")
const TERRAIN_TEX_FOREST_HILL: Texture2D = preload("res://assets/terrains/forest_hill/forest_hill_01_runtime.png")
const TERRAIN_TEX_RAINFOREST: Texture2D = preload("res://assets/terrains/rainforest_plain/rainforest_plain_01_runtime.png")
const TERRAIN_TEX_RAINFOREST_HILL: Texture2D = preload("res://assets/terrains/rainforest_hill/rainforest_hill_01_runtime.png")
const TERRAIN_TEX_MOUNTAIN: Texture2D = preload("res://assets/terrains/mountain/mountain_01_runtime.png")
const TERRAIN_TEX_HIGH_MOUNTAIN: Texture2D = preload("res://assets/terrains/high_mountain/high_mountain_01_runtime.png")
const TERRAIN_TEX_WATER: Texture2D = preload("res://assets/terrains/water/water_01_runtime.png")

# 各素材世界显示尺寸（等比缩放至逻辑六边格高度72px）
const TERRAIN_WORLD_SIZE_PLAIN := Vector2(82.454795, 82.454795)
const TERRAIN_WORLD_SIZE_HILL := Vector2(82.379562, 82.379562)
const TERRAIN_WORLD_SIZE_FOREST := Vector2(81.194245, 81.194245)
const TERRAIN_WORLD_SIZE_FOREST_HILL := Vector2(80.256000, 80.256000)
const TERRAIN_WORLD_SIZE_RAINFOREST := Vector2(80.975785, 80.975785)
const TERRAIN_WORLD_SIZE_RAINFOREST_HILL := Vector2(80.686327, 80.686327)
const TERRAIN_WORLD_SIZE_MOUNTAIN := Vector2(82.530165, 82.530165)
const TERRAIN_WORLD_SIZE_HIGH_MOUNTAIN := Vector2(82.377654, 82.377654)
const TERRAIN_WORLD_SIZE_WATER := Vector2(82.747475, 82.747475)

enum HighlightType {
	NONE,
	MOVE,
	ZOC,
	ATTACK,
}

@onready var polygon_2d: Polygon2D = $Polygon2D
@onready var collision_polygon_2d: CollisionPolygon2D = $CollisionPolygon2D

var q: int = 0
var r: int = 0
var terrain: String = "plain"
var visual_terrain: String = ""
var has_road: bool = false
var road_neighbor_directions: Array[Vector2i] = []
var terrain_config: Dictionary = {}
var hex_size: float = 36.0
var highlight_type: int = HighlightType.NONE

# 战略模式：隐藏普通地块边框，由 MapBorderOverlay 绘制行省/阵营边界
static var strategic_border_hidden: bool = false

# 轻量地形纹理开关
static var draw_terrain_textures: bool = false

static var _terrain_texture_cache: Dictionary = {}

# 水体地形通用世界尺寸
const TERRAIN_WORLD_SIZE_WATER_BODY: Vector2 = Vector2(82.747475, 82.747475)


func _ready() -> void:
	_apply_visuals()


func setup(tile_q: int, tile_r: int, tile_terrain: String, tile_has_road: bool, config: Dictionary, size: float) -> void:
	q = tile_q
	r = tile_r
	terrain = tile_terrain
	has_road = tile_has_road
	terrain_config = config
	hex_size = size

	if is_node_ready():
		_apply_visuals()


func set_visual_terrain(vt: String) -> void:
	visual_terrain = vt
	queue_redraw()


func set_road_data(enabled: bool, directions: Array[Vector2i]) -> void:
	has_road = enabled
	road_neighbor_directions = directions
	queue_redraw()


func set_road_neighbor_directions(directions: Array[Vector2i]) -> void:
	set_road_data(has_road, directions)


func _apply_visuals() -> void:
	var points: PackedVector2Array = HexMathScript.polygon_points(hex_size)
	polygon_2d.polygon = points
	polygon_2d.visible = false
	collision_polygon_2d.polygon = points
	queue_redraw()


func _terrain_color() -> Color:
	var active_terrain: String = visual_terrain if visual_terrain != "" else terrain
	var entry: Variant = terrain_config.get(active_terrain, {})
	if typeof(entry) == TYPE_DICTIONARY and entry.has("color"):
		return Color.html(String(entry["color"]))
	return Color.MAGENTA


func _draw() -> void:
	var points: PackedVector2Array = HexMathScript.polygon_points(hex_size)

	# 1. 地形底色（始终绘制，防止纹理透明区域露出空白）
	draw_colored_polygon(points, _terrain_color())

	# 2. 正式地形视觉素材
	var terrain_info: Dictionary = _get_terrain_art_info()
	var terrain_art_drawn := false
	if terrain_info.get("valid", false):
		_draw_terrain_art(terrain_info["texture"], terrain_info["world_size"])
		terrain_art_drawn = true

	# 3. 程序纹理（仅当未绘制正式视觉素材时）
	if not terrain_art_drawn and draw_terrain_textures:
		_draw_terrain_texture(points)

	var closed_points: PackedVector2Array = PackedVector2Array(points)
	closed_points.append(points[0])

	# 4. 高亮填充
	if highlight_type != HighlightType.NONE:
		if highlight_type == HighlightType.ATTACK:
			draw_colored_polygon(points, Color(1.0, 0.05, 0.05, 0.45))
		elif highlight_type == HighlightType.ZOC:
			draw_colored_polygon(points, Color(1.0, 0.48, 0.08, 0.42))
		else:
			draw_colored_polygon(points, Color(0.2, 0.6, 1.0, 0.38))

	# 边框：战略模式隐藏普通边框，高亮时始终显示
	var draw_border: bool = not strategic_border_hidden or highlight_type != HighlightType.NONE
	var border_color: Color = Color(0.12, 0.12, 0.12)
	var border_width: float = 1.5
	if highlight_type != HighlightType.NONE:
		if highlight_type == HighlightType.ATTACK:
			border_color = Color(1.0, 0.0, 0.0)
		elif highlight_type == HighlightType.ZOC:
			border_color = Color(1.0, 0.36, 0.0)
		else:
			border_color = Color(0.05, 0.32, 0.95)
		border_width = 3.0
	if draw_border:
		draw_polyline(closed_points, border_color, border_width, true)

func _get_terrain_art_info() -> Dictionary:
	"""Return {valid, texture, world_size} for the current tile's terrain."""
	var active_terrain: String = visual_terrain if visual_terrain != "" else terrain
	match active_terrain:
		"plain":
			if is_instance_valid(TERRAIN_TEX_PLAIN):
				return {"valid": true, "texture": TERRAIN_TEX_PLAIN, "world_size": TERRAIN_WORLD_SIZE_PLAIN}
		"hill":
			if is_instance_valid(TERRAIN_TEX_HILL):
				return {"valid": true, "texture": TERRAIN_TEX_HILL, "world_size": TERRAIN_WORLD_SIZE_HILL}
		"forest":
			if is_instance_valid(TERRAIN_TEX_FOREST):
				return {"valid": true, "texture": TERRAIN_TEX_FOREST, "world_size": TERRAIN_WORLD_SIZE_FOREST}
		"forest_hill":
			if is_instance_valid(TERRAIN_TEX_FOREST_HILL):
				return {"valid": true, "texture": TERRAIN_TEX_FOREST_HILL, "world_size": TERRAIN_WORLD_SIZE_FOREST_HILL}
		"rainforest":
			if is_instance_valid(TERRAIN_TEX_RAINFOREST):
				return {"valid": true, "texture": TERRAIN_TEX_RAINFOREST, "world_size": TERRAIN_WORLD_SIZE_RAINFOREST}
		"rainforest_hill":
			if is_instance_valid(TERRAIN_TEX_RAINFOREST_HILL):
				return {"valid": true, "texture": TERRAIN_TEX_RAINFOREST_HILL, "world_size": TERRAIN_WORLD_SIZE_RAINFOREST_HILL}
		"mountain":
			if is_instance_valid(TERRAIN_TEX_MOUNTAIN):
				return {"valid": true, "texture": TERRAIN_TEX_MOUNTAIN, "world_size": TERRAIN_WORLD_SIZE_MOUNTAIN}
		"high_mountain":
			if is_instance_valid(TERRAIN_TEX_HIGH_MOUNTAIN):
				return {"valid": true, "texture": TERRAIN_TEX_HIGH_MOUNTAIN, "world_size": TERRAIN_WORLD_SIZE_HIGH_MOUNTAIN}
		"water":
			if is_instance_valid(TERRAIN_TEX_WATER):
				return {"valid": true, "texture": TERRAIN_TEX_WATER, "world_size": TERRAIN_WORLD_SIZE_WATER}

	# 从 terrain_config 读取 texture_path 的动态地形
	var tex: Texture2D = _terrain_texture_from_config(active_terrain)
	if tex != null:
		return {"valid": true, "texture": tex, "world_size": TERRAIN_WORLD_SIZE_WATER_BODY}
	return {"valid": false}


func _terrain_texture_from_config(terrain_id: String) -> Texture2D:
	var entry: Variant = terrain_config.get(terrain_id, {})
	if typeof(entry) != TYPE_DICTIONARY:
		return null
	var tex_path: String = String((entry as Dictionary).get("texture_path", ""))
	if tex_path.is_empty():
		return null
	if _terrain_texture_cache.has(tex_path):
		return _terrain_texture_cache[tex_path] as Texture2D
	var tex: Texture2D = load(tex_path) as Texture2D
	_terrain_texture_cache[tex_path] = tex
	if tex == null:
		push_warning("HEX_TILE_TERRAIN_TEXTURE_FAILED terrain=%s path=%s" % [terrain_id, tex_path])
	return tex


func _draw_terrain_art(texture: Texture2D, world_size: Vector2) -> void:
	"""Draw the pre-made terrain art PNG centered on this hex tile."""
	var tex_rect := Rect2(
		-world_size * 0.5,
		world_size
	)
	draw_texture_rect(texture, tex_rect, false)


func _draw_terrain_texture(points: PackedVector2Array) -> void:
	# 使用 q/r 作为固定种子，保证每次绘制一致
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash(q) * 7919 + hash(r) * 6271

	# 从六边形包围盒计算范围
	var min_x: float = INF
	var max_x: float = -INF
	var min_y: float = INF
	var max_y: float = -INF
	for p: Vector2 in points:
		if p.x < min_x: min_x = p.x
		if p.x > max_x: max_x = p.x
		if p.y < min_y: min_y = p.y
		if p.y > max_y: max_y = p.y
	var w: float = max_x - min_x
	var h: float = max_y - min_y

	var active_terrain: String = visual_terrain if visual_terrain != "" else terrain
	match active_terrain:
		"plain":
			# 平原已有视觉素材（_draw_terrain_art），此处仅当 draw_terrain_textures 手动启用时补充
			# 保留原有程序点作为回退
			for i in range(6):
				var px: float = min_x + rng.randf_range(0.0, w)
				var py: float = min_y + rng.randf_range(0.0, h)
				draw_circle(Vector2(px, py), 1.0, Color(0.3, 0.6, 0.2, 0.25))

		"forest":
			# 深绿簇（短线）
			for i in range(8):
				var px: float = min_x + rng.randf_range(0.0, w)
				var py: float = min_y + rng.randf_range(0.0, h)
				var dx: float = rng.randf_range(-2.0, 2.0)
				draw_line(Vector2(px, py), Vector2(px + dx, py + 2.0), Color(0.1, 0.3, 0.1, 0.35), 1.5)

		"rainforest":
			# 更密深绿簇
			for i in range(12):
				var px: float = min_x + rng.randf_range(0.0, w)
				var py: float = min_y + rng.randf_range(0.0, h)
				var dx: float = rng.randf_range(-2.5, 2.5)
				draw_line(Vector2(px, py), Vector2(px + dx, py + 3.0), Color(0.05, 0.2, 0.1, 0.40), 1.5)

		"sand":
			# 细沙点
			for i in range(5):
				var px: float = min_x + rng.randf_range(0.0, w)
				var py: float = min_y + rng.randf_range(0.0, h)
				draw_circle(Vector2(px, py), 0.8, Color(0.6, 0.5, 0.3, 0.20))

		"water":
			# 水平波纹短线
			for i in range(4):
				var py: float = min_y + rng.randf_range(h * 0.1, h * 0.9)
				var x0: float = min_x + rng.randf_range(w * 0.1, w * 0.9)
				var x1: float = x0 + rng.randf_range(4.0, 8.0)
				draw_line(Vector2(x0, py), Vector2(x1, py), Color(0.6, 0.7, 0.9, 0.15), 1.0)

		"hill", "forest_hill":
			# 短折线岩脊
			for i in range(4):
				var px: float = min_x + rng.randf_range(0.0, w)
				var py: float = min_y + rng.randf_range(0.0, h)
				var dx: float = rng.randf_range(3.0, 6.0)
				var dy: float = rng.randf_range(-2.0, 2.0)
				draw_line(Vector2(px, py), Vector2(px + dx, py + dy), Color(0.3, 0.25, 0.2, 0.25), 1.2)

		"mountain", "high_mountain":
			# 较粗岩脊
			for i in range(3):
				var px: float = min_x + rng.randf_range(0.0, w)
				var py: float = min_y + rng.randf_range(0.0, h)
				draw_line(Vector2(px, py), Vector2(px + 5.0, py - 3.0), Color(0.25, 0.22, 0.2, 0.30), 1.5)

		"oasis":
			# 深绿点
			for i in range(4):
				var px: float = min_x + rng.randf_range(0.0, w)
				var py: float = min_y + rng.randf_range(0.0, h)
				draw_circle(Vector2(px, py), 1.5, Color(0.1, 0.4, 0.2, 0.30))

		"rainforest_hill":
			# 密簇 + 短折线
			for i in range(6):
				var px: float = min_x + rng.randf_range(0.0, w)
				var py: float = min_y + rng.randf_range(0.0, h)
				var dx: float = rng.randf_range(-2.0, 2.0)
				draw_line(Vector2(px, py), Vector2(px + dx, py + 3.0), Color(0.05, 0.2, 0.1, 0.35), 1.5)
			for i in range(2):
				var px: float = min_x + rng.randf_range(0.0, w)
				var py: float = min_y + rng.randf_range(0.0, h)
				draw_line(Vector2(px, py), Vector2(px + 4.0, py - 2.0), Color(0.3, 0.25, 0.2, 0.20), 1.2)



func set_move_highlighted(value: bool) -> void:
	if value:
		highlight_type = HighlightType.MOVE
	else:
		highlight_type = HighlightType.NONE
	queue_redraw()


func set_move_highlight_type(is_zoc: bool) -> void:
	if is_zoc:
		highlight_type = HighlightType.ZOC
	else:
		highlight_type = HighlightType.MOVE
	queue_redraw()


func set_attack_highlighted(value: bool) -> void:
	if value:
		highlight_type = HighlightType.ATTACK
	else:
		highlight_type = HighlightType.NONE
	queue_redraw()


func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if _is_pointer_over_blocking_ui():
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		print("Hex clicked q=%d r=%d terrain=%s road=%s" % [q, r, terrain, str(has_road)])
		get_viewport().set_input_as_handled()


func _is_pointer_over_blocking_ui() -> bool:
	var hovered_control: Control = get_viewport().gui_get_hovered_control()
	if hovered_control != null:
		return true

	var mouse_position: Vector2 = get_viewport().get_mouse_position()
	for node: Node in get_tree().get_nodes_in_group("ui_blocks_map"):
		var control: Control = node as Control
		if control == null or not control.visible:
			continue
		if control.get_global_rect().has_point(mouse_position):
			return true
	return false
