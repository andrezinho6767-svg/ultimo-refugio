extends RefCounted
## Ícones reais de recompensa via IconCatalog.

const Catalog := preload("res://ui/icons/IconCatalog.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")


static func texture_for_reward(reward_id: String) -> Texture2D:
	var key := reward_id.strip_edges().to_lower()
	if key == "":
		return Catalog.texture_for_material("pontos")
	if key.begins_with("gema_"):
		var parts := key.split("_")
		if parts.size() >= 3:
			var gem_tex := Catalog.texture_for_gem(parts[1], int(parts[2]))
			if gem_tex != null:
				return gem_tex
	var tex := Catalog.texture_for_material(key)
	if tex != null:
		return tex
	if key in ["cristais", "cristal"]:
		return Catalog.load_texture(Catalog.path_for_material("cristais"))
	if key in ["frag", "fragmento"]:
		return Catalog.texture_for_material("frag")
	if key == "pb":
		return Catalog.texture_for_material("pb")
	if key == "pedra":
		return Catalog.texture_for_material("pedra")
	return Catalog.texture_for_material("pontos")


static func slot_size() -> Vector2:
	return Vector2(Scale.ICON_SLOT, Scale.ICON_SLOT)


static func detail_size() -> Vector2:
	return Vector2(Scale.ICON_DETAIL, Scale.ICON_DETAIL)
