class_name GeneralPortraitResolver
extends RefCounted

static func path_for(general: Dictionary, boss_phase: String = "") -> String:
	var resolved_phase := boss_phase if not boss_phase.is_empty() else String(general.get("boss_phase", ""))
	if resolved_phase in ["TRANSITION", "SUN_GUARD"]:
		return String(general.get("portrait_phase_sun_guard", general.get("portrait_transformed", general.get("portrait_alt", ""))))
	if resolved_phase == "NORMAL" or general.has("portrait_phase_normal"):
		return String(general.get("portrait_phase_normal", general.get("portrait_normal", general.get("portrait", general.get("portrait_path", "")))))
	return String(general.get("portrait", general.get("portrait_path", "")))


static func texture_for(general: Dictionary, boss_phase: String = "") -> Texture2D:
	var path := path_for(general, boss_phase)
	return load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null
