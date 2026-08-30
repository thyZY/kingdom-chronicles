class_name ScreenFacingUnitLayer
extends Node2D

const UNIT_PROXY := preload("res://scripts/UnitScreenVisualProxy.gd")
const HEX_MATH := preload("res://scripts/HexMath.gd")
const HUD_METRICS := preload("res://scripts/BattleHudMetrics.gd")

var tabletop: TabletopViewPrototype
var hex_grid: HexGrid
var proxies: Dictionary = {}
var _audit_active := false
var _audit_moving_id := ""
var _audit_stationary_id := ""
var _audit_stats: Dictionary = {}
var _city_stack_owner_by_key: Dictionary = {}
var _city_key_by_unit: Dictionary = {}


func setup(owner_tabletop: TabletopViewPrototype, owner_hex_grid: HexGrid) -> void:
	tabletop = owner_tabletop
	hex_grid = owner_hex_grid
	add_to_group("screen_facing_unit_layer")
	if hex_grid != null and not hex_grid.child_entered_tree.is_connected(_on_hex_grid_child_entered):
		hex_grid.child_entered_tree.connect(_on_hex_grid_child_entered)
	call_deferred("_bind_existing_units")
	set_process(false)


func _bind_existing_units() -> void:
	if hex_grid == null:
		return
	for child: Node in hex_grid.get_children():
		if child is UnitMarker:
			_track_unit(child as UnitMarker)
	hex_grid.record_load_profile_stage("screen_proxy_build")


func _on_hex_grid_child_entered(child: Node) -> void:
	if child is UnitMarker:
		_track_unit(child as UnitMarker)


func _track_unit(unit: UnitMarker) -> void:
	if unit == null or proxies.has(unit.get_instance_id()):
		return
	var proxy := UNIT_PROXY.new()
	proxy.name = "UnitScreenVisual_%s" % unit.runtime_id
	add_child(proxy)
	proxies[unit.get_instance_id()] = proxy
	unit.set_screen_visual_proxy_active(true)
	unit.visual_state_changed.connect(_on_unit_visual_state_changed)
	unit.unit_died.connect(_on_unit_died)
	unit.tree_exited.connect(_on_unit_tree_exited.bind(unit.get_instance_id()))
	_refresh_unit(unit)


func _on_unit_visual_state_changed(unit: UnitMarker) -> void:
	_refresh_unit(unit)


func _on_unit_died(unit: UnitMarker) -> void:
	var proxy := proxies.get(unit.get_instance_id(), null) as UnitScreenVisualProxy
	if proxy != null and is_instance_valid(proxy):
		proxy.hide()


func _on_unit_tree_exited(instance_id: int) -> void:
	_release_city_stack(instance_id)
	var proxy := proxies.get(instance_id, null) as UnitScreenVisualProxy
	if proxy != null:
		proxy.queue_free()
	proxies.erase(instance_id)


func refresh_positions() -> void:
	for instance_id: int in proxies.keys().duplicate():
		var proxy := proxies.get(instance_id, null) as UnitScreenVisualProxy
		if proxy != null and proxy.unit != null and is_instance_valid(proxy.unit):
			_refresh_unit(proxy.unit)


func sync_all_unit_proxies() -> void:
	# This is the sole render-facing synchronizer.  It runs from the owner's
	# frame_pre_draw callback after camera and movement tweens have advanced.
	for instance_id: int in proxies.keys().duplicate():
		var proxy := proxies.get(instance_id, null) as UnitScreenVisualProxy
		if proxy == null or not is_instance_valid(proxy):
			proxies.erase(instance_id)
			continue
		if proxy.unit == null or not is_instance_valid(proxy.unit):
			# A scene reload/scenario cleanup can remove the logical marker before
			# tree_exited is delivered. Never leave its old symbol in CanvasLayer.
			proxy.hide()
			proxy.queue_free()
			proxies.erase(instance_id)
			continue
		_refresh_unit(proxy.unit)


func begin_screen_space_audit(moving_unit: UnitMarker, stationary_unit: UnitMarker) -> void:
	_audit_active = true
	_audit_moving_id = moving_unit.runtime_id if moving_unit != null else ""
	_audit_stationary_id = stationary_unit.runtime_id if stationary_unit != null else ""
	_audit_stats = {
		"moving": {"frames": 0, "sum": 0.0, "max": 0.0},
		"stationary": {"frames": 0, "sum": 0.0, "max": 0.0},
	}
	print("[ProxySync] audit_begin moving=%s stationary=%s" % [_audit_moving_id, _audit_stationary_id])


func end_screen_space_audit() -> Dictionary:
	_audit_active = false
	var result := {}
	for key: String in ["moving", "stationary"]:
		var stats: Dictionary = _audit_stats.get(key, {})
		var frames := int(stats.get("frames", 0))
		result[key] = {"frames": frames, "max_error_px": float(stats.get("max", 0.0)), "avg_error_px": float(stats.get("sum", 0.0)) / float(maxi(1, frames))}
	print("[ProxySync] audit_end moving=%s stationary=%s" % [str(result.get("moving", {})), str(result.get("stationary", {}))])
	return result


func _refresh_unit(unit: UnitMarker) -> void:
	_refresh_unit_at_world_position(unit, unit.global_position, false)


func update_unit_movement(unit: UnitMarker, continuous_world_position: Vector2) -> void:
	_refresh_unit_at_world_position(unit, continuous_world_position, true)


func _refresh_unit_at_world_position(unit: UnitMarker, world_position: Vector2, movement_tick: bool) -> void:
	var proxy := proxies.get(unit.get_instance_id(), null) as UnitScreenVisualProxy
	if proxy == null or tabletop == null:
		return
	proxy.set_hud_scale(HUD_METRICS.hud_scale_for_camera_zoom(_current_map_camera_zoom()))
	_sync_city_stack(unit, proxy)
	# Use the same continuous position as the movement Tween for all three
	# projection samples. q/r intentionally remain unchanged until commit.
	var center_projection := tabletop.project_map_canvas_to_screen(tabletop.map_world_to_viewport_pixel(world_position))
	var neighbor_world := world_position + HEX_MATH.axial_to_pixel(1, 0, hex_grid.hex_size)
	var lower_world := world_position + HEX_MATH.axial_to_pixel(0, 1, hex_grid.hex_size)
	var neighbor_projection := tabletop.project_map_canvas_to_screen(tabletop.map_world_to_viewport_pixel(neighbor_world))
	var lower_projection := tabletop.project_map_canvas_to_screen(tabletop.map_world_to_viewport_pixel(lower_world))
	if not bool(center_projection.get("valid", false)) or not bool(neighbor_projection.get("valid", false)) or not bool(lower_projection.get("valid", false)):
		proxy.sync_from_unit(unit, Vector2.ZERO, 1.0, Vector2.DOWN)
		proxy.hide_for_invalid_projection()
		return
	var center := tabletop.screen_to_unit_layer_position(center_projection.get("screen_position", Vector2.ZERO) as Vector2)
	var neighbor := tabletop.screen_to_unit_layer_position(neighbor_projection.get("screen_position", Vector2.ZERO) as Vector2)
	var lower := tabletop.screen_to_unit_layer_position(lower_projection.get("screen_position", Vector2.ZERO) as Vector2)
	var screen_hex_span := center.distance_to(neighbor)
	var lower_direction := lower - center
	if movement_tick:
		proxy.sync_movement_visual(center, screen_hex_span, lower_direction)
	else:
		proxy.sync_from_unit(unit, center, screen_hex_span, lower_direction)
	if _audit_active:
		var expected := proxy.expected_screen_position(center, lower_direction)
		var error_px := expected.distance_to(proxy.position)
		var audit_key := "moving" if unit.runtime_id == _audit_moving_id else ("stationary" if unit.runtime_id == _audit_stationary_id else "")
		if audit_key != "":
			var stats: Dictionary = _audit_stats.get(audit_key, {})
			stats["frames"] = int(stats.get("frames", 0)) + 1
			stats["sum"] = float(stats.get("sum", 0.0)) + error_px
			stats["max"] = maxf(float(stats.get("max", 0.0)), error_px)
			_audit_stats[audit_key] = stats
			print("[ProxySync] frame=%d unit=%s world=%s expected=%s actual=%s error_px=%.3f" % [Engine.get_process_frames(), unit.runtime_id, str(world_position), str(expected), str(proxy.position), error_px])


func _current_map_camera_zoom() -> float:
	if tabletop == null or tabletop.map_viewport == null:
		return 1.0
	var camera := tabletop.map_viewport.get_node_or_null("GameWorld2D/MapCamera") as Camera2D
	return camera.zoom.x if camera != null else 1.0


func _city_key_for_unit(unit: UnitMarker) -> String:
	return "%d,%d" % [unit.q, unit.r]


func _city_data_for_unit(unit: UnitMarker) -> Dictionary:
	if hex_grid == null or unit == null:
		return {}
	var value: Variant = hex_grid.city_lookup.get(_city_key_for_unit(unit), {})
	return value as Dictionary if typeof(value) == TYPE_DICTIONARY else {}


func _sync_city_stack(unit: UnitMarker, proxy: UnitScreenVisualProxy) -> void:
	var instance_id := unit.get_instance_id()
	var current_key := _city_key_for_unit(unit)
	var previous_key := String(_city_key_by_unit.get(instance_id, current_key))
	_city_key_by_unit[instance_id] = current_key
	if previous_key != current_key and _city_stack_owner_by_key.get(previous_key, -1) == instance_id:
		_city_stack_owner_by_key.erase(previous_key)
		_set_city_marker_stack_suppressed(previous_key, false)
	var unit_visible := not unit.is_logic_dead and unit.hp > 0 and bool(unit.get_meta("fog_player_visible", true))
	var city_data := _city_data_for_unit(unit) if unit_visible else {}
	if city_data.is_empty():
		if _city_stack_owner_by_key.get(current_key, -1) == instance_id:
			_city_stack_owner_by_key.erase(current_key)
			_set_city_marker_stack_suppressed(current_key, false)
		proxy.set_city_stack_data({})
		proxy.set_companion_engineer(null)
		proxy.set_unit_status_visible(true)
		proxy.set_hud_frame_visible(true)
		return

	var combat := hex_grid.unit_lookup.get(current_key, null) as UnitMarker
	var engineer := hex_grid.engineer_lookup.get(current_key, null) as UnitMarker
	var owner := combat if combat != null and is_instance_valid(combat) and combat.hp > 0 else engineer
	if owner == unit:
		_city_stack_owner_by_key[current_key] = instance_id
		_set_city_marker_stack_suppressed(current_key, true)
		proxy.set_city_stack_data(city_data)
		proxy.set_companion_engineer(engineer if combat == unit else null)
		proxy.set_unit_status_visible(true)
		proxy.set_hud_frame_visible(true)
	else:
		# The secondary same-hex proxy still renders its body, but contributes no
		# second marker frame or independent HP bar.
		proxy.set_city_stack_data({})
		proxy.set_companion_engineer(null)
		proxy.set_unit_status_visible(false)
		proxy.set_hud_frame_visible(false)


func _release_city_stack(instance_id: int) -> void:
	_city_key_by_unit.erase(instance_id)
	for key_value: Variant in _city_stack_owner_by_key.keys().duplicate():
		var key := String(key_value)
		if int(_city_stack_owner_by_key.get(key, -1)) == instance_id:
			_city_stack_owner_by_key.erase(key)
			_set_city_marker_stack_suppressed(key, false)


func _set_city_marker_stack_suppressed(city_key: String, value: bool) -> void:
	if hex_grid == null:
		return
	var marker := hex_grid.city_markers.get(city_key, null) as CityMarker
	if marker != null and is_instance_valid(marker):
		marker.set_hud_stack_suppressed(value)
