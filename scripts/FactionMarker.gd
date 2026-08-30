class_name FactionMarker
extends Node2D

## Small, independent faction-identification layer.
## It lives under UnitScreenVisualProxy and is laid out immediately to the
## left of the proxy's HP bar. Formal PNGs are the only visual source: there
## are no K/C/J letter placeholders in the production path.

const FACTION_TEXTURE_PATHS := {
	"kingdom": [
		"res://assets/ui/heraldry/limoya/limoya_emblem_runtime.png",
		"res://assets/ui/heraldry/limoya/limoya_emblem_master.png",
	],
	"clan": [
		"res://assets/ui/heraldry/chago/chago_world_tree_emblem_runtime.png",
		"res://assets/ui/heraldry/chago/chago_world_tree_emblem_master.png",
	],
}
const SECONDARY_TEXTURE_PATHS := {
	"jaye": [
		"res://assets/ui/heraldry/jaye/jaye_golden_sunwheel_runtime.png",
		"res://assets/ui/heraldry/jaye/jaye_golden_sunwheel_master.png",
	],
}
const HUD_METRICS := preload("res://scripts/BattleHudMetrics.gd")

const KINGDOM_COLOR := Color("#173B6C")
const CLAN_COLOR := Color("#284A32")
const OUTLINE_COLOR := Color("#111923")

var faction_id := "unknown"
var secondary_emblem_id := ""
var marker_texture: Texture2D
var secondary_texture: Texture2D
var marker_rect := Rect2(Vector2(-10.0, -6.0), Vector2(18.0, 13.0))
var _marker_requested_visible := false


func set_faction_marker(next_faction_id: String) -> void:
	faction_id = normalize_faction_id(next_faction_id)
	marker_texture = _load_first_texture(FACTION_TEXTURE_PATHS.get(faction_id, []))
	_update_visibility()
	queue_redraw()


func set_secondary_emblem(next_emblem_id: String) -> void:
	secondary_emblem_id = normalize_secondary_emblem_id(next_emblem_id)
	secondary_texture = _load_first_texture(SECONDARY_TEXTURE_PATHS.get(secondary_emblem_id, []))
	queue_redraw()


func sync_layout(body_size: Vector2, _has_general: bool = false) -> void:
	var bar_width := HUD_METRICS.UNIT_BAR_WIDTH
	var bar_height := HUD_METRICS.UNIT_BAR_HEIGHT
	var bar_y := -body_size.y - HUD_METRICS.HUD_TOP_OFFSET
	sync_hud_layout(HUD_METRICS.row_bar_rect(bar_width, bar_height, bar_y), HUD_METRICS.FACTION_MARKER_SIZE)


func sync_hud_layout(bar_rect: Rect2, desired_marker_size: Vector2 = HUD_METRICS.FACTION_MARKER_SIZE) -> void:
	var marker_position := Vector2(
		bar_rect.position.x - desired_marker_size.x - HUD_METRICS.HUD_BADGE_GAP,
		bar_rect.position.y + (bar_rect.size.y - desired_marker_size.y) * 0.5
	)
	marker_rect = Rect2(marker_position, desired_marker_size)
	queue_redraw()


func set_marker_visibility(value: bool) -> void:
	_marker_requested_visible = value
	_update_visibility()


func _update_visibility() -> void:
	# Unknown/neutral units have no formal emblem yet; hiding is safer than
	# falsely assigning them to Limoya or Chago.
	visible = _marker_requested_visible and marker_texture != null and faction_id != "unknown"


func _draw() -> void:
	if not visible or marker_texture == null:
		return
	var background := KINGDOM_COLOR if faction_id == "kingdom" else CLAN_COLOR
	draw_rect(marker_rect.grow(1.0), OUTLINE_COLOR, true)
	draw_rect(marker_rect, background, true)
	var inner_rect := marker_rect.grow(-1.5)
	_draw_texture_keep_aspect(marker_texture, inner_rect, 0.88)
	if secondary_texture != null and secondary_emblem_id == "jaye":
		var badge_size := minf(marker_rect.size.x, marker_rect.size.y) * 0.44
		var badge_rect := Rect2(
			marker_rect.end - Vector2(badge_size + 0.5, badge_size + 0.5),
			Vector2(badge_size, badge_size)
		)
		draw_rect(badge_rect.grow(0.8), OUTLINE_COLOR, true)
		draw_rect(badge_rect, Color("#20365C"), true)
		_draw_texture_keep_aspect(secondary_texture, badge_rect.grow(-0.8), 0.90)


func _draw_texture_keep_aspect(texture: Texture2D, destination: Rect2, fill_ratio: float) -> void:
	if texture == null or destination.size.x <= 0.0 or destination.size.y <= 0.0:
		return
	var texture_size := Vector2(texture.get_width(), texture.get_height())
	var available := destination.size * clampf(fill_ratio, 0.1, 1.0)
	var scale_factor := minf(available.x / texture_size.x, available.y / texture_size.y)
	var fitted_size := texture_size * scale_factor
	var fitted_rect := Rect2(
		destination.position + (destination.size - fitted_size) * 0.5,
		fitted_size
	)
	draw_texture_rect(texture, fitted_rect, false)


func _load_first_texture(paths: Array) -> Texture2D:
	for path_variant in paths:
		var path := String(path_variant)
		if ResourceLoader.exists(path):
			var loaded := load(path) as Texture2D
			if loaded != null:
				return loaded
	return null


static func normalize_faction_id(raw_faction_id: String) -> String:
	var value := raw_faction_id.to_lower()
	if value in ["kingdom", "ally", "limoya", "jaye", "jaye_bridge_army", "jaye_dense_forest_army", "herman_border_army"]:
		return "kingdom"
	if value in ["clan", "enemy", "tribal", "chago", "semu", "clan_ai", "clan_river_guard_1", "clan_southeast_garrison", "clan_southwest_garrison"]:
		return "clan"
	return "unknown"


static func normalize_secondary_emblem_id(raw_emblem_id: String) -> String:
	var value := raw_emblem_id.to_lower()
	return "jaye" if value in ["jaye", "house_jaye", "jaye_sunwheel", "golden_sunwheel"] else ""


static func secondary_emblem_for_unit(unit_id: String) -> String:
	return "jaye" if unit_id == "stone_tower_knight" else ""
