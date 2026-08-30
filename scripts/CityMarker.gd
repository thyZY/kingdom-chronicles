extends Node2D
class_name CityMarker

const HUD_METRICS := preload("res://scripts/BattleHudMetrics.gd")

# ── 城市等级纹理（透明覆盖素材，不含底图） ─────────────────────────────────
const CITY_LEVEL_TEXTURES: Dictionary = {
	1: preload("res://assets/city/base/runtime/city_base_level_01_runtime.png"),
	2: preload("res://assets/city/base/runtime/city_base_level_02_runtime.png"),
	3: preload("res://assets/city/base/runtime/city_base_level_03_runtime.png"),
	4: preload("res://assets/city/base/runtime/city_base_level_04_runtime.png"),
	5: preload("res://assets/city/base/runtime/city_base_level_05_runtime.png"),
	6: preload("res://assets/city/base/runtime/city_base_level_06_runtime.png"),
}

# 城市PNG世界绘制尺寸（所有等级统一）
# 六边形内切圆直径约 sqrt(3)*hex_size = 1.732*36 ≈ 62.35
# 68.0 下有效主体约 68*0.9 ≈ 61.2px，接近内切圆
const CITY_ART_WORLD_SIZE := Vector2(68.0, 68.0)

var city_id: String = ""
var city_name: String = ""
var city_owner: String = "neutral"
var is_capital: bool = false
var q: int = 0
var r: int = 0
var city_level: int = 1
var marker_size: float = 22.0
var defense_hp: int = 0
var defense_max_hp: int = 1
var wall_hp: int = 0
var wall_max_hp: int = 0
var wall_level: int = 0
var wall_attackable: bool = false
var hud_stack_suppressed: bool = false

var _texture_warned: bool = false


func setup(city_data: Dictionary, world_position: Vector2) -> void:
	city_id = String(city_data.get("id", ""))
	city_name = String(city_data.get("name", city_id))
	q = int(city_data.get("q", 0))
	r = int(city_data.get("r", 0))
	city_owner = String(city_data.get("owner", "neutral"))
	is_capital = bool(city_data.get("is_capital", false))
	city_level = clampi(int(city_data.get("city_level", 1)), 1, 6)
	defense_max_hp = maxi(1, int(city_data.get("defense_max_hp", 1)))
	defense_hp = clampi(int(city_data.get("defense_hp", defense_max_hp)), 0, defense_max_hp)
	wall_level = _get_building_level(city_data, "wall")
	wall_max_hp = maxi(0, int(city_data.get("wall_max_hp", 0)))
	wall_hp = clampi(int(city_data.get("wall_hp", 0)), 0, wall_max_hp)
	position = world_position
	update_visual()


func _get_building_level(city_data: Dictionary, building_id: String) -> int:
	var buildings_value: Variant = city_data.get("buildings", {})
	if typeof(buildings_value) != TYPE_DICTIONARY:
		return 0
	var buildings: Dictionary = buildings_value as Dictionary
	return int(buildings.get(building_id, 0))


func set_city_owner(new_owner: String) -> void:
	city_owner = new_owner
	update_visual()


func set_defense_hp(current_hp: int, max_hp: int) -> void:
	defense_max_hp = maxi(1, max_hp)
	defense_hp = clampi(current_hp, 0, defense_max_hp)
	update_visual()


func set_wall_hp(current_hp: int, max_hp: int, level: int, can_attack: bool) -> void:
	wall_level = level
	wall_max_hp = maxi(0, max_hp)
	wall_hp = clampi(current_hp, 0, wall_max_hp)
	wall_attackable = can_attack
	update_visual()


func set_hud_stack_suppressed(value: bool) -> void:
	## When a screen-space unit proxy owns the city+garrison stack, keep the
	## city art here but suppress duplicate world-space HP rows.
	if hud_stack_suppressed == value:
		return
	hud_stack_suppressed = value
	update_visual()


func set_city_level(value: int) -> void:
	city_level = clampi(value, 1, 6)
	update_visual()


func update_visual() -> void:
	queue_redraw()


func _city_texture() -> Texture2D:
	var tex: Texture2D = CITY_LEVEL_TEXTURES.get(city_level, null)
	if tex == null:
		tex = CITY_LEVEL_TEXTURES.get(1, null)
		if not _texture_warned:
			push_warning("CityMarker: texture not found for level %d, fallback to level 1" % city_level)
			_texture_warned = true
	return tex


func _wall_bar_y_offset() -> float:
	return -marker_size - 30.0


func _defense_bar_y_offset() -> float:
	return -marker_size - 22.0


func _attack_button_y_offset() -> float:
	return -marker_size - 1.0


func get_wall_attack_button_global_position() -> Vector2:
	return global_position + Vector2(0.0, _attack_button_y_offset())


func get_wall_attack_button_radius() -> float:
	return 9.0


func get_wall_button_hitbox_rect() -> Rect2:
	var center: Vector2 = Vector2(0.0, _attack_button_y_offset())
	var r: float = get_wall_attack_button_radius() + 4.0
	return Rect2(center.x - r, center.y - r, r * 2.0, r * 2.0)


func _draw() -> void:
	# 第0层：城市主体PNG（所有等级统一世界尺寸，居中绘制）
	var tex: Texture2D = _city_texture()
	var texture_available: bool = tex != null

	if texture_available:
		var tex_rect := Rect2(
			-CITY_ART_WORLD_SIZE * 0.5,
			CITY_ART_WORLD_SIZE
		)
		draw_texture_rect(tex, tex_rect, false)
	else:
		# Fallback: 纹理缺失时绘制旧阵营色方块
		var color: Color = _owner_color()
		var outline_color: Color = Color(0.05, 0.05, 0.05)
		var corner_offset: float = marker_size * 0.72
		var corner_size: Vector2 = Vector2(8.0, 8.0)
		var corners: Array[Vector2] = [
			Vector2(-corner_offset, -corner_offset),
			Vector2(corner_offset, -corner_offset),
			Vector2(-corner_offset, corner_offset),
			Vector2(corner_offset, corner_offset)
		]
		for corner: Vector2 in corners:
			var rect: Rect2 = Rect2(corner - corner_size * 0.5, corner_size)
			draw_rect(rect.grow(1.2), outline_color, true)
			draw_rect(rect, color, true)

		_draw_corner_wall(Vector2(-corner_offset, -corner_offset), Vector2(1.0, 0.0), color, outline_color, 14.0, 4.0)
		_draw_corner_wall(Vector2(-corner_offset, -corner_offset), Vector2(0.0, 1.0), color, outline_color, 14.0, 4.0)
		_draw_corner_wall(Vector2(corner_offset, -corner_offset), Vector2(-1.0, 0.0), color, outline_color, 14.0, 4.0)
		_draw_corner_wall(Vector2(corner_offset, -corner_offset), Vector2(0.0, 1.0), color, outline_color, 14.0, 4.0)
		_draw_corner_wall(Vector2(-corner_offset, corner_offset), Vector2(1.0, 0.0), color, outline_color, 14.0, 4.0)
		_draw_corner_wall(Vector2(-corner_offset, corner_offset), Vector2(0.0, -1.0), color, outline_color, 14.0, 4.0)
		_draw_corner_wall(Vector2(corner_offset, corner_offset), Vector2(-1.0, 0.0), color, outline_color, 14.0, 4.0)
		_draw_corner_wall(Vector2(corner_offset, corner_offset), Vector2(0.0, -1.0), color, outline_color, 14.0, 4.0)

	# 第1层：首都标志（始终绘制）
	if is_capital:
		draw_circle(Vector2(0.0, -marker_size * 0.78), 4.0, Color(1.0, 0.9, 0.2))

	# 第2层：城墙血条和攻城按钮（始终根据wall_level绘制）
	if wall_level > 0 and wall_max_hp > 0:
		if not hud_stack_suppressed:
			_draw_wall_bar()
		if wall_attackable:
			_draw_wall_attack_button()

	# 第3层：城防血条（始终绘制）
	if not hud_stack_suppressed:
		_draw_defense_bar()


func _draw_corner_wall(start: Vector2, direction: Vector2, color: Color, outline_color: Color, length: float, width: float) -> void:
	var end: Vector2 = start + direction * length
	draw_line(start, end, outline_color, width + 2.0, true)
	draw_line(start, end, color, width, true)


func _owner_color() -> Color:
	if city_owner == "kingdom":
		return Color(0.12, 0.35, 0.95)
	if city_owner == "clan":
		return Color(0.86, 0.13, 0.12)
	return Color(0.55, 0.55, 0.55)


func _draw_wall_bar() -> void:
	if wall_max_hp <= 0:
		return

	var bar_width: float = HUD_METRICS.CITY_WORLD_BAR_WIDTH
	var bar_height: float = HUD_METRICS.CITY_WORLD_BAR_HEIGHT
	var bar_position: Vector2 = Vector2(-bar_width * 0.5, _wall_bar_y_offset())
	var hp_ratio: float = clamp(float(wall_hp) / float(wall_max_hp), 0.0, 1.0)

	# Background (dark blue/grey)
	var bg_color: Color = Color(0.1, 0.15, 0.25, 0.95)
	draw_rect(Rect2(bar_position, Vector2(bar_width, bar_height)), bg_color, true)
	# Foreground (light blue)
	var fg_color: Color = Color(0.3, 0.65, 1.0, 0.95)
	draw_rect(
		Rect2(bar_position + Vector2(1.0, 1.0), Vector2((bar_width - 2.0) * hp_ratio, bar_height - 2.0)),
		fg_color,
		true
	)
	# Outline
	draw_rect(Rect2(bar_position, Vector2(bar_width, bar_height)), Color(0.02, 0.02, 0.02), false, HUD_METRICS.HUD_OUTLINE_WIDTH)


func _draw_wall_attack_button() -> void:
	var center: Vector2 = Vector2(0.0, _attack_button_y_offset())
	var radius: float = get_wall_attack_button_radius()
	# Red circle with border
	draw_circle(center, radius + 1.0, Color(0.02, 0.02, 0.02))
	draw_circle(center, radius, Color(0.85, 0.12, 0.12))
	# Inner circle
	var inner_radius: float = radius * 0.5
	draw_circle(center, inner_radius, Color(0.95, 0.3, 0.3))
	# Crosshair symbol
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var font_size: int = ThemeDB.fallback_font_size
		var text: String = "\u25ce"
		var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var text_pos: Vector2 = center - text_size * 0.5
		draw_string(font, text_pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 1.0, 1.0, 0.9))


func _draw_defense_bar() -> void:
	if defense_max_hp <= 0:
		return

	var bar_width: float = HUD_METRICS.DEFENSE_WORLD_BAR_WIDTH
	var bar_height: float = HUD_METRICS.DEFENSE_WORLD_BAR_HEIGHT
	var bar_position: Vector2 = Vector2(-bar_width * 0.5, _defense_bar_y_offset())
	var hp_ratio: float = clamp(float(defense_hp) / float(defense_max_hp), 0.0, 1.0)

	draw_rect(Rect2(bar_position, Vector2(bar_width, bar_height)), Color(0.32, 0.04, 0.035, 0.95), true)
	draw_rect(
		Rect2(bar_position + Vector2(1.0, 1.0), Vector2((bar_width - 2.0) * hp_ratio, bar_height - 2.0)),
		_defense_health_color(hp_ratio),
		true
	)
	draw_rect(Rect2(bar_position, Vector2(bar_width, bar_height)), Color(0.02, 0.02, 0.02), false, HUD_METRICS.HUD_OUTLINE_WIDTH)


func _defense_health_color(hp_ratio: float) -> Color:
	if hp_ratio > 0.5:
		return Color(0.12, 0.78, 0.25)
	if hp_ratio > 0.25:
		return Color(0.95, 0.7, 0.15)
	return Color(0.9, 0.15, 0.12)
