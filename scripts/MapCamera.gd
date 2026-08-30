extends Camera2D
class_name MapCamera

@export var min_zoom: float = 0.4
@export var max_zoom: float = 6.0
@export var zoom_step: float = 1.12
@export_range(0.0, 0.5, 0.01) var left_overscroll_ratio: float = 0.22
@export_range(0.0, 0.5, 0.01) var right_overscroll_ratio: float = 0.24
@export_range(0.0, 0.5, 0.01) var top_overscroll_ratio: float = 0.17
@export_range(0.0, 0.6, 0.01) var bottom_overscroll_ratio: float = 0.34
@export var minimum_left_overscroll_px: float = 96.0
@export var minimum_right_overscroll_px: float = 150.0
@export var minimum_top_overscroll_px: float = 72.0
@export var minimum_bottom_overscroll_px: float = 190.0

var is_panning: bool = false
var initial_zoom: float = 1.0
var _zoom_diag_printed: bool = false
var _cinematic_follow_target: Node2D = null
var _cinematic_input_locked := false
var _cinematic_follow_smoothing := 9.0
var _cinematic_trace_pending := false
var _cinematic_trace_request_usec := 0
var _cinematic_trace_start_position := Vector2.ZERO
var cinematic_position_clamp: Callable = Callable()
var camera_viewport_size := Vector2.ZERO


func _ready() -> void:
	make_current()
	initial_zoom = zoom.x
	min_zoom = 0.4
	max_zoom = 6.0


func set_zoom_limits(p_min_zoom: float, p_max_zoom: float) -> void:
	min_zoom = p_min_zoom
	max_zoom = p_max_zoom


func set_camera_viewport_size(viewport_size: Vector2) -> void:
	camera_viewport_size = viewport_size if viewport_size.x > 0.0 and viewport_size.y > 0.0 else Vector2.ZERO


func _effective_viewport_size() -> Vector2:
	return camera_viewport_size if camera_viewport_size.x > 0.0 and camera_viewport_size.y > 0.0 else get_viewport_rect().size


func overscroll_padding_pixels(viewport_size: Vector2) -> Vector4:
	return Vector4(
		maxf(minimum_left_overscroll_px, viewport_size.x * left_overscroll_ratio),
		maxf(minimum_right_overscroll_px, viewport_size.x * right_overscroll_ratio),
		maxf(minimum_top_overscroll_px, viewport_size.y * top_overscroll_ratio),
		maxf(minimum_bottom_overscroll_px, viewport_size.y * bottom_overscroll_ratio)
	)


func overscroll_padding_world(viewport_size: Vector2) -> Vector4:
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return Vector4.ZERO
	var padding := overscroll_padding_pixels(viewport_size)
	return Vector4(
		padding.x / maxf(zoom.x, 0.001),
		padding.y / maxf(zoom.x, 0.001),
		padding.z / maxf(zoom.y, 0.001),
		padding.w / maxf(zoom.y, 0.001)
	)


func clamp_from_hex_grid() -> void:
	var grid := get_node_or_null("../HexGrid")
	if grid != null and grid.has_method("_clamp_camera_position"):
		grid.call("_clamp_camera_position")


func focus_world_position(target_position: Vector2, duration: float = 0.65) -> void:
	is_panning = false
	if cinematic_position_clamp.is_valid():
		target_position = cinematic_position_clamp.call(target_position)
	var tween: Tween = create_tween()
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position", target_position, duration)


func begin_cinematic_follow(target: Node2D, smoothing: float = 9.0) -> void:
	_cinematic_follow_target = target
	_cinematic_follow_smoothing = maxf(0.1, smoothing)
	_cinematic_input_locked = true
	is_panning = false
	_cinematic_trace_pending = true
	_cinematic_trace_request_usec = Time.get_ticks_usec()
	_cinematic_trace_start_position = position
	print("[CinematicTrace] camera_request usec=%d position=%s" % [_cinematic_trace_request_usec, str(position)])


func end_cinematic_follow() -> void:
	_cinematic_follow_target = null
	_cinematic_input_locked = false


func set_cinematic_input_locked(value: bool) -> void:
	_cinematic_input_locked = value
	if value:
		is_panning = false


func _process(delta: float) -> void:
	if _cinematic_follow_target == null or not is_instance_valid(_cinematic_follow_target):
		return
	var follow_weight := 1.0 - exp(-_cinematic_follow_smoothing * delta)
	var next_position := position.lerp(_cinematic_follow_target.global_position, follow_weight)
	if cinematic_position_clamp.is_valid():
		next_position = cinematic_position_clamp.call(next_position)
	if _cinematic_trace_pending and next_position.distance_squared_to(_cinematic_trace_start_position) > 0.0001:
		_cinematic_trace_pending = false
		print("[CinematicTrace] camera_first_position_change usec=%d elapsed_usec=%d position=%s" % [Time.get_ticks_usec(), Time.get_ticks_usec() - _cinematic_trace_request_usec, str(next_position)])
	position = next_position


func _input(event: InputEvent) -> void:
	if _cinematic_input_locked:
		is_panning = false
		return
	if _is_pointer_over_ui_blocker():
		if is_panning:
			is_panning = false
		return

	if event is InputEventMouseButton:
		var mouse_button: InputEventMouseButton = event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_MIDDLE:
			is_panning = mouse_button.pressed
			get_viewport().set_input_as_handled()
			return

		if mouse_button.button_index == MOUSE_BUTTON_LEFT and Input.is_key_pressed(KEY_SPACE):
			is_panning = mouse_button.pressed
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseMotion and is_panning:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		position -= motion.relative / zoom.x
		clamp_from_hex_grid()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _cinematic_input_locked:
		is_panning = false
		get_viewport().set_input_as_handled()
		return
	if _is_pointer_over_ui_blocker():
		is_panning = false
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton:
		var mouse_button: InputEventMouseButton = event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_MIDDLE:
			is_panning = mouse_button.pressed
			get_viewport().set_input_as_handled()
			return

		if mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_apply_zoom(zoom.x * zoom_step)
			get_viewport().set_input_as_handled()
			return

		if mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_apply_zoom(zoom.x / zoom_step)
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseMotion and is_panning:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		position -= motion.relative / zoom.x
		clamp_from_hex_grid()
		get_viewport().set_input_as_handled()


func apply_zoom_at(viewport_position: Vector2, zoom_in: bool) -> void:
	"""Zoom around a SubViewport pixel position."""
	var old_zoom: float = zoom.x
	var target_zoom: float = old_zoom * zoom_step if zoom_in else old_zoom / zoom_step
	var clamped_zoom: float = clamp(target_zoom, min_zoom, max_zoom)
	if is_equal_approx(clamped_zoom, old_zoom):
		return

	var viewport_center: Vector2 = _effective_viewport_size() * 0.5
	var world_before: Vector2 = (viewport_position - viewport_center) / old_zoom + position
	zoom = Vector2(clamped_zoom, clamped_zoom)
	var world_after: Vector2 = (viewport_position - viewport_center) / clamped_zoom + position
	position += world_before - world_after
	clamp_from_hex_grid()

	if not _zoom_diag_printed:
		_zoom_diag_printed = true
		print("MAP_ZOOM_STATE current=%.2f min=%.2f max=%.2f" % [
			zoom.x, min_zoom, max_zoom
		])


func _apply_zoom(target_zoom: float) -> void:
	var clamped_zoom: float = clamp(target_zoom, min_zoom, max_zoom)
	if is_equal_approx(clamped_zoom, zoom.x):
		return

	var mouse_before: Vector2 = get_global_mouse_position()
	zoom = Vector2(clamped_zoom, clamped_zoom)
	var mouse_after: Vector2 = get_global_mouse_position()
	position += mouse_before - mouse_after
	clamp_from_hex_grid()

	if not _zoom_diag_printed:
		_zoom_diag_printed = true
		print("MAP_ZOOM_STATE current=%.2f min=%.2f max=%.2f" % [
			zoom.x, min_zoom, max_zoom
		])


func _is_pointer_over_ui_blocker() -> bool:
	var mouse_position: Vector2 = get_viewport().get_mouse_position()
	for node: Node in get_tree().get_nodes_in_group("ui_blocks_map"):
		var control: Control = node as Control
		if control == null or not control.visible:
			continue
		if control.get_global_rect().has_point(mouse_position):
			return true
	return false
