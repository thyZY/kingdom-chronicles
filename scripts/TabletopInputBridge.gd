class_name TabletopInputBridge
extends Node

signal camera_repositioned

# Horizontal flip — must match TabletopViewPrototype.TABLETOP_FLIP_X
const TABLETOP_FLIP_X := true

# 拖拽阈值（屏幕像素）：低于此值的鼠标移动视为点击，不启动拖拽
const DRAG_START_THRESHOLD_PX := 8.0

# Debug
const DEBUG_TABLETOP_INPUT := false

var map_viewport: SubViewport = null
var map_plane: MeshInstance3D = null
var camera_3d: Camera3D = null
var map_camera: Camera2D = null
var hex_grid: Node = null

var pitch_degrees: float = 55.0
var camera_distance: float = 12.0
var camera_fov: float = 35.0
var is_top_down: bool = false

var _camera_target: Vector3 = Vector3.ZERO

# Drag state
var _drag_candidate: bool = false
var _drag_active: bool = false
var _drag_start_mouse: Vector2 = Vector2.ZERO
var _drag_button: int = 0
enum PointerPressOwner { NONE, MAP, HUD }
var pointer_press_owner: PointerPressOwner = PointerPressOwner.NONE

# Legacy capture state
var map_pointer_captured: bool = false
var last_valid_viewport_pos: Vector2 = Vector2.ZERO
var _zoom_diag_printed := false
var _was_on_plane: bool = false
var _subviewport_mouse_inside: bool = false
var _click_diag_printed := false

# 点击唯一入口计数器（诊断用）
var _click_forward_count: int = 0


func setup(p_viewport: SubViewport, p_plane: MeshInstance3D, p_camera: Camera3D, p_map_camera: Camera2D = null, p_hex_grid: Node = null) -> void:
	map_viewport = p_viewport
	map_plane = p_plane
	camera_3d = p_camera
	map_camera = p_map_camera
	hex_grid = p_hex_grid


# ── 平面交点查询 ──────────────────────────────────────────────────────────

func _raycast_plane(screen_pos: Vector2) -> Dictionary:
	"""Raycast from screen position to MapPlane. Returns {valid, position, uv, viewport_position}."""
	var result: Dictionary = {"valid": false, "position": Vector3.ZERO, "uv": Vector2.ZERO, "viewport_position": Vector2.ZERO}
	if camera_3d == null or map_plane == null:
		return result
	var space := camera_3d.get_world_3d().direct_space_state
	if space == null:
		return result
	var o := camera_3d.project_ray_origin(screen_pos)
	var d := camera_3d.project_ray_normal(screen_pos)
	var q := PhysicsRayQueryParameters3D.new()
	q.from = o; q.to = o + d * 100.0
	var r: Dictionary = space.intersect_ray(q)
	if r.is_empty() or not r.has("position"):
		return result
	var hit_world: Vector3 = r["position"] as Vector3
	result.valid = true
	result.position = hit_world
	# UV conversion
	var local_hit: Vector3 = map_plane.to_local(hit_world)
	var bounds: AABB = map_plane.get_aabb()
	if bounds.size.x > 0.001 and bounds.size.z > 0.001:
		var u_raw: float = (local_hit.x - bounds.position.x) / bounds.size.x
		var v_raw: float = (local_hit.z - bounds.position.z) / bounds.size.z
		var u: float = u_raw
		var v: float = v_raw
		if TABLETOP_FLIP_X:
			u = 1.0 - u_raw
		v = 1.0 - v_raw
		result.uv = Vector2(u, v)
		var vs: Vector2 = _logical_viewport_size()
		result.viewport_position = Vector2(u * vs.x, v * vs.y)
	return result


func _logical_viewport_size() -> Vector2:
	if map_viewport == null:
		return Vector2.ZERO
	if map_viewport.size_2d_override != null and map_viewport.size_2d_override != Vector2i.ZERO:
		return Vector2(map_viewport.size_2d_override)
	return Vector2(map_viewport.size)


# ── 屏幕坐标 → SubViewport 坐标（兼容旧调用） ─────────────────────────────

func screen_to_map_viewport(screen_position: Vector2) -> Dictionary:
	var h := _raycast_plane(screen_position)
	return {
		"valid": h.valid,
		"uv": h.uv,
		"viewport_position": h.viewport_position
	}


func map_viewport_to_screen(viewport_position: Vector2) -> Dictionary:
	var result := {"valid": false, "screen_position": Vector2.ZERO, "world_position": Vector3.ZERO}
	if camera_3d == null or map_plane == null:
		return result
	var viewport_size := _logical_viewport_size()
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return result
	var uv := Vector2(viewport_position.x / viewport_size.x, viewport_position.y / viewport_size.y)
	if uv.x < 0.0 or uv.x > 1.0 or uv.y < 0.0 or uv.y > 1.0:
		return result
	var bounds := map_plane.get_aabb()
	if bounds.size.x <= 0.001 or bounds.size.z <= 0.001:
		return result
	var raw_u := 1.0 - uv.x if TABLETOP_FLIP_X else uv.x
	var raw_v := 1.0 - uv.y
	var local_point := Vector3(bounds.position.x + raw_u * bounds.size.x, 0.0, bounds.position.z + raw_v * bounds.size.z)
	var world_point := map_plane.to_global(local_point)
	if camera_3d.is_position_behind(world_point):
		return result
	var screen_position := camera_3d.unproject_position(world_point)
	var screen_size := camera_3d.get_viewport().get_visible_rect().size
	if screen_position.x < 0.0 or screen_position.y < 0.0 or screen_position.x > screen_size.x or screen_position.y > screen_size.y:
		return result
	result["valid"] = true
	result["screen_position"] = screen_position
	result["world_position"] = world_point
	return result


# ── HUD 阻挡 ─────────────────────────────────────────────────────────────

func _is_pointer_over_blocking_hud() -> bool:
	var pointer_position := get_viewport().get_mouse_position()
	for candidate: Node in get_tree().get_nodes_in_group("tabletop_map_input_blocker"):
		if candidate is Control:
			var blocker := candidate as Control
			if blocker.is_visible_in_tree() and blocker.get_global_rect().has_point(pointer_position):
				return true
	var root: Window = get_tree().root
	if root == null:
		return false
	var hovered: Control = root.gui_get_hovered_control()
	if hovered == null:
		return false
	var node: Node = hovered
	while node != null:
		if node is Control:
			var ctrl: Control = node as Control
			if ctrl.mouse_filter == Control.MOUSE_FILTER_IGNORE:
				node = node.get_parent()
				continue
			# A real STOP control owns the physical click even when its parent
			# was not registered as a map blocker. This is the important case for
			# small HUD buttons such as the friendly-general info button.
			if ctrl.mouse_filter == Control.MOUSE_FILTER_STOP:
				return true
		if node.is_in_group("tabletop_map_input_blocker") or node.is_in_group("ui_blocks_map"):
			return true
		if node.has_meta("blocks_tabletop_map_input"):
			return true
		node = node.get_parent()
	return false


# ── 地图单击唯一入口 ─────────────────────────────────────────────────────

func _forward_tabletop_click(screen_position: Vector2) -> void:
	"""转发一次地图单击到 HexGrid。
	这是 Tabletop 模式下地图单击的唯一入口，确保一次点击只触发一次 HexGrid 处理。"""
	if hex_grid == null or not hex_grid.has_method("handle_tabletop_mouse_button"):
		return
	if map_viewport == null:
		return
	var hit: Dictionary = _raycast_plane(screen_position)
	if not hit.valid:
		return
	var vp_pos: Vector2 = hit.viewport_position
	_click_forward_count += 1
	hex_grid.handle_tabletop_mouse_button(null, vp_pos)


# ── 滚轮缩放 ─────────────────────────────────────────────────────────────

func _handle_wheel_zoom(uv: Vector2, zoom_in: bool) -> void:
	if map_camera == null or not is_instance_valid(map_camera):
		return
	if not map_camera.has_method("apply_zoom_at"):
		return
	var vs: Vector2 = _logical_viewport_size()
	var viewport_px: Vector2 = Vector2(uv.x * vs.x, uv.y * vs.y)
	if map_camera.has_method("set_camera_viewport_size"):
		map_camera.call("set_camera_viewport_size", vs)
	var zoom_before: float = map_camera.zoom.x
	map_camera.apply_zoom_at(viewport_px, zoom_in)
	var zoom_after: float = map_camera.zoom.x
	if hex_grid != null and hex_grid.has_method("_clamp_camera_position"):
		hex_grid.call("set_tabletop_camera_viewport_size", vs)
		# Zoom changes the visible world extent immediately; clamp in the same input
		# event so the next drag cannot use stale horizontal or vertical limits.
		hex_grid.call("_clamp_camera_position")
		if hex_grid.has_method("debug_tabletop_pan_bounds"):
			hex_grid.call("debug_tabletop_pan_bounds", "zoom")
	if not _zoom_diag_printed:
		_zoom_diag_printed = true
		print("TABLETOP_MAP_ZOOM direction=%s viewport_position=(%.0f,%.0f) camera2d_zoom_before=%.2f camera2d_zoom_after=%.2f" % [
			"up" if zoom_in else "down", viewport_px.x, viewport_px.y, zoom_before, zoom_after
		])
	camera_repositioned.emit()


func _pan_map_camera(screen_delta: Vector2) -> void:
	if map_camera == null or not is_instance_valid(map_camera):
		return
	var vs: Vector2 = _logical_viewport_size()
	var window_size: Vector2 = get_viewport().get_visible_rect().size
	var viewport_delta: Vector2 = screen_delta
	if window_size.x > 0.0 and window_size.y > 0.0 and vs.x > 0.0 and vs.y > 0.0:
		viewport_delta = Vector2(
			screen_delta.x * vs.x / window_size.x,
			screen_delta.y * vs.y / window_size.y
		)
	map_camera.position -= viewport_delta / map_camera.zoom.x
	if hex_grid != null and hex_grid.has_method("_clamp_camera_position"):
		hex_grid.call("set_tabletop_camera_viewport_size", vs)
		hex_grid.call("_clamp_camera_position", screen_delta.x, viewport_delta.x / map_camera.zoom.x)
	camera_repositioned.emit()


# ── Mouse enter/exit ─────────────────────────────────────────────────────

func _set_subviewport_mouse_inside(inside: bool) -> void:
	if map_viewport == null or not is_instance_valid(map_viewport):
		_subviewport_mouse_inside = false
		return
	if inside == _subviewport_mouse_inside:
		return
	_subviewport_mouse_inside = inside
	if inside:
		var ne := InputEventMouseMotion.new()
		ne.position = Vector2(-100, -100)
		ne.global_position = Vector2(-100, -100)
		map_viewport.push_input(ne)
	else:
		var ne := InputEventMouseMotion.new()
		ne.position = Vector2(-200, -200)
		ne.global_position = Vector2(-200, -200)
		map_viewport.push_input(ne)


func _update_mouse_enter_exit(on_plane: bool) -> void:
	if map_viewport == null or not is_instance_valid(map_viewport):
		return
	if on_plane != _was_on_plane:
		_was_on_plane = on_plane
		_set_subviewport_mouse_inside(on_plane)


# ── _input ───────────────────────────────────────────────────────────────

func _input(event: InputEvent) -> void:
	if map_viewport == null or map_plane == null or camera_3d == null:
		return

	# Keyboard
	if event is InputEventKey and event.pressed:
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused == null or not (focused is LineEdit or focused is TextEdit):
			_forward_event_to_map(event, Vector2.ZERO)
			get_viewport().set_input_as_handled()
			return

	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var hit: Dictionary = _raycast_plane(mouse_pos)
	var on_plane: bool = hit.valid
	var vp_pos: Vector2 = hit.viewport_position

	_update_mouse_enter_exit(on_plane)

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton

		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			return

		# SubViewport GUI check
		if mb.pressed and map_viewport != null:
			# The main-window HUD is above the tabletop SubViewport. Never use a
			# stale/independent SubViewport hover result to forward a HUD click.
			# The bridge's release path is the single map-click path below.
			var sub_hovered: Control = map_viewport.gui_get_hovered_control()
			if not _is_pointer_over_blocking_hud() and sub_hovered != null and sub_hovered.mouse_filter != Control.MOUSE_FILTER_IGNORE and sub_hovered.visible:
				_forward_event_to_map(event, vp_pos)
				return

		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				if on_plane and not _is_pointer_over_blocking_hud():
					pointer_press_owner = PointerPressOwner.MAP
					_drag_candidate = true
					_drag_active = false
					_drag_start_mouse = mouse_pos
					_drag_button = mb.button_index
					map_pointer_captured = true
					last_valid_viewport_pos = vp_pos
				else:
					pointer_press_owner = PointerPressOwner.HUD if _is_pointer_over_blocking_hud() else PointerPressOwner.NONE
					_drag_candidate = false
					_drag_active = false
					_drag_button = 0
			else:
				if pointer_press_owner == PointerPressOwner.HUD:
					pointer_press_owner = PointerPressOwner.NONE
					return
				if mb.button_index == _drag_button and _drag_active:
					_drag_active = false
					_drag_candidate = false
					_drag_button = 0
					map_pointer_captured = false
					get_viewport().set_input_as_handled()
				elif mb.button_index == _drag_button and _drag_candidate:
					_drag_candidate = false
					_drag_active = false
					_drag_button = 0
					map_pointer_captured = false
					if mb.button_index == MOUSE_BUTTON_LEFT:
						_forward_tabletop_click(mouse_pos)
					elif mb.button_index == MOUSE_BUTTON_RIGHT:
						_forward_event_to_map(event, vp_pos)
				else:
					if map_pointer_captured:
						if not on_plane:
							vp_pos = last_valid_viewport_pos
						_forward_event_to_map(event, vp_pos)
					map_pointer_captured = false
				pointer_press_owner = PointerPressOwner.NONE
			return

		# Non-left buttons: existing capture logic
		if mb.pressed:
			if on_plane and (mb.button_index == MOUSE_BUTTON_RIGHT):
				map_pointer_captured = true
				if on_plane:
					last_valid_viewport_pos = vp_pos
		else:
			if map_pointer_captured:
				if not on_plane:
					vp_pos = last_valid_viewport_pos
				_forward_event_to_map(event, vp_pos)
			map_pointer_captured = false
		return

	# Mouse motion
	if event is InputEventMouseMotion:
		# Camera drag
		if _drag_candidate or _drag_active:
			var d := mouse_pos.distance_to(_drag_start_mouse)
			if _drag_active or d >= DRAG_START_THRESHOLD_PX:
				if not _drag_active:
					_drag_active = true
				var motion := event as InputEventMouseMotion
				_pan_map_camera(motion.relative)
				get_viewport().set_input_as_handled()
				return
			# Still candidate, below threshold: forward motion as normal
			if on_plane and not _is_pointer_over_blocking_hud():
				last_valid_viewport_pos = vp_pos
				_forward_event_to_map(event, vp_pos)
			return

		# Legacy captured drag
		if map_pointer_captured:
			if on_plane:
				last_valid_viewport_pos = vp_pos
			else:
				vp_pos = last_valid_viewport_pos
			_forward_event_to_map(event, vp_pos)
			get_viewport().set_input_as_handled()
			return

		# Hover
		if on_plane and not _is_pointer_over_blocking_hud():
			last_valid_viewport_pos = vp_pos
			_forward_event_to_map(event, vp_pos)


# ── _unhandled_input ─────────────────────────────────────────────────────

func _unhandled_input(event: InputEvent) -> void:
	if map_viewport == null or map_plane == null or camera_3d == null:
		return

	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var hit: Dictionary = _raycast_plane(mouse_pos)
	var on_plane: bool = hit.valid
	var uv: Vector2 = hit.uv
	var vp_pos: Vector2 = hit.viewport_position

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton

		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			if on_plane and not _is_pointer_over_blocking_hud():
				_handle_wheel_zoom(uv, true)
				get_viewport().set_input_as_handled()
			return

		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			if on_plane and not _is_pointer_over_blocking_hud():
				_handle_wheel_zoom(uv, false)
				get_viewport().set_input_as_handled()
			return

		# PRESS 事件不再直接转发到 HexGrid；
		# 地图单击统一由 _input 在 RELEASE 无拖拽时执行。
		if mb.pressed:
			return


# ── 事件转发（仅用于向 SubViewport 推送非点击事件）─────────────────────

func _forward_event_to_map(event: InputEvent, viewport_position: Vector2) -> void:
	if map_viewport == null:
		return
	var vs: Vector2 = _logical_viewport_size()
	var clamped_pos: Vector2 = Vector2(
		clamp(viewport_position.x, 0.0, vs.x),
		clamp(viewport_position.y, 0.0, vs.y)
	)
	var ne: InputEvent = event.duplicate(true)
	if ne is InputEventMouse:
		ne.position = clamped_pos
		ne.global_position = clamped_pos
	map_viewport.push_input(ne, true)


# ── 清理 ─────────────────────────────────────────────────────────────────

func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_capture()
		_set_subviewport_mouse_inside(false)


func toggle_top_down() -> void:
	is_top_down = not is_top_down
	_update_camera_position()
	camera_repositioned.emit()


func _update_camera_position() -> void:
	if camera_3d == null: return
	var pr: float = deg_to_rad(pitch_degrees if not is_top_down else 90.0)
	camera_3d.fov = camera_fov if not is_top_down else 45.0
	var y: float = camera_distance * sin(pr)
	var z: float = -camera_distance * cos(pr)
	camera_3d.position = _camera_target + Vector3(0.0, y, z)
	camera_3d.look_at_from_position(camera_3d.position, _camera_target)


# ── 点击诊断 ─────────────────────────────────────────────────────────────

func _print_click_diag(mb: InputEventMouseButton, mouse_pos: Vector2, vp_pos: Vector2, is_gui: bool, on_plane: bool) -> void:
	if not _click_diag_printed or DEBUG_TABLETOP_INPUT:
		pass


func _release_capture() -> void:
	map_pointer_captured = false
	_drag_candidate = false
	_drag_active = false
	_drag_button = 0
