extends Node

func _ready() -> void:
	var master_dir: String = "assets/units/engineer/master/"
	var runtime_dir: String = "assets/units/engineer/runtime/"
	var res_root: String = ProjectSettings.globalize_path("res://")

	var dir := DirAccess.open(res_root + runtime_dir)
	if dir == null:
		dir = DirAccess.open("res://")
		dir.make_dir("assets/units/engineer/runtime")

	var frames: Array[String] = ["00", "01", "02", "03"]
	var boxes: Array[Dictionary] = []

	for f in frames:
		var p := res_root + master_dir + "engineer_move_%s_master.png" % f
		var img := Image.new()
		var err := img.load(p)
		if err != OK: push_error("Load fail: " + p); get_tree().quit(); return
		img.convert(Image.FORMAT_RGBA8)
		var sw := img.get_width(); var sh := img.get_height()
		var rd: PackedByteArray = img.get_data()
		var l := sw; var t := sh; var r := 0; var b := 0
		for y in range(sh):
			for x in range(sw):
				if rd[(y * sw + x) * 4 + 3] > 0:
					if x < l: l = x; if y < t: t = y
					if x > r: r = x; if y > b: b = y
		var bw := r - l + 1; var bh := b - t + 1
		boxes.append({"l": l, "t": t, "r": r, "b": b, "w": bw, "h": bh})
		print("SRC %s: (%d,%d)-(%d,%d) %dx%d" % [f, l, t, r, b, bw, bh])

	var ul := 99999; var ut := 99999; var ur := 0; var ub := 0
	for b in boxes:
		if b["l"] < ul: ul = b["l"]; if b["t"] < ut: ut = b["t"]
		if b["r"] > ur: ur = b["r"]; if b["b"] > ub: ub = b["b"]
	var uw := ur - ul + 1; var uh := ub - ut + 1
	print("UNION: (%d,%d)-(%d,%d) %dx%d" % [ul, ut, ur, ub, uw, uh])

	var sq_side := maxi(uw, uh)
	print("SQUARE: %d (height ratio in square: %.1f%%)" % [sq_side, float(uh) / float(sq_side) * 100.0])

	var OUTPUT := 384
	for f in frames:
		var src := res_root + master_dir + "engineer_move_%s_master.png" % f
		var dst := res_root + runtime_dir + "engineer_move_%s_runtime.png" % f
		var img := Image.new(); img.load(src); img.convert(Image.FORMAT_RGBA8)
		var cropped := img.get_region(Rect2i(ul, ut, uw, uh))
		var sq := Image.create(sq_side, sq_side, false, Image.FORMAT_RGBA8)
		sq.fill(Color(0, 0, 0, 0))
		var px := (sq_side - uw) / 2; var py := (sq_side - uh) / 2
		sq.blit_rect(cropped, Rect2i(0, 0, uw, uh), Vector2i(px, py))
		sq.resize(OUTPUT, OUTPUT, Image.INTERPOLATE_LANCZOS)
		sq.save_png(dst)

	for f in frames:
		var vp := res_root + runtime_dir + "engineer_move_%s_runtime.png" % f
		var img := Image.new(); img.load(vp); img.convert(Image.FORMAT_RGBA8)
		var sw := img.get_width(); var sh := img.get_height()
		var rd: PackedByteArray = img.get_data()
		var l := sw; var t := sh; var r := 0; var b := 0
		var a_min := 255; var a_max := 0
		for y in range(sh):
			for x in range(sw):
				var a: int = rd[(y * sw + x) * 4 + 3]
				if a < a_min: a_min = a
				if a > a_max: a_max = a
				if a > 0:
					if x < l: l = x; if y < t: t = y
					if x > r: r = x; if y > b: b = y
		var bw := r - l + 1; var bh := b - t + 1
		var ratio := float(bh) / float(OUTPUT) * 100.0
		print("VERIFY %s: bbox=(%d,%d)-(%d,%d) %dx%d (%.1f%%) alpha=(%d,%d)" % [f, l, t, r, b, bw, bh, ratio, a_min, a_max])
		if bh < 200:
			push_error("FAIL: height %d < 200" % bh)
		else:
			print("  OK")

	print("\nContent world height at ENGINEER_WORLD_HEIGHT=68: %.0f * 68 / %d = %.1f px" % [uh, OUTPUT, float(uh) * 68.0 / float(OUTPUT)])
	get_tree().quit()
