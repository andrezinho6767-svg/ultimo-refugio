extends RefCounted
## Ícones reais via IconCatalog. Sem arte nova.

const Catalog := preload("res://ui/icons/IconCatalog.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")

const TYPE_FILES := {
	0: ["aprimorar", "reforco"],
	1: ["qualidade", "bencao"],
	2: ["pular", "evolucao"],
	3: ["pontos", "pb"],
}


static func class_texture(class_id: String) -> Texture2D:
	return Catalog.texture_for_class(class_id)


static func skill_texture(_skill_name: String, class_id: String, index: int = 0) -> Texture2D:
	var names: Array = TYPE_FILES.get(index, ["aprimorar"])
	for stem in names:
		var path := Catalog.path_for_material(str(stem))
		if path == "":
			path = _first_r(str(stem))
		var tex := Catalog.load_texture(path) if path != "" else null
		if tex != null:
			return tex
	var class_tex := class_texture(class_id)
	if class_tex != null:
		return class_tex
	return Catalog.texture_for_material("aprimorar")


static func points_texture() -> Texture2D:
	return Catalog.texture_for_material("pontos")


static func slot_size() -> Vector2:
	return Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)


static func detail_size() -> Vector2:
	return Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)


static func _first_r(stem: String) -> String:
	for root in Catalog.ROOTS:
		for ext in Catalog.EXTENSIONS:
			var path := "%s/r/%s%s" % [root, stem, ext]
			if Catalog.has_real_texture(path):
				return path
	return ""
