extends RefCounted
## Ícones reais via IconCatalog. Sem arte nova.

const Catalog := preload("res://ui/icons/IconCatalog.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const Glyphs := preload("res://ui/icons/glyph_icons.gd")

static func class_texture(class_id: String) -> Texture2D:
	return Catalog.texture_for_class(class_id)


static func skill_texture(skill_name: String, class_id: String, index: int = 0) -> Texture2D:
	# Cada habilidade tem um ícone próprio. O tipo só define a família visual.
	return Glyphs.skill_icon(skill_name, class_id, index)


static func points_texture() -> Texture2D:
	return Catalog.texture_for_material("pontos")


static func slot_size() -> Vector2:
	return Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)


static func detail_size() -> Vector2:
	return Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)


