class_name ProvinceBuildingMarkerLayer
extends Node2D

# ── 常量 ──────────────────────────────────────────────────────────────────────
const HexMathScript := preload("res://scripts/HexMath.gd")
const HUD_METRICS := preload("res://scripts/BattleHudMetrics.gd")

# 建筑贴图尺寸基准（运行时 384×384，master 1254×1254）
const BUILDING_TEXTURE_SIZE: float = 384.0
const BUILDING_MARKER_SIZE_RATIO: float = 0.70
const DEFENSE_ATTACK_FRAME_COUNT: int = 8
const DEFENSE_ATTACK_DURATION: float = 0.8
const DEFENSE_BUILDING_TYPES: Array[String] = ["wooden_fort", "bastion"]

# ── 建筑 ID 与素材 ID 映射 ──────────────────────────────────────────────────
const BUILDING_ASSET_IDS := {
	"province_marketplace": "provincial_market",
	"market": "provincial_market",
	"farm": "provincial_farm",
	"pasture": "provincial_pasture",
	"iron_mine": "provincial_iron_mine",
	"academy": "provincial_academy",
	"crystal_mine": "provincial_crystal_mine",
	"saltpeter_mine": "provincial_saltpeter_mine",
	"barracks": "provincial_barracks",
	"province_stable": "provincial_stable",
	"workshop": "provincial_workshop",
	"township": "provincial_township",
	"wooden_fort": "provincial_wooden_fort",
	"bastion": "provincial_bastion",
}

const DIRECT_MASTER_ASSET_IDS := {
	"provincial_barracks": true,
	"provincial_stable": true,
	"provincial_workshop": true,
}

# ── 建筑精灵节点追踪 ──────────────────────────────────────────────────────────
var _building_sprites: Dictionary = {}  # tile_key -> Sprite2D or AnimatedSprite2D
var _sprite_available_tile_keys: Dictionary = {}  # tile_key -> true (successfully created)
var _pending_defense_attack_tiles: Dictionary = {}

# 市集摊位占位图标尺寸（相对于 hex_size 的比例）
const MARKET_STALL_WIDTH_RATIO: float = 0.35
const MARKET_STALL_HEIGHT_RATIO: float = 0.30
const MARKET_ROOF_HEIGHT_RATIO: float = 0.15

# ── 颜色 ──────────────────────────────────────────────────────────────────────
const MARKET_COLOR: Color = Color(0.9, 0.7, 0.2, 1.0)       # 金色
const MARKET_ROOF_COLOR: Color = Color(0.8, 0.4, 0.1, 1.0)   # 棕色屋顶
const MARKET_OUTLINE_COLOR: Color = Color(0.3, 0.2, 0.05, 1.0)
const UNKNOWN_COLOR: Color = Color(0.6, 0.6, 0.6, 1.0)

# ── 状态 ──────────────────────────────────────────────────────────────────────
var hex_size: float = 36.0
var tile_centers: Dictionary = {}
var buildings_by_tile: Dictionary = {}
var selected_defense_tile_key: String = ""
var hovered_tile_key: String = ""
var selected_defense_can_attack: bool = false
var attack_ready_defense_tile_keys: Dictionary = {}
var current_turn: int = 0


func setup(p_hex_size: float, p_tile_centers: Dictionary) -> void:
	hex_size = p_hex_size
	tile_centers = p_tile_centers


func refresh_buildings(p_buildings: Dictionary, p_current_turn: int = 0) -> void:
	buildings_by_tile = p_buildings
	current_turn = p_current_turn
	_refresh_building_sprites()
	queue_redraw()


func set_defense_selection(tile_key: String, can_attack: bool) -> void:
	selected_defense_tile_key = tile_key
	selected_defense_can_attack = can_attack
	queue_redraw()


func set_attack_ready_defense_tiles(tile_keys: Dictionary) -> void:
	attack_ready_defense_tile_keys = tile_keys.duplicate()
	queue_redraw()


func set_hovered_tile(tile_key: String) -> void:
	if hovered_tile_key == tile_key:
		return
	hovered_tile_key = tile_key
	queue_redraw()


func get_defense_attack_button_hitbox(tile_key: String) -> Rect2:
	var center: Vector2 = tile_centers.get(tile_key, Vector2.ZERO)
	var button_center: Vector2 = center + Vector2(0.0, -hex_size * 0.62)
	return Rect2(button_center - Vector2(10.0, 10.0), Vector2(20.0, 20.0))


func play_defense_attack(tile_key: String) -> void:
	if not buildings_by_tile.has(tile_key):
		return
	_pending_defense_attack_tiles[tile_key] = true
	call_deferred("_play_pending_defense_attack", tile_key)


func _play_pending_defense_attack(tile_key: String) -> void:
	_pending_defense_attack_tiles.erase(tile_key)
	var sprite_value: Variant = _building_sprites.get(tile_key, null)
	if not (sprite_value is AnimatedSprite2D):
		return
	var sprite: AnimatedSprite2D = sprite_value as AnimatedSprite2D
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation("attack"):
		return
	if sprite.sprite_frames.get_frame_count("attack") != DEFENSE_ATTACK_FRAME_COUNT:
		return
	sprite.play("attack")


func _refresh_building_sprites() -> void:
	# 清理旧精灵
	for key: String in _building_sprites.keys():
		var node: Node = _building_sprites[key] as Node
		if is_instance_valid(node):
			node.queue_free()
	_building_sprites.clear()
	_sprite_available_tile_keys.clear()
	for pending_key: String in _pending_defense_attack_tiles.keys():
		if not buildings_by_tile.has(pending_key):
			_pending_defense_attack_tiles.erase(pending_key)

	# 为所有行省建筑创建精灵
	for key: String in buildings_by_tile.keys():
		if not tile_centers.has(key):
			continue
		var building_data: Variant = buildings_by_tile.get(key, {})
		if typeof(building_data) != TYPE_DICTIONARY:
			continue
		var bdata: Dictionary = building_data as Dictionary
		var created: bool = _create_building_sprite(key, bdata)
		if created:
			_sprite_available_tile_keys[key] = true


func _draw() -> void:
	if buildings_by_tile.is_empty():
		return

	for key: String in buildings_by_tile.keys():
		if not tile_centers.has(key):
			continue
		var center: Vector2 = tile_centers[key] as Vector2
		var building_data: Variant = buildings_by_tile.get(key, {})
		if typeof(building_data) != TYPE_DICTIONARY:
			continue
		var bdata: Dictionary = building_data as Dictionary
		_draw_building_marker(key, center, bdata)


# ── 被掠夺样式 ──────────────────────────────────────────────────────────────
const PILLAGED_DIM_FACTOR: float = 0.45
const PILLAGED_CROSS_COLOR: Color = Color(1.0, 0.2, 0.1, 0.9)
const PILLAGED_CROSS_WIDTH: float = 2.5


# ── 行省建筑单字占位符 ──────────────────────────────────────────────────
const PROVINCE_BUILDING_CHARS := {
	"province_marketplace": "市",
	"farm": "\u7530",
	"pasture": "\u7267",
	"iron_mine": "\u94c1",
	"academy": "\u5b66",
	"crystal_mine": "\u9b54",
	"saltpeter_mine": "\u785d",
	"barracks": "\u8425",
	"province_stable": "\u53a9",
	"workshop": "\u574a",
	"wooden_fort": "\u6728",
	"bastion": "\u68f1",
	"township": "\u4e61"
}

const PLACEHOLDER_FONT_SIZE: float = 11.0
const PLACEHOLDER_COLOR: Color = Color(0.85, 0.85, 0.82, 0.9)
const PLACEHOLDER_PILLAGED_COLOR: Color = Color(1.0, 0.3, 0.2, 0.9)


func _draw_building_marker(tile_key: String, center: Vector2, building_data: Dictionary) -> void:
	var building_type: String = str(building_data.get("building_type", ""))
	var pillaged: bool = bool(building_data.get("pillaged", false))
	if _is_hidden_bastion_construction(building_data):
		if not _sprite_available_tile_keys.has(tile_key):
			_draw_bastion_construction_marker(center)
		_draw_defense_building_marker(tile_key, center, building_data, false)
		return

	if BUILDING_ASSET_IDS.has(building_type):
		if _sprite_available_tile_keys.has(tile_key):
			pass
		else:
			# 有映射但 sprite 创建失败（图片缺失），fallback 单字
			_draw_province_building_placeholder(center, building_type, pillaged)
		if building_type in ["wooden_fort", "bastion"]:
			_draw_defense_building_marker(tile_key, center, building_data, false)
		elif building_type == "township":
			_draw_township_marker(center, building_data)
	elif building_type in ["wooden_fort", "bastion"]:
		_draw_defense_building_marker(tile_key, center, building_data, true)
	else:
		# 未知建筑类型：绘制通用占位标记
		_draw_unknown_marker(center)


func _draw_township_marker(center: Vector2, building_data: Dictionary) -> void:
	var hp: int = int(building_data.get("hp", 0))
	var max_hp: int = maxi(1, int(building_data.get("max_hp", 80)))
	var bar_rect := Rect2(center + Vector2(-HUD_METRICS.DEFENSE_WORLD_BAR_WIDTH * 0.5, hex_size * 0.30), Vector2(HUD_METRICS.DEFENSE_WORLD_BAR_WIDTH, HUD_METRICS.DEFENSE_WORLD_BAR_HEIGHT))
	var ratio: float = clampf(float(hp) / float(max_hp), 0.0, 1.0)
	HUD_METRICS.draw_hp_bar(self, bar_rect, ratio, Color(0.30, 0.72, 0.34, 1.0))
	if bool(building_data.get("occupied", false)):
		draw_circle(center + Vector2(hex_size * 0.25, -hex_size * 0.25), 5.0, Color(0.80, 0.15, 0.12, 0.95))


# ── 通用图片路径与精灵创建 ──────────────────────────────────────────────


func _building_state_name(pillaged: bool) -> String:
	return "plundered" if pillaged else "idle"


func _building_texture_path(asset_id: String, pillaged: bool) -> String:
	var state: String = _building_state_name(pillaged)
	return "res://assets/buildings/%s/runtime/%s_%s_00_runtime.png" % [asset_id, asset_id, state]


func _building_master_texture_path(asset_id: String, pillaged: bool) -> String:
	var state: String = _building_state_name(pillaged)
	if DIRECT_MASTER_ASSET_IDS.has(asset_id):
		return "res://assets/buildings/%s/%s_%s_00_master.png" % [asset_id, asset_id, state]
	return "res://assets/buildings/%s/master/%s_%s_00_master.png" % [asset_id, asset_id, state]


func _create_building_sprite(tile_key: String, building_data: Dictionary) -> bool:
	var building_type: String = str(building_data.get("building_type", ""))
	if not BUILDING_ASSET_IDS.has(building_type):
		return false
	if building_type in DEFENSE_BUILDING_TYPES:
		return _create_defense_building_sprite(tile_key, building_data)

	var asset_id: String = BUILDING_ASSET_IDS[building_type]
	var pillaged: bool = bool(building_data.get("pillaged", false))

	# 优先加载 runtime 图片
	var tex_path: String = _building_texture_path(asset_id, pillaged)
	var texture: Texture2D = load(tex_path) as Texture2D if ResourceLoader.exists(tex_path) else null
	var loaded_from_runtime: bool = texture != null

	# runtime 缺失则 fallback 到 master
	if texture == null:
		tex_path = _building_master_texture_path(asset_id, pillaged)
		texture = load(tex_path) as Texture2D if ResourceLoader.exists(tex_path) else null

	# 全部缺失
	if texture == null:
		push_warning("PROVINCE_BUILDING_MARKER_TEXTURE_MISSING building_type=%s asset_id=%s pillaged=%s runtime_path=%s master_path=%s" % [
			building_type, asset_id, str(pillaged),
			_building_texture_path(asset_id, pillaged),
			_building_master_texture_path(asset_id, pillaged)
		])
		return false

	# 计算动态缩放（兼容 384 runtime 和 1254 master）
	var tex_size: float = maxf(texture.get_size().x, texture.get_size().y)
	var target_size: float = hex_size * 2.0 * BUILDING_MARKER_SIZE_RATIO
	var scale_val: float = target_size / tex_size

	var center: Vector2 = tile_centers.get(tile_key, Vector2.ZERO)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = true
	sprite.position = center
	sprite.scale = Vector2(scale_val, scale_val)
	sprite.z_index = 0
	if building_type == "township" and bool(building_data.get("occupied", false)):
		sprite.modulate = Color(0.70, 0.48, 0.48, 0.92)

	add_child(sprite)
	_building_sprites[tile_key] = sprite

	print("PROVINCE_BUILDING_MARKER_SPRITE_CREATED building_type=%s asset_id=%s pillaged=%s tile=%s using_runtime=%s using_master=%s using_placeholder=false" % [
		building_type, asset_id, str(pillaged), tile_key,
		str(loaded_from_runtime), str(not loaded_from_runtime)
	])
	return true


func _defense_damage_state(hp: int, max_hp: int) -> String:
	if hp <= 0 or max_hp <= 0:
		return "destroyed"
	var ratio: float = float(hp) / float(max_hp)
	if ratio >= 0.90:
		return "idle"
	if ratio >= 0.60:
		return "damaged_light"
	if ratio >= 0.30:
		return "damaged_medium"
	return "damaged_heavy"


func _building_texture_path_for_state(asset_id: String, state: String, frame: int, runtime: bool) -> String:
	var frame_name: String = "%02d" % frame
	var size_name: String = "runtime" if runtime else "master"
	return "res://assets/buildings/%s/%s/%s_%s_%s_%s.png" % [
		asset_id, size_name, asset_id, state, frame_name, size_name
	]


func _load_building_state_texture(asset_id: String, state: String, frame: int) -> Texture2D:
	var runtime_path: String = _building_texture_path_for_state(asset_id, state, frame, true)
	if ResourceLoader.exists(runtime_path):
		return load(runtime_path) as Texture2D
	var master_path: String = _building_texture_path_for_state(asset_id, state, frame, false)
	if ResourceLoader.exists(master_path):
		return load(master_path) as Texture2D
	return null


func _create_defense_building_sprite(tile_key: String, building_data: Dictionary) -> bool:
	var building_type: String = String(building_data.get("building_type", ""))
	if _is_hidden_bastion_construction(building_data):
		return _create_bastion_construction_sprite(tile_key)
	var asset_id: String = String(BUILDING_ASSET_IDS.get(building_type, ""))
	var hp: int = int(building_data.get("hp", 0))
	var max_hp: int = int(building_data.get("max_hp", 0))
	var state: String = _defense_damage_state(hp, max_hp)
	if state == "destroyed":
		return false
	var state_texture: Texture2D = _load_building_state_texture(asset_id, state, 0)
	if state_texture == null and state != "idle":
		state_texture = _load_building_state_texture(asset_id, "idle", 0)
	if state_texture == null:
		return false

	var frames := SpriteFrames.new()
	frames.add_animation("idle")
	frames.set_animation_loop("idle", false)
	frames.add_frame("idle", state_texture)
	frames.add_animation("attack")
	frames.set_animation_loop("attack", false)
	frames.set_animation_speed("attack", float(DEFENSE_ATTACK_FRAME_COUNT) / DEFENSE_ATTACK_DURATION)
	for frame_index: int in range(DEFENSE_ATTACK_FRAME_COUNT):
		var attack_texture: Texture2D = _load_building_state_texture(asset_id, "attack", frame_index)
		if attack_texture != null:
			frames.add_frame("attack", attack_texture)
	if frames.get_frame_count("attack") != DEFENSE_ATTACK_FRAME_COUNT:
		frames.remove_animation("attack")

	var texture_size: float = maxf(state_texture.get_size().x, state_texture.get_size().y)
	var target_size: float = hex_size * 2.0 * BUILDING_MARKER_SIZE_RATIO
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.animation = "idle"
	sprite.frame = 0
	sprite.centered = true
	sprite.position = tile_centers.get(tile_key, Vector2.ZERO)
	sprite.scale = Vector2.ONE * (target_size / texture_size)
	sprite.z_index = 0
	sprite.animation_finished.connect(_on_defense_attack_animation_finished.bind(tile_key))
	add_child(sprite)
	_building_sprites[tile_key] = sprite
	print("PROVINCE_DEFENSE_MARKER_READY type=%s tile=%s state=%s attack_frames=%d" % [
		building_type, tile_key, state,
		frames.get_frame_count("attack") if frames.has_animation("attack") else 0
	])
	return true


func _create_bastion_construction_sprite(tile_key: String) -> bool:
	var asset_id: String = String(BUILDING_ASSET_IDS.get("bastion", ""))
	var texture: Texture2D = _load_building_state_texture(asset_id, "construction", 0)
	if texture == null:
		return false
	var texture_size: float = maxf(texture.get_size().x, texture.get_size().y)
	var target_size: float = hex_size * 2.0 * BUILDING_MARKER_SIZE_RATIO
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = true
	sprite.position = tile_centers.get(tile_key, Vector2.ZERO)
	sprite.scale = Vector2.ONE * (target_size / texture_size)
	sprite.z_index = 0
	add_child(sprite)
	_building_sprites[tile_key] = sprite
	return true


func _is_hidden_bastion_construction(building_data: Dictionary) -> bool:
	return String(building_data.get("building_type", "")) == "bastion" and current_turn < int(building_data.get("visible_turn", 0))


func _draw_bastion_construction_marker(center: Vector2) -> void:
	var radius: float = hex_size * 0.24
	draw_circle(center, radius, Color(0.18, 0.20, 0.22, 0.88))
	draw_arc(center, radius, 0.0, TAU, 20, Color(0.86, 0.68, 0.26, 0.95), 2.0)
	draw_string(_placeholder_font(), center + Vector2(-5.0, 4.0), "\u5efa", HORIZONTAL_ALIGNMENT_LEFT, -1.0, PLACEHOLDER_FONT_SIZE, Color(0.95, 0.85, 0.50, 1.0))


func _on_defense_attack_animation_finished(tile_key: String) -> void:
	var sprite_value: Variant = _building_sprites.get(tile_key, null)
	if not (sprite_value is AnimatedSprite2D):
		return
	var sprite: AnimatedSprite2D = sprite_value as AnimatedSprite2D
	if sprite.animation == "attack":
		sprite.stop()
		sprite.animation = "idle"
		sprite.frame = 0


func _draw_province_building_placeholder(center: Vector2, building_type: String, pillaged: bool) -> void:
	var ch: String = PROVINCE_BUILDING_CHARS.get(building_type, "?")
	var color: Color = PLACEHOLDER_PILLAGED_COLOR if pillaged else PLACEHOLDER_COLOR
	draw_string(_placeholder_font(), center + Vector2(-5.0, 4.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, PLACEHOLDER_FONT_SIZE, color)


func _draw_defense_building_marker(tile_key: String, center: Vector2, building_data: Dictionary, draw_symbol: bool = true) -> void:
	var building_type: String = String(building_data.get("building_type", ""))
	var radius: float = hex_size * 0.27
	if draw_symbol:
		draw_circle(center, radius, Color(0.18, 0.20, 0.22, 0.92))
		draw_arc(center, radius, 0.0, TAU, 24, Color(0.82, 0.72, 0.42, 1.0), 2.0)
		_draw_province_building_placeholder(center, building_type, false)
	var hp: int = int(building_data.get("hp", 0))
	var max_hp: int = maxi(1, int(building_data.get("max_hp", 1)))
	if _is_hidden_bastion_construction(building_data) or tile_key == selected_defense_tile_key or tile_key == hovered_tile_key or hp < max_hp:
		var bar_rect := Rect2(center + Vector2(-HUD_METRICS.DEFENSE_WORLD_BAR_WIDTH * 0.5, radius + 3.0), Vector2(HUD_METRICS.DEFENSE_WORLD_BAR_WIDTH, HUD_METRICS.DEFENSE_WORLD_BAR_HEIGHT))
		var ratio: float = clampf(float(hp) / float(max_hp), 0.0, 1.0)
		HUD_METRICS.draw_hp_bar(self, bar_rect, ratio, Color(0.22, 0.66, 0.92, 1.0))
	if attack_ready_defense_tile_keys.has(tile_key):
		var button_center: Vector2 = center + Vector2(0.0, -hex_size * 0.62)
		draw_circle(button_center, 9.0, Color(0.72, 0.12, 0.10, 0.96))
		draw_line(button_center + Vector2(-4.0, 0.0), button_center + Vector2(4.0, 0.0), Color.WHITE, 1.5)
		draw_line(button_center + Vector2(0.0, -4.0), button_center + Vector2(0.0, 4.0), Color.WHITE, 1.5)


func _placeholder_font() -> Font:
	var theme: Theme = ThemeDB.get_default_theme()
	if theme != null and theme.has_font("font", "Label"):
		return theme.get_font("font", "Label")
	return ThemeDB.fallback_font


# ── 旧市集专用函数（保留兼容，不再调用） ──────────────────────────────

func _market_texture_path(pillaged: bool) -> String:
	var base: String = "res://assets/buildings/provincial_market/runtime/provincial_market_%s_00_runtime.png"
	if pillaged:
		return base % "plundered"
	return base % "idle"


func _market_master_texture_path(pillaged: bool) -> String:
	var base: String = "res://assets/buildings/provincial_market/master/provincial_market_%s_00_master.png"
	if pillaged:
		return base % "plundered"
	return base % "idle"


func _draw_market_marker(center: Vector2, pillaged: bool = false) -> void:
	var stall_w: float = hex_size * MARKET_STALL_WIDTH_RATIO
	var stall_h: float = hex_size * MARKET_STALL_HEIGHT_RATIO
	var roof_h: float = hex_size * MARKET_ROOF_HEIGHT_RATIO
	var half_w: float = stall_w * 0.5

	# 颜色（被掠夺时变暗）
	var fill_color: Color = MARKET_COLOR
	var roof_color: Color = MARKET_ROOF_COLOR
	var outline_color: Color = MARKET_OUTLINE_COLOR
	if pillaged:
		fill_color = Color(
			MARKET_COLOR.r * PILLAGED_DIM_FACTOR,
			MARKET_COLOR.g * PILLAGED_DIM_FACTOR,
			MARKET_COLOR.b * PILLAGED_DIM_FACTOR,
			MARKET_COLOR.a
		)
		roof_color = Color(
			MARKET_ROOF_COLOR.r * PILLAGED_DIM_FACTOR,
			MARKET_ROOF_COLOR.g * PILLAGED_DIM_FACTOR,
			MARKET_ROOF_COLOR.b * PILLAGED_DIM_FACTOR,
			MARKET_ROOF_COLOR.a
		)
		outline_color = PILLAGED_CROSS_COLOR

	# 摊位主体（矩形）
	var stall_top: float = center.y - stall_h * 0.5
	var stall_rect := Rect2(
		center.x - half_w,
		stall_top,
		stall_w,
		stall_h
	)
	draw_rect(stall_rect, fill_color, true)
	draw_rect(stall_rect, outline_color, false, 1.0)

	# 屋顶（三角形）
	var roof_points: PackedVector2Array = PackedVector2Array([
		Vector2(center.x - half_w - 2.0, stall_top),
		Vector2(center.x, stall_top - roof_h),
		Vector2(center.x + half_w + 2.0, stall_top),
	])
	draw_colored_polygon(roof_points, roof_color)
	draw_polyline(roof_points, outline_color, 1.0, true)
	draw_line(
		Vector2(center.x - half_w - 2.0, stall_top),
		Vector2(center.x + half_w + 2.0, stall_top),
		outline_color, 1.0, true
	)

	# 被掠夺：红色斜叉
	if pillaged:
		var cross_size: float = min(stall_w, stall_h) * 0.4
		draw_line(
			center + Vector2(-cross_size, -cross_size * 0.3),
			center + Vector2(cross_size, cross_size * 0.3),
			PILLAGED_CROSS_COLOR, PILLAGED_CROSS_WIDTH, true
		)
		draw_line(
			center + Vector2(-cross_size, cross_size * 0.3),
			center + Vector2(cross_size, -cross_size * 0.3),
			PILLAGED_CROSS_COLOR, PILLAGED_CROSS_WIDTH, true
		)


func _draw_unknown_marker(center: Vector2) -> void:
	# 通用占位：灰色小菱形
	var s: float = hex_size * 0.15
	var points: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -s),
		center + Vector2(s, 0.0),
		center + Vector2(0.0, s),
		center + Vector2(-s, 0.0),
	])
	draw_colored_polygon(points, UNKNOWN_COLOR)
	draw_polyline(points, Color(0.3, 0.3, 0.3, 1.0), 1.0, true)
	draw_line(
		points[3], points[0],
		Color(0.3, 0.3, 0.3, 1.0), 1.0, true
	)
