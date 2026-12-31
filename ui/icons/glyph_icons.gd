extends RefCounted
## Ícones procedurais únicos. Usado quando a arte real não distingue cada habilidade.

static var _cache: Dictionary = {}

const CLASS_TINT := {
	"warrior": Color(0.86, 0.42, 0.28),
	"trojan": Color(0.92, 0.62, 0.28),
	"archer": Color(0.42, 0.78, 0.46),
	"taoist": Color(0.46, 0.72, 0.96),
	"ninja": Color(0.62, 0.48, 0.92),
	"monk": Color(0.92, 0.82, 0.42),
}


static func skill_icon(skill_name: String, class_id: String, index: int) -> Texture2D:
	var key := "skill:%s:%s:%d" % [class_id, skill_name, index]
	if _cache.has(key):
		return _cache[key]
	var tint: Color = CLASS_TINT.get(class_id, Color(0.86, 0.72, 0.36))
	var tex := _draw_badge(key, tint, index, skill_name)
	_cache[key] = tex
	return tex


static func node_icon(node_id: String) -> Texture2D:
	var key := "node:%s" % node_id
	if _cache.has(key):
		return _cache[key]
	var tint := Color(0.86, 0.72, 0.36)
	match node_id:
		"raiz", "vigor", "pele", "cura":
			tint = Color(0.42, 0.82, 0.62)
		"forca", "mira", "furia":
			tint = Color(0.92, 0.48, 0.32)
		"agil", "passo":
			tint = Color(0.46, 0.78, 0.96)
		"olho":
			tint = Color(0.78, 0.62, 0.96)
	var tex := _draw_badge(key, tint, node_id.hash() % 4, node_id)
	_cache[key] = tex
	return tex


static func body_portrait(class_id: String) -> Texture2D:
	var key := "body:%s" % class_id
	if _cache.has(key):
		return _cache[key]
	var tint: Color = CLASS_TINT.get(class_id, Color(0.86, 0.72, 0.36))
	var img := Image.create(96, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_paint_body(img, class_id, tint)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func monk_icon() -> Texture2D:
	return body_portrait("monk")


static func socket_stone_icon() -> Texture2D:
	var key := "pedra-encaixada"
	if _cache.has(key):
		return _cache[key]
	var tex := _draw_badge(key, Color(0.72, 0.86, 1.0), 2, "encaixe")
	_cache[key] = tex
	return tex


static func gem_grade_icon(gem_id: String, grade: int) -> Texture2D:
	var key := "gem:%s:%d" % [gem_id, grade]
	if _cache.has(key):
		return _cache[key]
	var tint := Color(0.86, 0.42, 0.28)
	match gem_id:
		"fenix":
			tint = Color(0.98, 0.72, 0.28)
		"tartaruga":
			tint = Color(0.42, 0.78, 0.56)
		"furia":
			tint = Color(0.92, 0.38, 0.32)
	var tex := _draw_badge(key, tint, clampi(grade, 0, 2), "%s%d" % [gem_id, grade])
	_cache[key] = tex
	return tex


static func traje_icon(traje_id: String) -> Texture2D:
	var key := "traje:%s" % traje_id
	if _cache.has(key):
		return _cache[key]
	var tint := Color(0.86, 0.72, 0.36)
	match traje_id:
		"dragao":
			tint = Color(0.92, 0.32, 0.24)
		"jade":
			tint = Color(0.32, 0.78, 0.52)
		"lua":
			tint = Color(0.62, 0.70, 0.96)
		"fenix":
			tint = Color(0.98, 0.72, 0.28)
		"celeste":
			tint = Color(0.72, 0.86, 1.0)
	var tex := _draw_badge(key, tint, traje_id.hash() % 4, traje_id)
	_cache[key] = tex
	return tex


static func _draw_badge(seed_key: String, tint: Color, shape: int, label: String) -> Texture2D:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := 32
	var cy := 32
	for y in 64:
		for x in 64:
			var dx := x - cx
			var dy := y - cy
			var d := sqrt(float(dx * dx + dy * dy))
			if d <= 29.0:
				var edge := clampf((29.0 - d) / 4.0, 0.0, 1.0)
				var bg := Color(0.08, 0.09, 0.12, 0.92 * edge)
				img.set_pixel(x, y, bg)
			if d <= 27.0 and d >= 23.5:
				img.set_pixel(x, y, Color(tint.r, tint.g, tint.b, 0.95))
	_stamp_shape(img, shape, tint, seed_key.hash())
	_stamp_mark(img, label, tint)
	return ImageTexture.create_from_image(img)


static func _stamp_shape(img: Image, shape: int, tint: Color, salt: int) -> void:
	var col := Color(tint.r, tint.g, tint.b, 0.95)
	match shape % 4:
		0:
			_fill_poly(img, [Vector2(32, 12), Vector2(48, 40), Vector2(16, 40)], col)
		1:
			_fill_rect(img, 20, 18, 24, 28, col)
		2:
			_fill_diamond(img, 32, 32, 16, col)
		_:
			_fill_circle(img, 32, 32, 12, col)
	var accent := Color(1.0, 0.92, 0.62, 0.9)
	var ox := 22 + (salt % 7)
	_fill_circle(img, ox, 46, 3, accent)


static func _stamp_mark(img: Image, label: String, tint: Color) -> void:
	# Marca curta no centro para diferenciar ícones do mesmo tipo.
	var ch := label.substr(0, 1).to_upper() if label != "" else "?"
	var code := ch.unicode_at(0)
	var col := Color(0.98, 0.96, 0.90, 0.95)
	var x0 := 28 + (code % 3)
	for i in 5:
		img.set_pixel(clampi(x0, 0, 63), clampi(24 + i, 0, 63), col)
		img.set_pixel(clampi(x0 + 6, 0, 63), clampi(24 + i, 0, 63), col)
	img.set_pixel(clampi(x0 + 3, 0, 63), 26, Color(tint.r, tint.g, tint.b, 1))


static func _fill_circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if x < 0 or y < 0 or x >= 64 or y >= 64:
				continue
			if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r:
				img.set_pixel(x, y, col)


static func _fill_rect(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if xx >= 0 and yy >= 0 and xx < 64 and yy < 64:
				img.set_pixel(xx, yy, col)


static func _fill_diamond(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			if x < 0 or y < 0 or x >= 64 or y >= 64:
				continue
			if absi(x - cx) + absi(y - cy) <= r:
				img.set_pixel(x, y, col)


static func _fill_poly(img: Image, pts: Array, col: Color) -> void:
	if pts.size() < 3:
		return
	for y in 64:
		for x in 64:
			if _inside(Vector2(x, y), pts):
				img.set_pixel(x, y, col)


static func _paint_body(img: Image, class_id: String, tint: Color) -> void:
	var dark := Color(tint.r * 0.35, tint.g * 0.35, tint.b * 0.35, 0.95)
	var gold := Color(0.92, 0.76, 0.34, 0.95)
	# Cabeça e tronco
	_fill_ellipse(img, 48, 28, 14, 16, tint)
	_fill_ellipse(img, 48, 68, 22, 28, dark)
	# Pernas
	_fill_rect_wh(img, 34, 92, 10, 28, dark)
	_fill_rect_wh(img, 52, 92, 10, 28, dark)
	match class_id:
		"warrior":
			_fill_rect_wh(img, 28, 48, 40, 10, gold)
			_fill_rect_wh(img, 62, 40, 8, 52, gold)
		"archer":
			_fill_ellipse(img, 48, 24, 16, 10, Color(0.28, 0.52, 0.30, 0.95))
			_fill_rect_wh(img, 66, 36, 6, 46, gold)
		"ninja":
			_fill_rect_wh(img, 32, 22, 32, 10, Color(0.08, 0.10, 0.16, 0.95))
			_fill_rect_wh(img, 30, 34, 36, 6, Color(0.16, 0.28, 0.52, 0.95))
			_fill_rect_wh(img, 64, 48, 5, 40, Color(0.72, 0.78, 0.88, 0.95))
		"trojan":
			_fill_rect_wh(img, 30, 14, 8, 16, gold)
			_fill_rect_wh(img, 58, 14, 8, 16, gold)
			_fill_rect_wh(img, 26, 50, 44, 18, Color(0.18, 0.34, 0.62, 0.95))
		"taoist":
			_fill_ellipse(img, 48, 70, 26, 30, Color(0.22, 0.52, 0.48, 0.9))
			_fill_rect_wh(img, 44, 40, 8, 36, gold)
		"monk":
			_fill_rect_wh(img, 30, 50, 36, 8, gold)
			_fill_ellipse(img, 48, 72, 20, 22, Color(0.92, 0.86, 0.62, 0.9))
		_:
			_fill_rect_wh(img, 30, 50, 36, 8, gold)


static func _fill_ellipse(img: Image, cx: int, cy: int, rx: int, ry: int, col: Color) -> void:
	for y in range(cy - ry, cy + ry + 1):
		for x in range(cx - rx, cx + rx + 1):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var nx := float(x - cx) / float(maxi(rx, 1))
			var ny := float(y - cy) / float(maxi(ry, 1))
			if nx * nx + ny * ny <= 1.0:
				img.set_pixel(x, y, col)


static func _fill_rect_wh(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if xx >= 0 and yy >= 0 and xx < img.get_width() and yy < img.get_height():
				img.set_pixel(xx, yy, col)


static func _inside(p: Vector2, pts: Array) -> bool:
	var inside := false
	var j := pts.size() - 1
	for i in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[j]
		if ((a.y > p.y) != (b.y > p.y)) and (p.x < (b.x - a.x) * (p.y - a.y) / maxf(b.y - a.y, 0.0001) + a.x):
			inside = not inside
		j = i
	return inside
