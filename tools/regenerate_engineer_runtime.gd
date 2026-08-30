extends Node

func _ready() -> void:
	var master_dir: String = "assets/units/engineer/master/"
	var runtime_dir: String = "assets/units/engineer/runtime/"
	var res_root: String = ProjectSettings.globalize_path("res://")

	# ensure runtime dir exists
	var dir := DirAccess.open(res_root + runtime_dir)
	if dir == null:
		dir = DirAccess.open("res://")
		if dir:
			dir.make_dir("assets/units/engineer/runtime")

	# master size: 1254 x 1254, runtime size: 384 x 384
	const MASTER_SIZE := 1254
	const OUTPUT := 384

	# frames per animation state: [prefix, count]
	var states: Array[Dictionary] = [
		{"prefix": "engineer_idle_%s_master.png",  "out": "engineer_idle_%s_runtime.png",  "frames": ["00"]},
		{"prefix": "engineer_move_%s_master.png",  "out": "engineer_move_%s_runtime.png",  "frames": ["00", "01", "02", "03"]},
		{"prefix": "engineer_defend_%s_master.png","out": "engineer_defend_%s_runtime.png","frames": ["00"]},
		{"prefix": "engineer_construct_%s_master.png","out": "engineer_construct_%s_runtime.png","frames": ["00"]},
	]

	for state in states:
		var prefix: String = state["prefix"]
		var out_pattern: String = state["out"]
		for f in state["frames"]:
			var src_path: String = res_root + master_dir + (prefix % f)
			var dst_path: String = res_root + runtime_dir + (out_pattern % f)

			# load master PNG
			var img := Image.new()
			var err := img.load(src_path)
			if err != OK:
				push_error("Failed to load: " + src_path)
				get_tree().quit()
				return
			img.convert(Image.FORMAT_RGBA8)

			# verify master size is 1254x1254
			var sw := img.get_width()
			var sh := img.get_height()
			if sw != MASTER_SIZE or sh != MASTER_SIZE:
				print("WARNING: %s is %dx%d, expected %dx%d" % [src_path, sw, sh, MASTER_SIZE, MASTER_SIZE])

			# Lanczos resize from full canvas 1254x1254 -> 384x384
			# No bbox cropping, no recentering, no alpha trim
			img.resize(OUTPUT, OUTPUT, Image.INTERPOLATE_LANCZOS)
			img.save_png(dst_path)

			# verify output
			var verify := Image.new()
			verify.load(dst_path)
			verify.convert(Image.FORMAT_RGBA8)
			var vw := verify.get_width()
			var vh := verify.get_height()
			print("OK: %s (%dx%d -> %dx%d)" % [out_pattern % f, sw, sh, vw, vh])

	print("\nAll engineer runtime assets regenerated successfully.")
	get_tree().quit()
