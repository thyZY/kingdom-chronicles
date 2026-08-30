class_name HeraldryMarkerHudRow
extends Node2D

const MARKER_SCRIPT := preload("res://scripts/FactionMarker.gd")

var faction_id := "kingdom"
var secondary_emblem_id := ""
var display_name := ""
var marker: FactionMarker
var bar_rect := Rect2(Vector2.ZERO, Vector2(126.0, 8.0))


func configure(next_faction_id: String, next_display_name: String, next_secondary_emblem_id: String = "") -> void:
	faction_id = next_faction_id
	display_name = next_display_name
	secondary_emblem_id = next_secondary_emblem_id
	_ensure_marker()
	marker.set_faction_marker(faction_id)
	marker.set_secondary_emblem(secondary_emblem_id)
	marker.sync_hud_layout(bar_rect, Vector2(22.0, 15.0))
	marker.set_marker_visibility(true)
	queue_redraw()


func _ensure_marker() -> void:
	if marker != null and is_instance_valid(marker):
		return
	marker = MARKER_SCRIPT.new() as FactionMarker
	marker.name = "FactionMarker"
	marker.z_index = 3
	add_child(marker)


func _draw() -> void:
	draw_rect(bar_rect.grow(1.0), Color("#111923"), true)
	draw_rect(bar_rect, Color("#26313f"), true)
	draw_rect(Rect2(bar_rect.position + Vector2(1.0, 1.0), Vector2((bar_rect.size.x - 2.0) * 0.78, bar_rect.size.y - 2.0)), Color("#36A85C"), true)
	draw_string(ThemeDB.fallback_font, Vector2(0.0, 28.0), display_name, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color("#E8EDF5"))
