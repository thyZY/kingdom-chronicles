class_name BattleHudMetrics
extends RefCounted

## Shared, art-only battle status HUD metrics.
## Values are screen-facing logical pixels for unit proxies. World-space
## markers use the explicit world width constants below so they remain compact
## after the map camera projection.

const POLICY_VERSION := 2

const UNIT_BAR_WIDTH: float = 64.0
const UNIT_BAR_HEIGHT: float = 9.0
const CITY_BAR_WIDTH: float = UNIT_BAR_WIDTH
const CITY_BAR_HEIGHT: float = 11.0
const DEFENSE_BAR_WIDTH: float = UNIT_BAR_WIDTH
const DEFENSE_BAR_HEIGHT: float = 11.0
const WALL_BAR_WIDTH: float = UNIT_BAR_WIDTH
const WALL_BAR_HEIGHT: float = 9.0
const CITY_WORLD_BAR_WIDTH: float = 56.0
const CITY_WORLD_BAR_HEIGHT: float = 9.0
const DEFENSE_WORLD_BAR_WIDTH: float = 56.0
const DEFENSE_WORLD_BAR_HEIGHT: float = 9.0

const FACTION_MARKER_SIZE := Vector2(26.0, 18.0)
const CITY_BADGE_SIZE := Vector2(26.0, 10.0)
const HUD_BADGE_GAP: float = 2.0
const HUD_TOP_OFFSET: float = 4.0
const STACK_GAP: float = 2.0
const STACK_ROW_RIGHT: float = 52.0
const HUD_OUTLINE_WIDTH: float = 1.0

const MIN_ZOOM_SCALE: float = 0.86
const MAX_ZOOM_SCALE: float = 1.12

const GROUP_DEFAULTS := {
	"standard_infantry": {"top_offset": 4.0},
	"light_infantry": {"top_offset": 4.0},
	"long_weapon_infantry": {"top_offset": 4.0},
	"ranged_infantry": {"top_offset": 4.0},
	"cavalry": {"top_offset": 5.0},
	"artillery": {"top_offset": 5.0},
	"monster_large": {"top_offset": 7.0},
	"engineer_team": {"top_offset": 4.0},
	"caster": {"top_offset": 5.0},
}


static func hud_scale_for_camera_zoom(camera_zoom: float) -> float:
	# MapCamera uses zoom < 1 for a farther view and > 1 for a nearer view.
	# A fractional power deliberately makes HUD motion gentler than the map.
	return clampf(pow(maxf(camera_zoom, 0.01), 0.35), MIN_ZOOM_SCALE, MAX_ZOOM_SCALE)


static func top_offset_for_group(group_name: String) -> float:
	var config: Dictionary = GROUP_DEFAULTS.get(group_name, GROUP_DEFAULTS["standard_infantry"]) as Dictionary
	return float(config.get("top_offset", HUD_TOP_OFFSET))


static func row_bar_rect(bar_width: float, bar_height: float, row_y: float) -> Rect2:
	return Rect2(Vector2(STACK_ROW_RIGHT - bar_width, row_y), Vector2(bar_width, bar_height))


static func badge_rect_for_bar(bar_rect: Rect2, badge_size: Vector2) -> Rect2:
	return Rect2(
		Vector2(bar_rect.position.x - badge_size.x - HUD_BADGE_GAP, bar_rect.position.y + (bar_rect.size.y - badge_size.y) * 0.5),
		badge_size
	)


static func draw_hp_bar(canvas: CanvasItem, rect: Rect2, ratio: float, fill_color: Color, depleted_color: Color = Color(0.10, 0.12, 0.16, 0.96), outline_color: Color = Color(0.02, 0.03, 0.05, 1.0)) -> void:
	if canvas == null or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var hp_ratio := clampf(ratio, 0.0, 1.0)
	canvas.draw_rect(rect, outline_color, true)
	var inner := rect.grow(-HUD_OUTLINE_WIDTH)
	canvas.draw_rect(inner, depleted_color, true)
	if hp_ratio > 0.0:
		canvas.draw_rect(Rect2(inner.position, Vector2(inner.size.x * hp_ratio, inner.size.y)), fill_color, true)


static func hp_fill_color(ratio: float) -> Color:
	if ratio > 0.5:
		return Color(0.12, 0.78, 0.25, 1.0)
	if ratio > 0.25:
		return Color(0.95, 0.70, 0.15, 1.0)
	return Color(0.90, 0.15, 0.12, 1.0)
