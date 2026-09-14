extends Control

const CHAPTER_ID := "chapter1"
const FIRST_STAGE_ID := "chapter1_greenwater_outpost"
const CHAPTER_SELECT_PATH := "res://scenes/ChapterSelect.tscn"
const STAGE_DATA_PATH := "res://data/stages.json"
const MAP_SOURCE_SIZE := Vector2(1123.0, 1401.0)
const CONTENT_OVERSCAN := 1.4
const DRAG_THRESHOLD := 4.0
const BATTLE_ASSET_PREWARMER := preload("res://scripts/BattleAssetPrewarmer.gd")
const GENERAL_REGISTRY := preload("res://scripts/generals/GeneralRegistry.gd")
const PORTRAIT_RESOLVER := preload("res://scripts/generals/GeneralPortraitResolver.gd")
const GENERAL_PORTRAIT_PLACEHOLDER := preload("res://assets/generals/portraits/general_placeholder.svg")
const CHAPTER_INTRO_SCENE := preload("res://scenes/ui/ChapterIntroScroll.tscn")

@onready var map_viewport: ColorRect = $MapViewport
@onready var map_content: Control = $MapViewport/MapContent
@onready var map_background: TextureRect = $MapViewport/MapContent/MapBackground
@onready var stage_point: Button = $MapViewport/MapContent/StageMarkerLayer/GreenwaterOutpostStagePoint
@onready var second_stage_point: Button = $MapViewport/MapContent/StageMarkerLayer/XuanheHighBridgeStagePoint
@onready var third_stage_point: Button = $MapViewport/MapContent/StageMarkerLayer/DenseForestBattleStagePoint
@onready var stage_marker_layer: Control = $MapViewport/MapContent/StageMarkerLayer
@onready var screen_mask: ColorRect = $HUDLayer/ScreenMask
@onready var stage_info_panel: PanelContainer = $HUDLayer/StageInfoPanel
@onready var stage_portrait: TextureRect = $HUDLayer/StageInfoPanel/InfoHBox/PortraitBox/PortraitFrame/Portrait
@onready var stage_general_name: Label = $HUDLayer/StageInfoPanel/InfoHBox/PortraitBox/GeneralName
@onready var chapter_index: Label = $HUDLayer/StageInfoPanel/InfoHBox/DescriptionBox/ChapterIndex
@onready var description_text: Label = $HUDLayer/StageInfoPanel/InfoHBox/DescriptionBox/DescText
@onready var reward_title: Label = $HUDLayer/StageInfoPanel/InfoHBox/RightBox/RewardTitle
@onready var reward_gold: Label = $HUDLayer/StageInfoPanel/InfoHBox/RightBox/RewardGold
@onready var reward_iron: Label = $HUDLayer/StageInfoPanel/InfoHBox/RightBox/RewardIron
@onready var progress_status: Label = $HUDLayer/StageInfoPanel/InfoHBox/RightBox/ProgressStatus
@onready var best_stars: Label = $HUDLayer/StageInfoPanel/InfoHBox/RightBox/BestStars
@onready var start_button: Button = $HUDLayer/StageInfoPanel/InfoHBox/RightBox/StartButton
@onready var story_button: Button = $HUDLayer/StageInfoPanel/InfoHBox/RightBox/DifficultyButtons/StoryButton
@onready var hard_button: Button = $HUDLayer/StageInfoPanel/InfoHBox/RightBox/DifficultyButtons/HardButton
@onready var exit_button: Button = $HUDLayer/ExitButton
@onready var story_replay_button: Button = $HUDLayer/StoryReplayButton
@onready var chapter_intro_layer: CanvasLayer = $ChapterIntroLayer

var stage_definitions: Dictionary = {}
var selected_stage: Dictionary = {}
var general_registry: GeneralRegistry
var battle_asset_prewarmer: BattleAssetPrewarmer
var is_dragging_map := false
var drag_start_mouse := Vector2.ZERO
var drag_start_content_pos := Vector2.ZERO
var _start_switch_pending := false
var selected_difficulty_id := "story"
var chapter_progress: Node = null
var _progress_hint_serial := 0
var stage_status_layer: Control = null
var restart_confirmation_dialog: ConfirmationDialog = null
var pending_start_stage_id := ""
var stage_detail_close_button: Button = null
var intro_replay_overlay: ChapterIntroScroll = null
var _intro_restore_visibility: Dictionary = {}


func _ready() -> void:
	var bgm_manager := get_node_or_null("/root/BGMManager")
	if bgm_manager != null and bgm_manager.has_method("play_chapter1_music"):
		bgm_manager.call("play_chapter1_music")
	_load_stage_definitions()
	chapter_progress = get_node_or_null("/root/ChapterProgress")
	var campaign_session := _is_campaign_session()
	if chapter_progress != null and chapter_progress.has_method("reload_from_disk"):
		chapter_progress.call("reload_from_disk", campaign_session)
	print("[Chapter1Map] campaign_session=%s" % str(campaign_session))
	if campaign_session and chapter_progress != null and chapter_progress.has_method("is_stage_unlocked"):
		print("[Chapter1Map] stage2_unlocked=%s" % str(bool(chapter_progress.call("is_stage_unlocked", CHAPTER_ID, "chapter1_xuanhe_high_bridge"))))
	if chapter_progress != null and chapter_progress.has_signal("progress_changed"):
		chapter_progress.progress_changed.connect(_refresh_progress_ui)
	general_registry = GENERAL_REGISTRY.new()
	general_registry.load_registry()
	map_viewport.gui_input.connect(_on_map_viewport_gui_input)
	screen_mask.gui_input.connect(_on_screen_mask_gui_input)
	stage_point.pressed.connect(_on_stage_point_pressed)
	second_stage_point.pressed.connect(_on_second_stage_point_pressed)
	third_stage_point.pressed.connect(_on_third_stage_point_pressed)
	start_button.pressed.connect(_on_start_button_pressed)
	story_button.pressed.connect(_on_story_button_pressed)
	hard_button.pressed.connect(_on_hard_button_pressed)
	exit_button.pressed.connect(_on_exit_button_pressed)
	story_replay_button.pressed.connect(_on_story_replay_pressed)
	story_replay_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_ensure_stage_status_layer()
	_ensure_restart_confirmation_dialog()
	_ensure_stage_detail_close_button()
	for marker: Button in [stage_point, second_stage_point, third_stage_point]:
		marker.mouse_filter = Control.MOUSE_FILTER_STOP
		marker.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var stage_id := _stage_id_for_marker(marker)
		marker.mouse_entered.connect(_on_stage_marker_mouse_entered.bind(marker, stage_id))
		marker.mouse_exited.connect(_on_stage_marker_mouse_exited.bind(marker, stage_id))
	start_button.mouse_filter = Control.MOUSE_FILTER_STOP
	exit_button.mouse_filter = Control.MOUSE_FILTER_STOP
	stage_info_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	map_viewport.mouse_filter = Control.MOUSE_FILTER_PASS
	story_replay_button.mouse_filter = Control.MOUSE_FILTER_STOP
	story_replay_button.tooltip_text = "回看剧情"
	story_replay_button.show()
	map_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_title.hide()
	reward_gold.hide()
	reward_iron.hide()
	_refresh_difficulty_buttons()
	_refresh_progress_ui()
	call_deferred("_setup_map")


func _load_stage_definitions() -> void:
	var file: FileAccess = FileAccess.open(STAGE_DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("Chapter1Map cannot read stage data: %s" % STAGE_DATA_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		stage_definitions = (parsed as Dictionary).get("stages", {}) as Dictionary


func _setup_map() -> void:
	var viewport_size: Vector2 = map_viewport.size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		call_deferred("_setup_map")
		return
	var scale_to_cover: float = maxf(viewport_size.x / MAP_SOURCE_SIZE.x, viewport_size.y / MAP_SOURCE_SIZE.y)
	map_content.size = MAP_SOURCE_SIZE * scale_to_cover * CONTENT_OVERSCAN
	map_background.size = map_content.size
	_layout_stage_point()
	_refresh_progress_ui()
	_focus_first_stage()
	_refresh_stage_marker_overlays()


func _layout_stage_point() -> void:
	_layout_stage_marker(stage_point, FIRST_STAGE_ID)
	_layout_stage_marker(second_stage_point, "chapter1_xuanhe_high_bridge")
	_layout_stage_marker(third_stage_point, "chapter1_dense_forest_battle")
	_refresh_stage_marker_overlays()


func _layout_stage_marker(marker: Button, stage_id: String) -> void:
	var stage_data: Dictionary = _stage_for_id(stage_id)
	var position_data: Dictionary = stage_data.get("position", {}) as Dictionary
	var normalized_position: Vector2 = Vector2(
		clampf(float(position_data.get("x", 0.5)), 0.0, 1.0),
		clampf(float(position_data.get("y", 0.5)), 0.0, 1.0)
	)
	var pole_base: Vector2 = map_content.size * normalized_position
	# The data coordinate is the flagpole's contact point with the chapter map.
	marker.position = pole_base - Vector2(marker.size.x * 0.5, marker.size.y)


func _refresh_progress_ui() -> void:
	for entry: Array in [
		[stage_point, FIRST_STAGE_ID],
		[second_stage_point, "chapter1_xuanhe_high_bridge"],
		[third_stage_point, "chapter1_dense_forest_battle"]
	]:
		_apply_stage_marker_state(entry[0] as Button, String(entry[1]))
	if not selected_stage.is_empty():
		_refresh_stage_info_progress()


func _apply_stage_marker_state(marker: Button, stage_id: String) -> void:
	if marker == null:
		return
	var unlocked := _is_stage_unlocked(stage_id)
	var state := _stage_progress(stage_id)
	marker.disabled = false
	marker.modulate = Color(1.0, 1.0, 1.0, 1.0) if unlocked else Color(0.48, 0.50, 0.54, 0.72)
	marker.tooltip_text = "尚未解锁" if not unlocked else String(_stage_for_id(stage_id).get("title", stage_id))
	# Status text is a sibling of the modulated flag, so locked text remains
	# opaque white even when the flag body is dimmed.
	var legacy_badge := marker.get_node_or_null("ProgressBadge") as Label
	if legacy_badge != null:
		legacy_badge.queue_free()
	var badge := stage_status_layer.get_node_or_null("ProgressBadge_%s" % stage_id) as Control
	if badge == null or badge.get_node_or_null("LockedLabel") == null:
		if badge != null:
			badge.free()
		badge = Control.new()
		badge.name = "ProgressBadge_%s" % stage_id
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage_status_layer.add_child(badge)
		_ensure_progress_badge_children(badge)
	badge.z_index = 4
	badge.position = marker.position
	badge.size = Vector2(marker.size.x, marker.size.y + 42.0)
	var locked_label := badge.get_node("LockedLabel") as Label
	var star_row := badge.get_node("StarRow") as Control
	if not unlocked:
		# Keep lock and locked text in one stable node. Refreshing progress must
		# not leave stale completion or star text behind.
		locked_label.text = "🔒\n未解锁"
		locked_label.visible = true
		locked_label.position = Vector2(0.0, marker.size.y * 0.30)
		locked_label.size = Vector2(marker.size.x, 82.0)
		star_row.hide()
	else:
		var historical_stars := _historical_best_stars(state)
		locked_label.hide()
		star_row.position = Vector2(0.0, marker.size.y + 2.0)
		star_row.size = Vector2(marker.size.x, 40.0)
		star_row.visible = historical_stars > 0
		_refresh_progress_badge_stars(star_row, historical_stars, marker.size.x)
	_refresh_stage_marker_overlay(marker, stage_id)


func _ensure_progress_badge_children(badge: Control) -> void:
	var locked_label := Label.new()
	locked_label.name = "LockedLabel"
	locked_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	locked_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	locked_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	locked_label.add_theme_font_size_override("font_size", 21)
	locked_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
	badge.add_child(locked_label)

	var star_row := Control.new()
	star_row.name = "StarRow"
	star_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star_row.size = Vector2(116.0, 40.0)
	badge.add_child(star_row)
	for star_name: String in ["LeftStar", "CenterStar", "RightStar"]:
		var star := Label.new()
		star.name = star_name
		star.text = "★"
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		star.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		star.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42, 1.0))
		star.add_theme_color_override("font_shadow_color", Color(0.10, 0.06, 0.02, 0.85))
		star.add_theme_constant_override("shadow_offset_x", 1)
		star.add_theme_constant_override("shadow_offset_y", 1)
		star_row.add_child(star)


func _refresh_progress_badge_stars(star_row: Control, historical_stars: int, marker_width: float) -> void:
	var left_star := star_row.get_node("LeftStar") as Label
	var center_star := star_row.get_node("CenterStar") as Label
	var right_star := star_row.get_node("RightStar") as Label
	var side_width := 36.0
	var center_width := 44.0
	left_star.position = Vector2(0.0, 2.0)
	left_star.size = Vector2(side_width, 34.0)
	center_star.position = Vector2((marker_width - center_width) * 0.5, 0.0)
	center_star.size = Vector2(center_width, 40.0)
	right_star.position = Vector2(marker_width - side_width, 2.0)
	right_star.size = Vector2(side_width, 34.0)
	left_star.add_theme_font_size_override("font_size", 21)
	center_star.add_theme_font_size_override("font_size", 30)
	right_star.add_theme_font_size_override("font_size", 21)
	left_star.visible = historical_stars >= 2
	center_star.visible = historical_stars == 1 or historical_stars >= 3
	right_star.visible = historical_stars >= 2


func _ensure_stage_status_layer() -> void:
	if stage_status_layer != null and is_instance_valid(stage_status_layer):
		return
	stage_status_layer = Control.new()
	stage_status_layer.name = "StageMarkerStatusLayer"
	stage_status_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage_status_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_status_layer.z_index = 3
	stage_marker_layer.add_child(stage_status_layer)


func _stage_id_for_marker(marker: Button) -> String:
	if marker == second_stage_point:
		return "chapter1_xuanhe_high_bridge"
	if marker == third_stage_point:
		return "chapter1_dense_forest_battle"
	return FIRST_STAGE_ID


func _ensure_stage_hover_outline(marker: Button, stage_id: String) -> Panel:
	var outline := stage_marker_layer.get_node_or_null("StageFlagHoverOutline_%s" % stage_id) as Panel
	if outline == null:
		outline = Panel.new()
		outline.name = "StageFlagHoverOutline_%s" % stage_id
		outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		outline.z_index = 2
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		style.border_color = Color(1.0, 0.84, 0.38, 0.95)
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.shadow_color = Color(1.0, 0.72, 0.18, 0.45)
		style.shadow_size = 5
		outline.add_theme_stylebox_override("panel", style)
		outline.visible = false
		stage_marker_layer.add_child(outline)
	return outline


func _refresh_stage_marker_overlay(marker: Button, stage_id: String) -> void:
	if marker == null or stage_marker_layer == null:
		return
	var outline := _ensure_stage_hover_outline(marker, stage_id)
	outline.position = marker.position + Vector2(2.0, 2.0)
	outline.size = marker.size - Vector2(4.0, 4.0)
	if not _is_stage_unlocked(stage_id):
		var style := outline.get_theme_stylebox("panel") as StyleBoxFlat
		if style != null:
			style.border_color = Color(0.82, 0.86, 0.92, 0.9)


func _refresh_stage_marker_overlays() -> void:
	if stage_marker_layer == null:
		return
	for marker: Button in [stage_point, second_stage_point, third_stage_point]:
		_refresh_stage_marker_overlay(marker, _stage_id_for_marker(marker))


func _on_stage_marker_mouse_entered(marker: Button, stage_id: String) -> void:
	var outline := _ensure_stage_hover_outline(marker, stage_id)
	outline.show()


func _on_stage_marker_mouse_exited(_marker: Button, stage_id: String) -> void:
	var outline := stage_marker_layer.get_node_or_null("StageFlagHoverOutline_%s" % stage_id) as Panel
	if outline != null:
		outline.hide()


func _historical_best_stars(state: Dictionary) -> int:
	return clampi(maxi(int(state.get("best_story_stars", 0)), int(state.get("best_hard_stars", 0))), 0, 3)


func _is_stage_unlocked(stage_id: String) -> bool:
	if not _is_campaign_session():
		return stage_id == FIRST_STAGE_ID
	return chapter_progress != null and chapter_progress.has_method("is_stage_unlocked") and bool(chapter_progress.call("is_stage_unlocked", CHAPTER_ID, stage_id))


func _stage_progress(stage_id: String) -> Dictionary:
	if not _is_campaign_session():
		return {
			"unlocked": stage_id == FIRST_STAGE_ID,
			"story_completed": false,
			"hard_completed": false,
			"best_story_stars": 0,
			"best_hard_stars": 0,
		}
	if chapter_progress == null or not chapter_progress.has_method("stage_progress"):
		return {}
	return chapter_progress.call("stage_progress", CHAPTER_ID, stage_id) as Dictionary


func _is_campaign_session() -> bool:
	var battle_context := get_node_or_null("/root/BattleContext")
	return battle_context != null and battle_context.has_method("is_campaign_session") and bool(battle_context.call("is_campaign_session"))


func _focus_first_stage() -> void:
	var stage_data: Dictionary = _stage_for_id(FIRST_STAGE_ID)
	var position_data: Dictionary = stage_data.get("position", {}) as Dictionary
	var normalized_position: Vector2 = Vector2(float(position_data.get("x", 0.5)), float(position_data.get("y", 0.5)))
	var pole_base: Vector2 = map_content.size * normalized_position
	var desired_screen_position: Vector2 = Vector2(map_viewport.size.x * 0.47, map_viewport.size.y * 0.38)
	map_content.position = desired_screen_position - pole_base
	_clamp_map_content()


func _clamp_map_content() -> void:
	var min_position: Vector2 = map_viewport.size - map_content.size
	map_content.position = Vector2(
		clampf(map_content.position.x, min_position.x, 0.0),
		clampf(map_content.position.y, min_position.y, 0.0)
	)


func _on_map_viewport_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_button: InputEventMouseButton = event as InputEventMouseButton
		if mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_LEFT:
			is_dragging_map = true
			drag_start_mouse = mouse_button.global_position
			drag_start_content_pos = map_content.position
			map_viewport.accept_event()
		elif not mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_LEFT:
			is_dragging_map = false
			map_viewport.accept_event()
	if event is InputEventMouseMotion and is_dragging_map:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		var delta: Vector2 = motion.global_position - drag_start_mouse
		if delta.length() > DRAG_THRESHOLD:
			map_content.position = drag_start_content_pos + delta
			_clamp_map_content()
		map_viewport.accept_event()


func _on_stage_point_pressed() -> void:
	_show_stage_info(FIRST_STAGE_ID)


func _on_second_stage_point_pressed() -> void:
	_show_stage_info("chapter1_xuanhe_high_bridge")


func _on_third_stage_point_pressed() -> void:
	_show_stage_info("chapter1_dense_forest_battle")


func _show_stage_info(stage_id: String) -> void:
	selected_stage = _stage_for_id(stage_id)
	if selected_stage.is_empty():
		push_error("Chapter1Map stage is missing: %s" % stage_id)
		return
	chapter_index.text = "第一章 · %s" % String(selected_stage.get("title", stage_id))
	description_text.text = String(selected_stage.get("description", ""))
	_refresh_stage_featured_general(selected_stage)
	_refresh_stage_info_progress()
	if battle_asset_prewarmer == null:
		battle_asset_prewarmer = BATTLE_ASSET_PREWARMER.new()
		add_child(battle_asset_prewarmer)
	battle_asset_prewarmer.prewarm_stage(String(selected_stage.get("battle_map_path", "")))
	screen_mask.show()
	stage_info_panel.show()
	story_replay_button.hide()
	call_deferred("_sync_stage_detail_close_button")
	if not _is_stage_unlocked(stage_id):
		_show_progress_hint("尚未解锁")


func _refresh_stage_info_progress() -> void:
	if selected_stage.is_empty() or progress_status == null:
		return
	var stage_id := String(selected_stage.get("stage_id", ""))
	var unlocked := _is_stage_unlocked(stage_id)
	var state := _stage_progress(stage_id)
	var story_done := bool(state.get("story_completed", false))
	var hard_done := bool(state.get("hard_completed", false))
	if not unlocked:
		progress_status.text = "状态：尚未解锁"
		progress_status.add_theme_color_override("font_color", Color(0.72, 0.74, 0.78))
	else:
		progress_status.text = "状态：已完成" if story_done or hard_done else "状态：已解锁"
		progress_status.add_theme_color_override("font_color", Color(0.70, 0.91, 0.66) if story_done or hard_done else Color(0.84, 0.84, 0.84))
	best_stars.text = "历史最高星级  %d/3" % _historical_best_stars(state)
	best_stars.show()
	hard_button.disabled = not story_done
	hard_button.tooltip_text = "完成本关剧情后解锁困难难度" if not story_done else ""
	start_button.disabled = not unlocked or _start_switch_pending
	start_button.text = "未解锁" if not unlocked else ("正在部署部队…" if _start_switch_pending else "再次挑战" if story_done or hard_done else "开始")


func _show_progress_hint(message: String) -> void:
	_progress_hint_serial += 1
	var serial := _progress_hint_serial
	var hint := get_node_or_null("HUDLayer/ProgressHint") as Label
	if hint == null:
		hint = Label.new()
		hint.name = "ProgressHint"
		hint.set_anchors_preset(Control.PRESET_TOP_WIDE)
		hint.offset_top = 70.0
		hint.offset_bottom = 106.0
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hint.add_theme_font_size_override("font_size", 19)
		hint.add_theme_color_override("font_color", Color(1.0, 0.86, 0.54))
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$HUDLayer.add_child(hint)
	hint.text = message
	hint.show()
	await get_tree().create_timer(1.2).timeout
	if serial == _progress_hint_serial and is_instance_valid(hint):
		hint.hide()


func _refresh_stage_featured_general(stage_data: Dictionary) -> void:
	var general_id: String = String(stage_data.get("featured_general_id", ""))
	var general: Dictionary = general_registry.general_for_id(general_id)
	if general.is_empty():
		stage_portrait.texture = GENERAL_PORTRAIT_PLACEHOLDER
		stage_general_name.text = general_id
		return
	var portrait: Texture2D = PORTRAIT_RESOLVER.texture_for(general)
	stage_portrait.texture = portrait if portrait != null else GENERAL_PORTRAIT_PLACEHOLDER
	stage_general_name.text = String(general.get("display_name", general_id))


func _ensure_stage_detail_close_button() -> void:
	if stage_detail_close_button != null and is_instance_valid(stage_detail_close_button):
		return
	stage_detail_close_button = Button.new()
	stage_detail_close_button.name = "StageDetailCloseButton"
	stage_detail_close_button.text = "×"
	stage_detail_close_button.custom_minimum_size = Vector2(34.0, 30.0)
	stage_detail_close_button.add_theme_font_size_override("font_size", 24)
	stage_detail_close_button.focus_mode = Control.FOCUS_NONE
	stage_detail_close_button.mouse_filter = Control.MOUSE_FILTER_STOP
	stage_detail_close_button.visible = false
	stage_detail_close_button.pressed.connect(_close_stage_info)
	$HUDLayer.add_child(stage_detail_close_button)


func _sync_stage_detail_close_button() -> void:
	if stage_detail_close_button == null or not is_instance_valid(stage_detail_close_button):
		return
	stage_detail_close_button.position = stage_info_panel.position + Vector2(stage_info_panel.size.x - 42.0, 8.0)
	stage_detail_close_button.visible = stage_info_panel.visible


func _close_stage_info() -> void:
	if screen_mask != null:
		screen_mask.hide()
	if stage_info_panel != null:
		stage_info_panel.hide()
	if stage_detail_close_button != null and is_instance_valid(stage_detail_close_button):
		stage_detail_close_button.hide()
	if intro_replay_overlay == null or not is_instance_valid(intro_replay_overlay):
		story_replay_button.show()


func _on_story_replay_pressed() -> void:
	if intro_replay_overlay != null and is_instance_valid(intro_replay_overlay):
		return
	_capture_and_hide_map_ui_for_intro()
	intro_replay_overlay = CHAPTER_INTRO_SCENE.instantiate() as ChapterIntroScroll
	if intro_replay_overlay == null:
		_restore_map_ui_after_intro()
		return
	intro_replay_overlay.configure(CHAPTER_ID, ChapterIntroScroll.IntroMode.REPLAY)
	intro_replay_overlay.finished.connect(_on_story_replay_finished.bind(intro_replay_overlay))
	chapter_intro_layer.add_child(intro_replay_overlay)
	print("[CHAPTER_INTRO_REPLAY] OPEN chapter=%s" % CHAPTER_ID)


func _on_story_replay_finished(result: String, overlay: ChapterIntroScroll) -> void:
	if overlay != intro_replay_overlay:
		return
	print("[CHAPTER_INTRO_REPLAY] CLOSE chapter=%s result=%s" % [CHAPTER_ID, result])
	if is_instance_valid(overlay):
		overlay.queue_free()
	intro_replay_overlay = null
	_restore_map_ui_after_intro()


func _capture_and_hide_map_ui_for_intro() -> void:
	var progress_hint := get_node_or_null("HUDLayer/ProgressHint") as Control
	_intro_restore_visibility = {
		"exit_button": exit_button.visible,
		"story_replay_button": story_replay_button.visible,
		"screen_mask": screen_mask.visible,
		"stage_info_panel": stage_info_panel.visible,
		"stage_detail_close_button": stage_detail_close_button != null and is_instance_valid(stage_detail_close_button) and stage_detail_close_button.visible,
		"progress_hint": progress_hint != null and progress_hint.visible,
	}
	exit_button.hide()
	story_replay_button.hide()
	screen_mask.hide()
	stage_info_panel.hide()
	if stage_detail_close_button != null and is_instance_valid(stage_detail_close_button):
		stage_detail_close_button.hide()
	if progress_hint != null:
		progress_hint.hide()


func _restore_map_ui_after_intro() -> void:
	if _intro_restore_visibility.is_empty():
		story_replay_button.show()
		return
	exit_button.visible = bool(_intro_restore_visibility.get("exit_button", false))
	story_replay_button.visible = bool(_intro_restore_visibility.get("story_replay_button", false))
	screen_mask.visible = bool(_intro_restore_visibility.get("screen_mask", false))
	stage_info_panel.visible = bool(_intro_restore_visibility.get("stage_info_panel", false))
	if stage_detail_close_button != null and is_instance_valid(stage_detail_close_button):
		stage_detail_close_button.visible = bool(_intro_restore_visibility.get("stage_detail_close_button", false))
	var progress_hint := get_node_or_null("HUDLayer/ProgressHint") as Control
	if progress_hint != null:
		progress_hint.visible = bool(_intro_restore_visibility.get("progress_hint", false))
	_intro_restore_visibility.clear()
	if stage_info_panel.visible:
		call_deferred("_sync_stage_detail_close_button")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and stage_info_panel.visible:
		_close_stage_info()
		get_viewport().set_input_as_handled()


func _is_debug_stage() -> bool:
	var battle_context := get_node_or_null("/root/BattleContext")
	return battle_context != null and battle_context.has_method("is_debug_stage") and bool(battle_context.call("is_debug_stage"))


func _on_screen_mask_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_position := (event as InputEventMouseButton).global_position
		for entry: Array in [
			[stage_point, FIRST_STAGE_ID],
			[second_stage_point, "chapter1_xuanhe_high_bridge"],
			[third_stage_point, "chapter1_dense_forest_battle"],
		]:
			var marker := entry[0] as Button
			if marker != null and marker.get_global_rect().has_point(mouse_position):
				_show_stage_info(String(entry[1]))
				get_viewport().set_input_as_handled()
				return
		_close_stage_info()
		get_viewport().set_input_as_handled()


func _on_start_button_pressed() -> void:
	if _start_switch_pending or selected_stage.is_empty():
		return
	var stage_id: String = String(selected_stage.get("stage_id", FIRST_STAGE_ID))
	if not _is_stage_unlocked(stage_id):
		_show_progress_hint("尚未解锁")
		return
	var battle_map_path: String = String(selected_stage.get("battle_map_path", ""))
	if battle_map_path.is_empty() or not FileAccess.file_exists(battle_map_path):
		push_error("Chapter1Map battle map is missing: %s" % battle_map_path)
		return
	var active_save := _active_battle_save()
	if not active_save.is_empty():
		pending_start_stage_id = stage_id
		var saved_stage := String(active_save.get("stage_title", active_save.get("stage_id", "未知关卡")))
		var saved_turn := int(active_save.get("turn_number", 0))
		var saved_stage_id := String(active_save.get("stage_id", ""))
		var relation := "当前选择的就是存档关卡。" if saved_stage_id == stage_id else "当前选择的关卡与存档关卡不同。"
		restart_confirmation_dialog.dialog_text = "检测到未完成的战斗存档：\n%s · 回合 %d\n%s\n\n重新开始将删除该存档，是否继续？" % [saved_stage, saved_turn, relation]
		restart_confirmation_dialog.popup_centered()
		return
	_start_selected_stage()


func _active_battle_save() -> Dictionary:
	if not _is_campaign_session():
		return {}
	if chapter_progress == null or not chapter_progress.has_method("get_active_battle_save"):
		return {}
	return chapter_progress.call("get_active_battle_save") as Dictionary


func _ensure_restart_confirmation_dialog() -> void:
	if restart_confirmation_dialog != null and is_instance_valid(restart_confirmation_dialog):
		return
	restart_confirmation_dialog = ConfirmationDialog.new()
	restart_confirmation_dialog.name = "ActiveBattleRestartConfirmation"
	restart_confirmation_dialog.title = "重新开始关卡"
	restart_confirmation_dialog.ok_button_text = "是，删除存档并重新开始"
	restart_confirmation_dialog.cancel_button_text = "否，保留存档"
	restart_confirmation_dialog.dialog_text = "检测到未完成的战斗存档。"
	restart_confirmation_dialog.min_size = Vector2(460.0, 190.0)
	restart_confirmation_dialog.confirmed.connect(_on_restart_confirmation_confirmed)
	restart_confirmation_dialog.canceled.connect(_on_restart_confirmation_canceled)
	add_child(restart_confirmation_dialog)


func _on_restart_confirmation_confirmed() -> void:
	if pending_start_stage_id.is_empty() or selected_stage.is_empty():
		return
	_stage_restart_log("restart_confirmed", "pending_stage_id=%s" % pending_start_stage_id)
	var requested_stage := _stage_start_request(pending_start_stage_id)
	if requested_stage.is_empty():
		push_error("Chapter1Map restart aborted: requested stage definition is invalid")
		_stage_restart_log("stage_resolved", "result=INVALID_ABORTED")
		pending_start_stage_id = ""
		return
	_stage_restart_log("before_clear_active", "result=VALIDATED")
	var clear_ok := false
	if _is_campaign_session() and chapter_progress != null and chapter_progress.has_method("clear_active_battle_save"):
		clear_ok = bool(chapter_progress.call("clear_active_battle_save"))
	else:
		push_error("Chapter1Map restart aborted: formal campaign save service is unavailable")
	_stage_restart_log("after_clear_active", "result=%s active_save_present=%s" % ["OK" if clear_ok else "FAILED", str(not _active_battle_save().is_empty())])
	if not clear_ok:
		push_error("Chapter1Map restart aborted: active battle save was not cleared")
		pending_start_stage_id = ""
		return
	pending_start_stage_id = ""
	_start_stage_request(requested_stage)


func _on_restart_confirmation_canceled() -> void:
	pending_start_stage_id = ""


func _start_selected_stage() -> void:
	if _start_switch_pending or selected_stage.is_empty():
		return
	var stage_id: String = String(selected_stage.get("stage_id", FIRST_STAGE_ID))
	var requested_stage := _stage_start_request(stage_id)
	if requested_stage.is_empty():
		push_error("Chapter1Map cannot start stage: invalid stage definition")
		return
	_start_stage_request(requested_stage)


func _stage_start_request(stage_id: String) -> Dictionary:
	var stage := _stage_for_id(stage_id)
	if stage.is_empty():
		_stage_restart_log("stage_resolved", "result=MISSING stage_id=%s" % stage_id)
		return {}
	var stage_chapter := String(stage.get("chapter_id", ""))
	var battle_map_path := String(stage.get("battle_map_path", ""))
	var scenario_path := String(stage.get("scenario_path", ""))
	var difficulty := selected_difficulty_id if selected_difficulty_id in ["story", "hard"] else "story"
	if stage_chapter != CHAPTER_ID or stage_id.is_empty() or battle_map_path.is_empty() or scenario_path.is_empty():
		_stage_restart_log("stage_resolved", "result=INVALID_FIELDS stage_id=%s chapter_id=%s" % [stage_id, stage_chapter])
		return {}
	if not FileAccess.file_exists(battle_map_path) or not FileAccess.file_exists(scenario_path):
		_stage_restart_log("stage_resolved", "result=MISSING_FILES map=%s scenario=%s" % [battle_map_path, scenario_path])
		return {}
	var map_data := _read_json_dictionary(battle_map_path)
	var scenario_data := _read_json_dictionary(scenario_path)
	if map_data.is_empty() or scenario_data.is_empty():
		_stage_restart_log("stage_resolved", "result=INVALID_JSON map=%s scenario=%s" % [battle_map_path, scenario_path])
		return {}
	if not ResourceLoader.exists("res://scenes/TabletopViewPrototype.tscn"):
		_stage_restart_log("stage_resolved", "result=MISSING_BATTLE_SCENE")
		return {}
	_stage_restart_log("stage_resolved", "result=OK stage_id=%s map=%s scenario=%s" % [stage_id, battle_map_path, scenario_path])
	return {
		"chapter_id": CHAPTER_ID,
		"stage_id": stage_id,
		"battle_map_path": battle_map_path,
		"scenario_path": scenario_path,
		"difficulty_id": difficulty,
	}


func _read_json_dictionary(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	return parsed as Dictionary if parsed is Dictionary else {}


func _start_stage_request(request: Dictionary) -> void:
	if _start_switch_pending or request.is_empty():
		return
	var battle_context: Node = get_node_or_null("/root/BattleContext")
	if battle_context == null or not battle_context.has_method("setup_stage"):
		push_error("Chapter1Map BattleContext autoload is unavailable")
		return
	battle_context.call("setup_stage", String(request.get("chapter_id", "")), String(request.get("stage_id", "")), String(request.get("battle_map_path", "")), "res://scenes/Chapter1Map.tscn", String(request.get("difficulty_id", "story")), String(request.get("scenario_path", "")))
	var context_valid := String(battle_context.get("chapter_id")) == String(request.get("chapter_id", "")) \
		and String(battle_context.get("stage_id")) == String(request.get("stage_id", "")) \
		and String(battle_context.get("battle_map_path")) == String(request.get("battle_map_path", "")) \
		and String(battle_context.get("scenario_path")) == String(request.get("scenario_path", "")) \
		and String(battle_context.get("difficulty_id")) == String(request.get("difficulty_id", "story")) \
		and _is_campaign_session()
	_stage_restart_log("context_prepared", "result=%s" % ["OK" if context_valid else "INVALID"])
	if not context_valid:
		push_error("Chapter1Map aborted: BattleContext validation failed")
		return
	_start_switch_pending = true
	_stage_restart_log("stage_resolved", "result=READY_FOR_SCENE stage_id=%s" % String(request.get("stage_id", "")))
	if battle_asset_prewarmer == null:
		battle_asset_prewarmer = BATTLE_ASSET_PREWARMER.new()
		add_child(battle_asset_prewarmer)
	battle_asset_prewarmer.prewarm_stage(String(request.get("battle_map_path", "")))
	var tabletop_scene: PackedScene = battle_asset_prewarmer.cached_tabletop_scene() if battle_asset_prewarmer != null else null
	if tabletop_scene == null:
		start_button.disabled = true
		start_button.text = "正在部署部队…"
		if battle_asset_prewarmer == null:
			push_error("Chapter1Map battle prewarmer is unavailable")
			_start_switch_pending = false
			return
		tabletop_scene = await battle_asset_prewarmer.tabletop_scene_ready
	if tabletop_scene == null:
		push_error("Chapter1Map battle prewarm is unavailable")
		_start_switch_pending = false
		start_button.disabled = false
		start_button.text = "开始"
		return
	_stage_restart_log("scene_change_requested", "scene=res://scenes/TabletopViewPrototype.tscn")
	var scene_error := get_tree().change_scene_to_packed(tabletop_scene)
	if scene_error != OK:
		push_error("Chapter1Map battle scene change failed: %d" % scene_error)
		_stage_restart_log("scene_change_requested", "result=FAILED error=%d" % scene_error)
		_start_switch_pending = false


func _stage_restart_log(step: String, details: String = "") -> void:
	var battle_context := get_node_or_null("/root/BattleContext")
	var context_name := String(battle_context.get("launch_context")) if battle_context != null else "MISSING"
	var chapter_id := String(battle_context.get("chapter_id")) if battle_context != null else CHAPTER_ID
	var stage_id := String(battle_context.get("stage_id")) if battle_context != null else String(selected_stage.get("stage_id", ""))
	var difficulty := String(battle_context.get("difficulty_id")) if battle_context != null else selected_difficulty_id
	var active_present := not _active_battle_save().is_empty() if _is_campaign_session() else false
	print("[STAGE_RESTART] step=%s chapter_id=%s stage_id=%s difficulty=%s launch_context=%s active_save_present=%s %s" % [step, chapter_id, stage_id, difficulty, context_name, str(active_present), details])


func _on_exit_button_pressed() -> void:
	get_tree().change_scene_to_file(CHAPTER_SELECT_PATH)


func _on_story_button_pressed() -> void:
	selected_difficulty_id = "story"
	_refresh_difficulty_buttons()


func _on_hard_button_pressed() -> void:
	if selected_stage.is_empty() or not bool(_stage_progress(String(selected_stage.get("stage_id", ""))).get("story_completed", false)):
		_show_progress_hint("完成本关剧情后解锁困难难度")
		return
	selected_difficulty_id = "hard"
	_refresh_difficulty_buttons()


func _refresh_difficulty_buttons() -> void:
	var story_unlocked := false
	if not selected_stage.is_empty():
		story_unlocked = bool(_stage_progress(String(selected_stage.get("stage_id", ""))).get("story_completed", false))
	if not story_unlocked and selected_difficulty_id == "hard":
		selected_difficulty_id = "story"
	story_button.disabled = selected_difficulty_id == "story"
	hard_button.disabled = not story_unlocked or selected_difficulty_id == "hard"
	hard_button.tooltip_text = "完成本关剧情后解锁困难难度" if not story_unlocked else ""
	story_button.modulate = Color(1.0, 0.92, 0.72) if selected_difficulty_id == "story" else Color(0.72, 0.72, 0.72)
	hard_button.modulate = Color(1.0, 0.72, 0.48) if selected_difficulty_id == "hard" else Color(0.72, 0.72, 0.72)


func _stage_for_id(stage_id: String) -> Dictionary:
	var stage: Dictionary = stage_definitions.get(stage_id, {}) as Dictionary
	if not stage.is_empty():
		stage["stage_id"] = stage_id
	return stage
