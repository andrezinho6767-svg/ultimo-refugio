class_name ForjaIcons
extends RefCounted
## Ícones da Forja. O mapeamento item → textura fica em IconeMaterialCatalogo.

const Catalogo := preload("res://scripts/ui/IconeMaterialCatalogo.gd")


static func texture(id: String) -> Texture2D:
	return Catalogo.textura(id)


static func gem_texture(gem_id: String, grade: int = 0) -> Texture2D:
	return Catalogo.textura(gem_id, grade)


static func stone_texture(level: int) -> Texture2D:
	var lv := clampi(level, 1, 12)
	return Catalogo.textura("pedra_%d" % lv)
