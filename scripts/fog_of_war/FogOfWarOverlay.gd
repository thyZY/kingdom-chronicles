class_name FogOfWarOverlay
extends Node2D

var controller: FogOfWarController
var grid: HexGrid
var transition_alpha: Dictionary = {}
var _overlay_keys: Array[String] = []
var _overlay_index_by_key: Dictionary = {}
var _overlay_state_colors: Array[Color] = []
var _overlay_multimesh: MultiMesh
var _overlay_instance: MultiMeshInstance2D

func setup(owner_grid: HexGrid, fog_controller: FogOfWarController) -> void:
	grid = owner_grid
	controller = fog_controller
	z_index = 20
	_rebuild_overlay_cache()

func refresh(perf: Dictionary = {}) -> void:
	var refresh_start_usec: int = Time.get_ticks_usec()
	var cache_rebuilt: bool = false
	if grid != null and _overlay_keys.size() != grid.tile_nodes.size():
		_rebuild_overlay_cache()
		cache_rebuilt = true
	var changed_cells: int = 0
	var processed_cells: int = 0
	var keys_to_update: Array = controller.last_changed_visible_cells.keys()
	if cache_rebuilt:
		keys_to_update = _overlay_keys
	for key_value: Variant in keys_to_update:
		var key: String = String(key_value)
		var index: int = int(_overlay_index_by_key.get(key, -1))
		if index < 0 or index >= _overlay_state_colors.size():
			continue
		processed_cells += 1
		var state := controller.get_cell_visibility_key(key)
		var color := _color_for_visibility(state)
		if _overlay_state_colors[index] == color:
			continue
		_overlay_state_colors[index] = color
		_overlay_multimesh.set_instance_color(index, color)
		changed_cells += 1
	var overlay_us: int = Time.get_ticks_usec() - refresh_start_usec
	if not perf.is_empty():
		perf["overlay_cells_processed"] = processed_cells
		perf["overlay_changed_cells"] = changed_cells
		perf["overlay_draw_polygons"] = 0
		perf["overlay_us"] = overlay_us
		perf["queue_redraw_us"] = 0
		print("[FogPerfDraw] refresh_id=%d overlay_cells=%d processed_cells=%d changed_cells=%d draw_polygons=0 multimesh_instances=%d overlay_ms=%.3f" % [
			int(perf.get("refresh_id", 0)),
			_overlay_keys.size(),
			processed_cells,
			changed_cells,
			_overlay_keys.size(),
			float(overlay_us) / 1000.0,
		])

func _rebuild_overlay_cache() -> void:
	_overlay_keys.clear()
	_overlay_index_by_key.clear()
	_overlay_state_colors.clear()
	if _overlay_instance != null and is_instance_valid(_overlay_instance):
		_overlay_instance.queue_free()
		_overlay_instance = null
	if grid == null:
		return

	var mesh := ArrayMesh.new()
	var vertices := PackedVector2Array()
	for point_index in 6:
		vertices.append(Vector2(grid.hex_size, 0.0).rotated(PI / 3.0 * point_index + PI / 6.0))
	var indices := PackedInt32Array([0, 1, 2, 0, 2, 3, 0, 3, 4, 0, 4, 5])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	_overlay_multimesh = MultiMesh.new()
	_overlay_multimesh.transform_format = MultiMesh.TRANSFORM_2D
	_overlay_multimesh.use_colors = true
	_overlay_multimesh.mesh = mesh
	_overlay_multimesh.instance_count = grid.tile_nodes.size()
	var initial_color := _color_for_visibility(FogOfWarController.CellVisibility.UNEXPLORED)
	for key_value: Variant in grid.tile_nodes.keys():
		var key := String(key_value)
		var tile := grid.tile_nodes[key] as HexTile
		if tile == null:
			continue
		var index: int = _overlay_keys.size()
		_overlay_keys.append(key)
		_overlay_index_by_key[key] = index
		_overlay_state_colors.append(initial_color)
		_overlay_multimesh.set_instance_transform_2d(index, Transform2D(0.0, tile.position))
		_overlay_multimesh.set_instance_color(index, initial_color)

	_overlay_multimesh.instance_count = _overlay_keys.size()
	_overlay_instance = MultiMeshInstance2D.new()
	_overlay_instance.name = "FogOverlayMultiMesh"
	_overlay_instance.multimesh = _overlay_multimesh
	_overlay_instance.z_index = 0
	add_child(_overlay_instance)

func _color_for_visibility(state: FogOfWarController.CellVisibility) -> Color:
	if state == FogOfWarController.CellVisibility.VISIBLE:
		return Color(1.0, 1.0, 1.0, 0.0)
	if state == FogOfWarController.CellVisibility.UNEXPLORED:
		# This is an information boundary, not merely a darkened map treatment.
		# Keep it pure black so terrain seams and hex borders cannot leak through.
		return Color(0.0, 0.0, 0.0, 1.0)
	return Color(0.035, 0.055, 0.085, 0.50)
