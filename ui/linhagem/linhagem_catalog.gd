extends RefCounted
## Árvore da Linhagem — mapa v99 §8.2. Só dados visuais e preview.

const Bridge := preload("res://ui/bridge/system_bridge.gd")
const Glyphs := preload("res://ui/icons/glyph_icons.gd")

const PB_CUSTO_BASE := 5
const NOS: Array[Dictionary] = [
	{"id": "raiz", "nome": "Sobrevivente", "pai": "", "max": 10, "ganho": 0.02, "attr": "hp", "pos": Vector2(0.50, 0.14)},
	{"id": "forca", "nome": "Força", "pai": "raiz", "max": 10, "ganho": 0.03, "attr": "dmg", "pos": Vector2(0.22, 0.40)},
	{"id": "vigor", "nome": "Vigor", "pai": "raiz", "max": 10, "ganho": 0.04, "attr": "hp", "pos": Vector2(0.50, 0.40)},
	{"id": "agil", "nome": "Agilidade", "pai": "raiz", "max": 10, "ganho": 0.02, "attr": "v", "pos": Vector2(0.78, 0.40)},
	{"id": "olho", "nome": "Precisão", "pai": "forca", "max": 10, "ganho": 0.01, "attr": "crit", "pos": Vector2(0.12, 0.72)},
	{"id": "furia", "nome": "Fúria", "pai": "forca", "max": 10, "ganho": 0.05, "attr": "critx", "pos": Vector2(0.32, 0.72)},
	{"id": "cura", "nome": "Cura", "pai": "vigor", "max": 5, "ganho": 0.40, "attr": "regen", "pos": Vector2(0.42, 0.72)},
	{"id": "pele", "nome": "Fortaleza", "pai": "vigor", "max": 10, "ganho": 0.03, "attr": "hp", "pos": Vector2(0.58, 0.72)},
	{"id": "passo", "nome": "Passo leve", "pai": "agil", "max": 5, "ganho": 0.02, "attr": "v", "pos": Vector2(0.70, 0.72)},
	{"id": "mira", "nome": "Golpe certo", "pai": "agil", "max": 10, "ganho": 0.02, "attr": "dmg", "pos": Vector2(0.88, 0.72)},
]

static var preview_levels: Dictionary = {}


static func node_by_id(id: String) -> Dictionary:
	for row in NOS:
		if str(row.get("id", "")) == id:
			return row
	return NOS[0]


static func level_of(host: Node, id: String) -> int:
	var mgr := Bridge.arvore()
	if mgr != null and mgr.has_method("nivel"):
		return int(mgr.call("nivel", id))
	return int(preview_levels.get(id, 0))


static func cost_of(host: Node, id: String) -> int:
	var mgr := Bridge.arvore()
	if mgr != null and mgr.has_method("custo_proximo"):
		return int(mgr.call("custo_proximo", id))
	return PB_CUSTO_BASE * (level_of(host, id) + 1)


static func state_of(host: Node, id: String) -> String:
	var row := node_by_id(id)
	var lv := level_of(host, id)
	if lv >= int(row.get("max", 10)):
		return "comprado"
	var pai := str(row.get("pai", ""))
	if pai != "" and level_of(host, pai) <= 0:
		return "bloqueado"
	if lv > 0:
		return "comprado"
	return "disponivel"


static func try_upgrade(host: Node, id: String) -> Dictionary:
	var mgr := Bridge.arvore()
	if mgr != null and mgr.has_method("upar"):
		var result: Variant = mgr.call("upar", id)
		if result is Dictionary:
			var packed: Dictionary = (result as Dictionary).duplicate(true)
			if str(packed.get("msg", "")) == "":
				if bool(packed.get("ok", false)):
					packed["msg"] = "%s nível %d." % [str(node_by_id(id).get("nome", id)), int(packed.get("nivel", 0))]
				else:
					packed["msg"] = "ArvoreLinhagem recusou: %s." % str(packed.get("motivo", "sem motivo"))
			return packed
		return {"ok": false, "msg": "ArvoreLinhagem.upar devolveu um resultado inválido."}
	var state := state_of(host, id)
	if state == "bloqueado":
		return {"ok": false, "preview": true, "msg": "Nó bloqueado: o pai precisa de nível ≥ 1."}
	var row := node_by_id(id)
	var lv := level_of(host, id)
	if lv >= int(row.get("max", 10)):
		return {"ok": false, "preview": true, "msg": "Nível máximo."}
	var cost := cost_of(host, id)
	if Bridge.pb_balance(host) < cost:
		return {"ok": false, "preview": true, "motivo": "faltam_pb", "msg": "PB insuficiente: precisa %d." % cost}
	preview_levels[id] = lv + 1
	return {"ok": true, "preview": true, "id": id, "nivel": lv + 1, "msg": "Preview: %s nível %d. Save intacto até ArvoreLinhagem existir." % [str(row.get("nome", id)), lv + 1]}


static func bonus_text(host: Node) -> String:
	var mgr := Bridge.arvore()
	if mgr != null and mgr.has_method("bonus_total"):
		return str(mgr.call("bonus_total"))
	var parts: PackedStringArray = []
	for row in NOS:
		var lv := level_of(host, str(row.get("id", "")))
		if lv <= 0:
			continue
		parts.append("%s %d" % [str(row.get("nome", "")), lv])
	return "Preview: " + (", ".join(parts) if not parts.is_empty() else "nenhum nó")


static func icon_for(id: String) -> Texture2D:
	return Glyphs.node_icon(id)


static func manager_ready() -> bool:
	return Bridge.arvore() != null
