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
