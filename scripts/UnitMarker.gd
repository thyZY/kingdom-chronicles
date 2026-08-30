extends Area2D
class_name UnitMarker

signal clicked(unit: UnitMarker)
signal visual_state_changed(unit: UnitMarker)
signal unit_died(unit: UnitMarker)

@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var label: Label = $Label

# ── 单位图片动画素材 ─────────────────────────────────────────────────────
# 运行时图片 384×384，主体来源于 1254×1254 母版完整画布统一缩放到 384。
const ENGINEER_WORLD_HEIGHT: float = 68.0
const ENGINEER_FOOT_Y: float = 329.0      # 脚底在 384 纹理中的 Y 像素位置
const ENGINEER_VISUAL_OFFSET_Y: float = 18.0   # 整体视觉偏移（正=向下）
const ENGINEER_HEALTH_BAR_OFFSET_Y: float = 10.0  # 血条额外偏移

const UNIT_RUNTIME_TEXTURE_SIZE: float = 384.0
const UNIT_MOVE_CYCLE_DURATION: float = 0.46
const UNIT_ACTION_DURATION: float = 0.5

# V2.2 静态运行时接入开关。保持动画入口不变，但在静态资产生产完成前，
# 所有 V2.2 单位只显示统一静态纹理；战斗逻辑仍照常调用动作接口。
const STATIC_ONLY_VISUAL_MODE: bool = true
const V22_STATIC_RUNTIME_CONFIG_PATH := "res://data/unit_visual_runtime_v22.json"
const HUD_METRICS := preload("res://scripts/BattleHudMetrics.gd")
static var _v22_static_runtime_config: Dictionary = {}
static var _v22_static_runtime_config_loaded := false

const UNIT_ANIMATION_CONFIG := {
	"engineer": {
		"asset_id": "engineer",
		"world_height": 68.0,
		"foot_y": 329.0,
		"visual_offset_y": 18.0,
		"health_bar_offset_y": 10.0,
		"actions": {
			"idle": {"frames": ["00"], "loop": true, "duration": 1.0},
			"move": {"frames": ["00", "01", "02", "03"], "loop": true, "duration": UNIT_MOVE_CYCLE_DURATION},
			"defend": {"frames": ["00"], "loop": false, "duration": UNIT_ACTION_DURATION},
			"construct": {"frames": ["00"], "loop": false, "duration": UNIT_ACTION_DURATION},
		}
	},
	"kingdom_militia": {
		"asset_id": "conscript_militia",
		"world_height": 68.0,
		"foot_y": 347.0,
		"visual_offset_y": 18.0,
		"health_bar_offset_y": 10.0,
		"actions": {
			"idle": {"frames": ["00"], "loop": true, "duration": 1.0},
			"move": {"frames": ["00", "01", "02", "03", "04", "05", "06", "07"], "loop": true, "duration": UNIT_MOVE_CYCLE_DURATION},
			"attack": {"frames": ["00", "01", "02", "03", "04", "05", "06", "07"], "loop": false, "duration": UNIT_ACTION_DURATION},
			"defend": {"frames": ["00", "01", "02"], "loop": false, "duration": UNIT_ACTION_DURATION},
			"death": {"frames": ["00", "01", "02", "03"], "loop": false, "duration": UNIT_ACTION_DURATION},
		}
	},
	"novice_archer": {
		"asset_id": "novice_archer",
		"world_height": 68.0,
		"foot_y": 1133.0,
		"visual_offset_y": 18.0,
		"health_bar_offset_y": 10.0,
		"actions": {
			"idle": {"frames": ["00"], "loop": true, "duration": 1.0},
			"move": {"frames": ["00", "01", "02", "03", "04", "05", "06", "07"], "loop": true, "duration": UNIT_MOVE_CYCLE_DURATION},
			"attack": {"frames": ["00", "01", "02", "03", "04", "05", "06", "07"], "loop": false, "duration": UNIT_ACTION_DURATION},
			"defend": {"frames": ["00", "01", "02"], "loop": false, "duration": UNIT_ACTION_DURATION},
			"death": {"frames": ["00", "01", "02", "03"], "loop": false, "duration": UNIT_ACTION_DURATION},
		}
	},
	"provincial_cavalry": {
		"asset_id": "provincial_cavalry",
		"world_height": 68.0,
		"foot_y": 347.0,
		"visual_offset_y": 18.0,
		"health_bar_offset_y": 10.0,
		"actions": {
			"idle": {"frames": ["00"], "loop": true, "duration": 1.0},
			"move": {"frames": ["00", "01", "02", "03", "04", "05", "06", "07"], "loop": true, "duration": UNIT_MOVE_CYCLE_DURATION},
			"attack": {"frames": ["00", "01", "02", "03", "04", "05", "06", "07"], "loop": false, "duration": UNIT_ACTION_DURATION},
			"defend": {"frames": ["00", "01", "02", "03"], "loop": false, "duration": UNIT_ACTION_DURATION},
			"death": {"frames": ["00", "01", "02", "03", "04", "05"], "loop": false, "duration": UNIT_ACTION_DURATION},
		}
	}
}

var unit_id: String = ""
var runtime_id: String = ""
var general_id: String = ""
var general_display_name: String = ""
var unit_name: String = ""
var faction: String = ""
var unit_class: String = ""
var faction_group: String = ""
var categories: Array = []
var tags: Array = []
var attack_profiles: Array = []
var abilities: Array = []
var attack_type: String = "physical"
var hp: int = 0
var max_hp: int = 0
var attack: int = 0
var move: int = 0
var physical_armor: float = 0.0
var magic_armor: float = 0.0
var on_kill_heal_percent: float = 0.0
var housing: int = 0
var housing_mode: String = "fixed"
var inherited_housing: int = 0
var minimum_city_level: int = 0
var producible: bool = false
var range_min: int = 1
var range_max: int = 1
var vision_radius: int = 2
var vision_terrain_modifiers: Dictionary = {}
var q: int = 0
var r: int = 0
var marker_radius: float = 18.0
var move_points_remaining: int = 0
var moved: bool = false
var has_attacked: bool = false
var has_counterattacked: bool = false
var stunned: bool = false
var confused: bool = false
var statuses: Array = []
var morale: int = 0
var morale_floor: int = -3
var damage_immune: bool = false
var boss_phase: String = ""
var boss_status_text: String = ""
var general_damage_modifier: float = 0.0
var general_damage_taken_modifier: float = 0.0
var incoming_damage_cancel_chance: float = 0.0
var cooldowns: Dictionary = {}
var shield: int = 0
var unit_level: int = 0
var experience: int = 0
var template_max_hp: int = 0
var template_physical_armor: float = 0.0
var template_magic_armor: float = 0.0
var template_attack_profiles: Array = []
var nitre_ready: bool = true
var nitre_priority: int = 0
var requires_nitre_upkeep: bool = false
var tiles_moved_this_turn: int = 0
var extra_ranged_attacks_used: int = 0
var placeholder_symbol: String = "?"
var transported_unit_data: Dictionary = {}
var selected: bool = false
var is_engineer: bool = false
var uses_auxiliary_slot: bool = false
var can_attack: bool = true
var generates_zoc: bool = true
var road_build_charges_remaining: int = 0
var road_build_charges_max: int = 0
var facing_sign: int = 1

# 视觉偏移（双槽同格用，不影响逻辑位置 q/r）
var _visual_offset: Vector2 = Vector2.ZERO
var _visual_scale: float = 1.0
var _visual_text_scale: float = 1.0

# 双槽同格布局常量
const ENGINEER_OVERLAP_OFFSET := Vector2(15.0, 12.0)
const ENGINEER_OVERLAP_BODY_SCALE := 0.60
const ENGINEER_OVERLAP_TEXT_SCALE := 0.68

# 视觉根节点（仅用于可能存在的子节点，不由同格偏移缩放）
var visual_root: Node2D = null

# 单位图片 AnimatedSprite2D（历史变量名保留，工程师和征召民兵共用）
var _engineer_sprite: AnimatedSprite2D = null

# Label基础状态（_ready时保存一次，禁止随后覆盖）
var _base_label_position: Vector2 = Vector2.ZERO
var _base_label_size: Vector2 = Vector2.ZERO
var _base_label_font_size: int = 18

# --- 单位图片动画状态管理 ---
var _engineer_cur_anim: String = ""        # 当前播放的动画名
var _engineer_is_moving: bool = false      # 是否正在移动（移动 > 临时状态 > idle）
var _engineer_state_token: int = 0         # 递增令牌，防止过期计时器覆盖新状态
var _engineer_return_timer: Timer = null   # 用于返回 idle 的计时器
var _engineer_frames: SpriteFrames = null  # 单位 SpriteFrames
var _unit_animation_config: Dictionary = {}
var _unit_animation_asset_id: String = ""
var _unit_visual_world_height: float = ENGINEER_WORLD_HEIGHT
var _unit_visual_foot_y: float = ENGINEER_FOOT_Y
var _unit_visual_offset_y: float = ENGINEER_VISUAL_OFFSET_Y
var _unit_health_bar_offset_y: float = ENGINEER_HEALTH_BAR_OFFSET_Y
var _unit_texture_source_size: float = UNIT_RUNTIME_TEXTURE_SIZE
var _unit_runtime_display_scale_multiplier: float = 1.0
var is_logic_dead: bool = false
var is_death_visual_playing: bool = false
var suppress_unit_visuals: bool = false
var suppress_health_bar: bool = false
var _general_badge: GeneralPortraitBadge = null
var screen_visual_proxy_active := false
static var spawn_profile: Dictionary = {}
static var _unit_texture_cache: Dictionary = {}
static var _sprite_frames_template_cache: Dictionary = {}
static var _prewarm_requested_paths: Dictionary = {}
static var _startup_required_paths: Dictionary = {}


static func reset_spawn_profile() -> void:
	spawn_profile.clear()


static func record_spawn_profile(stage: String, elapsed_usec: int) -> void:
	var entry: Dictionary = spawn_profile.get(stage, {"calls": 0, "total_usec": 0, "max_usec": 0}) as Dictionary
	entry["calls"] = int(entry["calls"]) + 1
	entry["total_usec"] = int(entry["total_usec"]) + elapsed_usec
	entry["max_usec"] = maxi(int(entry["max_usec"]), elapsed_usec)
	spawn_profile[stage] = entry


static func _load_unit_texture(path: String) -> Texture2D:
	var request_start_usec := Time.get_ticks_usec()
	if _unit_texture_cache.has(path):
		record_spawn_profile("unit_texture_cache_hit", Time.get_ticks_usec() - request_start_usec)
		return _unit_texture_cache[path] as Texture2D
	if not ResourceLoader.exists(path):
		_unit_texture_cache[path] = null
		record_spawn_profile("unit_texture_cache_miss", Time.get_ticks_usec() - request_start_usec)
		return null
	var load_start_usec := Time.get_ticks_usec()
	var texture := load(path) as Texture2D
	_unit_texture_cache[path] = texture
	record_spawn_profile("unit_texture_load", Time.get_ticks_usec() - load_start_usec)
	record_spawn_profile("unit_texture_cache_miss", Time.get_ticks_usec() - request_start_usec)
	return texture


static func cache_preloaded_texture(path: String, texture: Texture2D) -> void:
	if texture != null:
		_unit_texture_cache[path] = texture


static func clear_visual_stage_cache() -> void:
	_unit_texture_cache.clear()
	_sprite_frames_template_cache.clear()


static func visual_cache_stats() -> Dictionary:
	return {"texture_cache_entries": _unit_texture_cache.size(), "spriteframes_cache_entries": _sprite_frames_template_cache.size()}


static func _load_v22_static_runtime_config() -> Dictionary:
	if _v22_static_runtime_config_loaded:
		return _v22_static_runtime_config
	_v22_static_runtime_config_loaded = true
	var file := FileAccess.open(V22_STATIC_RUNTIME_CONFIG_PATH, FileAccess.READ)
	if file == null:
		push_warning("V22_STATIC_RUNTIME_CONFIG_MISSING path=%s" % V22_STATIC_RUNTIME_CONFIG_PATH)
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_warning("V22_STATIC_RUNTIME_CONFIG_INVALID path=%s" % V22_STATIC_RUNTIME_CONFIG_PATH)
		return {}
	_v22_static_runtime_config = json.data as Dictionary
	return _v22_static_runtime_config


static func _v22_static_runtime_entry(unit_id_value: String) -> Dictionary:
	var root := _load_v22_static_runtime_config()
	var assets: Dictionary = root.get("assets", {}) as Dictionary
	var entry: Variant = assets.get(unit_id_value, {})
	return entry as Dictionary if typeof(entry) == TYPE_DICTIONARY else {}


static func display_scale_group_for_unit_id(unit_id_value: String) -> String:
	var entry := _v22_static_runtime_entry(unit_id_value)
	return String(entry.get("display_scale_group", "standard_infantry"))


static func display_scale_multiplier_for_config(config: Dictionary) -> float:
	var root := _load_v22_static_runtime_config()
	var groups: Dictionary = root.get("display_scale_groups", {}) as Dictionary
	var group_name := String(config.get("display_scale_group", "standard_infantry"))
	var group_config: Dictionary = groups.get(group_name, {}) as Dictionary
	var base_multiplier := float(group_config.get("base_multiplier", 1.0))
	var individual_override := float(config.get("runtime_scale_override", 1.0))
	return clampf(base_multiplier * individual_override, 0.5, 2.0)


func visual_display_scale_multiplier() -> float:
	return _unit_runtime_display_scale_multiplier


func visual_display_scale_group() -> String:
	return String(_unit_animation_config.get("display_scale_group", display_scale_group_for_unit_id(unit_id)))


static func visual_texture_paths_for_unit_ids(unit_ids: Array) -> Array[String]:
	var paths: Array[String] = []
	var seen: Dictionary = {}
	for unit_id_value: Variant in unit_ids:
		var requested_id := String(unit_id_value)
		var v22_entry := _v22_static_runtime_entry(requested_id)
		if not v22_entry.is_empty():
			var v22_path := String(v22_entry.get("runtime_texture", ""))
			if not v22_path.is_empty() and not seen.has(v22_path):
				seen[v22_path] = true
				paths.append(v22_path)
			continue
		if not UNIT_ANIMATION_CONFIG.has(requested_id):
			continue
		var config: Dictionary = UNIT_ANIMATION_CONFIG[requested_id]
		var asset_id := String(config.get("asset_id", requested_id))
		for action_name: String in (config.get("actions", {}) as Dictionary).keys():
			for frame_value: Variant in ((config.get("actions", {}) as Dictionary)[action_name] as Dictionary).get("frames", []):
				var path := resolve_startup_texture_path(asset_id, action_name, String(frame_value))
				if not path.is_empty() and not seen.has(path):
					seen[path] = true
					paths.append(path)
	return paths


static func idle_texture_path_for_unit_id(unit_id: String) -> String:
	var v22_entry := _v22_static_runtime_entry(unit_id)
	if not v22_entry.is_empty():
		return String(v22_entry.get("runtime_texture", ""))
	if not UNIT_ANIMATION_CONFIG.has(unit_id):
		return ""
	var config: Dictionary = UNIT_ANIMATION_CONFIG[unit_id] as Dictionary
	var asset_id: String = String(config.get("asset_id", unit_id))
	var actions: Dictionary = config.get("actions", {}) as Dictionary
	var idle: Dictionary = actions.get("idle", {}) as Dictionary
	var frames: Array = idle.get("frames", []) as Array
	var frame_name: String = String(frames[0]) if not frames.is_empty() else "00"
	return resolve_startup_texture_path(asset_id, "idle", frame_name)


static func resolve_startup_texture_path(asset_id: String, action_name: String, frame_name: String) -> String:
	var runtime_path := "res://assets/units/%s/runtime/%s_%s_%s_runtime.png" % [asset_id, asset_id, action_name, frame_name]
	if ResourceLoader.exists(runtime_path):
		return runtime_path
	var master_path := "res://assets/units/%s/master/%s_%s_%s_master.png" % [asset_id, asset_id, action_name, frame_name]
	return master_path if ResourceLoader.exists(master_path) else ""


static func set_prewarm_requested_paths(paths: Array[String]) -> void:
	_prewarm_requested_paths.clear()
	for path: String in paths:
		_prewarm_requested_paths[path] = true


static func reset_startup_required_paths() -> void:
	_startup_required_paths.clear()


static func report_prewarm_coverage() -> void:
	var missing: Array[String] = []
	for path: String in _startup_required_paths.keys():
		if not _prewarm_requested_paths.has(path):
			missing.append(path)
	print("BATTLE_PREWARM_MISSING_PATHS count=%d" % missing.size())
	for path: String in missing:
		print("BATTLE_PREWARM_MISSING_PATH path=%s" % path)


func _enter_tree() -> void:
	if visual_root == null:
		visual_root = Node2D.new()
		visual_root.name = "VisualRoot"
		add_child(visual_root)
		move_child(visual_root, 0)


func setup(unit_data: Dictionary, tile_q: int, tile_r: int) -> void:
	var stage_start_usec := Time.get_ticks_usec()
	unit_data = UnitFactory.create_instance_data(unit_data)
	record_spawn_profile("unit_factory", Time.get_ticks_usec() - stage_start_usec)
	stage_start_usec = Time.get_ticks_usec()
	unit_id = String(unit_data.get("id", ""))
	runtime_id = "unit_%d" % get_instance_id()
	unit_name = String(unit_data.get("name", unit_id))
	faction = String(unit_data.get("faction", "unknown"))
	faction_group = String(unit_data.get("faction_group", faction))
	unit_class = String(unit_data.get("class", "unknown"))
	categories = (unit_data.get("categories", []) as Array).duplicate(true)
	tags = (unit_data.get("tags", []) as Array).duplicate(true)
	attack_profiles = (unit_data.get("attack_profiles", []) as Array).duplicate(true)
	abilities = (unit_data.get("abilities", []) as Array).duplicate(true)
	attack_type = String(unit_data.get("attack_type", "physical"))
	max_hp = int(unit_data.get("max_hp", unit_data.get("hp", 0)))
	hp = int(unit_data.get("current_hp", unit_data.get("hp", max_hp)))
	attack = int(unit_data.get("attack", 0))
	move = int(unit_data.get("move", 0))
	move_points_remaining = move
	moved = move_points_remaining <= 0
	physical_armor = float(unit_data.get("physical_armor", 0.0))
	magic_armor = float(unit_data.get("magic_armor", 0.0))
	on_kill_heal_percent = float(unit_data.get("on_kill_heal_percent", 0.0))
	housing = int(unit_data.get("housing", 0))
	housing_mode = String(unit_data.get("housing_mode", "fixed"))
	inherited_housing = maxi(0, int(unit_data.get("inherited_housing", 0)))
	minimum_city_level = int(unit_data.get("minimum_city_level", 0)) if unit_data.get("minimum_city_level", null) != null else 0
	producible = bool(unit_data.get("producible", false))
	range_min = int(unit_data.get("range_min", 1))
	range_max = int(unit_data.get("range_max", 1))
	vision_radius = maxi(0, int(unit_data.get("vision_radius", 2)))
	vision_terrain_modifiers = (unit_data.get("vision_terrain_modifiers", {}) as Dictionary).duplicate(true)
	q = tile_q
	r = tile_r
	is_engineer = bool(unit_data.get("is_engineer", false))
	uses_auxiliary_slot = is_engineer or categories.has("siege_cart")
	can_attack = bool(unit_data.get("can_attack", true))
	generates_zoc = bool(unit_data.get("generates_zoc", true))
	road_build_charges_max = int(unit_data.get("road_build_charges_max", 0))
	road_build_charges_remaining = road_build_charges_max
	statuses = (unit_data.get("statuses", []) as Array).duplicate(true)
	morale = MoraleResolver.clamp_value(int(unit_data.get("morale", 0)))
	cooldowns = (unit_data.get("cooldowns", {}) as Dictionary).duplicate(true)
	shield = maxi(0, int(unit_data.get("shield", 0)))
	unit_level = clampi(int(unit_data.get("unit_level", 0)), 0, 5)
	experience = maxi(0, int(unit_data.get("experience", 0)))
	template_max_hp = int(unit_data.get("template_hp_max", unit_data.get("hp_max", max_hp)))
	template_physical_armor = float(unit_data.get("template_armor_physical", unit_data.get("armor_physical", physical_armor)))
	template_magic_armor = float(unit_data.get("template_armor_magic", unit_data.get("armor_magic", magic_armor)))
	template_attack_profiles = attack_profiles.duplicate(true)
	for profile_value: Variant in template_attack_profiles:
		if typeof(profile_value) == TYPE_DICTIONARY:
			var profile: Dictionary = profile_value as Dictionary
			profile["attack"] = int(profile.get("template_attack", profile.get("attack", 0)))
			profile.erase("template_attack")
	nitre_ready = bool(unit_data.get("nitre_ready", true))
	nitre_priority = int(unit_data.get("nitre_priority", 0))
	requires_nitre_upkeep = bool(unit_data.get("requires_nitre_upkeep", false))
	placeholder_symbol = PlaceholderUnitVisual.symbol_for(unit_data)
	_sync_legacy_status_flags()
	record_spawn_profile("base_property_setup", Time.get_ticks_usec() - stage_start_usec)

	stage_start_usec = Time.get_ticks_usec()
	_setup_unit_sprite()
	record_spawn_profile("sprite_texture_setup", Time.get_ticks_usec() - stage_start_usec)

	stage_start_usec = Time.get_ticks_usec()
	if is_node_ready():
		_apply_collision()
		_apply_label()
		_apply_current_visual_label_layout()
		queue_redraw()
	visual_state_changed.emit(self)
	record_spawn_profile("post_setup_signal", Time.get_ticks_usec() - stage_start_usec)


func _ready() -> void:
	_apply_collision()
	_apply_label()
	# 保存 Label 基础状态（仅一次，禁止覆盖）
	_base_label_position = label.position
	_base_label_size = label.size
	_default_font_size()
	_apply_current_visual_label_layout()


func _default_font_size() -> int:
	var size: int = label.get_theme_font_size("font_size")
	if size <= 0:
		size = 18
	_base_label_font_size = size
	return size


# --- 单位图片精灵初始化 ---

func _setup_unit_sprite() -> void:
	if _engineer_sprite != null:
		return
	_unit_runtime_display_scale_multiplier = 1.0
	var v22_entry := _v22_static_runtime_entry(unit_id)
	if not v22_entry.is_empty() and not String(v22_entry.get("runtime_texture", "")).is_empty() and (STATIC_ONLY_VISUAL_MODE or not UNIT_ANIMATION_CONFIG.has(unit_id)):
		_setup_v22_static_sprite(v22_entry)
		return
	if not UNIT_ANIMATION_CONFIG.has(unit_id):
		return

	_unit_animation_config = UNIT_ANIMATION_CONFIG[unit_id]
	_unit_animation_asset_id = String(_unit_animation_config.get("asset_id", unit_id))
	_unit_visual_world_height = float(_unit_animation_config.get("world_height", ENGINEER_WORLD_HEIGHT))
	_unit_visual_foot_y = float(_unit_animation_config.get("foot_y", ENGINEER_FOOT_Y))
	_unit_visual_offset_y = float(_unit_animation_config.get("visual_offset_y", ENGINEER_VISUAL_OFFSET_Y))
	_unit_health_bar_offset_y = float(_unit_animation_config.get("health_bar_offset_y", ENGINEER_HEALTH_BAR_OFFSET_Y))
	var visual_profile_key := "%s|%s" % [unit_id, _unit_animation_asset_id]
	if _sprite_frames_template_cache.has(visual_profile_key):
		var cached: Dictionary = _sprite_frames_template_cache[visual_profile_key] as Dictionary
		_engineer_frames = cached["frames"] as SpriteFrames
		_unit_texture_source_size = float(cached["texture_source_size"])
		record_spawn_profile("sprite_frames_cache_hit", 0)
		_attach_unit_sprite(_engineer_frames)
		return

	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var max_texture_size: float = UNIT_RUNTIME_TEXTURE_SIZE

	var actions: Dictionary = _unit_animation_config.get("actions", {})
	for action_name: String in actions.keys():
		var action_data: Dictionary = actions[action_name]
		var frames: Array = action_data.get("frames", [])
		if frames.is_empty():
			continue

		sf.add_animation(action_name)
		sf.set_animation_loop(action_name, bool(action_data.get("loop", false)))
		var duration: float = maxf(0.01, float(action_data.get("duration", UNIT_ACTION_DURATION)))
		sf.set_animation_speed(action_name, float(frames.size()) / duration)

		for frame_value: Variant in frames:
			var frame_name: String = String(frame_value)
			var asset_id: String = _unit_animation_asset_id
			var texture_path := resolve_startup_texture_path(asset_id, action_name, frame_name)
			_startup_required_paths[texture_path] = true
			var texture := _load_unit_texture(texture_path) if not texture_path.is_empty() else null
			if texture == null:
				push_warning("UNIT_ANIMATION_MISSING_FRAME unit_id=%s asset_id=%s action=%s frame=%s paths=runtime+master_both_missing" % [
					unit_id, asset_id, action_name, frame_name
				])
				continue
			var tex_size: float = float(texture.get_size().x)
			if tex_size > max_texture_size:
				max_texture_size = tex_size
			sf.add_frame(action_name, texture)

	if not sf.has_animation("idle"):
		push_error("UNIT_ANIMATION: missing idle animation for unit_id=%s" % unit_id)
		return

	_engineer_frames = sf
	_unit_texture_source_size = max_texture_size
	_sprite_frames_template_cache[visual_profile_key] = {"frames": sf, "texture_source_size": max_texture_size}
	record_spawn_profile("sprite_frames_build", 0)

	print("UNIT_VISUAL_AUDIT unit_id=%s asset_id=%s idle_path=%s using_art_sprite=true using_fallback_marker=false texture_source_size=%.0f" % [
		unit_id, _unit_animation_asset_id,
		"res://assets/units/%s/runtime/%s_idle_00_runtime.png" % [_unit_animation_asset_id, _unit_animation_asset_id],
		max_texture_size
	])

	_attach_unit_sprite(sf)


func _setup_v22_static_sprite(config: Dictionary) -> void:
	_unit_animation_config = config
	_unit_runtime_display_scale_multiplier = display_scale_multiplier_for_config(config)
	_unit_animation_asset_id = String(config.get("asset_id", unit_id))
	_unit_visual_world_height = float(config.get("world_height", ENGINEER_WORLD_HEIGHT))
	_unit_visual_foot_y = float(config.get("foot_y", ENGINEER_FOOT_Y))
	_unit_visual_offset_y = float(config.get("visual_offset_y", ENGINEER_VISUAL_OFFSET_Y))
	_unit_health_bar_offset_y = float(config.get("health_bar_offset_y", ENGINEER_HEALTH_BAR_OFFSET_Y))
	var runtime_path := String(config.get("runtime_texture", ""))
	var profile_key := "v22_static|%s|%s|%.4f" % [unit_id, runtime_path, _unit_runtime_display_scale_multiplier]
	if _sprite_frames_template_cache.has(profile_key):
		var cached: Dictionary = _sprite_frames_template_cache[profile_key] as Dictionary
		_engineer_frames = cached["frames"] as SpriteFrames
		_unit_texture_source_size = float(cached["texture_source_size"])
		_attach_unit_sprite(_engineer_frames)
		return
	var texture := _load_unit_texture(runtime_path)
	if texture == null:
		push_error("V22_STATIC_RUNTIME_TEXTURE_MISSING unit_id=%s path=%s" % [unit_id, runtime_path])
		return
	_startup_required_paths[runtime_path] = true
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("idle")
	sf.set_animation_loop("idle", true)
	sf.set_animation_speed("idle", 1.0)
	sf.add_frame("idle", texture)
	_engineer_frames = sf
	_unit_texture_source_size = float(texture.get_size().x)
	_sprite_frames_template_cache[profile_key] = {"frames": sf, "texture_source_size": _unit_texture_source_size}
	print("[UNIT_VISUAL] unit_id=%s source=%s texture=%s mode=STATIC_FALLBACK" % [
		unit_id, String(config.get("source_kind", "")), runtime_path
	])
	print("UNIT_STATIC_FALLBACK_READY unit_id=%s asset_id=%s runtime_path=%s texture_size=%s display_group=%s display_multiplier=%.4f mode=STATIC_FALLBACK" % [unit_id, _unit_animation_asset_id, runtime_path, str(texture.get_size()), String(config.get("display_scale_group", "standard_infantry")), _unit_runtime_display_scale_multiplier])
	_attach_unit_sprite(sf)


func _attach_unit_sprite(sf: SpriteFrames) -> void:
	var spr := AnimatedSprite2D.new()
	spr.name = "UnitSprite"
	spr.sprite_frames = sf
	spr.animation = "idle"
	spr.frame = 0
	spr.centered = true

	_engineer_sprite = spr
	_update_unit_sprite_transform()
	if not spr.frame_changed.is_connected(_on_unit_sprite_frame_changed):
		spr.frame_changed.connect(_on_unit_sprite_frame_changed)

	var idle_frames: int = sf.get_frame_count("idle")
	var move_frames: int = sf.get_frame_count("move") if sf.has_animation("move") else 0
	print("UNIT_VISUAL_READY unit_id=%s asset_id=%s idle_frames=%d move_frames=%d visible=%s position=%s scale=%s centered=%s" % [
		unit_id, _unit_animation_asset_id, idle_frames, move_frames,
		str(spr.visible), str(spr.position), str(spr.scale), str(spr.centered)
	])

	visual_root.add_child(spr)
	label.visible = false
	queue_redraw()
	_play_engineer_anim_internal("idle", true)


func _update_unit_sprite_transform() -> void:
	if _engineer_sprite == null:
		return
	var tex_source: float = _unit_texture_source_size
	var scale_val: float = (_unit_visual_world_height / tex_source) * _visual_scale * _unit_runtime_display_scale_multiplier
	_engineer_sprite.scale = Vector2(scale_val, scale_val)
	_engineer_sprite.flip_h = facing_sign < 0
	var foot_from_center: float = _unit_visual_foot_y - tex_source * 0.5
	_engineer_sprite.position = _visual_offset + Vector2(0.0, -foot_from_center * scale_val + _unit_visual_offset_y * _visual_scale)


func _on_unit_sprite_frame_changed() -> void:
	visual_state_changed.emit(self)


func face_towards_canvas_x(target_canvas_x: float) -> void:
	var current_canvas_x: float = get_global_transform_with_canvas().origin.x
	var delta_x: float = target_canvas_x - current_canvas_x
	if absf(delta_x) <= 0.5:
		return
	facing_sign = 1 if delta_x > 0.0 else -1
	if _engineer_sprite != null:
		_engineer_sprite.flip_h = facing_sign < 0


func _apply_collision() -> void:
	var circle_shape: CircleShape2D = collision_shape_2d.shape as CircleShape2D
	if circle_shape != null:
		circle_shape.radius = marker_radius


func _apply_label() -> void:
	label.text = _short_name()
	label.position = Vector2(-marker_radius, -marker_radius)
	label.size = Vector2(marker_radius * 2.0, marker_radius * 2.0)


func _apply_current_visual_label_layout() -> void:
	"""Apply current visual offset and text scale to the Label position and font size."""
	label.position = _base_label_position + _visual_offset
	label.size = _base_label_size
	label.scale = Vector2.ONE
	var target_font_size: int = maxi(8, roundi(float(_base_label_font_size) * _visual_text_scale))
	label.add_theme_font_size_override("font_size", target_font_size)


func apply_visual_layout(visual_offset: Vector2, body_scale: float, text_scale: float, visual_z_index: int) -> void:
	"""Set visual layout for dual-slot display."""
	_visual_offset = visual_offset
	_visual_scale = body_scale
	_visual_text_scale = text_scale
	z_index = visual_z_index
	_apply_current_visual_label_layout()
	_update_unit_sprite_transform()
	queue_redraw()


func _draw() -> void:
	if screen_visual_proxy_active:
		return
	if suppress_unit_visuals:
		return

	# 使用图片精灵时隐藏程序圆形和文字，但保留选择高亮与血条。
	if _engineer_sprite != null and _engineer_frames != null and _engineer_frames.has_animation("idle"):
		if selected and not is_logic_dead:
			var visual_radius: float = marker_radius * _visual_scale
			draw_arc(_visual_offset, visual_radius, 0.0, TAU, 36, Color(1.0, 1.0, 1.0), maxf(2.0, 4.0 * _visual_scale), true)
		_draw_health_bar()
		return

	var fill_color: Color = _faction_color()
	# Compute visual center and radius from current offset and scale
	var visual_center: Vector2 = _visual_offset
	var visual_radius: float = marker_radius * _visual_scale
	# Draw body circle at visual center with scaled radius
	draw_circle(visual_center, visual_radius, fill_color)
	# Draw border / selection arc
	var border_color: Color = Color(0.08, 0.08, 0.08)
	var border_width: float = maxf(1.5, 2.0 * _visual_scale)
	if selected:
		border_color = Color(1.0, 1.0, 1.0)
		border_width = maxf(2.0, 4.0 * _visual_scale)
	draw_arc(visual_center, visual_radius, 0.0, TAU, 36, border_color, border_width, true)
	# Draw health bar
	_draw_health_bar()


# 血条基础尺寸常量
const BASE_HEALTH_BAR_WIDTH: float = HUD_METRICS.UNIT_BAR_WIDTH
const BASE_HEALTH_BAR_HEIGHT: float = HUD_METRICS.UNIT_BAR_HEIGHT
const HEALTH_BAR_MARGIN: float = 10.0


func _draw_health_bar() -> void:
	if suppress_health_bar:
		return

	# 使用图片精灵时，血条放在图片上方
	if _engineer_sprite != null and _engineer_frames != null and _engineer_frames.has_animation("idle"):
		var bar_width: float = BASE_HEALTH_BAR_WIDTH
		var bar_height: float = BASE_HEALTH_BAR_HEIGHT
		var bar_x: float = -bar_width * 0.5
		var bar_top_y: float = -_unit_visual_world_height * 0.5 * _visual_scale - HEALTH_BAR_MARGIN - 4.0 + _unit_health_bar_offset_y * _visual_scale
		var hp_ratio: float = 0.0
		if max_hp > 0:
			hp_ratio = clamp(float(hp) / float(max_hp), 0.0, 1.0)
		draw_rect(Rect2(bar_x, bar_top_y, bar_width, bar_height), Color(0.08, 0.08, 0.08), true)
		if hp_ratio > 0.0:
			draw_rect(Rect2(bar_x + 1.0, bar_top_y + 1.0, (bar_width - 2.0) * hp_ratio, bar_height - 2.0), _health_color(hp_ratio), true)
		return

	# 非工程师血条（按圆点缩放）
	var visual_center: Vector2 = _visual_offset
	var visual_radius: float = marker_radius * _visual_scale
	var bar_width: float = BASE_HEALTH_BAR_WIDTH * _visual_scale
	var bar_height: float = maxf(3.0, BASE_HEALTH_BAR_HEIGHT * _visual_scale)
	var bar_x: float = visual_center.x - bar_width * 0.5
	var bar_top_y: float = visual_center.y - visual_radius - HEALTH_BAR_MARGIN
	var hp_ratio: float = 0.0
	if max_hp > 0:
		hp_ratio = clamp(float(hp) / float(max_hp), 0.0, 1.0)
	draw_rect(Rect2(bar_x, bar_top_y, bar_width, bar_height), Color(0.08, 0.08, 0.08), true)
	var hp_color: Color = _health_color(hp_ratio)
	if hp_ratio > 0.0:
		draw_rect(Rect2(bar_x + 1.0, bar_top_y + 1.0, (bar_width - 2.0) * hp_ratio, bar_height - 2.0), hp_color, true)


func _health_color(hp_ratio: float) -> Color:
	if hp_ratio > 0.5:
		return Color(0.12, 0.78, 0.25)
	if hp_ratio > 0.25:
		return Color(0.95, 0.7, 0.15)
	return Color(0.9, 0.15, 0.12)


func _faction_color() -> Color:
	return PlaceholderUnitVisual.color_for(faction_group if faction_group != "" else faction)


func _faction_display_name() -> String:
	if faction == "kingdom":
		return "\u738b\u56fd"
	if faction == "clan":
		return "\u6c0f\u65cf"
	return faction


func _short_name() -> String:
	return placeholder_symbol if placeholder_symbol != "" else "?"


func get_attack_profile(distance: int, is_counterattack: bool = false, preferred_kind: String = "") -> Dictionary:
	var candidates: Array[Dictionary] = []
	for profile_value: Variant in attack_profiles:
		if typeof(profile_value) != TYPE_DICTIONARY:
			continue
		var profile: Dictionary = profile_value as Dictionary
		if distance < int(profile.get("range_min", 1)) or distance > int(profile.get("range_max", 1)):
			continue
		if is_counterattack:
			if not bool(profile.get("counterattack", true)):
				continue
		else:
			if not bool(profile.get("active", true)):
				continue
		if bool(profile.get("requires_nitre", false)) and not nitre_ready:
			continue
		candidates.append(profile)
	if candidates.is_empty():
		return {}
	if preferred_kind != "":
		for profile: Dictionary in candidates:
			if String(profile.get("kind", "")) == preferred_kind:
				return profile.duplicate(true)
	if is_counterattack:
		for profile: Dictionary in candidates:
			if String(profile.get("kind", "")) == "melee":
				return profile.duplicate(true)
	var best: Dictionary = candidates[0]
	for profile: Dictionary in candidates:
		if int(profile.get("attack", 0)) > int(best.get("attack", 0)):
			best = profile
	return best.duplicate(true)


func combat_snapshot() -> Dictionary:
	return {
		"unit_id": unit_id,
		"instance_id": str(get_instance_id()),
		"display_name": unit_name,
		"faction": faction,
		"faction_group": faction_group,
		"categories": categories.duplicate(true),
		"tags": tags.duplicate(true),
		"abilities": abilities.duplicate(true),
		"attack_profiles": attack_profiles.duplicate(true),
		"hp": hp,
		"max_hp": max_hp,
		"armor_physical": physical_armor,
		"armor_magic": magic_armor,
		"statuses": statuses.duplicate(true),
		"morale": morale,
		"damage_modifier": general_damage_modifier,
		"damage_taken_modifier": general_damage_taken_modifier,
		"incoming_damage_cancel_chance": incoming_damage_cancel_chance,
		"shield": shield,
		"unit_level": unit_level,
		"experience": experience,
		"nitre_ready": nitre_ready,
		"nitre_priority": nitre_priority,
		"requires_nitre_upkeep": requires_nitre_upkeep,
	}


func battle_resume_snapshot() -> Dictionary:
	return {
		"unit_id": unit_id,
		"q": q,
		"r": r,
		"faction": faction,
		"faction_group": faction_group,
		"general_id": general_id,
		"unit_name": unit_name,
		"unit_class": unit_class,
		"hp": hp,
		"max_hp": max_hp,
		"attack": attack,
		"move": move,
		"physical_armor": physical_armor,
		"magic_armor": magic_armor,
		"move_points_remaining": move_points_remaining,
		"moved": moved,
		"has_attacked": has_attacked,
		"has_counterattacked": has_counterattacked,
		"stunned": stunned,
		"confused": confused,
		"statuses": statuses.duplicate(true),
		"morale": morale,
		"morale_floor": morale_floor,
		"damage_immune": damage_immune,
		"boss_phase": boss_phase,
		"boss_status_text": boss_status_text,
		"general_damage_modifier": general_damage_modifier,
		"general_damage_taken_modifier": general_damage_taken_modifier,
		"incoming_damage_cancel_chance": incoming_damage_cancel_chance,
		"cooldowns": cooldowns.duplicate(true),
		"shield": shield,
		"unit_level": unit_level,
		"experience": experience,
		"template_max_hp": template_max_hp,
		"template_physical_armor": template_physical_armor,
		"template_magic_armor": template_magic_armor,
		"nitre_ready": nitre_ready,
		"nitre_priority": nitre_priority,
		"requires_nitre_upkeep": requires_nitre_upkeep,
		"tiles_moved_this_turn": tiles_moved_this_turn,
		"extra_ranged_attacks_used": extra_ranged_attacks_used,
		"road_build_charges_remaining": road_build_charges_remaining,
		"road_build_charges_max": road_build_charges_max,
		"transported_unit_data": transported_unit_data.duplicate(true),
		"transport_state": {
			"is_embarked": not transported_unit_data.is_empty(),
			"transport_type": unit_id if not transported_unit_data.is_empty() else "",
			"current_hp": hp,
			"max_hp": max_hp,
		},
		"is_engineer": is_engineer,
		"controller": String(get_meta("controller", "player")),
		"scenario_group": String(get_meta("scenario_group", "")),
		"ai_commander_id": String(get_meta("ai_commander_id", "")),
	}


func apply_battle_resume_snapshot(snapshot: Dictionary) -> void:
	max_hp = maxi(1, int(snapshot.get("max_hp", max_hp)))
	hp = clampi(int(snapshot.get("hp", hp)), 0, max_hp)
	attack = int(snapshot.get("attack", attack))
	move = int(snapshot.get("move", move))
	physical_armor = float(snapshot.get("physical_armor", physical_armor))
	magic_armor = float(snapshot.get("magic_armor", magic_armor))
	move_points_remaining = int(snapshot.get("move_points_remaining", move_points_remaining))
	moved = bool(snapshot.get("moved", moved))
	has_attacked = bool(snapshot.get("has_attacked", has_attacked))
	has_counterattacked = bool(snapshot.get("has_counterattacked", has_counterattacked))
	stunned = bool(snapshot.get("stunned", stunned))
	confused = bool(snapshot.get("confused", confused))
	statuses = (snapshot.get("statuses", statuses) as Array).duplicate(true)
	morale = int(snapshot.get("morale", morale))
	morale_floor = int(snapshot.get("morale_floor", morale_floor))
	damage_immune = bool(snapshot.get("damage_immune", damage_immune))
	boss_phase = String(snapshot.get("boss_phase", boss_phase))
	boss_status_text = String(snapshot.get("boss_status_text", boss_status_text))
	general_damage_modifier = float(snapshot.get("general_damage_modifier", general_damage_modifier))
	general_damage_taken_modifier = float(snapshot.get("general_damage_taken_modifier", general_damage_taken_modifier))
	incoming_damage_cancel_chance = float(snapshot.get("incoming_damage_cancel_chance", incoming_damage_cancel_chance))
	cooldowns = (snapshot.get("cooldowns", cooldowns) as Dictionary).duplicate(true)
	shield = int(snapshot.get("shield", shield))
	unit_level = int(snapshot.get("unit_level", unit_level))
	experience = int(snapshot.get("experience", experience))
	template_max_hp = int(snapshot.get("template_max_hp", template_max_hp))
	template_physical_armor = float(snapshot.get("template_physical_armor", template_physical_armor))
	template_magic_armor = float(snapshot.get("template_magic_armor", template_magic_armor))
	nitre_ready = bool(snapshot.get("nitre_ready", nitre_ready))
	nitre_priority = int(snapshot.get("nitre_priority", nitre_priority))
	requires_nitre_upkeep = bool(snapshot.get("requires_nitre_upkeep", requires_nitre_upkeep))
	tiles_moved_this_turn = int(snapshot.get("tiles_moved_this_turn", tiles_moved_this_turn))
	extra_ranged_attacks_used = int(snapshot.get("extra_ranged_attacks_used", extra_ranged_attacks_used))
	road_build_charges_remaining = int(snapshot.get("road_build_charges_remaining", road_build_charges_remaining))
	road_build_charges_max = int(snapshot.get("road_build_charges_max", road_build_charges_max))
	transported_unit_data = (snapshot.get("transported_unit_data", transported_unit_data) as Dictionary).duplicate(true)
	var transport_state_value: Variant = snapshot.get("transport_state", {})
	if typeof(transport_state_value) == TYPE_DICTIONARY:
		var transport_state: Dictionary = transport_state_value as Dictionary
		if bool(transport_state.get("is_embarked", false)) and not transported_unit_data.is_empty():
			max_hp = maxi(1, int(transport_state.get("max_hp", max_hp)))
			hp = clampi(int(transport_state.get("current_hp", hp)), 0, max_hp)
	_sync_legacy_status_flags()
	queue_redraw()
	visual_state_changed.emit(self)


func apply_status(status_id: String, source_unit_id: String = "", source_faction: String = "", overrides: Dictionary = {}) -> bool:
	var morale_delta := {"morale_up": 1, "morale_high": 2, "morale_down": -1, "morale_low": -2}
	if morale_delta.has(status_id):
		change_morale(int(morale_delta[status_id]))
		return true
	if status_id == "confused":
		if _has_ability("confusion_immunity"):
			return false
		set_morale(-3)
		return true
	if _has_ability("negative_effect_halving") and status_id in ["fire_small", "fire_large", "poison", "stunned", "morale_down", "morale_low", "confused", "vulnerable"]:
		var adjusted_duration: int = maxi(1, ceili(float(overrides.get("duration", 1)) * 0.5))
		overrides = overrides.duplicate(true)
		overrides["duration"] = adjusted_duration
	var result: Dictionary = StatusEffectManager.apply_status(statuses, status_id, source_unit_id, source_faction, overrides)
	if not bool(result.get("ok", false)):
		return false
	statuses = result.get("statuses", statuses) as Array
	_sync_legacy_status_flags()
	queue_redraw()
	return true


func change_morale(delta: int) -> int:
	return set_morale(morale + delta)


func set_morale(value: int) -> int:
	morale = MoraleResolver.clamp_value(value, morale_floor)
	queue_redraw()
	return morale


func can_take_active_action() -> bool:
	return not damage_immune and morale > -3 and StatusEffectManager.can_act(statuses)


func apply_hp_damage(amount: int) -> int:
	if damage_immune:
		return 0
	var applied: int = maxi(0, amount)
	hp -= applied
	queue_redraw()
	visual_state_changed.emit(self)
	return applied


func set_general_badge(portrait_path: String, display_name: String) -> void:
	general_display_name = display_name
	if _general_badge == null:
		_general_badge = GeneralPortraitBadge.new()
		_general_badge.name = "GeneralPortraitBadge"
		_general_badge.position = Vector2(0, -marker_radius - HEALTH_BAR_MARGIN - 43)
		_general_badge.z_index = 5
		add_child(_general_badge)
	_general_badge.configure(portrait_path, display_name)
	if screen_visual_proxy_active:
		_general_badge.hide()
	visual_state_changed.emit(self)


func set_screen_visual_proxy_active(value: bool) -> void:
	screen_visual_proxy_active = value
	if visual_root != null:
		visual_root.visible = not value
	if _general_badge != null:
		_general_badge.visible = not value
	if label != null:
		label.visible = not value and _engineer_sprite == null
	queue_redraw()
	visual_state_changed.emit(self)


func screen_visual_texture() -> Texture2D:
	return _engineer_sprite.sprite_frames.get_frame_texture(_engineer_sprite.animation, _engineer_sprite.frame) as Texture2D if _engineer_sprite != null and _engineer_sprite.sprite_frames != null else null


func screen_visual_portrait_path() -> String:
	return _general_badge.portrait_path if _general_badge != null else ""


func process_status_turn_end() -> Array:
	var hp_before: int = hp
	var result: Dictionary = StatusEffectManager.process_turn_end(combat_snapshot(), statuses)
	hp = int(result.get("hp", hp))
	if damage_immune:
		hp = hp_before
	statuses = result.get("statuses", statuses) as Array
	_sync_legacy_status_flags()
	for ability_id_value: Variant in cooldowns.keys().duplicate():
		var ability_id: String = String(ability_id_value)
		var remaining: int = int(cooldowns.get(ability_id, 0)) - 1
		if remaining > 0:
			cooldowns[ability_id] = remaining
		else:
			cooldowns.erase(ability_id)
	queue_redraw()
	return result.get("events", []) as Array


func add_experience(amount: int) -> bool:
	var instance: Dictionary = combat_snapshot()
	instance["hp_max"] = template_max_hp
	instance["template_hp_max"] = template_max_hp
	instance["max_hp"] = max_hp
	instance["current_hp"] = hp
	instance["attack_profiles"] = template_attack_profiles.duplicate(true)
	instance["armor_physical"] = physical_armor
	instance["armor_magic"] = magic_armor
	instance["template_armor_physical"] = template_physical_armor
	instance["template_armor_magic"] = template_magic_armor
	var result: Dictionary = ExperienceLevelService.add_experience(instance, amount, hp > 0)
	var updated: Dictionary = result.get("instance", instance) as Dictionary
	experience = int(updated.get("experience", experience))
	unit_level = int(updated.get("unit_level", unit_level))
	max_hp = int(updated.get("max_hp", max_hp))
	hp = int(updated.get("current_hp", hp))
	attack_profiles = (updated.get("attack_profiles", attack_profiles) as Array).duplicate(true)
	physical_armor = float(updated.get("armor_physical", physical_armor))
	magic_armor = float(updated.get("armor_magic", magic_armor))
	if not attack_profiles.is_empty():
		attack = int((attack_profiles[0] as Dictionary).get("attack", attack))
	queue_redraw()
	return bool(result.get("leveled_up", false))


func _sync_legacy_status_flags() -> void:
	stunned = false
	confused = false
	for status_value: Variant in statuses:
		if typeof(status_value) != TYPE_DICTIONARY:
			continue
		var status_id: String = String((status_value as Dictionary).get("status_id", ""))
		if status_id == "stunned":
			stunned = true
		elif status_id == "confused":
			confused = true


func _has_ability(ability_id: String) -> bool:
	for entry: Variant in abilities:
		if AbilityRegistry.ability_id(entry) == ability_id:
			return true
	return false


func _input(event: InputEvent) -> void:
	if is_logic_dead or is_death_visual_playing:
		return
	if _is_pointer_over_blocking_ui():
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_world: Vector2 = get_canvas_transform().affine_inverse() * event.position
		var click_center: Vector2 = global_position + _visual_offset
		var click_radius: float = maxf(8.0, marker_radius * _visual_scale)
		if click_center.distance_to(mouse_world) > click_radius:
			return

		# 防止同格两个 UnitMarker 重复处理同一事件
		var tile_key: String = "%d,%d" % [q, r]
		if event.has_meta("_unit_click_processed_tile_" + tile_key):
			return
		event.set_meta("_unit_click_processed_tile_" + tile_key, true)

		print(
			"Unit clicked: 名称=%s 阵营=%s HP=%d 坐标=(%d,%d)"
			% [unit_name, _faction_display_name(), hp, q, r]
		)
		clicked.emit(self)
		get_viewport().set_input_as_handled()


func _is_pointer_over_blocking_ui() -> bool:
	var hovered_control: Control = get_viewport().gui_get_hovered_control()
	if hovered_control != null:
		var hovered_node: Node = hovered_control
		while hovered_node != null:
			if hovered_node.is_in_group("ui_blocks_map") or hovered_node.is_in_group("tabletop_map_input_blocker") or bool(hovered_node.get_meta("blocks_map_input", false)):
				return true
			hovered_node = hovered_node.get_parent()

	var mouse_position: Vector2 = get_viewport().get_mouse_position()
	for node: Node in get_tree().get_nodes_in_group("ui_blocks_map"):
		var control: Control = node as Control
		if control == null or not control.visible:
			continue
		if control.get_global_rect().has_point(mouse_position):
			return true
	return false


func set_selected(value: bool) -> void:
	if is_logic_dead:
		value = false
	selected = value
	queue_redraw()


func set_axial_position(tile_q: int, tile_r: int, world_position: Vector2) -> void:
	q = tile_q
	r = tile_r
	position = world_position
	visual_state_changed.emit(self)


# ── 单位图片动画控制 ────────────────────────────────────────────────────────────

func _play_engineer_anim_internal(anim_name: String, force_restart: bool = false) -> void:
	if _engineer_sprite == null or _engineer_frames == null:
		return
	if not _engineer_frames.has_animation(anim_name):
		push_warning("UNIT_ANIMATION: animation '%s' not found for unit_id=%s" % [anim_name, unit_id])
		return
	if _engineer_cur_anim == anim_name and not force_restart:
		return
	_engineer_cur_anim = anim_name
	_engineer_sprite.animation = anim_name
	_engineer_sprite.frame = 0
	_engineer_sprite.speed_scale = 1.0
	_engineer_sprite.visible = not suppress_unit_visuals
	_engineer_sprite.play()


func _is_engineer_ready() -> bool:
	return is_engineer and has_unit_animation()


func has_unit_animation() -> bool:
	return _engineer_sprite != null and _engineer_frames != null


func has_unit_action(action_name: String) -> bool:
	return has_unit_animation() and _engineer_frames.has_animation(action_name) and _engineer_frames.get_frame_count(action_name) > 0


func play_unit_action(action_name: String, force_restart: bool = false) -> void:
	if not has_unit_action(action_name):
		return
	if is_logic_dead and action_name != "death":
		return
	if is_death_visual_playing and action_name != "death":
		return
	_cancel_return_timer()
	_play_engineer_anim_internal(action_name, force_restart)


func play_unit_temporary_action(action_name: String) -> void:
	if not has_unit_action(action_name):
		if action_name == "attack":
			push_warning("UNIT_ANIMATION_MISSING_ACTION unit_id=%s action=%s no_frames_fallback_to_idle" % [unit_id, action_name])
		return
	if _engineer_is_moving or is_logic_dead or is_death_visual_playing:
		return
	_engineer_state_token += 1
	var token: int = _engineer_state_token
	_cancel_return_timer()
	_play_engineer_anim_internal(action_name, true)
	if _engineer_frames.get_animation_loop(action_name):
		return
	_wait_for_action_then_idle(action_name, token)


func _wait_for_action_then_idle(action_name: String, token: int) -> void:
	await _engineer_sprite.animation_finished
	if not is_instance_valid(self):
		return
	if token != _engineer_state_token:
		return
	if is_logic_dead or is_death_visual_playing or _engineer_is_moving:
		return
	if _engineer_cur_anim != action_name:
		return
	_play_engineer_anim_internal("idle")


# --- 公共动画接口（非工程师调用时直接返回）---

func play_engineer_idle() -> void:
	if not _is_engineer_ready():
		return
	if _engineer_is_moving:
		return  # 移动中不覆盖
	play_unit_action("idle")


func play_engineer_move() -> void:
	if not _is_engineer_ready():
		return
	_engineer_is_moving = true
	play_unit_action("move")


func play_engineer_defend() -> void:
	if not _is_engineer_ready():
		return
	play_unit_temporary_action("defend")


func play_engineer_construct() -> void:
	if not _is_engineer_ready():
		return
	play_unit_temporary_action("construct")


# --- 移动动画（由 HexGrid 调用）---

func start_move_animation() -> void:
	if not has_unit_action("move"):
		return
	_engineer_is_moving = true
	play_unit_action("move", true)


func stop_move_animation() -> void:
	if not has_unit_animation():
		return
	_engineer_is_moving = false
	play_unit_action("idle")


# --- 临时状态管理（defend / construct）---

func _show_temporary_state(state_name: String) -> void:
	play_unit_temporary_action(state_name)


func _cancel_return_timer() -> void:
	if _engineer_return_timer != null and is_instance_valid(_engineer_return_timer):
		_engineer_return_timer.stop()
		_engineer_return_timer.queue_free()
		_engineer_return_timer = null


func _on_return_timer_timeout(token: int) -> void:
	if not is_instance_valid(self):
		return
	if token != _engineer_state_token:
		return
	if _engineer_is_moving:
		return
	_play_engineer_anim_internal("idle")


func mark_logic_dead() -> void:
	is_logic_dead = true
	selected = false
	move_points_remaining = 0
	moved = true
	has_attacked = true
	input_pickable = false
	if collision_shape_2d != null:
		collision_shape_2d.disabled = true
	queue_redraw()
	unit_died.emit(self)
	visual_state_changed.emit(self)


func play_death_and_queue_free() -> void:
	mark_logic_dead()
	_cancel_return_timer()
	_engineer_state_token += 1
	_engineer_is_moving = false
	if has_unit_action("death"):
		is_death_visual_playing = true
		suppress_unit_visuals = false
		suppress_health_bar = false
		queue_redraw()
		_play_engineer_anim_internal("death", true)
		await _engineer_sprite.animation_finished
		if not is_instance_valid(self):
			return
		_finish_death_visual()
	else:
		# 无 death 动画的旧式单位：立即同步隐藏，不依赖 queue_redraw
		suppress_unit_visuals = true
		suppress_health_bar = true
		label.visible = false
		collision_shape_2d.disabled = true
		hide()
		queue_free()


func _finish_death_visual() -> void:
	is_death_visual_playing = false
	suppress_unit_visuals = true
	suppress_health_bar = true
	if _engineer_sprite != null:
		_engineer_sprite.visible = false
	label.visible = false
	# 旧自绘单位（无图片精灵）立即隐藏整个节点
	if not has_unit_animation():
		visible = false
	queue_redraw()
	unit_died.emit(self)
	visual_state_changed.emit(self)
	queue_free()


# --- 清理 ---

func _exit_tree() -> void:
	_cancel_return_timer()
