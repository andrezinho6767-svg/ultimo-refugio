extends SceneTree
## Gera retratos e ícones novos em ui/icons.

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/icons/classes"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/icons/r"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ui/icons/classes"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ui/icons/r"))
	for class_id in ["warrior", "archer", "ninja", "trojan", "taoist", "monk"]:
		_save_portrait(class_id)
	_save_socket_stone()
	print("GENERATED")
	quit()


func _save_portrait(class_id: String) -> void:
	var img := Image.create(192, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_paint(img, class_id)
	var path := "res://assets/icons/classes/retrato-%s.png" % class_id
	img.save_png(path)
	img.save_png("res://ui/icons/classes/retrato-%s.png" % class_id)
	if class_id == "monk":
		img.save_png("res://assets/icons/classes/monk.png")
		img.save_png("res://ui/icons/classes/monk.png")


func _save_socket_stone() -> void:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_circle(img, 32, 32, 26, Color(0.18, 0.28, 0.42, 0.95))
	_circle(img, 32, 32, 18, Color(0.62, 0.82, 1.0, 0.95))
	_circle(img, 32, 32, 8, Color(0.95, 0.98, 1.0, 1))
	img.save_png("res://assets/icons/r/pedra-encaixada.png")
	img.save_png("res://ui/icons/r/pedra-encaixada.png")


func _paint(img: Image, class_id: String) -> void:
	var skin := Color(0.86, 0.70, 0.56)
	match class_id:
		"warrior":
			_cape(img, Color(0.62, 0.10, 0.10))
			_body(img, Color(0.62, 0.14, 0.12), Color(0.86, 0.68, 0.28))
			_head(img, skin, Color(0.72, 0.16, 0.12))
			_rect(img, 78, 48, 36, 10, Color(0.86, 0.68, 0.28))
			_lion(img, 74, 128)
			_lion(img, 118, 128)
			_sword(img, 148, 58, 16, 148, Color(0.92, 0.78, 0.36))
			_rect(img, 140, 196, 32, 10, Color(0.72, 0.52, 0.18))
		"archer":
			_body(img, Color(0.22, 0.46, 0.26), Color(0.78, 0.66, 0.28))
			_head(img, skin, Color(0.28, 0.50, 0.28))
			_rect(img, 70, 40, 8, 18, Color(0.78, 0.66, 0.28))
			_rect(img, 114, 40, 8, 18, Color(0.78, 0.66, 0.28))
			_leaf(img, 58, 96)
			_leaf(img, 128, 104)
			_leaf(img, 96, 150)
			_bow(img, 154, 70)
			_rect(img, 148, 78, 3, 78, Color(0.92, 0.90, 0.82))
			_rect(img, 34, 104, 18, 48, Color(0.42, 0.28, 0.14))
			_rect(img, 38, 96, 4, 22, Color(0.72, 0.58, 0.28))
		"ninja":
			_body(img, Color(0.08, 0.10, 0.16), Color(0.18, 0.30, 0.55))
			_head(img, skin, Color(0.06, 0.07, 0.12))
			_rect(img, 58, 36, 76, 28, Color(0.05, 0.06, 0.10))
			_rect(img, 62, 70, 68, 14, Color(0.05, 0.06, 0.10))
			_rect(img, 74, 74, 44, 8, Color(0.12, 0.14, 0.20))
			_sword(img, 38, 78, 9, 108, Color(0.70, 0.76, 0.86))
			_dragon(img, 112, 136)
			_dragon(img, 78, 156)
		"trojan":
			_body(img, Color(0.10, 0.12, 0.18), Color(0.20, 0.36, 0.64))
			_head(img, skin, Color(0.12, 0.14, 0.20))
			_rect(img, 58, 28, 12, 28, Color(0.78, 0.80, 0.86))
			_rect(img, 122, 28, 12, 28, Color(0.78, 0.80, 0.86))
			_rect(img, 70, 120, 52, 70, Color(0.16, 0.32, 0.62))
			_horse(img, 96, 150)
			_sword(img, 40, 100, 10, 80, Color(0.75, 0.78, 0.84))
			_sword(img, 152, 100, 10, 80, Color(0.75, 0.78, 0.84))
		"taoist":
			_body(img, Color(0.16, 0.42, 0.40), Color(0.82, 0.72, 0.36))
			_head(img, skin, Color(0.18, 0.40, 0.38))
			_rect(img, 88, 96, 16, 70, Color(0.90, 0.78, 0.36))
			_circle(img, 96, 150, 16, Color(0.56, 0.90, 0.86, 0.9))
		"monk":
			_body(img, Color(0.78, 0.68, 0.40), Color(0.92, 0.84, 0.55))
			_head(img, skin, Color(0.72, 0.60, 0.32))
			_circle(img, 96, 150, 18, Color(0.96, 0.86, 0.40))
	_shade(img)


func _body(img: Image, cloth: Color, trim: Color) -> void:
	_rect(img, 62, 108, 68, 88, cloth)
	_rect(img, 58, 108, 76, 12, trim)
	_rect(img, 70, 196, 18, 42, cloth.darkened(0.2))
	_rect(img, 104, 196, 18, 42, cloth.darkened(0.2))
	_rect(img, 40, 118, 22, 54, cloth)
	_rect(img, 130, 118, 22, 54, cloth)


func _head(img: Image, skin: Color, helm: Color) -> void:
	_circle(img, 96, 72, 28, skin)
	_rect(img, 68, 42, 56, 22, helm)


func _cape(img: Image, col: Color) -> void:
	_rect(img, 48, 100, 96, 120, col)


func _lion(img: Image, x: int, y: int) -> void:
	_circle(img, x, y, 12, Color(0.90, 0.72, 0.28))
	_circle(img, x, y, 6, Color(0.55, 0.28, 0.10))


func _leaf(img: Image, x: int, y: int) -> void:
	_circle(img, x, y, 8, Color(0.46, 0.72, 0.28))


func _bow(img: Image, x: int, y: int) -> void:
	for i in 28:
		_circle(img, x, y + i * 3, 3, Color(0.72, 0.52, 0.22))


func _sword(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	_rect(img, x, y, w, h, col)
	_rect(img, x - 6, y + h - 8, w + 12, 8, Color(0.86, 0.68, 0.28))


func _dragon(img: Image, x: int, y: int) -> void:
	_circle(img, x, y, 10, Color(0.28, 0.46, 0.78))
	_rect(img, x + 8, y - 2, 18, 5, Color(0.28, 0.46, 0.78))


func _horse(img: Image, x: int, y: int) -> void:
	_circle(img, x, y, 10, Color(0.82, 0.86, 0.92))
	_rect(img, x + 6, y - 4, 14, 6, Color(0.82, 0.86, 0.92))


func _shade(img: Image) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.01:
				continue
			var light := 1.08 - float(x) / 420.0
			img.set_pixel(x, y, Color(clampf(c.r * light, 0, 1), clampf(c.g * light, 0, 1), clampf(c.b * light, 0, 1), c.a))


func _rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if xx >= 0 and yy >= 0 and xx < img.get_width() and yy < img.get_height():
				img.set_pixel(xx, yy, col)


func _circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r:
				img.set_pixel(x, y, col)
