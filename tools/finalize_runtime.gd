extends Node

func _ready() -> void:
	var raw_dir := "D:\\projectGame\\assets\\units\\engineer\\raw\\"
	var rt_dir := "D:\\projectGame\\assets\\units\\engineer\\runtime\\"

	for f in ["00", "01", "02", "03"]:
		# Read raw
		var fh := FileAccess.open(raw_dir + "engineer_move_%s.raw" % f, FileAccess.READ)
		var w := fh.get_32(); var h := fh.get_32()
		var raw: PackedByteArray = fh.get_buffer(w * h * 4)
		fh.close()

		# Create image and save PNG
		var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, raw)
		img.save_png(rt_dir + "engineer_move_%s_runtime.png" % f)

		# Verify by reloading PNG
		var v := Image.new()
		v.load(rt_dir + "engineer_move_%s_runtime.png" % f)
		var vd: PackedByteArray = v.get_data()
		var stride := w * 4
		var first_y := -1; var last_y := -1
		for y in range(h):
			for x in range(w):
				if vd[y * stride + x * 4 + 3] > 0:
					if first_y < 0: first_y = y
					last_y = y
					break  # only need one per row
		print("%s: PNG bbox height=%d world=%.1fpx" % [f, last_y - first_y + 1, float(last_y - first_y + 1) * 68.0 / float(w)])

	get_tree().quit()
