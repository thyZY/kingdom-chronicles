class_name MapEditorDocument
extends RefCounted

const VISUAL_RECT_HELPER := preload("res://scripts/VisualRectHexMapHelper.gd")
const MIN_DIMENSION: int = 10
const MAX_DIMENSION: int = 120
const EDITOR_MAP_DIRECTORY: String = "res://data/maps/editor_maps"
const DEFAULT_LAYOUT: String = "pointy_top"
const DEFAULT_COORDINATE_SYSTEM: String = "axial"

var data: Dictionary = {}
var path: String = ""


static func offset_to_axial(col: int, row: int) -> Vector2i:
	return VISUAL_RECT_HELPER.offset_to_axial(col, row)


static func tile_key(q: int, r: int) -> String:
	return "%d,%d" % [q, r]


static func sanitize_dimension(value: Variant) -> int:
	return clampi(int(value), MIN_DIMENSION, MAX_DIMENSION)


static func rectangular_tile_records(width: int, height: int, terrain_id: String) -> Array:
	var records: Array = []
	var safe_width: int = sanitize_dimension(width)
	var safe_height: int = sanitize_dimension(height)
	for row: int in range(safe_height):
		for col: int in range(safe_width):
			var axial: Vector2i = VISUAL_RECT_HELPER.offset_to_axial(col, row)
			records.append({
				"q": axial.x,
				"r": axial.y,
				"terrain": terrain_id,
				"road": false
			})
	return records


static func default_map_data(map_name: String, width: int, height: int, terrain_id: String) -> Dictionary:
	var safe_width: int = sanitize_dimension(width)
	var safe_height: int = sanitize_dimension(height)
	var result: Dictionary = {
		"name": map_name.strip_edges() if not map_name.strip_edges().is_empty() else "新地图",
		"layout": DEFAULT_LAYOUT,
		"coordinate_system": DEFAULT_COORDINATE_SYSTEM,
		"width": safe_width,
		"height": safe_height,
		"tiles": rectangular_tile_records(safe_width, safe_height, terrain_id),
		"edges": [],
		"cities": [],
		"initial_units": [],
		"provinces": []
	}
	result.merge(VISUAL_RECT_HELPER.layout_metadata(safe_width, safe_height))
	return result


static func normalize_map_data(raw: Dictionary) -> Dictionary:
	var normalized: Dictionary = raw.duplicate(true)
	normalized["layout"] = String(normalized.get("layout", DEFAULT_LAYOUT))
	normalized["coordinate_system"] = String(normalized.get("coordinate_system", DEFAULT_COORDINATE_SYSTEM))
	normalized["width"] = sanitize_dimension(normalized.get("width", 50))
	normalized["height"] = sanitize_dimension(normalized.get("height", 50))
	if not normalized.has("valid_cell_layout"):
		normalized["valid_cell_layout"] = VISUAL_RECT_HELPER.LAYOUT_ID
	if not normalized.has("logical_width"):
		normalized["logical_width"] = normalized["width"]
	if not normalized.has("logical_height"):
		normalized["logical_height"] = normalized["height"]
	if not normalized.has("name") or String(normalized.get("name", "")).strip_edges().is_empty():
		normalized["name"] = "未命名地图"
	# Older editor files used a temporary `units` key.  Keep it available for
	# one migration pass, while all future writes use the formal runtime key.
	if not normalized.has("initial_units") and typeof(normalized.get("units", null)) == TYPE_ARRAY:
		normalized["initial_units"] = normalized["units"]
	for key: String in ["tiles", "edges", "cities", "initial_units", "provinces"]:
		if typeof(normalized.get(key, null)) != TYPE_ARRAY:
			normalized[key] = []
	return normalized


func create_new(map_name: String, width: int, height: int, terrain_id: String) -> void:
	data = default_map_data(map_name, width, height, terrain_id)
	path = ""


func load_from_path(map_path: String) -> bool:
	if not FileAccess.file_exists(map_path):
		return false
	var file: FileAccess = FileAccess.open(map_path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	data = normalize_map_data(parsed as Dictionary)
	path = map_path
	return true


func save_to_path(map_path: String = "") -> bool:
	var target_path: String = map_path if not map_path.is_empty() else path
	if target_path.is_empty():
		return false
	var absolute_directory: String = ProjectSettings.globalize_path(target_path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(absolute_directory)
	var file: FileAccess = FileAccess.open(target_path, FileAccess.WRITE)
	if file == null:
		return false
	data = normalize_map_data(data)
	file.store_string(JSON.stringify(data, "\t"))
	path = target_path
	return true


func valid_tile_keys() -> Dictionary:
	var keys: Dictionary = {}
	var tiles_value: Variant = data.get("tiles", [])
	if typeof(tiles_value) != TYPE_ARRAY:
		return keys
	for item: Variant in tiles_value as Array:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var tile: Dictionary = item as Dictionary
		keys[tile_key(int(tile.get("q", 0)), int(tile.get("r", 0)))] = true
	return keys


func map_display_name() -> String:
	return String(data.get("name", "未命名地图"))
