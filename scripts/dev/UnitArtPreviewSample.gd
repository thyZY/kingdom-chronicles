class_name UnitArtPreviewSample
extends Node2D

const FACTION_MARKER_SCRIPT := preload("res://scripts/FactionMarker.gd")
const UNIT_MARKER_SCRIPT := preload("res://scripts/UnitMarker.gd")

var asset_id := ""
var display_name := ""
var faction_id := "unknown"
var secondary_emblem_id := ""
var texture: Texture2D
var body_size := Vector2(112.0, 112.0)
var state_text := "STATIC MASTER NOT GENERATED"
var terrain_name := ""
var faction_marker: FactionMarker
var runtime_texture_path := ""
var display_scale_group := "standard_infantry"
var display_scale_multiplier := 1.0


func configure(spec: Dictionary) -> void:
	asset_id = String(spec.get("asset_id", ""))
	display_name = String(spec.get("display_name", asset_id))
	faction_id = String(spec.get("faction", "unknown"))
	secondary_emblem_id = String(spec.get("secondary_emblem", ""))
	terrain_name = String(spec.get("terrain", ""))
	runtime_texture_path = UNIT_MARKER_SCRIPT.idle_texture_path_for_unit_id(asset_id)
	display_scale_group = UNIT_MARKER_SCRIPT.display_scale_group_for_unit_id(asset_id)
	var runtime_entry := UNIT_MARKER_SCRIPT._v22_static_runtime_entry(asset_id)
	display_scale_multiplier = UNIT_MARKER_SCRIPT.display_scale_multiplier_for_config(runtime_entry) if not runtime_entry.is_empty() else 1.0
	texture = _load_preview_texture(asset_id, runtime_texture_path)
	state_text = "STATIC FALLBACK RUNTIME" if texture != null and not runtime_texture_path.is_empty() else ("LEGACY REFERENCE" if texture != null else "STATIC MASTER NOT GENERATED")
	_ensure_marker()
	faction_marker.set_faction_marker(faction_id)
	faction_marker.set_secondary_emblem(secondary_emblem_id)
	faction_marker.sync_layout(body_size * display_scale_multiplier)
	faction_marker.set_marker_visibility(true)
	queue_redraw()


func set_preview_scale(value: float) -> void:
	scale = Vector2.ONE * value


func _ensure_marker() -> void:
	if faction_marker != null and is_instance_valid(faction_marker):
		return
	faction_marker = FACTION_MARKER_SCRIPT.new() as FactionMarker
	faction_marker.name = "FactionMarker"
	faction_marker.z_index = 3
	add_child(faction_marker)


func _load_preview_texture(id: String, preferred_path: String) -> Texture2D:
	var candidates := [
		preferred_path,
		"res://assets/units/%s/runtime/%s_static_v22_runtime.png" % [id, id],
		"res://assets/units/%s/runtime/%s_static_v21_temporary_runtime.png" % [id, id],
		"res://assets/units_candidates/chapter1_v22/%s/master/%s_static_master_v22.png" % [id, id],
		"res://assets/units/%s/master/%s_idle_00_master.png" % [id, id],
		"res://assets/units/%s/runtime/%s_idle_00_runtime.png" % [id, id],
	]
	for path: String in candidates:
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null


func _draw() -> void:
	var render_size := body_size * display_scale_multiplier
	var body_rect := Rect2(Vector2(-render_size.x * 0.5, -render_size.y), render_size)
	if texture != null:
		draw_texture_rect(texture, body_rect, false)
	else:
		var fill := Color("#244f8f") if faction_id == "kingdom" else (Color("#1c5135") if faction_id == "clan" else Color("#5a466e"))
		draw_rect(body_rect, Color("#141a24"), true)
		draw_rect(body_rect.grow(-4.0), fill, true)
		draw_line(Vector2(-body_size.x * 0.28, -body_size.y * 0.72), Vector2(body_size.x * 0.28, -body_size.y * 0.72), Color(1, 1, 1, 0.35), 3.0)
		draw_line(Vector2(-body_size.x * 0.18, -body_size.y * 0.45), Vector2(body_size.x * 0.18, -body_size.y * 0.45), Color(1, 1, 1, 0.25), 2.0)
	var font := ThemeDB.fallback_font
	if texture == null:
		draw_string(font, Vector2(-body_size.x * 0.42, -body_size.y * 0.08), "NO MASTER", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color(1, 1, 1, 0.85))
	var bar_y := -render_size.y - 14.0
	draw_rect(Rect2(-render_size.x * 0.5, bar_y, render_size.x, 5.0), Color("#11151c"), true)
	draw_rect(Rect2(-render_size.x * 0.5 + 1.0, bar_y + 1.0, render_size.x - 2.0, 3.0), Color("#36a85c"), true)
	draw_string(font, Vector2(-render_size.x * 0.5, 20.0), display_name, HORIZONTAL_ALIGNMENT_LEFT, render_size.x, 13, Color("#e8edf5"))
	draw_string(font, Vector2(-render_size.x * 0.5, 37.0), "%s  |  %s  |  x%.2f" % [asset_id, display_scale_group, display_scale_multiplier], HORIZONTAL_ALIGNMENT_LEFT, render_size.x, 9, Color("#aeb9c9"))
