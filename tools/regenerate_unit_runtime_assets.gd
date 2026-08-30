extends SceneTree

const OUTPUT_SIZE := 384
const EXPECTED_MASTER_SIZE := 1254

const UNIT_SPECS := {
		"conscript_militia": {
			"states": {
				"idle": ["00"],
				"move": ["00", "01", "02", "03", "04", "05", "06", "07"],
				"attack": ["00", "01", "02", "03", "04", "05", "06", "07"],
				"defend": ["00", "01", "02"],
				"death": ["00", "01", "02", "03"],
			}
		},
		"novice_archer": {
			"states": {
				"idle": ["00"],
				"move": ["00", "01", "02", "03", "04", "05", "06", "07"],
				"attack": ["00", "01", "02", "03", "04", "05", "06", "07"],
				"defend": ["00", "01", "02"],
				"death": ["00", "01", "02", "03"],
			}
		}
	}


func _init() -> void:
	var res_root: String = ProjectSettings.globalize_path("res://")
	for unit_id: String in UNIT_SPECS.keys():
		_regenerate_unit(res_root, unit_id, UNIT_SPECS[unit_id])
	quit()


func _regenerate_unit(res_root: String, unit_id: String, spec: Dictionary) -> void:
	var master_dir: String = "assets/units/%s/master/" % unit_id
	var runtime_dir: String = "assets/units/%s/runtime/" % unit_id
	var runtime_abs: String = res_root + runtime_dir
	DirAccess.make_dir_recursive_absolute(runtime_abs)

	var states: Dictionary = spec.get("states", {})
	for action: String in states.keys():
		var frames: Array = states[action]
		for frame_value: Variant in frames:
			var frame: String = String(frame_value)
			var src_path: String = res_root + master_dir + "%s_%s_%s_master.png" % [unit_id, action, frame]
			var dst_path: String = runtime_abs + "%s_%s_%s_runtime.png" % [unit_id, action, frame]

			var img := Image.new()
			var err: Error = img.load(src_path)
			if err != OK:
				push_error("UNIT_RUNTIME_GENERATE failed_load unit=%s action=%s frame=%s path=%s" % [unit_id, action, frame, src_path])
				continue

			img.convert(Image.FORMAT_RGBA8)
			var sw: int = img.get_width()
			var sh: int = img.get_height()
			if sw != EXPECTED_MASTER_SIZE or sh != EXPECTED_MASTER_SIZE:
				push_warning("UNIT_RUNTIME_GENERATE size_warning unit=%s action=%s frame=%s size=%dx%d expected=%dx%d" % [
					unit_id, action, frame, sw, sh, EXPECTED_MASTER_SIZE, EXPECTED_MASTER_SIZE
				])

			img.resize(OUTPUT_SIZE, OUTPUT_SIZE, Image.INTERPOLATE_LANCZOS)
			err = img.save_png(dst_path)
			if err != OK:
				push_error("UNIT_RUNTIME_GENERATE failed_save unit=%s action=%s frame=%s path=%s" % [unit_id, action, frame, dst_path])
				continue

			print("UNIT_RUNTIME_GENERATE ok unit=%s action=%s frame=%s source=%dx%d runtime=%dx%d" % [
				unit_id, action, frame, sw, sh, OUTPUT_SIZE, OUTPUT_SIZE
			])
