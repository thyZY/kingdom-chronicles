extends PanelContainer
class_name BattleDetailDrawer

signal close_requested

var attacker: Variant = null
var defender: Variant = null
var attack_preview: Dictionary = {}
var counter_preview: Dictionary = {}
var can_counter := false
var target_city_info: Dictionary = {}
var _detail_scroll: ScrollContainer
var _detail_fields: VBoxContainer
var _attacker_tab: VBoxContainer
var _defender_tab: VBoxContainer
var _settlement_tab: VBoxContainer
var _attacker_button: Button
var _defender_button: Button
var _active_side := 0
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group("tabletop_map_input_blocker")
	set_meta("blocks_tabletop_map_input", true)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	custom_minimum_size = Vector2.ZERO
	clip_contents = true
	add_theme_stylebox_override("panel", _style(Color(0.035, 0.045, 0.06, 0.98), Color(0.35, 0.42, 0.52, 0.96), 1, 8))
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)
	var body := VBoxContainer.new()
	body.name = "DrawerBody"
	body.add_theme_constant_override("separation", 8)
	margin.add_child(body)
	var header := HBoxContainer.new()
	header.name = "Header"
	body.add_child(header)
	var title := Label.new()
	title.name = "Title"
	title.text = "战斗详情"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 16)
	header.add_child(title)
	var close := Button.new()
	close.name = "CloseButton"
	close.text = "×"
	close.custom_minimum_size = Vector2(28, 26)
	close.pressed.connect(func(): close_requested.emit())
	header.add_child(close)
	var tabs := HBoxContainer.new()
	tabs.name = "SideTabs"
	tabs.add_theme_constant_override("separation", 6)
	body.add_child(tabs)
	_attacker_button = Button.new()
	_attacker_button.name = "AttackerTabButton"
	_attacker_button.text = "我方"
	_attacker_button.custom_minimum_size = Vector2(58, 25)
	_attacker_button.pressed.connect(_select_attacker)
	tabs.add_child(_attacker_button)
	_defender_button = Button.new()
	_defender_button.name = "DefenderTabButton"
	_defender_button.text = "敌方"
	_defender_button.custom_minimum_size = Vector2(58, 25)
	_defender_button.pressed.connect(_select_defender)
	tabs.add_child(_defender_button)
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.name = "DetailScroll"
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_detail_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	body.add_child(_detail_scroll)
	_detail_fields = VBoxContainer.new()
	_detail_fields.name = "DetailVBox"
	_detail_fields.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_fields.add_theme_constant_override("separation", 8)
	_detail_scroll.add_child(_detail_fields)
	_attacker_tab = _make_tab("AttackerTab")
	_defender_tab = _make_tab("DefenderTab")
	_settlement_tab = _make_tab("SettlementTab")


func _make_tab(node_name: String) -> VBoxContainer:
	var content := VBoxContainer.new()
	content.name = node_name
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 4)
	_detail_fields.add_child(content)
	return content


func set_state(new_attacker: Variant, new_defender: Variant, new_attack_preview: Dictionary, new_counter_preview: Dictionary, new_can_counter: bool, new_target_city_info: Dictionary = {}) -> void:
	attacker = new_attacker
	defender = new_defender
	attack_preview = new_attack_preview
	counter_preview = new_counter_preview
	can_counter = new_can_counter
	target_city_info = new_target_city_info
	_active_side = 0
	if is_node_ready():
		_refresh_fields()


func refresh_layout(_parent_size: Vector2 = Vector2.ZERO) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func show_detail() -> void:
	var host := get_parent() as Control
	if host == null:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var height := host.size.y
	visible = true
	offset_top = height
	offset_bottom = height
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.set_parallel(true)
	_tween.tween_property(self, "offset_top", 0.0, 0.18)
	_tween.tween_property(self, "offset_bottom", 0.0, 0.18)


func hide_detail() -> void:
	var host := get_parent() as Control
	if host == null or not visible:
		visible = false
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var height := host.size.y
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.set_parallel(true)
	_tween.tween_property(self, "offset_top", height, 0.18)
	_tween.tween_property(self, "offset_bottom", height, 0.18)
	_tween.set_parallel(false)
	_tween.tween_callback(func(): visible = false)


func _refresh_fields() -> void:
	_clear(_attacker_tab)
	_clear(_defender_tab)
	_clear(_settlement_tab)
	_add_unit_fields(_attacker_tab, attacker, "我方")
	_add_preview_fields(_attacker_tab, attack_preview, "攻击结算")
	_add_unit_fields(_defender_tab, defender, "敌方")
	if can_counter and not counter_preview.is_empty():
		_add_preview_fields(_defender_tab, counter_preview, "反击结算")
	_attacker_tab.visible = _active_side == 0
	_defender_tab.visible = _active_side == 1
	_settlement_tab.visible = false
	_set_tab_style(_attacker_button, _active_side == 0)
	_set_tab_style(_defender_button, _active_side == 1)


func _select_attacker() -> void:
	_active_side = 0
	_refresh_fields()


func _select_defender() -> void:
	_active_side = 1
	_refresh_fields()


func _set_tab_style(button: Button, active: bool) -> void:
	if button == null:
		return
	button.add_theme_stylebox_override("normal", _style(
		Color(0.16, 0.22, 0.30, 0.98) if active else Color(0.07, 0.09, 0.12, 0.98),
		Color(0.72, 0.78, 0.90, 0.90) if active else Color(0.28, 0.34, 0.42, 0.90), 1, 4))
	button.add_theme_stylebox_override("hover", _style(Color(0.20, 0.27, 0.36, 0.98), Color(0.80, 0.84, 0.94, 0.95), 1, 4))


func _clear(container: VBoxContainer) -> void:
	for child in container.get_children():
		child.queue_free()


func _add_unit_fields(container: VBoxContainer, unit: Variant, heading: String) -> void:
	_add_heading(container, heading)
	if unit == null:
		_add_line(container, "暂无单位数据", Color(0.66, 0.70, 0.76))
		return
	var morale: int = int(_unit_value(unit, &"morale", 0))
	var boss_status: String = String(_unit_value(unit, &"boss_status_text", ""))
	if not boss_status.is_empty():
		_add_line(container, boss_status, Color(1.0, 0.72, 0.30))
	if morale != 0:
		_add_line(container, "Morale: %s" % MoraleResolver.label_for(morale), Color(0.96, 0.74, 0.35))
	_add_line(container, "名称：%s" % String(_unit_value(unit, &"unit_name", "")), Color(0.92, 0.93, 0.96))
	_add_line(container, "HP：%d / %d" % [int(_unit_value(unit, &"hp", 0)), int(_unit_value(unit, &"max_hp", 1))], Color(0.92, 0.93, 0.96))
	_add_line(container, "攻击：%d" % int(_unit_value(unit, &"attack", 0)), Color(1.0, 0.35, 0.25))
	_add_line(container, "物理护甲：%d%%" % roundi(float(_unit_value(unit, &"physical_armor", 0.0)) * 100.0), Color(1.0, 0.82, 0.34))
	_add_line(container, "魔法护甲：%d%%" % roundi(float(_unit_value(unit, &"magic_armor", 0.0)) * 100.0), Color(0.42, 0.70, 1.0))
	_add_line(container, "移动：%d" % int(_unit_value(unit, &"move", 0)), Color(0.92, 0.93, 0.96))
	_add_line(container, "射程：%d–%d" % [int(_unit_value(unit, &"range_min", 1)), int(_unit_value(unit, &"range_max", 1))], Color(0.92, 0.93, 0.96))


func _add_preview_fields(container: VBoxContainer, data: Dictionary, heading: String) -> void:
	if data.is_empty():
		return
	_add_heading(container, heading)
	var breakdown: Dictionary = data.get("modifier_breakdown", {}) as Dictionary
	if not breakdown.is_empty():
		_add_if_present(container, breakdown, "general_flat", "固定攻击加成", "int", Color(0.96, 0.74, 0.35))
	_add_if_present(container, data, "base_attack", "基础攻击", "int", Color(0.92, 0.93, 0.96))
	_add_if_present(container, data, "hp_multiplier", "生命完整度修正", "multiplier", Color(0.92, 0.93, 0.96))
	_add_general_modifier_breakdown(container, data)
	_add_non_general_tactical_total(container, data)
	_add_if_present(container, data, "effective_armor", "目标护甲", "percent", Color(1.0, 0.82, 0.34))
	_add_if_present(container, data, "skill_multiplier", "技能倍率", "multiplier", Color(0.92, 0.93, 0.96))
	_add_if_present(container, data, "random_multiplier", "随机倍率", "multiplier", Color(0.92, 0.93, 0.96))
	_add_if_present(container, data, "crit_chance", "暴击率", "percent", Color(1.0, 0.76, 0.28))
	_add_if_present(container, data, "crit_multiplier", "暴击倍率", "float", Color(1.0, 0.76, 0.28))
	_add_if_present(container, data, "min", "预计下限", "int", Color(0.38, 0.92, 0.58))
	_add_if_present(container, data, "max", "预计上限", "int", Color(0.38, 0.92, 0.58))
	_add_if_present(container, data, "successful_hit", "命中结果", "bool", Color(0.38, 0.92, 0.58))
	_add_if_present(container, data, "damage", "预测伤害", "int", Color(1.0, 0.35, 0.25))


func _add_general_modifier_breakdown(container: VBoxContainer, data: Dictionary) -> void:
	var general_records: Array = []
	for record_value: Variant in data.get("modifier_records", []):
		if record_value is Dictionary:
			var record := record_value as Dictionary
			if String(record.get("kind", "")) == "fixed_attack" or String(record.get("source", "")) == "player_aura_fixed_attack":
				continue
			var source := String(record.get("source", ""))
			if source in ["general_commander", "general_specialty", "player_troop_mastery", "general_skill"]:
				general_records.append(record)
	if general_records.is_empty():
		return
	var total := 0.0
	for record: Dictionary in general_records:
		total += float(record.get("value", 0.0))
	_add_line(container, "将领修正：%+.0f%%" % (total * 100.0), Color(0.96, 0.74, 0.35))
	for record: Dictionary in general_records:
		var source := String(record.get("source", ""))
		var label: String = String({
			"general_commander": "  └ 统帅能力",
			"general_specialty": "  └ 兵种能力",
			"player_troop_mastery": "  └ 兵种精通 Lv.6",
			"general_skill": "  └ 将领技能",
		}.get(source, "  └ 将领效果"))
		_add_line(container, "%s  %+.0f%%" % [label, float(record.get("value", 0.0)) * 100.0], Color(0.78, 0.81, 0.87))


func _add_non_general_tactical_total(container: VBoxContainer, data: Dictionary) -> void:
	var total := 0.0
	for record_value: Variant in data.get("modifier_records", []):
		if record_value is Dictionary:
			var record := record_value as Dictionary
			if String(record.get("kind", "")) == "fixed_attack" or String(record.get("source", "")) == "player_aura_fixed_attack":
				continue
			if String(record.get("source", "")) not in ["general_commander", "general_specialty", "player_troop_mastery", "general_skill"]:
				total += float(record.get("value", 0.0))
	if not is_zero_approx(total):
		_add_line(container, "其它战术修正：%+.0f%%" % (total * 100.0), Color(0.72, 0.76, 0.82))


func _add_if_present(container: VBoxContainer, data: Dictionary, key: String, label: String, format: String, color: Color) -> void:
	if not data.has(key):
		return
	var value: Variant = data.get(key)
	var text := ""
	match format:
		"int": text = str(int(value))
		"float": text = "%.2f" % float(value)
		"multiplier": text = "%.2fx (%+.0f%%)" % [float(value), (float(value) - 1.0) * 100.0]
		"percent": text = "%+.0f%%" % (float(value) * 100.0)
		"bool": text = "是" if bool(value) else "否"
	_add_line(container, "%s：%s" % [label, text], color)


func _add_heading(container: VBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", Color(0.72, 0.82, 0.96))
	container.add_child(label)


func _add_line(container: VBoxContainer, text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	container.add_child(label)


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
			&"move": return marker.move
			&"range_min": return marker.range_min
			&"range_max": return marker.range_max
			&"physical_armor": return marker.physical_armor
			&"magic_armor": return marker.magic_armor
			&"morale": return marker.morale
			&"boss_status_text": return marker.boss_status_text
	return default_value


func _style(background: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	return style
