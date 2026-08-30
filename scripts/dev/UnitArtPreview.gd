extends Node2D

const SAMPLE_SCRIPT := preload("res://scripts/dev/UnitArtPreviewSample.gd")
const HUD_ROW_SCRIPT := preload("res://scripts/dev/HeraldryMarkerHudRow.gd")

var preview_mode := 1
var samples: Array[UnitArtPreviewSample] = []
var mode_label: Label
var heraldry_rows: Array[HeraldryMarkerHudRow] = []

const MODE_NAMES := ["100% asset", "battle default", "map zoom"]
const MODE_SCALES := [1.0, 0.62, 0.34]


func _ready() -> void:
	_build_ui()
	_rebuild_samples()
	_rebuild_heraldry_rows()
	queue_redraw()


func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "PreviewControls"
	add_child(canvas)
	var panel := PanelContainer.new()
	panel.position = Vector2(18.0, 12.0)
	panel.size = Vector2(500.0, 42.0)
	canvas.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	for i in range(3):
		var button := Button.new()
		button.text = MODE_NAMES[i]
		button.pressed.connect(_set_preview_mode.bind(i))
		row.add_child(button)
	mode_label = Label.new()
	mode_label.text = "  mode: battle default"
	row.add_child(mode_label)


func _set_preview_mode(next_mode: int) -> void:
	preview_mode = clampi(next_mode, 0, MODE_SCALES.size() - 1)
	if mode_label != null:
		mode_label.text = "  mode: %s" % MODE_NAMES[preview_mode]
	_rebuild_samples()
	queue_redraw()


func _rebuild_samples() -> void:
	for sample: UnitArtPreviewSample in samples:
		if is_instance_valid(sample):
			sample.queue_free()
	samples.clear()
	var specs := [
		{"asset_id": "kingdom_guard", "display_name": "王国护卫", "faction": "kingdom"},
		{"asset_id": "kingdom_recruit", "display_name": "王国新兵", "faction": "kingdom"},
		{"asset_id": "pikeman", "display_name": "长枪兵", "faction": "kingdom"},
		{"asset_id": "capital_pikeman", "display_name": "都城长枪兵", "faction": "kingdom"},
		{"asset_id": "javelin_hunter", "display_name": "飞矛猎手", "faction": "clan"},
		{"asset_id": "novice_archer", "display_name": "见习弓箭手", "faction": "kingdom"},
		{"asset_id": "kingdom_mage", "display_name": "王国法师", "faction": "kingdom"},
		{"asset_id": "engineer", "display_name": "工程师", "faction": "kingdom"},
		{"asset_id": "clan_engineer", "display_name": "氏族工程师", "faction": "clan"},
		{"asset_id": "rainforest_frontier", "display_name": "雨林边境军", "faction": "kingdom"},
	]
	for i in range(specs.size()):
		var sample := SAMPLE_SCRIPT.new() as UnitArtPreviewSample
		add_child(sample)
		sample.configure(specs[i])
		sample.position = Vector2(88.0 + float(i % 6) * 158.0, 225.0 + float(i / 6) * 240.0)
		sample.set_preview_scale(MODE_SCALES[preview_mode])
		samples.append(sample)


func _rebuild_heraldry_rows() -> void:
	for row: HeraldryMarkerHudRow in heraldry_rows:
		if is_instance_valid(row):
			row.queue_free()
	heraldry_rows.clear()
	var specs := [
		{"faction": "kingdom", "name": "Limoya / Daphne primary"},
		{"faction": "clan", "name": "Chago / World Tree primary"},
		{"faction": "kingdom", "name": "Limoya + Jaye secondary", "secondary": "jaye"},
	]
	for i in range(specs.size()):
		var row := HUD_ROW_SCRIPT.new() as HeraldryMarkerHudRow
		add_child(row)
		row.position = Vector2(490.0, 405.0 + float(i) * 45.0)
		row.configure(String(specs[i]["faction"]), String(specs[i]["name"]), String(specs[i].get("secondary", "")))
		heraldry_rows.append(row)


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("#0d1118"), true)
	draw_string(ThemeDB.fallback_font, Vector2(20.0, 78.0), "Unit Art Preview  |  V2.2 static runtime integration  |  STATIC_FALLBACK", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, Color("#f1f4fa"))
	_draw_panel(Rect2(24.0, 100.0, 202.0, 215.0), "A  transparent / alpha", Color("#252b35"), "checkerboard reveals edges")
	_draw_panel(Rect2(239.0, 100.0, 202.0, 215.0), "B  grass terrain", Color("#315c3e"), "battlefield default")
	_draw_panel(Rect2(454.0, 100.0, 202.0, 215.0), "C  rainforest terrain", Color("#1c3b30"), "green border contrast")
	_draw_panel(Rect2(24.0, 345.0, 202.0, 215.0), "D  city-adjacent", Color("#4a4b4b"), "kingdom marker remains visible")
	_draw_panel(Rect2(454.0, 345.0, 472.0, 215.0), "E  adjacent enemy / ally", Color("#293442"), "primary faction marker + optional Jaye secondary")
	draw_string(ThemeDB.fallback_font, Vector2(480.0, 378.0), "Formal marker layout: [emblem][HP bar]", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color("#F0C96A"))
	_draw_terrain_details()


func _draw_panel(rect: Rect2, title: String, color: Color, subtitle: String) -> void:
	draw_rect(rect, Color("#080b10"), true)
	draw_rect(rect.grow(-2.0), color, true)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(10.0, 22.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 14, Color("#f4f7fb"))
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(10.0, rect.size.y - 10.0), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, Color("#c3ccd8"))


func _draw_terrain_details() -> void:
	# Simple development-only context shapes; these are not production art.
	for x in range(32, 222, 24):
		for y in range(112, 300, 24):
			if int(x / 24 + y / 24) % 2 == 0:
				draw_rect(Rect2(x, y, 12, 12), Color(1, 1, 1, 0.035), true)
	for center in [Vector2(270, 260), Vector2(350, 135), Vector2(610, 265), Vector2(575, 135)]:
		draw_circle(center, 18.0, Color("#173b2b"))
		draw_circle(center + Vector2(8, -8), 12.0, Color("#24553a"))
	for rect in [Rect2(48, 390, 80, 34), Rect2(128, 430, 62, 40), Rect2(30, 500, 110, 24)]:
		draw_rect(rect, Color("#6d6c63"), true)
	draw_line(Vector2(476, 550), Vector2(900, 390), Color("#d95c5c", 0.22), 2.0)


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match (event as InputEventKey).keycode:
		KEY_1:
			_set_preview_mode(0)
		KEY_2:
			_set_preview_mode(1)
		KEY_3:
			_set_preview_mode(2)
