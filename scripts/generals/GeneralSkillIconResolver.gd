class_name GeneralSkillIconResolver
extends RefCounted

const MANIFEST_PATH := "res://data/general_skill_icons.json"

static var _manifest_loaded := false
static var _icons: Dictionary = {}
static var _default_path := ""
static var _texture_cache: Dictionary = {}
static var _fallback: Texture2D


static func icon_for(skill_id: String) -> Texture2D:
	_ensure_manifest()
	if _texture_cache.has(skill_id):
		return _texture_cache[skill_id] as Texture2D
	var path := String(_icons.get(skill_id, _default_path))
	var texture := load(path) as Texture2D if not path.is_empty() and ResourceLoader.exists(path) else null
	if texture == null:
		texture = _fallback_icon()
	_texture_cache[skill_id] = texture
	return texture


static func _ensure_manifest() -> void:
	if _manifest_loaded:
		return
	_manifest_loaded = true
	var file := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data := parsed as Dictionary
	_default_path = String(data.get("default_skill_icon", ""))
	var entries: Variant = data.get("icons", {})
	if typeof(entries) == TYPE_DICTIONARY:
		_icons = (entries as Dictionary).duplicate(true)


static func _fallback_icon() -> Texture2D:
	if _fallback != null:
		return _fallback
	var image := Image.create(72, 72, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.035, 0.06, 0.10, 1.0))
	for point: Vector2i in [Vector2i(0, 0), Vector2i(71, 0), Vector2i(0, 71), Vector2i(71, 71)]:
		image.set_pixelv(point, Color(0.86, 0.67, 0.31, 1.0))
	_fallback = ImageTexture.create_from_image(image)
	return _fallback
