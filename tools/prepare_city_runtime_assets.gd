extends Node

func _ready() -> void:
	var base_master: String = "res://assets/city/base/master/"
	var base_runtime: String = "res://assets/city/base/runtime/"

	# 确保runtime目录存在
	var dir := DirAccess.open(base_runtime)
	if dir == null:
		dir = DirAccess.open("res://")
		dir.make_dir("assets/city/base/runtime")

	# 创建master/.gdignore
	var gdignore_path: String = base_master + ".gdignore"
	if not FileAccess.file_exists(gdignore_path):
		var f := FileAccess.open(gdignore_path, FileAccess.WRITE)
		if f != null:
			f.store_line("")
			f.close()
			print("Created .gdignore at " + gdignore_path)

	var all_ok := true

	for level in range(1, 7):
		var master_path: String = base_master + "city_base_level_%02d_master.png" % level
		var runtime_path: String = base_runtime + "city_base_level_%02d_runtime.png" % level

		if not FileAccess.file_exists(master_path):
			push_error("Master file not found: " + master_path)
			all_ok = false
			continue

		# 加载母版图片
		var img := Image.new()
		var load_err := img.load(master_path)
		if load_err != OK:
			push_error("Failed to load " + master_path + " error=" + str(load_err))
			all_ok = false
			continue

		var sw: int = img.get_width()
		var sh: int = img.get_height()
		img.convert(Image.FORMAT_RGBA8)

		# 扫描Alpha
		var raw_data: PackedByteArray = img.get_data()
		var alpha_min: int = 255
		var alpha_max: int = 0
		var transparent_pixels: int = 0
		var total_pixels: int = sw * sh

		for i in range(total_pixels):
			var a: int = raw_data[i * 4 + 3]
			if a < alpha_min: alpha_min = a
			if a > alpha_max: alpha_max = a
			if a == 0: transparent_pixels += 1

		# 检查四角
		var corners_str: String = ""
		for ci in [0, sw - 1, sw * (sh - 1), sw * sh - 1]:
			corners_str += str(raw_data[ci * 4 + 3]) + ","

		var transparent_ratio: float = float(transparent_pixels) / float(total_pixels)

		print("CITY_MASTER_AUDIT level=%d source=%s size=%dx%d mode=RGBA8 alpha_min=%d alpha_max=%d transparent_ratio=%.3f corners=%s" % [
			level, master_path, sw, sh, alpha_min, alpha_max, transparent_ratio, corners_str
		])

		if alpha_min > 0:
			push_error("LEVEL %d: No transparent pixels! alpha_min=%d" % [level, alpha_min])
			all_ok = false
			continue
		if alpha_max < 1:
			push_error("LEVEL %d: All pixels transparent! alpha_max=%d" % [level, alpha_max])
			all_ok = false
			continue

		# 计算Alpha边界框
		var min_ax: int = sw; var min_ay: int = sh
		var max_ax: int = 0; var max_ay: int = 0
		for y in range(sh):
			for x in range(sw):
				if raw_data[(y * sw + x) * 4 + 3] > 0:
					if x < min_ax: min_ax = x
					if y < min_ay: min_ay = y
					if x > max_ax: max_ax = x
					if y > max_ay: max_ay = y

		var bbox_w: int = max_ax - min_ax + 1
		var bbox_h: int = max_ay - min_ay + 1
		print("  bbox=(%d,%d)-(%d,%d) size=%dx%d" % [min_ax, min_ay, max_ax, max_ay, bbox_w, bbox_h])

		# 使用get_region()裁切
		var crop_img: Image = img.get_region(Rect2i(min_ax, min_ay, bbox_w, bbox_h))

		# 增加安全边距
		var max_side: int = maxi(bbox_w, bbox_h)
		var padding: int = maxi(4, int(round(float(max_side) * 0.05)))
		var square_side: int = max_side + padding * 2

		# 创建正方形画布
		var square_img := Image.create(square_side, square_side, false, Image.FORMAT_RGBA8)
		square_img.fill(Color(0, 0, 0, 0))
		var paste_x: int = (square_side - bbox_w) / 2
		var paste_y: int = (square_side - bbox_h) / 2
		square_img.blit_rect(crop_img, Rect2i(0, 0, bbox_w, bbox_h), Vector2i(paste_x, paste_y))

		# 缩放到512x512
		var final_img: Image = square_img
		final_img.resize(512, 512, Image.INTERPOLATE_LANCZOS)

		# 保存
		var save_err := final_img.save_png(runtime_path)
		if save_err != OK:
			push_error("Failed to save " + runtime_path + " error=" + str(save_err))
			all_ok = false
			continue

		# 验证runtime
		var rf := Image.new()
		rf.load(runtime_path)
		rf.convert(Image.FORMAT_RGBA8)
		var rd: PackedByteArray = rf.get_data()
		var ra_min: int = 255; var ra_max: int = 0
		for i in range(512 * 512):
			var a: int = rd[i * 4 + 3]
			if a < ra_min: ra_min = a
			if a > ra_max: ra_max = a

		print("CITY_RUNTIME_AUDIT level=%d source_bbox=%dx%d square=%dx%d padding=%d runtime=512x512 alpha_min=%d alpha_max=%d path=%s" % [
			level, bbox_w, bbox_h, square_side, square_side, padding, ra_min, ra_max, runtime_path
		])

	if all_ok:
		print("CITY_ASSET_PREP_COMPLETE: All 6 levels ok.")
	else:
		push_error("CITY_ASSET_PREP: Some levels had errors.")
	get_tree().quit()
