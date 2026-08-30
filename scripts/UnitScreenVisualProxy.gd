class_name UnitScreenVisualProxy
extends Node2D

const FACTION_MARKER_SCRIPT := preload("res://scripts/FactionMarker.gd")
const HUD_METRICS := preload("res://scripts/BattleHudMetrics.gd")

var unit: UnitMarker
var texture: Texture2D
var portrait: Texture2D
var faction_marker: FactionMarker
var body_size := Vector2(48.0, 68.0)
var hp_ratio := 1.0
var has_general := false
var screen_hex_span := 1.0
var ground_shift := Vector2.ZERO
var main_visual_kind := "symbol"
var visual_anchor_mode := "CENTER_ON_HEX"
var hud_scale := 1.0
var city_stack_active := false
var city_wall_hp := 0
var city_wall_max_hp := 0
var city_defense_hp := 0
var city_defense_max_hp := 0
var city_owner := "neutral"
var companion_engineer: UnitMarker = null
var unit_status_visible := true
var hud_frame_visible := true
var symbol_text := "?"
var symbol_color := Color(0.75, 0.75, 0.75)
var _warned_missing_symbol := false
static var _portrait_cache: Dictionary = {}

const SOLDIER_HEIGHT_PER_HEX := 0.82 # Keeps adjacent hex units distinct without making them undersized.


func sync_from_unit(source: UnitMarker, screen_hex_center: Vector2, hex_span: float, lower_hex_vector: Vector2) -> void:
	_ensure_faction_marker()
	unit = source
	texture = source.screen_visual_texture()
	main_visual_kind = "texture" if texture != null else "symbol"
	visual_anchor_mode = "BOTTOM_CENTER_ON_GROUND" if texture != null else "CENTER_ON_HEX"
	symbol_text = source.placeholder_symbol if not source.placeholder_symbol.is_empty() else "?"
	symbol_color = PlaceholderUnitVisual.color_for(source.faction_group if not source.faction_group.is_empty() else source.faction)
	if texture == null and symbol_text == "?" and not _warned_missing_symbol:
		_warned_missing_symbol = true
		push_warning("Missing visual asset and symbol mapping for unit_id=%s; using generic symbol" % source.unit_id)
	visible = not source.is_logic_dead and source.hp > 0 and bool(source.get_meta("fog_player_visible", true))
	_sync_geometry(screen_hex_center, hex_span, lower_hex_vector)
	hp_ratio = clampf(float(source.hp) / float(maxi(1, source.max_hp)), 0.0, 1.0)
	var portrait_path := source.screen_visual_portrait_path()
	portrait = _portrait_for_path(portrait_path)
	has_general = not portrait_path.is_empty()
	set_faction_marker(source.faction_group if not source.faction_group.is_empty() else source.faction)
	set_secondary_emblem(String(source.get_meta("secondary_emblem_id", FACTION_MARKER_SCRIPT.secondary_emblem_for_unit(source.unit_id))))
	faction_marker.sync_hud_layout(_unit_bar_rect(body_size), HUD_METRICS.FACTION_MARKER_SIZE * hud_scale)
	faction_marker.set_marker_visibility(visible and hud_frame_visible)
	queue_redraw()


func sync_movement_visual(screen_hex_center: Vector2, hex_span: float, lower_hex_vector: Vector2) -> void:
	# Geometry-only movement tick. Texture/frame ownership remains UnitMarker.
	var previous_position := position
	_sync_geometry(screen_hex_center, hex_span, lower_hex_vector)
	if unit != null and bool(unit.get_meta("cinematic_trace_proxy_pending", false)) and position.distance_squared_to(previous_position) > 0.0001:
		unit.set_meta("cinematic_trace_proxy_pending", false)
		var request_usec := int(unit.get_meta("cinematic_trace_request_usec", Time.get_ticks_usec()))
		print("[CinematicTrace] proxy_first_position_change usec=%d elapsed_usec=%d unit=%s screen=%s" % [Time.get_ticks_usec(), Time.get_ticks_usec() - request_usec, unit.runtime_id, str(position)])
	queue_redraw()


func set_hud_scale(value: float) -> void:
	var next_scale := clampf(value, HUD_METRICS.MIN_ZOOM_SCALE, HUD_METRICS.MAX_ZOOM_SCALE)
	if is_equal_approx(next_scale, hud_scale):
		return
	hud_scale = next_scale
	if faction_marker != null:
		faction_marker.sync_hud_layout(_unit_bar_rect(body_size), HUD_METRICS.FACTION_MARKER_SIZE * hud_scale)
	queue_redraw()


func set_city_stack_data(city_data: Dictionary) -> void:
	city_stack_active = not city_data.is_empty()
	city_wall_max_hp = maxi(0, int(city_data.get("wall_max_hp", 0)))
	city_wall_hp = clampi(int(city_data.get("wall_hp", city_wall_max_hp)), 0, city_wall_max_hp)
	city_defense_max_hp = maxi(1, int(city_data.get("defense_max_hp", city_data.get("max_hp", 1))))
	city_defense_hp = clampi(int(city_data.get("defense_hp", city_defense_max_hp)), 0, city_defense_max_hp)
	city_owner = String(city_data.get("owner_faction", city_data.get("owner", "neutral")))
	queue_redraw()


func set_companion_engineer(next_engineer: UnitMarker) -> void:
	companion_engineer = next_engineer if next_engineer != null and is_instance_valid(next_engineer) and next_engineer.hp > 0 else null
	queue_redraw()


func set_unit_status_visible(value: bool) -> void:
	unit_status_visible = value
	queue_redraw()


func set_hud_frame_visible(value: bool) -> void:
	hud_frame_visible = value
	if faction_marker != null:
		faction_marker.set_marker_visibility(visible and hud_frame_visible)
	queue_redraw()


func _sync_geometry(screen_hex_center: Vector2, hex_span: float, lower_hex_vector: Vector2) -> void:
	screen_hex_span = maxf(hex_span, 1.0)
	ground_shift = lower_hex_vector * 0.25
	var composition_offset := Vector2(-screen_hex_span * 0.06, screen_hex_span * 0.08)
	position = screen_hex_center + composition_offset
	if texture != null:
		position += ground_shift
	z_index = roundi(position.y)
	# The runtime texture's full alpha bbox may include long spears, pikes, staffs,
	# or tools. Use the shared category/individual display multiplier so the
	# character body remains comparable across units while protruding equipment
	# is allowed to extend beyond the body target.
	var display_multiplier := unit.visual_display_scale_multiplier() if unit != null else 1.0
	var height := screen_hex_span * SOLDIER_HEIGHT_PER_HEX * display_multiplier
	var aspect := float(texture.get_width()) / float(texture.get_height()) if texture != null and texture.get_height() > 0 else 0.72
	body_size = Vector2(height * aspect, height)
	if faction_marker != null:
		faction_marker.sync_hud_layout(_unit_bar_rect(body_size), HUD_METRICS.FACTION_MARKER_SIZE * hud_scale)


func _ensure_faction_marker() -> void:
	if faction_marker != null and is_instance_valid(faction_marker):
		return
	faction_marker = FACTION_MARKER_SCRIPT.new() as FactionMarker
	faction_marker.name = "FactionMarker"
	faction_marker.z_index = 3
	add_child(faction_marker)


func set_faction_marker(next_faction_id: String) -> void:
	_ensure_faction_marker()
	faction_marker.set_faction_marker(next_faction_id)


func set_secondary_emblem(next_emblem_id: String) -> void:
	_ensure_faction_marker()
	faction_marker.set_secondary_emblem(next_emblem_id)


func expected_screen_position(screen_hex_center: Vector2, lower_hex_vector: Vector2) -> Vector2:
	var composition_offset := Vector2(-screen_hex_span * 0.06, screen_hex_span * 0.08)
	var expected := screen_hex_center + composition_offset
	if texture != null:
		expected += lower_hex_vector * 0.25
	return expected


func hide_for_invalid_projection() -> void:
	visible = false


func _portrait_for_path(portrait_path: String) -> Texture2D:
	if portrait_path.is_empty() or not ResourceLoader.exists(portrait_path):
		return null
	if not _portrait_cache.has(portrait_path):
		_portrait_cache[portrait_path] = load(portrait_path) as Texture2D
	return _portrait_cache.get(portrait_path, null) as Texture2D


func _draw() -> void:
	var body_rect := Rect2(Vector2(-body_size.x * 0.5, -body_size.y), body_size)
	if texture != null:
		# ScreenFacing draws the body directly, so consume UnitMarker's established
		# facing state here.  Only this draw call is mirrored: portrait, HP and text
		# remain readable and retain their normal placement.
		if unit != null and unit.facing_sign < 0:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0))
			draw_texture_rect(texture, body_rect, false)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_texture_rect(texture, body_rect, false)
	else:
		var symbol_center := Vector2.ZERO
		var symbol_radius := maxf(8.0, minf(body_size.x, body_size.y) * 0.36)
		draw_circle(symbol_center, symbol_radius, symbol_color)
		draw_arc(symbol_center, symbol_radius, 0.0, TAU, 24, Color(0.06, 0.06, 0.08), maxf(1.0, symbol_radius * 0.10), true)
		var font := ThemeDB.fallback_font
		var font_size := roundi(symbol_radius * 1.15)
		var text_size := font.get_string_size(symbol_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
		var text_baseline := symbol_center.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
		draw_string(font, Vector2(symbol_center.x - text_size.x * 0.5, text_baseline), symbol_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, Color.WHITE)
	var bar_rect := _unit_bar_rect(body_size)
	var bar_y := bar_rect.position.y
	var portrait_gap := 3.0 * hud_scale
	var top_hud_y := bar_y
	if city_stack_active:
		if city_wall_max_hp > 0:
			top_hud_y -= (HUD_METRICS.WALL_BAR_HEIGHT + HUD_METRICS.STACK_GAP) * hud_scale
		top_hud_y -= HUD_METRICS.CITY_BAR_HEIGHT * hud_scale
	if has_general:
		var portrait_width := body_size.x * 0.92
		var portrait_size := Vector2(portrait_width, portrait_width * 1.22)
		var portrait_rect := Rect2(Vector2(-portrait_size.x * 0.5, top_hud_y - portrait_gap - portrait_size.y), portrait_size)
		draw_rect(portrait_rect.grow(2.0), Color(0.88, 0.67, 0.28, 1.0), true)
		draw_rect(portrait_rect, Color(0.03, 0.05, 0.09, 0.98), true)
		if portrait != null:
			draw_texture_rect(portrait, portrait_rect, false)
	if city_stack_active:
		_draw_city_stack(top_hud_y)
	if unit_status_visible:
		_draw_unit_status_bar(bar_rect)
	if companion_engineer != null and is_instance_valid(companion_engineer) and companion_engineer.hp > 0:
		var engineer_y := bar_rect.position.y + bar_rect.size.y + HUD_METRICS.STACK_GAP
		var engineer_rect := HUD_METRICS.row_bar_rect(HUD_METRICS.UNIT_BAR_WIDTH * hud_scale, HUD_METRICS.UNIT_BAR_HEIGHT * hud_scale, engineer_y)
		var engineer_ratio := float(companion_engineer.hp) / float(maxi(1, companion_engineer.max_hp))
		HUD_METRICS.draw_hp_bar(self, engineer_rect, engineer_ratio, HUD_METRICS.hp_fill_color(engineer_ratio))


func _unit_bar_rect(_body: Vector2) -> Rect2:
	var bar_height := HUD_METRICS.UNIT_BAR_HEIGHT * hud_scale
	var bar_width := HUD_METRICS.UNIT_BAR_WIDTH * hud_scale
	var bar_y := -body_size.y - HUD_METRICS.top_offset_for_group(unit.visual_display_scale_group() if unit != null else "standard_infantry") * hud_scale
	return HUD_METRICS.row_bar_rect(bar_width, bar_height, bar_y)


func _draw_unit_status_bar(bar_rect: Rect2) -> void:
	HUD_METRICS.draw_hp_bar(self, bar_rect, hp_ratio, HUD_METRICS.hp_fill_color(hp_ratio))


func _draw_city_stack(top_y: float) -> void:
	var current_y := top_y
	if city_wall_max_hp > 0:
		var wall_rect := HUD_METRICS.row_bar_rect(HUD_METRICS.WALL_BAR_WIDTH * hud_scale, HUD_METRICS.WALL_BAR_HEIGHT * hud_scale, current_y)
		_draw_structure_row(wall_rect, Color(0.25, 0.64, 0.95, 1.0), float(city_wall_hp) / float(maxi(1, city_wall_max_hp)))
		current_y += wall_rect.size.y + HUD_METRICS.STACK_GAP
	var city_rect := HUD_METRICS.row_bar_rect(HUD_METRICS.DEFENSE_BAR_WIDTH * hud_scale, HUD_METRICS.DEFENSE_BAR_HEIGHT * hud_scale, current_y)
	_draw_structure_row(city_rect, Color(0.20, 0.72, 0.34, 1.0), float(city_defense_hp) / float(maxi(1, city_defense_max_hp)))


func _draw_structure_row(bar_rect: Rect2, fill_color: Color, ratio: float) -> void:
	# The faction marker is the single left-hand frame. Structure rows stay
	# label-free and align to the same right-hand rail to avoid mini-boxes.
	HUD_METRICS.draw_hp_bar(self, bar_rect, ratio, fill_color, Color(0.12, 0.15, 0.20, 0.98))
