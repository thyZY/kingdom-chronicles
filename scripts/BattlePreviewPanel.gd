extends Control
class_name BattlePreviewPanel

signal preview_cleared
signal details_opened
signal bottom_dock_layout_changed
enum BattleHudMode { HIDDEN, UNIT_COMPACT, COMBAT_EXPANDED }

const DRAWER_SCRIPT := preload("res://scripts/BattleDetailDrawer.gd")
const GENERAL_PANEL_SCRIPT := preload("res://scripts/generals/GeneralPanel.gd")
const DEBUG_BATTLE_LAYOUT := false
const COLUMN_GAP := 10.0
const CENTER_COLUMN_RATIO := 0.34
const CENTER_COLUMN_MIN := 180.0
const CENTER_COLUMN_MAX := 360.0
const COMPACT_MIN_DOCK_HEIGHT := 136.0
const DOCK_CONTENT_VERTICAL_MARGIN := 16.0
const SURFACE_VERTICAL_MARGIN := 18.0
const COMPACT_SLOT_GAP := 12.0

var attacker: Variant = null
var defender: Variant = null
var attack_preview: Dictionary = {}
var counter_preview: Dictionary = {}
var can_counter := false
var preview_active := false
var city_info: Dictionary = {}
var target_city_info: Dictionary = {}
var general_registry: GeneralRegistry = null
var hud_mode: BattleHudMode = BattleHudMode.HIDDEN
var read_only := false

var _surface: PanelContainer
var _attacker_body: VBoxContainer
var _summary_body: VBoxContainer
var _defender_body: VBoxContainer
var _compact_root: Control
var _compact_body: VBoxContainer
var _compact_action_row: HBoxContainer
var _unit_info_slot: Control
var _action_slot: Control
var _attacker_hp: ProgressBar
var _defender_hp: ProgressBar
var _attack_damage: Label
var _counter_damage: Label
var _attack_crit: Label
var _attack_hit: Label
var _details_button: Button
var _undo_button: Button
var _action_row: HBoxContainer
var _drawer: Control
var _general_panel: GeneralPanel
var _attacker_section: Panel
var _summary_section: Control
var _defender_section: Panel
var _center_slot: Control
var _summary_view: Panel
var _columns: Control
var _last_layout_debug_signature := ""

const COLOR_TEXT := Color(0.92, 0.93, 0.96)
const COLOR_MUTED := Color(0.66, 0.70, 0.76)
const COLOR_ATTACK := Color(0.78, 0.46, 0.34)
const COLOR_COUNTER := Color(0.78, 0.66, 0.40)
const COLOR_PHYSICAL := Color(0.82, 0.70, 0.43)
const COLOR_MAGIC := Color(0.50, 0.67, 0.78)
const COLOR_HIT := Color(0.78, 0.80, 0.78)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group("tabletop_map_input_blocker")
	set_meta("blocks_tabletop_map_input", true)
	_build_layout()
	visible = false
	set_process(true)


func _build_layout() -> void:
	_surface = PanelContainer.new()
	_surface.name = "CombatPreviewSurface"
	_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_surface.mouse_filter = Control.MOUSE_FILTER_STOP
	_surface.add_to_group("tabletop_map_input_blocker")
	_surface.set_meta("blocks_tabletop_map_input", true)
	# BottomHUDDock owns the outer boundary.  This surface only arranges content.
	_surface.add_theme_stylebox_override("panel", _style(Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), 0, 0))
	add_child(_surface)
	var margin := Control.new()
	margin.name = "CombatPreviewMargin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_left = 12.0
	margin.offset_right = -12.0
	margin.offset_top = 9.0
	margin.offset_bottom = -9.0
	_surface.add_child(margin)
	var state_host := Control.new()
	state_host.name = "BattleLayoutRoot"
	state_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_child(state_host)
	_compact_root = Control.new()
	_compact_root.name = "CompactRow"
	_compact_root.clip_contents = true
	_compact_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	state_host.add_child(_compact_root)
	if not _compact_root.resized.is_connected(_layout_compact):
		_compact_root.resized.connect(_layout_compact)
	_unit_info_slot = Control.new()
	_unit_info_slot.name = "UnitInfoSlot"
	_unit_info_slot.clip_contents = true
	_compact_root.add_child(_unit_info_slot)
	var compact_margin := MarginContainer.new()
	compact_margin.name = "CompactMargin"
	compact_margin.add_theme_constant_override("margin_left", 8)
	compact_margin.add_theme_constant_override("margin_right", 8)
	compact_margin.add_theme_constant_override("margin_top", 4)
	compact_margin.add_theme_constant_override("margin_bottom", 4)
	_unit_info_slot.add_child(compact_margin)
	_compact_body = VBoxContainer.new()
	_compact_body.name = "CompactPanel"
	_compact_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compact_body.add_theme_constant_override("separation", 3)
	compact_margin.add_child(_compact_body)
	_build_unit_body(_compact_body, true, false)
	_action_slot = Control.new()
	_action_slot.name = "ActionSlot"
	_action_slot.clip_contents = true
	_compact_root.add_child(_action_slot)
	_compact_action_row = HBoxContainer.new()
	_compact_action_row.name = "UndoArea"
	_compact_action_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_compact_action_row.add_theme_constant_override("separation", 6)
	_action_slot.add_child(_compact_action_row)
	var columns := Control.new()
	columns.name = "CombatExpandedRoot"
	columns.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The expanded layout is a sibling overlay of CompactRow. It must not
	# capture mouse input while the compact unit/general row is active.
	columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	state_host.add_child(columns)
	_columns = columns
	if not columns.resized.is_connected(_layout_columns):
		columns.resized.connect(_layout_columns)

	var attacker_panel := _make_section("AttackSlot")
	var center_slot := Control.new()
	center_slot.name = "CenterSlot"
	center_slot.clip_contents = true
	var summary_panel := _make_section("CombatSummaryPanel")
	summary_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	summary_panel.clip_contents = true
	var summary_margin := summary_panel.get_node("Margin") as MarginContainer
	summary_margin.add_theme_constant_override("margin_top", 5)
	summary_margin.add_theme_constant_override("margin_bottom", 9)
	center_slot.add_child(summary_panel)
	var defender_panel := _make_section("DefenseSlot")
	_attacker_section = attacker_panel
	_center_slot = center_slot
	_summary_section = center_slot
	_summary_view = summary_panel
	_defender_section = defender_panel
	columns.add_child(attacker_panel)
	columns.add_child(center_slot)
	columns.add_child(defender_panel)
	_attacker_body = attacker_panel.get_node("Margin/Body") as VBoxContainer
	_summary_body = summary_panel.get_node("Margin/Body") as VBoxContainer
	_defender_body = defender_panel.get_node("Margin/Body") as VBoxContainer
	_build_unit_body(_attacker_body, true)
	_build_summary_body(_summary_body)
	_build_unit_body(_defender_body, false)
	call_deferred("_layout_columns")

	_drawer = DRAWER_SCRIPT.new()
	_drawer.name = "CombatDetailPanel"
	_drawer.visible = false
	_drawer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center_slot.add_child(_drawer)
	_drawer.close_requested.connect(_on_drawer_close)
	_general_panel = GENERAL_PANEL_SCRIPT.new() as GeneralPanel
	_general_panel.name = "GeneralPanel"
	var modal_host: Control = self
	var ancestor: Node = get_parent()
	while ancestor != null:
		if ancestor is Control:
			modal_host = ancestor as Control
		ancestor = ancestor.get_parent()
	if modal_host.is_inside_tree():
		modal_host.call_deferred("add_child", _general_panel)
	else:
		modal_host.add_child(_general_panel)


func _make_section(node_name: String) -> Panel:
	var panel := Panel.new()
	panel.name = node_name
	panel.clip_contents = false
	panel.add_theme_stylebox_override("panel", _style(Color(0.0, 0.0, 0.0, 0.0), Color(0.30, 0.36, 0.45, 0.55), 0, 0))
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 9)
	margin.add_theme_constant_override("margin_right", 9)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_bottom", 7)
	panel.add_child(margin)
	var body := VBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", 4)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(body)
	return panel


func _layout_compact() -> void:
	if _compact_root == null or _unit_info_slot == null or _action_slot == null:
		return
	var available_width := maxf(0.0, _compact_root.size.x)
	var unit_width := minf(_compute_combat_side_width(available_width), maxf(0.0, available_width - COMPACT_SLOT_GAP))
	_unit_info_slot.position = Vector2.ZERO
	_unit_info_slot.size = Vector2(unit_width, _compact_root.size.y)
	_action_slot.position = Vector2(unit_width + COMPACT_SLOT_GAP, 0.0)
	_action_slot.size = Vector2(maxf(0.0, available_width - unit_width - COMPACT_SLOT_GAP), _compact_root.size.y)
	var compact_margin := _unit_info_slot.get_node_or_null("CompactMargin") as Control
	if compact_margin != null:
		compact_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_compact_action_row.position = Vector2(0.0, maxf(0.0, _action_slot.size.y - 34.0))
	_compact_action_row.size = Vector2(_action_slot.size.x, 30.0)


func _layout_columns() -> void:
	if _columns == null or _attacker_section == null or _summary_section == null or _defender_section == null:
		return
	if hud_mode != BattleHudMode.COMBAT_EXPANDED:
		_attacker_section.position = Vector2.ZERO
		_attacker_section.size = _columns.size
		_summary_section.size = Vector2.ZERO
		_defender_section.size = Vector2.ZERO
		return
	var available_width := maxf(0.0, _columns.size.x)
	var usable_width := maxf(0.0, available_width - COLUMN_GAP * 2.0)
	var side_width := _compute_combat_side_width(available_width)
	# Any one-pixel remainder belongs to the center column. Both side columns
	# receive the exact same computed value, independent of their child minima.
	var center_width := maxf(0.0, usable_width - side_width * 2.0)
	_attacker_section.position = Vector2.ZERO
	_attacker_section.size = Vector2(side_width, _columns.size.y)
	_summary_section.position = Vector2(side_width + COLUMN_GAP, 0.0)
	_summary_section.size = Vector2(center_width, _columns.size.y)
	_defender_section.position = Vector2(side_width + COLUMN_GAP + center_width + COLUMN_GAP, 0.0)
	_defender_section.size = Vector2(side_width, _columns.size.y)
	_debug_battle_layout(available_width, side_width, center_width)


func _compute_combat_side_width(available_width: float) -> float:
	var usable_width := maxf(0.0, available_width - COLUMN_GAP * 2.0)
	var center_width := clampf(usable_width * CENTER_COLUMN_RATIO, CENTER_COLUMN_MIN, CENTER_COLUMN_MAX)
	center_width = minf(center_width, usable_width)
	return floorf(maxf(0.0, usable_width - center_width) * 0.5)


func _debug_battle_layout(total_width: float, side_width: float, center_width: float) -> void:
	if not DEBUG_BATTLE_LAYOUT or hud_mode != BattleHudMode.COMBAT_EXPANDED:
		return
	var signature := "%.1f/%.1f/%.1f" % [total_width, side_width, center_width]
	if signature == _last_layout_debug_signature:
		return
	_last_layout_debug_signature = signature
	print("[BattleLayout] battle_width=%.1f attack_width=%.1f center_width=%.1f defense_width=%.1f height=%.1f side_equal=%s attack_min=%.1f center_min=%.1f defense_min=%.1f" % [
		total_width, _attacker_section.size.x, _summary_section.size.x, _defender_section.size.x,
		_columns.size.y, absf(_attacker_section.size.x - _defender_section.size.x) <= 1.0,
		_attacker_section.get_combined_minimum_size().x, _summary_section.get_combined_minimum_size().x, _defender_section.get_combined_minimum_size().x
	])


func _build_unit_body(body: VBoxContainer, is_attacker: bool, show_combat_title: bool = true) -> void:
	if show_combat_title:
		var header := Label.new()
		header.name = "UnitHeader"
		header.text = "进攻方" if is_attacker else "防守方"
		header.add_theme_font_size_override("font_size", 16)
		header.add_theme_color_override("font_color", COLOR_MUTED)
		body.add_child(header)
	var name_label := Label.new()
	name_label.name = "UnitName"
	name_label.custom_minimum_size = Vector2(0, 24)
	name_label.add_theme_font_size_override("font_size", 19)
	name_label.add_theme_color_override("font_color", COLOR_TEXT)
	name_label.clip_text = true
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.text = "未选择单位"
	body.add_child(name_label)
	var general_row := HBoxContainer.new()
	general_row.name = "GeneralRow"
	general_row.custom_minimum_size = Vector2(0, 28)
	general_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	general_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(general_row)
	var general_info := Button.new()
	general_info.name = "InfoButton"
	general_info.text = "i"
	general_info.tooltip_text = "查看将领信息"
	general_info.custom_minimum_size = Vector2(28, 28)
	general_info.focus_mode = Control.FOCUS_NONE
	general_info.mouse_filter = Control.MOUSE_FILTER_STOP
	general_info.z_index = 10
	general_info.pressed.connect(_on_general_info_pressed.bind(general_row))
	general_row.add_child(general_info)
	var general_label := Label.new()
	general_label.name = "Label"
	general_label.add_theme_font_size_override("font_size", 14)
	general_label.add_theme_color_override("font_color", COLOR_COUNTER)
	general_label.clip_text = true
	general_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	general_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	general_row.add_child(general_label)
	var hp := ProgressBar.new()
	hp.name = "HPBar"
	hp.custom_minimum_size = Vector2(0, 16)
	hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp.show_percentage = false
	hp.add_theme_stylebox_override("background", _style(Color(0.12, 0.13, 0.16, 1), Color(0.22, 0.25, 0.30, 1), 1, 4))
	hp.add_theme_stylebox_override("fill", _style(Color(0.22, 0.76, 0.40, 1), Color(0.40, 0.92, 0.55, 1), 1, 4))
	var hp_row := HBoxContainer.new()
	hp_row.name = "HPRow"
	hp_row.add_theme_constant_override("separation", 8)
	hp_row.custom_minimum_size = Vector2(0, 20)
	body.add_child(hp_row)
	hp_row.add_child(hp)
	if is_attacker:
		_attacker_hp = hp
	else:
		_defender_hp = hp
	var heart_label := Label.new()
	heart_label.name = "HeartLabel"
	heart_label.text = "♥"
	heart_label.custom_minimum_size = Vector2(22, 20)
	heart_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	heart_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heart_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heart_label.add_theme_font_size_override("font_size", 18)
	heart_label.add_theme_color_override("font_color", Color(0.91, 0.35, 0.35))
	hp_row.add_child(heart_label)
	var hp_label := Label.new()
	hp_label.name = "HPValue"
	hp_label.add_theme_font_size_override("font_size", 15)
	hp_label.add_theme_color_override("font_color", COLOR_TEXT)
	hp_label.custom_minimum_size = Vector2(74, 20)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_row.add_child(hp_label)
	# PPT order is name → HP → general → stats.  Keep this explicit rather
	# than letting construction order turn GeneralRow into the second line.
	body.move_child(hp_row, 1)
	var stats_rows := HBoxContainer.new()
	stats_rows.name = "StatsRows"
	stats_rows.add_theme_constant_override("separation", 8)
	stats_rows.clip_contents = true
	body.add_child(stats_rows)
	var primary_stats := HBoxContainer.new()
	primary_stats.name = "PrimaryStatsRow"
	primary_stats.add_theme_constant_override("separation", 4)
	stats_rows.add_child(primary_stats)
	_add_stat_row(primary_stats, "AttackStat", "⚔", "0", COLOR_TEXT)
	_add_stat_row(primary_stats, "RangedAttackStat", "⌖", "0", COLOR_TEXT)
	_add_armor_row(primary_stats)
	var secondary_stats := HBoxContainer.new()
	secondary_stats.name = "SecondaryStatsRow"
	secondary_stats.add_theme_constant_override("separation", 4)
	stats_rows.add_child(secondary_stats)
	_add_stat_row(secondary_stats, "MovementStat", "➟", "0", COLOR_TEXT)
	_add_stat_row(secondary_stats, "RangeStat", "➶", "1-1", COLOR_TEXT)


func _add_stat_row(parent: Container, node_name: String, glyph: String, value: String, value_color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = node_name
	row.add_theme_constant_override("separation", 4)
	row.custom_minimum_size = Vector2(0, 24)
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	parent.add_child(row)
	var icon := Label.new()
	icon.name = "Icon"
	icon.text = glyph
	icon.custom_minimum_size = Vector2(20, 24)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 16)
	icon.add_theme_color_override("font_color", value_color)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var label := Label.new()
	label.name = "Value"
	label.text = value
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", value_color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(label)
	return row


func _add_armor_row(parent: Container) -> void:
	var row := HBoxContainer.new()
	row.name = "ArmorStat"
	row.add_theme_constant_override("separation", 4)
	row.custom_minimum_size = Vector2(0, 24)
	row.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	parent.add_child(row)
	var icon := Label.new()
	icon.name = "Icon"
	icon.text = "🛡"
	icon.custom_minimum_size = Vector2(20, 24)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 16)
	icon.add_theme_color_override("font_color", COLOR_PHYSICAL)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var value := Label.new()
	value.name = "PhysicalArmorValue"
	value.text = "0%"
	value.add_theme_font_size_override("font_size", 14)
	value.add_theme_color_override("font_color", COLOR_PHYSICAL)
	value.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(value)
	var magic := Label.new()
	magic.name = "MagicArmorValue"
	magic.text = "0%"
	magic.custom_minimum_size = Vector2(38, 0)
	magic.add_theme_font_size_override("font_size", 14)
	magic.add_theme_color_override("font_color", COLOR_MAGIC)
	magic.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	magic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(magic)


func _build_summary_body(body: VBoxContainer) -> void:
	body.name = "CenterVBox"
	body.add_theme_constant_override("separation", 2)
	var title := Label.new()
	title.name = "TitleRow"
	title.text = "交战预览"
	title.custom_minimum_size = Vector2(0, 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", COLOR_TEXT)
	body.add_child(title)
	var label_row := HBoxContainer.new()
	label_row.name = "LabelRow"
	label_row.custom_minimum_size = Vector2(0, 20)
	label_row.add_theme_constant_override("separation", 11)
	label_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label_row.clip_contents = true
	body.add_child(label_row)
	var label_left_cell := _make_center_cell(label_row, "DamageLabelLeftCell", 20.0)
	var label_right_cell := _make_center_cell(label_row, "DamageLabelRightCell", 20.0)
	_add_summary_text(label_left_cell, "AttackDamageLabel", "预计伤害", 14, COLOR_MUTED)
	_add_summary_text(label_right_cell, "CounterDamageLabel", "预计反击", 14, COLOR_MUTED)
	var value_row := HBoxContainer.new()
	value_row.name = "ValueRow"
	value_row.custom_minimum_size = Vector2(0, 30)
	value_row.add_theme_constant_override("separation", 11)
	value_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value_row.clip_contents = true
	body.add_child(value_row)
	var damage_left_cell := _make_center_cell(value_row, "DamageLeftCell", 30.0)
	var damage_right_cell := _make_center_cell(value_row, "DamageRightCell", 30.0)
	_attack_damage = _add_summary_text(damage_left_cell, "AttackDamageValue", "—", 22, COLOR_ATTACK)
	_counter_damage = _add_summary_text(damage_right_cell, "CounterDamageValue", "—", 20, COLOR_COUNTER)
	var meta_row := HBoxContainer.new()
	meta_row.name = "MetaRow"
	meta_row.custom_minimum_size = Vector2(0, 22)
	meta_row.add_theme_constant_override("separation", 11)
	meta_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_row.clip_contents = true
	body.add_child(meta_row)
	var crit_cell := _make_center_cell(meta_row, "CritCell", 22.0)
	var hit_cell := _make_center_cell(meta_row, "HitCell", 22.0)
	_attack_crit = _add_meta_label(crit_cell, "CritSummary", COLOR_COUNTER)
	_attack_hit = _add_meta_label(hit_cell, "HitSummary", COLOR_HIT)
	var bottom_padding := Control.new()
	bottom_padding.name = "BottomPadding"
	bottom_padding.custom_minimum_size = Vector2(0, 8)
	body.add_child(bottom_padding)
	_action_row = HBoxContainer.new()
	_action_row.name = "ButtonRow"
	_action_row.custom_minimum_size = Vector2(0, 27)
	_action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_action_row.add_theme_constant_override("separation", 6)
	body.add_child(_action_row)
	_details_button = Button.new()
	_details_button.name = "BattleDetailButton"
	_details_button.text = "详情"
	_details_button.custom_minimum_size = Vector2(84, 27)
	_details_button.add_theme_font_size_override("font_size", 11)
	_style_action_button(_details_button)
	_details_button.pressed.connect(_on_details_pressed)
	_action_row.add_child(_details_button)
	call_deferred("_adopt_undo_button")


func _make_center_cell(parent: HBoxContainer, node_name: String, min_height: float) -> Control:
	var cell := Control.new()
	cell.name = node_name
	cell.custom_minimum_size = Vector2(0, min_height)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.size_flags_stretch_ratio = 1.0
	parent.add_child(cell)
	return cell


func _add_meta_label(parent: Control, node_name: String, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _add_summary_text(parent: Control, node_name: String, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(label)
	return label


func _adopt_undo_button() -> void:
	if _undo_button != null or _action_row == null:
		return
	var parent := get_parent()
	var external := parent.get_node_or_null("UndoMoveButton") as Button if parent != null else null
	if external == null:
		external = get_tree().root.find_child("UndoMoveButton", true, false) as Button
	if external == null:
		return
	external.reparent(_action_row, false)
	external.custom_minimum_size = Vector2(84, 27)
	external.add_theme_font_size_override("font_size", 11)
	_undo_button = external
	_place_action_buttons()


func set_state(new_attacker: Variant, new_defender: Variant, new_attack_preview: Dictionary, new_counter_preview: Dictionary, new_can_counter: bool, new_target_city_info: Dictionary = {}, new_read_only: bool = false) -> void:
	read_only = new_read_only
	attacker = new_attacker
	defender = new_defender
	attack_preview = new_attack_preview
	counter_preview = new_counter_preview
	can_counter = new_can_counter
	city_info = {}
	target_city_info = new_target_city_info
	preview_active = (defender != null or not target_city_info.is_empty()) and not attack_preview.is_empty()
	hud_mode = BattleHudMode.COMBAT_EXPANDED if preview_active else (BattleHudMode.UNIT_COMPACT if attacker != null else BattleHudMode.HIDDEN)
	visible = hud_mode != BattleHudMode.HIDDEN
	_update_layout()
	if _drawer != null and _drawer.visible:
		_drawer.call("set_state", attacker, defender, attack_preview, counter_preview, can_counter, target_city_info)


func show_general_info(general: Dictionary) -> void:
	if _general_panel != null and not general.is_empty():
		_general_panel.show_general(general)


func set_city_state(new_city_info: Dictionary) -> void:
	attacker = null
	defender = null
	attack_preview = {}
	counter_preview = {}
	can_counter = false
	city_info = new_city_info
	target_city_info = {}
	preview_active = false
	hud_mode = BattleHudMode.HIDDEN
	visible = false
	_close_drawer()
	_update_layout()


func clear_state() -> void:
	read_only = false
	attacker = null
	defender = null
	attack_preview = {}
	counter_preview = {}
	can_counter = false
	city_info = {}
	target_city_info = {}
	preview_active = false
	hud_mode = BattleHudMode.HIDDEN
	visible = false
	_close_drawer()
	preview_cleared.emit()


func _process(_delta: float) -> void:
	if visible:
		_update_undo_visibility()


func _update_layout() -> void:
	if not is_instance_valid(_surface):
		return
	var expanded := hud_mode == BattleHudMode.COMBAT_EXPANDED
	var compact := hud_mode == BattleHudMode.UNIT_COMPACT
	_compact_root.visible = compact
	_columns.mouse_filter = Control.MOUSE_FILTER_STOP if expanded else Control.MOUSE_FILTER_IGNORE
	_attacker_section.visible = expanded
	_summary_section.visible = expanded
	_defender_section.visible = expanded
	call_deferred("_layout_columns")
	_update_unit_body(_attacker_body, attacker, true)
	_update_unit_body(_defender_body, defender, false)
	_update_unit_body(_compact_body, attacker, true)
	_place_action_buttons()
	if attack_preview.is_empty():
		_attack_damage.text = "—"
		_attack_crit.text = "暴击  —"
		_attack_hit.text = "命中  —"
	else:
		_attack_damage.text = "%d–%d" % [int(attack_preview.get("min", 0)), int(attack_preview.get("max", 0))]
		_attack_crit.text = "暴击  %d%%" % roundi(float(attack_preview.get("crit_chance", 0.0)) * 100.0)
		_attack_hit.text = "命中  %d%%" % roundi(float(attack_preview.get("hit_chance", 1.0)) * 100.0)
	if can_counter and not counter_preview.is_empty():
		_counter_damage.text = "%d–%d" % [int(counter_preview.get("min", 0)), int(counter_preview.get("max", 0))]
	else:
		_counter_damage.text = "无"
	_update_undo_visibility()
	custom_minimum_size.y = 176.0 if expanded else _compact_panel_minimum_height()
	bottom_dock_layout_changed.emit()


func preferred_height() -> float:
	if hud_mode == BattleHudMode.COMBAT_EXPANDED:
		return clampf(get_viewport_rect().size.y * 0.22, 176.0, 196.0)
	return _compact_panel_minimum_height()


func dock_preferred_height() -> float:
	if hud_mode == BattleHudMode.COMBAT_EXPANDED:
		return preferred_height()
	return _compact_dock_minimum_height()


func _compact_panel_minimum_height() -> float:
	if _compact_root == null:
		return COMPACT_MIN_DOCK_HEIGHT - DOCK_CONTENT_VERTICAL_MARGIN
	# Normal compact content reserves its complete minimum height. Clipping is
	# only a safety boundary and is never used to conceal a regular compact row.
	return maxf(
		COMPACT_MIN_DOCK_HEIGHT - DOCK_CONTENT_VERTICAL_MARGIN,
		ceilf(_compact_root.get_combined_minimum_size().y) + SURFACE_VERTICAL_MARGIN
	)


func _compact_dock_minimum_height() -> float:
	return maxf(COMPACT_MIN_DOCK_HEIGHT, _compact_panel_minimum_height() + DOCK_CONTENT_VERTICAL_MARGIN)


func _update_unit_body(body: VBoxContainer, unit: Variant, is_attacker: bool) -> void:
	var name_label := body.get_node("UnitName") as Label
	var unit_header := body.get_node_or_null("UnitHeader") as Label
	var hp_bar := body.get_node("HPRow/HPBar") as ProgressBar
	var heart_label := body.get_node("HPRow/HeartLabel") as Label
	var hp_value := body.get_node("HPRow/HPValue") as Label
	var armor_value := body.get_node("StatsRows/PrimaryStatsRow/ArmorStat/PhysicalArmorValue") as Label
	var magic_armor_value := body.get_node("StatsRows/PrimaryStatsRow/ArmorStat/MagicArmorValue") as Label
	var attack_value := body.get_node("StatsRows/PrimaryStatsRow/AttackStat/Value") as Label
	var ranged_attack_value := body.get_node("StatsRows/PrimaryStatsRow/RangedAttackStat/Value") as Label
	var movement_value := body.get_node("StatsRows/SecondaryStatsRow/MovementStat/Value") as Label
	var range_value := body.get_node("StatsRows/SecondaryStatsRow/RangeStat/Value") as Label
	var general_row := body.get_node("GeneralRow") as HBoxContainer
	var morale_label := body.get_node_or_null("MoraleLabel") as Label
	var boss_status_label := body.get_node_or_null("BossStatusLabel") as Label
	if morale_label == null:
		morale_label = Label.new()
		morale_label.name = "MoraleLabel"
		morale_label.add_theme_font_size_override("font_size", 14)
		morale_label.add_theme_color_override("font_color", COLOR_COUNTER)
		body.add_child(morale_label)
	if boss_status_label == null:
		boss_status_label = Label.new()
		boss_status_label.name = "BossStatusLabel"
		boss_status_label.add_theme_font_size_override("font_size", 14)
		boss_status_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.30))
		body.add_child(boss_status_label)
	if name_label == null or hp_bar == null or heart_label == null or hp_value == null or armor_value == null or magic_armor_value == null or attack_value == null or ranged_attack_value == null or movement_value == null or range_value == null:
		push_error("BattlePreviewPanel: invalid unit body contract at %s" % body.get_path())
		return
	if unit == null:
		general_row.visible = false
		(general_row.get_node("InfoButton") as Button).visible = false
		(general_row.get_node("Label") as Label).text = ""
		morale_label.visible = false
		boss_status_label.visible = false
		name_label.text = String(target_city_info.get("name", "未选择目标")) if not is_attacker and not target_city_info.is_empty() else ("未选择单位" if is_attacker else "未选择目标")
		if unit_header != null:
			unit_header.text = ("进攻方：" if is_attacker else "防守方：") + name_label.text
		name_label.visible = unit_header == null
		_update_hp_row(hp_bar, heart_label, hp_value, 0, 1, false)
		attack_value.text = "—"
		ranged_attack_value.text = "—"
		ranged_attack_value.get_parent().visible = false
		armor_value.text = "—"
		magic_armor_value.text = "—"
		movement_value.text = "—"
		range_value.text = "—"
		return
	var hp := int(_unit_value(unit, &"hp", 0))
	var morale: int = (unit as UnitMarker).morale if unit is UnitMarker else int((unit as Dictionary).get("morale", 0))
	morale_label.text = MoraleResolver.label_for(morale)
	morale_label.visible = morale != 0
	boss_status_label.text = (unit as UnitMarker).boss_status_text if unit is UnitMarker else ""
	boss_status_label.visible = not boss_status_label.text.is_empty()
	var general: Dictionary = general_registry.general_for_unit(unit as UnitMarker) if general_registry != null and unit is UnitMarker else {}
	general_row.visible = not general.is_empty()
	(general_row.get_node("InfoButton") as Button).visible = not general.is_empty()
	if not general.is_empty():
		(general_row.get_node("Label") as Label).text = "将领：%s" % String(general.get("display_name", ""))
	else:
		(general_row.get_node("Label") as Label).text = ""
	var max_hp := maxi(1, int(_unit_value(unit, &"max_hp", 1)))
	var resolved_name := String(_unit_value(unit, &"unit_name", "")).strip_edges()
	if resolved_name.is_empty():
		resolved_name = "未命名单位"
	name_label.text = ("友军 AI · " if read_only and is_attacker else "") + resolved_name
	if unit_header != null:
		unit_header.text = ("进攻方：" if is_attacker else "防守方：") + resolved_name
	name_label.visible = unit_header == null
	_update_hp_row(hp_bar, heart_label, hp_value, hp, max_hp)
	var attack_profiles := _attack_profile_values(unit)
	var melee_attack: int = int(attack_profiles.get("melee", -1))
	var ranged_attack: int = int(attack_profiles.get("ranged", -1))
	if melee_attack < 0 and ranged_attack < 0:
		melee_attack = int(_unit_value(unit, &"attack", 0))
	attack_value.get_parent().visible = melee_attack >= 0
	ranged_attack_value.get_parent().visible = ranged_attack >= 0
	attack_value.text = str(maxi(0, melee_attack))
	ranged_attack_value.text = str(maxi(0, ranged_attack))
	var physical := roundi(float(_unit_value(unit, &"physical_armor", 0.0)) * 100.0)
	var magic := roundi(float(_unit_value(unit, &"magic_armor", 0.0)) * 100.0)
	magic_armor_value.text = "%d%%" % magic
	armor_value.text = "%d%%" % physical
	var move := int(_unit_value(unit, &"move", 0))
	var remaining := int(_unit_value(unit, &"move_points_remaining", move))
	movement_value.text = "%d/%d" % [remaining, move] if is_attacker else "%d" % move
	range_value.text = "%d–%d" % [int(_unit_value(unit, &"range_min", 1)), int(_unit_value(unit, &"range_max", 1))]


func _attack_profile_values(unit: Variant) -> Dictionary:
	var result := {"melee": -1, "ranged": -1}
	var profiles_value: Variant = _unit_value(unit, &"attack_profiles", [])
	if profiles_value is Array:
		for profile_value: Variant in profiles_value as Array:
			if profile_value is not Dictionary:
				continue
			var profile := profile_value as Dictionary
			var kind := String(profile.get("kind", ""))
			var is_ranged := kind == "ranged" or int(profile.get("range_max", 1)) > 1
			var key := "ranged" if is_ranged else "melee"
			result[key] = maxi(int(result[key]), int(profile.get("attack", 0)))
	if int(result["melee"]) < 0 and int(result["ranged"]) < 0:
		var fallback_range := int(_unit_value(unit, &"range_max", 1))
		result["ranged" if fallback_range > 1 else "melee"] = int(_unit_value(unit, &"attack", 0))
	return result


func _update_hp_row(progress_bar: ProgressBar, heart_label: Label, hp_value: Label, hp: int, max_hp: int, has_unit: bool = true) -> void:
	progress_bar.max_value = maxi(1, max_hp)
	progress_bar.value = clampi(hp, 0, maxi(1, max_hp))
	heart_label.text = "♥"
	heart_label.visible = true
	hp_value.text = "%d / %d" % [hp, max_hp] if has_unit else "—"


func _unit_value(unit: Variant, key: StringName, default_value: Variant) -> Variant:
	if unit is Dictionary:
		return (unit as Dictionary).get(key, default_value)
	if unit is UnitMarker:
		var marker := unit as UnitMarker
		match key:
			&"unit_name": return marker.unit_name
			&"hp": return marker.hp
			&"max_hp": return marker.max_hp
			&"attack": return marker.attack
			&"attack_profiles": return marker.attack_profiles
			&"attack_type": return marker.attack_type
			&"move": return marker.move
			&"move_points_remaining": return marker.move_points_remaining
			&"range_min": return marker.range_min
			&"range_max": return marker.range_max
			&"physical_armor": return marker.physical_armor
			&"magic_armor": return marker.magic_armor
	return default_value


func _update_undo_visibility() -> void:
	if _undo_button == null:
		_adopt_undo_button()
	_place_action_buttons()


func _place_action_buttons() -> void:
	if _details_button == null:
		return
	if _action_row == null or _compact_action_row == null:
		return
	if _details_button.get_parent() != _action_row:
		_details_button.reparent(_action_row, false)
	_details_button.visible = hud_mode == BattleHudMode.COMBAT_EXPANDED
	if _undo_button != null:
		var undo_target := _action_row if hud_mode == BattleHudMode.COMBAT_EXPANDED else _compact_action_row
		if _undo_button.get_parent() != undo_target:
			_undo_button.reparent(undo_target, false)
		if undo_target == _action_row:
			_action_row.move_child(_undo_button, 0)
	_compact_action_row.visible = hud_mode == BattleHudMode.UNIT_COMPACT and not read_only and _undo_button != null and _undo_button.visible
	_details_button.mouse_filter = Control.MOUSE_FILTER_STOP


func _on_undo_pressed() -> void:
	if _undo_button != null and not _undo_button.disabled:
		_undo_button.press()


func _on_details_pressed() -> void:
	if _drawer == null or hud_mode != BattleHudMode.COMBAT_EXPANDED or _summary_section == null:
		return
	_drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	_drawer.call("set_state", attacker, defender, attack_preview, counter_preview, can_counter, target_city_info)
	var center_height := _summary_section.size.y
	_summary_view.position.y = -center_height
	_drawer.call("show_detail")
	_drawer.move_to_front()
	details_opened.emit()


func _on_general_info_pressed(_row: HBoxContainer) -> void:
	get_viewport().set_input_as_handled()
	# A tooltip can have been opened by the preceding map hover frame. Once
	# the user clicks this HUD button, clear that world-only presentation
	# immediately so terrain text cannot remain underneath the modal.
	var hex_grid := get_tree().current_scene.find_child("HexGrid", true, false) if get_tree().current_scene != null else null
	if hex_grid != null and hex_grid.has_method("_hide_tile_tooltip_immediately"):
		hex_grid.call("_hide_tile_tooltip_immediately")
	if general_registry == null or attacker == null or not (attacker is UnitMarker):
		return
	var general: Dictionary = general_registry.general_for_unit(attacker as UnitMarker)
	if not general.is_empty() and _general_panel != null:
		_general_panel.show_general(general)


func refresh_general_info_for_unit(unit: UnitMarker) -> void:
	if unit == null or general_registry == null:
		return
	_general_panel.refresh_if_showing(general_registry.general_for_unit(unit))
	if attacker == unit or defender == unit:
		_update_layout()


func _on_drawer_close() -> void:
	if _drawer != null:
		_drawer.call("hide_detail")
	if _summary_view != null and _summary_section != null:
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(_summary_view, "position:y", 0.0, 0.18)
	_details_button.grab_focus()


func _style_action_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _style(Color(0.08, 0.09, 0.11, 0.96), Color(0.24, 0.27, 0.30, 0.95), 1, 4))
	button.add_theme_stylebox_override("hover", _style(Color(0.11, 0.12, 0.14, 0.98), Color(0.52, 0.44, 0.28, 0.95), 1, 4))
	button.add_theme_stylebox_override("pressed", _style(Color(0.06, 0.07, 0.08, 1.0), Color(0.52, 0.44, 0.28, 0.95), 1, 4))


func _close_drawer() -> void:
	if _drawer != null:
		_drawer.call("hide_detail")
	if _summary_view != null:
		_summary_view.position.y = 0.0


func _style(background: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	return style
