extends RefCounted
## Leitura somente de data/*.json e do inventário. Não grava save.

const POTION_EFFECTS: PackedStringArray = ["cura", "heal", "energia", "mana"]
const BUFF_EFFECTS: PackedStringArray = ["atk_temp", "atk_buff", "def_temp", "vel_temp", "buff"]
const SKIP_EFFECTS: PackedStringArray = ["upgrade", "socket", "qualidade"]

const EFFECT_LABELS := {
	"cura": "Cura",
	"heal": "Cura",
	"energia": "Mana",
	"mana": "Mana",
	"atk_temp": "Ataque temporário",
	"atk_buff": "Ataque temporário",
	"def_temp": "Defesa temporária",
	"vel_temp": "Velocidade temporária",
}


static func load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed != null else {}


static func catalog_table() -> Dictionary:
	var raw: Variant = load_json("res://data/consumables.json")
	return raw if raw is Dictionary else {}


static func buffs_table() -> Dictionary:
	var raw: Variant = load_json("res://data/buffs.json")
	return raw if raw is Dictionary else {}


static func controls_table() -> Dictionary:
	var raw: Variant = load_json("res://data/controls.json")
	return raw if raw is Dictionary else {}


static func cooldowns_table() -> Dictionary:
	var raw: Variant = load_json("res://data/cooldowns.json")
	return raw if raw is Dictionary else {}


static func is_consumable_raw(raw: Dictionary) -> bool:
	var efeito := str(raw.get("efeito", "")).to_lower()
	if efeito in SKIP_EFFECTS:
		return false
	var cat := str(raw.get("categoria", raw.get("cat", raw.get("tipo", "")))).to_lower()
	if cat in ["material", "gema", "equipamento"]:
		return false
	if str(raw.get("slot", "")) != "":
		return false
	if cat == "consumivel":
		return true
	if efeito != "":
		return true
	var nome := str(raw.get("nome", "")).to_lower()
	return "poção" in nome or "pocao" in nome or "elixir" in nome or "buff" in nome


static func group_of(raw: Dictionary) -> String:
	var efeito := str(raw.get("efeito", "")).to_lower()
	var nome := str(raw.get("nome", "")).to_lower()
	if efeito in BUFF_EFFECTS or "elixir" in nome or "buff" in nome:
		return "buff"
	if float(raw.get("duracao", 0)) > 0.0 and efeito not in POTION_EFFECTS:
		return "buff"
	if efeito in POTION_EFFECTS or "poção" in nome or "pocao" in nome:
		return "pocao"
	return "pocao"


static func catalog_id_for(raw: Dictionary) -> String:
	var table := catalog_table()
	var nome := str(raw.get("nome", "")).strip_edges().to_lower()
	var efeito := str(raw.get("efeito", "")).to_lower()
	for id in table:
		var info: Variant = table[id]
		if not (info is Dictionary):
			continue
		var d: Dictionary = info
		if str(d.get("nome", "")).strip_edges().to_lower() == nome:
			return str(id)
	if efeito in ["cura", "heal"]:
		return "pocao_vida"
	if efeito in ["energia", "mana"]:
		return "pocao_mana"
	if efeito in ["atk_temp", "atk_buff"]:
		return "elixir_forca"
	return str(raw.get("id", raw.get("uid", "")))


static func enrich(raw: Dictionary, inv_index: int) -> Dictionary:
	var table := catalog_table()
	var cid := catalog_id_for(raw)
	var info: Dictionary = table[cid] if table.get(cid, null) is Dictionary else {}
	var efeito := str(raw.get("efeito", info.get("efeito", "")))
	var valor := float(raw.get("valor", info.get("valor", 0)))
	var duracao := float(raw.get("duracao", info.get("duracao", 0)))
	var raridade := str(raw.get("raridade", info.get("raridade", "comum")))
	var qtd := maxi(1, int(raw.get("quantidade", raw.get("qtd", 1))))
	var nome := str(raw.get("nome", info.get("nome", "Consumível")))
	var grupo := group_of({"efeito": efeito, "nome": nome, "duracao": duracao})
	return {
		"id": cid,
		"catalog_id": cid,
		"uid": str(raw.get("uid", "")),
		"nome": nome,
		"efeito": efeito,
		"efeito_label": str(EFFECT_LABELS.get(efeito.to_lower(), efeito.capitalize() if efeito != "" else "—")),
		"valor": valor,
		"duracao": duracao,
		"raridade": raridade,
		"quantidade": qtd,
		"preco": int(raw.get("preco", info.get("preco", 0))),
		"grupo": grupo,
		"inv_index": inv_index,
		"raw": raw.duplicate(true),
		"empilha": true,
		"onde": obtain_text(cid, nome),
		"cooldown": cooldown_for(grupo, efeito),
		"atalho": default_hotkey(efeito),
	}


static func collect_from_inventory(inv: Array) -> Array[Dictionary]:
	var stacks: Dictionary = {}
	var order: Array[String] = []
	for i in inv.size():
		if not (inv[i] is Dictionary):
			continue
		var raw: Dictionary = inv[i]
		if not is_consumable_raw(raw):
			continue
		var entry := enrich(raw, i)
		var key := "%s|%s|%s|%s" % [entry["nome"], entry["efeito"], str(entry["valor"]), entry["raridade"]]
		if stacks.has(key):
			var prev: Dictionary = stacks[key]
			prev["quantidade"] = int(prev["quantidade"]) + int(entry["quantidade"])
			var indices: Array = prev.get("inv_indices", [prev["inv_index"]])
			indices.append(i)
			prev["inv_indices"] = indices
			stacks[key] = prev
		else:
			entry["inv_indices"] = [i]
			stacks[key] = entry
			order.append(key)
	var out: Array[Dictionary] = []
	for key in order:
		out.append(stacks[key])
	return out


static func filter_group(entries: Array[Dictionary], filtro: String) -> Array[Dictionary]:
	if filtro == "todos" or filtro == "":
		return entries
	var out: Array[Dictionary] = []
	for e in entries:
		if str(e.get("grupo", "")) == filtro:
			out.append(e)
	return out


static func cooldown_for(grupo: String, efeito: String) -> float:
	var cds := cooldowns_table()
	if grupo == "pocao" or efeito.to_lower() in POTION_EFFECTS:
		# ConsumableUser.POTION_COOLDOWN = 3s; data/cooldowns.json lista 10s (legado).
		return 3.0
	if cds.has("pocao") and grupo == "pocao":
		return float(cds["pocao"])
	return 0.0


static func default_hotkey(efeito: String) -> String:
	var controls := controls_table()
	var e := efeito.to_lower()
	if e in ["cura", "heal"]:
		return str(controls.get("pocao_vida", "Q"))
	if e in ["energia", "mana"]:
		return str(controls.get("pocao_mana", "E"))
	return ""


static func obtain_text(catalog_id: String, nome: String) -> String:
	var parts: PackedStringArray = []
	var shop: Variant = load_json("res://data/shop.json")
	if shop is Dictionary:
		var itens: Variant = (shop as Dictionary).get("itens", [])
		if itens is Array:
			for it in itens:
				if it is Dictionary and (str(it.get("id", "")) == catalog_id or str(it.get("nome", "")) == nome):
					parts.append("Loja (%s ouro)" % str(it.get("preco", "?")))
					break
	var extra: Variant = load_json("res://data/shop_extra.json")
	if extra is Array:
		for it in extra:
			if it is Dictionary and (str(it.get("id", "")) == catalog_id or str(it.get("nome", "")) == nome):
				parts.append("Loja extra (%s ouro)" % str(it.get("preco", "?")))
				break
	var craft: Variant = load_json("res://data/crafting.json")
	if craft is Dictionary:
		var receitas: Variant = (craft as Dictionary).get("receitas", [])
		if receitas is Array:
			for rec in receitas:
				if rec is Dictionary and str(rec.get("resultado", "")) == catalog_id:
					parts.append("Crafting")
					break
	if catalog_id in ["pocao_vida", "pocao_mana"] or "poção" in nome.to_lower() or "pocao" in nome.to_lower():
		parts.append("Loot de onda / itens iniciais")
	if catalog_id == "elixir_forca" or "elixir" in nome.to_lower():
		if parts.is_empty():
			parts.append("Loja extra / catálogo de consumíveis")
	if parts.is_empty():
		parts.append("Catálogo data/consumables.json")
	return " · ".join(parts)


static func format_value(entry: Dictionary) -> String:
	var efeito := str(entry.get("efeito", "")).to_lower()
	var valor := float(entry.get("valor", 0))
	if efeito in ["atk_temp", "atk_buff", "def_temp", "vel_temp"] and valor > 0.0 and valor <= 2.0:
		return "%d%%" % int(round(valor * 100.0))
	if valor == 0.0:
		return "—"
	if valor == floor(valor):
		return str(int(valor))
	return str(valor)


static func format_duration(entry: Dictionary) -> String:
	var d := float(entry.get("duracao", 0))
	if d <= 0.0:
		return "Instantâneo"
	return "%ds" % int(round(d))


static func format_cooldown(entry: Dictionary) -> String:
	var c := float(entry.get("cooldown", 0))
	if c <= 0.0:
		return "—"
	return "%.1fs" % c


static func buff_label(buff_id: String) -> String:
	var table := buffs_table()
	var base := buff_id.split(":")[0]
	if table.has(base) or table.has(buff_id):
		return base.capitalize()
	return buff_id.replace(":", " · ").capitalize()
