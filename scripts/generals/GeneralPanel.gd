class_name GeneralPanel
extends Control

const PORTRAIT_RESOLVER := preload("res://scripts/generals/GeneralPortraitResolver.gd")
const SKILL_ICON_RESOLVER := preload("res://scripts/generals/GeneralSkillIconResolver.gd")

const PANEL_MAX_SIZE := Vector2(860, 520)
const PANEL_MARGIN := Vector2(40, 32)
const GOLD := Color(0.92, 0.75, 0.37)

var _card: PanelContainer
var _portrait: TextureButton
var _portrait_image: TextureRect
var _name_label: Label
var _phase: Label
var _portrait_hint: Label
var _right_title: Label
var _right_body: VBoxContainer
var _popup: PanelContainer
var _detail_dismiss_layer: ColorRect
var _current_general: Dictionary = {}
enum ViewMode { OVERVIEW, BIOGRAPHY }
var _view_mode: ViewMode = ViewMode.OVERVIEW
var shown_general_id := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 2000
	add_to_group("general_info_modal")
	add_to_group("tabletop_map_input_blocker")
	set_meta("blocks_tabletop_map_input", true)
	visible = false
	_build_layout()
	resized.connect(_refresh_layout)


func _build_layout() -> void:
	var blocker := ColorRect.new()
	blocker.name = "ModalBlocker"
	blocker.color = Color(0.0, 0.0, 0.0, 0.42)
	# This is visual dimming only. A STOP blocker added over the card consumed
	# PortraitButton presses before they reached the button.
	blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_hide_popup()
	)
	_card = PanelContainer.new()
	_card.name = "GeneralCard"
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_card.clip_contents = true
	_card.add_theme_stylebox_override("panel", _style(Color(0.025, 0.04, 0.07, 0.99), Color(0.78, 0.61, 0.28, 1.0), 2, 12))
	add_child(_card)
	blocker.z_index = -1
	add_child(blocker)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_card.add_child(margin)
	var root := VBoxContainer.new()
	root.name = "Content"
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)
	var header := HBoxContainer.new()
	header.custom_minimum_size.y = 34
	root.add_child(header)
	var header_title := Label.new()
	header_title.text = "将领信息"
	header_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_title.add_theme_font_size_override("font_size", 22)
	header_title.add_theme_color_override("font_color", GOLD)
	header.add_child(header_title)
	var close := Button.new()
	close.name = "CloseButton"
	close.text = "关闭"
	close.custom_minimum_size = Vector2(88, 40)
	close.focus_mode = Control.FOCUS_NONE
	close.mouse_filter = Control.MOUSE_FILTER_STOP
	close.pressed.connect(close_general_info)
	header.add_child(close)
	root.add_child(HSeparator.new())
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 18)
	root.add_child(columns)
	var left := VBoxContainer.new()
	left.name = "PortraitColumn"
	left.custom_minimum_size = Vector2(250, 0)
	left.add_theme_constant_override("separation", 6)
	columns.add_child(left)
	var portrait_frame := PanelContainer.new()
	portrait_frame.name = "PortraitFrame"
	portrait_frame.custom_minimum_size = Vector2(250, 320)
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait_frame.add_theme_stylebox_override("panel", _style(Color(0.055, 0.085, 0.13, 1.0), Color(0.54, 0.43, 0.24, 1.0), 1, 8))
	left.add_child(portrait_frame)
	_portrait = TextureButton.new()
	_portrait.name = "PortraitButton"
	_portrait.mouse_filter = Control.MOUSE_FILTER_STOP
	_portrait.disabled = false
	_portrait.ignore_texture_size = true
	_portrait.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait.tooltip_text = "点击头像查看人物介绍"
	_portrait.pressed.connect(_toggle_biography)
	portrait_frame.add_child(_portrait)
	_portrait_image = TextureRect.new()
	_portrait_image.name = "Portrait"
	_portrait_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait.add_child(_portrait_image)
	_name_label = Label.new()
	_name_label.name = "GeneralName"
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_font_size_override("font_size", 20)
	_name_label.add_theme_color_override("font_color", GOLD)
	left.add_child(_name_label)
	_phase = Label.new()
	_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase.add_theme_color_override("font_color", Color(1.0, 0.73, 0.32))
	left.add_child(_phase)
	_portrait_hint = Label.new()
	_portrait_hint.name = "PortraitHint"
	_portrait_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_hint.add_theme_font_size_override("font_size", 12)
	_portrait_hint.add_theme_color_override("font_color", Color(0.55, 0.60, 0.68))
	left.add_child(_portrait_hint)
	var right := VBoxContainer.new()
	right.name = "DetailColumn"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(right)
	_right_title = Label.new()
	_right_title.add_theme_font_size_override("font_size", 18)
	_right_title.add_theme_color_override("font_color", GOLD)
	right.add_child(_right_title)
	var scroll := ScrollContainer.new()
	scroll.name = "DetailScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_right_body = VBoxContainer.new()
	_right_body.name = "DetailBody"
	_right_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_right_body.add_theme_constant_override("separation", 9)
	scroll.add_child(_right_body)
	var overlay_root := Control.new()
	overlay_root.name = "OverlayRoot"
	overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.add_child(overlay_root)
	_detail_dismiss_layer = ColorRect.new()
	_detail_dismiss_layer.name = "DetailDismissLayer"
	_detail_dismiss_layer.color = Color(0.0, 0.0, 0.0, 0.0)
	_detail_dismiss_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_detail_dismiss_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_detail_dismiss_layer.visible = false
	_detail_dismiss_layer.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_hide_popup()
			accept_event()
	)
	overlay_root.add_child(_detail_dismiss_layer)
	_popup = PanelContainer.new()
	_popup.name = "GeneralInfoPopup"
	_popup.visible = false
	_popup.clip_contents = true
	_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.z_index = 5
	_popup.add_theme_stylebox_override("panel", _style(Color(0.035, 0.055, 0.09, 0.99), GOLD, 1, 7))
	overlay_root.add_child(_popup)


func _refresh_layout() -> void:
	if _card == null:
		return
	var available := size - PANEL_MARGIN * 2.0
	var target := Vector2(minf(PANEL_MAX_SIZE.x, available.x), minf(PANEL_MAX_SIZE.y, available.y))
	target.x = maxf(320.0, target.x)
	target.y = maxf(260.0, target.y)
	_card.size = target
	_card.position = (size - target) * 0.5


func show_general(general: Dictionary) -> void:
	_current_general = general.duplicate(true)
	shown_general_id = String(general.get("general_id", ""))
	_view_mode = ViewMode.OVERVIEW
	_name_label.text = String(general.get("display_name", "将领"))
	var phase := String(general.get("boss_phase", ""))
	_phase.text = _phase_text(phase) if not phase.is_empty() else ""
	_portrait_image.texture = PORTRAIT_RESOLVER.texture_for(general, phase)
	_refresh_layout()
	_show_summary()
	visible = true
	move_to_front()


func close_general_info() -> void:
	_hide_popup()
	visible = false
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close_general_info()


func refresh_if_showing(general: Dictionary) -> void:
	if visible and shown_general_id == String(general.get("general_id", "")):
		show_general(general)


func _show_summary() -> void:
	_view_mode = ViewMode.OVERVIEW
	_portrait_hint.text = "点击头像查看人物介绍"
	_right_title.text = "核心能力"
	_clear_body()
	var commander := int(_current_general.get("commander", 0))
	_add_stat_row("统帅能力", str(commander), "自身及相邻1格的友军伤害 +%d%%" % GeneralEffectResolver.commander_attack(commander))
	var specialty := int(_current_general.get("specialty_value", 0))
	var specialty_type := String(_current_general.get("specialty_type", ""))
	var specialty_name := _specialty_label(specialty_type)
	var percent := float(_current_general.get("specialty_attack_percent_override", GeneralEffectResolver.specialty_attack_percent(specialty)))
	if specialty <= 0:
		_add_stat_row("步兵能力", "0", "该将官没有普通步兵专精。真正的全兵种加成来自兵种精通 Lv.6 技能。")
	else:
		_add_stat_row(specialty_name, str(specialty), "指挥%s时伤害 +%d%%" % [_specialty_unit_name(specialty_type), roundi(percent * 100.0)])
	var rank := String(_current_general.get("rank_label", _current_general.get("rank", "")))
	var hp_bonus := roundi(GeneralEffectResolver.rank_hp_percent(String(_current_general.get("rank", ""))) * 100.0)
	_add_stat_row("军衔", rank, "最大生命值 +%d%%" % hp_bonus)
	var divider := HSeparator.new()
	_right_body.add_child(divider)
	var skill_title := Label.new()
	skill_title.text = "技能"
	skill_title.add_theme_font_size_override("font_size", 18)
	skill_title.add_theme_color_override("font_color", GOLD)
	_right_body.add_child(skill_title)
	var grid := GridContainer.new()
	grid.name = "SkillSlots"
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	_right_body.add_child(grid)
	var skill_index := 0
	for skill_value: Variant in _current_general.get("skills", []):
		if skill_value is Dictionary:
			_add_skill_slot(grid, skill_value as Dictionary, skill_index)
		skill_index += 1
	if shown_general_id == "player_commander":
		for empty_index in range(maxi(0, 5 - grid.get_child_count())):
			_add_empty_slot(grid)


func _show_biography() -> void:
	_view_mode = ViewMode.BIOGRAPHY
	_portrait_hint.text = "再次点击头像返回将领信息"
	_right_title.text = "人物介绍"
	_clear_body()
	var bio := Label.new()
	bio.name = "Biography"
	bio.text = String(_current_general.get("biography", _current_general.get("bio", "")))
	bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bio.add_theme_font_size_override("font_size", 15)
	bio.add_theme_color_override("font_color", Color(0.82, 0.86, 0.91))
	_right_body.add_child(bio)


func _toggle_biography() -> void:
	_hide_popup()
	if _view_mode == ViewMode.BIOGRAPHY:
		_show_summary()
	else:
		_show_biography()


func _add_stat_row(title: String, value: String, detail: String) -> void:
	var row := Button.new()
	row.name = "CoreAbilityRow"
	row.text = "%s                                      %s" % [title, value]
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.flat = true
	row.custom_minimum_size.y = 34
	row.add_theme_font_size_override("font_size", 15)
	row.add_theme_stylebox_override("normal", _style(Color(0.05, 0.07, 0.10, 0.55), Color(0.32, 0.28, 0.18, 0.50), 1, 4))
	row.add_theme_stylebox_override("hover", _style(Color(0.09, 0.11, 0.15, 0.80), Color(0.70, 0.56, 0.28, 0.75), 1, 4))
	row.pressed.connect(_toggle_popup.bind("", detail, row, true))
	_right_body.add_child(row)


func _add_skill_slot(grid: GridContainer, skill: Dictionary, index: int) -> void:
	var name := String(skill.get("name", "技能"))
	var skill_id := String(skill.get("skill_id", "%s_%d" % [shown_general_id, index]))
	var slot := VBoxContainer.new()
	slot.name = "GeneralSkillSlot_%s" % skill_id
	slot.custom_minimum_size = Vector2(84, 91)
	slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slot.add_theme_constant_override("separation", 3)
	grid.add_child(slot)
	var icon_button := TextureButton.new()
	icon_button.name = "IconButton"
	icon_button.custom_minimum_size = Vector2(72, 72)
	icon_button.ignore_texture_size = true
	icon_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	icon_button.mouse_filter = Control.MOUSE_FILTER_STOP
	icon_button.texture_normal = SKILL_ICON_RESOLVER.icon_for(skill_id)
	icon_button.tooltip_text = "点击查看技能说明"
	icon_button.add_theme_stylebox_override("normal", _style(Color(0.04, 0.065, 0.10, 1.0), Color(0.75, 0.58, 0.25, 1.0), 1, 5))
	icon_button.pressed.connect(_toggle_popup.bind(_skill_name_without_level(name), _skill_detail(index, String(skill.get("description", ""))), icon_button))
	slot.add_child(icon_button)
	var icon := TextureRect.new()
	icon.name = "SkillIcon"
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = icon_button.texture_normal
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_button.add_child(icon)
	var level := _skill_level(name)
	if level > 0:
		var level_label := Label.new()
		level_label.name = "LevelLabel"
		level_label.text = "Lv.%d" % level
		level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		level_label.custom_minimum_size.y = 16
		level_label.add_theme_font_size_override("font_size", 12)
		level_label.add_theme_color_override("font_color", GOLD)
		slot.add_child(level_label)


func _add_empty_slot(grid: GridContainer) -> void:
	var slot := VBoxContainer.new()
	slot.name = "GeneralSkillSlot_Empty_%d" % grid.get_child_count()
	slot.custom_minimum_size = Vector2(84, 91)
	slot.add_theme_constant_override("separation", 3)
	var icon := Label.new()
	icon.text = "＋"
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.custom_minimum_size = Vector2(72, 72)
	icon.add_theme_font_size_override("font_size", 26)
	icon.add_theme_color_override("font_color", Color(0.42, 0.46, 0.52))
	slot.add_child(icon)
	var label := Label.new()
	label.text = "空技能槽"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(0.42, 0.46, 0.52))
	slot.add_child(label)
	grid.add_child(slot)


func _toggle_popup(title: String, body: String, anchor: Control, prefer_below: bool = false) -> void:
	if _popup.visible and String(_popup.get_meta("popup_title", "")) == title:
		_hide_popup()
		return
	for child in _popup.get_children(): child.queue_free()
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 9)
	margin.add_theme_constant_override("margin_right", 9)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_bottom", 7)
	_popup.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	margin.add_child(content)
	var content_height := 0.0
	if not title.is_empty():
		var title_label := Label.new()
		title_label.text = title
		title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_label.add_theme_font_size_override("font_size", 16)
		title_label.add_theme_color_override("font_color", GOLD)
		content.add_child(title_label)
		content_height += title_label.get_combined_minimum_size().y + 4.0
	# Label's wrapped minimum size depends on the active font and could force a
	# short tooltip to an oversized height. RichTextLabel keeps the explicit
	# content viewport, while its text still wraps at the popup's fixed width.
	var estimated_body_height := clampf(ceil(float(body.length()) / 24.0) * 18.0, 20.0, 112.0)
	var body_text := RichTextLabel.new()
	body_text.text = body
	body_text.fit_content = false
	body_text.scroll_active = false
	body_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_text.custom_minimum_size = Vector2(250, estimated_body_height)
	body_text.add_theme_font_size_override("normal_font_size", 13)
	body_text.add_theme_color_override("default_color", Color(0.84, 0.87, 0.92))
	content.add_child(body_text)
	content_height += estimated_body_height
	var popup_size := Vector2(268, clampf(content_height + 14.0, 42.0, 150.0))
	_popup.size = popup_size
	var anchor_rect := anchor.get_global_rect()
	var anchor_local := anchor_rect.position - _card.global_position
	var desired := anchor_local + Vector2(anchor_rect.size.x * 0.5 - _popup.size.x * 0.5, anchor_rect.size.y + 8.0 if prefer_below else -_popup.size.y - 8.0)
	if not prefer_below and desired.y < 8.0:
		desired.y = anchor_local.y + anchor_rect.size.y + 8.0
	elif prefer_below and desired.y + _popup.size.y > _card.size.y - 8.0:
		desired.y = anchor_local.y - _popup.size.y - 8.0
	_popup.position = Vector2(clampf(desired.x, 8.0, _card.size.x - _popup.size.x - 8.0), clampf(desired.y, 8.0, _card.size.y - _popup.size.y - 8.0))
	_popup.set_meta("popup_title", title)
	_detail_dismiss_layer.visible = true
	_popup.visible = true
	# PanelContainer may apply a child minimum size on the next layout pass.
	# Reapply the content-derived height after that pass so short text never
	# inherits a tall tooltip from a wrapped description.
	_popup.call_deferred("set_size", popup_size)


func _hide_popup() -> void:
	if _popup != null:
		_popup.visible = false
	if _detail_dismiss_layer != null:
		_detail_dismiss_layer.visible = false


func _clear_body() -> void:
	for child in _right_body.get_children():
		child.queue_free()


func _phase_text(phase: String) -> String:
	match phase:
		"NORMAL": return "第一形态"
		"TRANSITION": return "神使降临"
		"SUN_GUARD": return "日耀神卫"
		_: return phase


func _skill_detail(index: int, fallback: String) -> String:
	match shown_general_id:
		"player_commander":
			match index:
				0: return "周围 2 格友军攻击力 +10，不包括自身。"
				1: return "指挥任意类型单位时，伤害 +30%。"
				2: return "受到的伤害降低 30%。"
		"narr_jaye":
			match index:
				0: return "自身攻击力 +10%；受到的伤害 +20%。"
				1: return "生命低于 50% 时伤害 +20%，士气下限为 -2。"
				2: return "最大生命值额外 +30%。"
				3: return "处于森林、雨林地形时，伤害 +20%。"
				4: return "受到的伤害降低 25%。"
		"herman_meyers":
			match index:
				0: return "使用远程攻击时，伤害 +30%。"
				2: return "在森林、雨林地形移动时消耗固定为 1。"
				3: return "处于森林、雨林地形时，伤害 +20%。"
		"temimar":
			match index:
				0: return "每回合开始恢复自身最大生命值的 5%；每 5 回合相邻友军士气 +1。"
				1: return "攻击时有 30% 概率使目标无法反击。"
				2: return "处于森林、雨林地形时，伤害 +20%。"
				3: return "指挥步兵时，伤害 +15%。"
		"donald_iv":
			match index:
				0: return "最大生命值额外 +50%；受到的伤害降低 30%；移动力 +3。"
				1: return "所在城市的建筑与升级金币消耗降低 20%，维护费降低 50%。"
				2: return "所在城市及其行省的所有产出提高 30%。"
				3: return "士气下限为 0。"
	if fallback.begins_with("DEFERRED") or fallback.begins_with("SUPPORTED"):
		return "该技能的正式效果说明将在后续档案更新中补充。"
	return fallback


func _skill_level(name: String) -> int:
	var match_result := RegEx.create_from_string("([0-9]+)\\s*级").search(name)
	return int(match_result.get_string(1)) if match_result != null else 0


func _skill_name_without_level(name: String) -> String:
	return RegEx.create_from_string("\\s*[0-9]+\\s*级").sub(name, "").strip_edges()


func _specialty_label(specialty_type: String) -> String:
	match specialty_type:
		"infantry": return "步兵能力"
		"cavalry": return "骑兵能力"
		"ranged": return "远程能力"
		"naval", "navy": return "海军能力"
		_: return "兵种能力"


func _specialty_unit_name(specialty_type: String) -> String:
	match specialty_type:
		"infantry": return "步兵"
		"cavalry": return "骑兵"
		"ranged": return "远程单位"
		"naval", "navy": return "海军单位"
		_: return "对应兵种"


func _style(fill: Color, border: Color, width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	return style
