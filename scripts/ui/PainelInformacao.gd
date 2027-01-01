extends RefCounted
## Conteúdo de Moedas, Crônicas e Contas no painel de informação do altar.
## Lê EconomyManager, MissoesManager e o save. Não grava systems.

const Tema := preload("res://scripts/ui/PainelTema.gd")
const Icones := preload("res://scripts/ui/IconeMaterialCatalogo.gd")
const V99 := preload("res://ui/missions/missions_v99.gd")

const FONTES := {
	"ouro": {"ganha": "Batalhas, venda, missões", "gasta": "Forja, loja e trajes"},
	"cristais": {"ganha": "Chefes, arena, missões", "gasta": "Trajes, caixas e loteria"},
	"jade": {"ganha": "Fragmentos e passe", "gasta": "Polimento"},
	"pb": {"ganha": "Vitórias, arena e chefes", "gasta": "Árvore da Linhagem"},
	"pontos_espirituais": {"ganha": "Quebrar itens", "gasta": "Compose +13 a +20"},
	"energia": {"ganha": "Tempo e passe", "gasta": "Entrar em modos"},
	"frag": {"ganha": "Fim de luta e drops", "gasta": "Refino, estrelas, polimento e trocas"},
	"essencia": {"ganha": "Chefes a partir do 3º, raro", "gasta": "Evolução de raridade"},
}

const ORDEM_MOEDAS: PackedStringArray = [
	"ouro", "cristais", "jade", "pb", "pontos_espirituais", "energia", "frag", "essencia",
]


static func preencher_moedas(host: Node, extra: VBoxContainer) -> void:
	_titulo(extra, "Saldos", "MoedasSaldosTitulo")
	var eco := host.get_node_or_null("/root/EconomyManager")
	var grade := GridContainer.new()
	grade.name = "MoedasGrade"
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	extra.add_child(grade)
	for moeda in ORDEM_MOEDAS:
		grade.add_child(_card_moeda(host, eco, moeda))
	_titulo(extra, "Movimentos", "MoedasHistoricoTitulo")
	var hist := _historico(host)
	if hist.is_empty():
		_vazio(extra, "MoedasHistoricoVazio", "Nenhum movimento registrado.")
	else:
		var n := mini(hist.size(), 6)
		for i in n:
			var row: Variant = hist[hist.size() - 1 - i]
			if row is Dictionary:
				_linha(extra, "MoedasMov_%d" % i, _texto_movimento(row as Dictionary))
	_linha(extra, "MoedasInicio", "Início do mapa: 300 ouro e 20 cristais.")


static func preencher_cronicas(host: Node, extra: VBoxContainer) -> void:
	_titulo(extra, "Capítulo único, sequencial", "CronicasTitulo")
	var lista := _cronicas(host)
	if lista.is_empty():
		_vazio(extra, "CronicasVazio", "As 9 crônicas do mapa aparecem aqui quando o sistema de missões estiver ligado.")
		lista = _cronicas_do_mapa()
	for row in lista:
		if row is Dictionary:
			extra.add_child(_card_cronica(row as Dictionary))
	_titulo(extra, "Registros do santuário", "CronicasLoreTitulo")
	var dialogues: Variant = _json("res://data/dialogues.json")
	if dialogues is Dictionary and not (dialogues as Dictionary).is_empty():
		for key in (dialogues as Dictionary).keys():
			var d: Variant = (dialogues as Dictionary)[key]
			if d is Dictionary:
				_linha(extra, "CronicaLore_%s" % str(key), "%s — %s" % [str((d as Dictionary).get("npc", key)), str((d as Dictionary).get("texto", ""))])
	else:
		_vazio(extra, "CronicasLoreVazio", "Nenhum registro de lore neste save.")


static func preencher_contas(host: Node, extra: VBoxContainer) -> void:
	var sd := _save(host)
	_titulo(extra, "Perfil", "ContasPerfilTitulo")
	var perfil := _card(extra, "ContasPerfil")
	_linha(perfil, "ContasNome", "Nome: %s" % str(sd.get("nome", "Herói")))
	_linha(perfil, "ContasClasse", "Classe: %s" % _classe(sd))
	_linha(perfil, "ContasNivel", "Nível: %s    XP: %s" % [str(sd.get("nivel", sd.get("lvl", 1))), Tema.fmt_int(int(sd.get("xp", 0)))])
	_linha(perfil, "ContasFormula", "Nível de conta: 1 + floor(√(xp / 40)).")
	_titulo(extra, "Slots de save", "ContasSlotsTitulo")
	var cfg: Variant = _json("res://data/save_config.json")
	var slots := 1
	if cfg is Dictionary:
		slots = int((cfg as Dictionary).get("slots", 1))
		_linha(extra, "ContasAutoSave", "Auto-save: %s    Intervalo: %ss" % [
			"ligado" if bool((cfg as Dictionary).get("auto_save", true)) else "desligado",
			str((cfg as Dictionary).get("intervalo", 60)),
		])
	var ocupado := not sd.is_empty()
	for i in slots:
		var card := _card(extra, "ContasSlot_%d" % (i + 1))
		if i == 0 and ocupado:
			_linha(card, "ContasSlotNome_%d" % (i + 1), "Slot %d · %s · Nv. %s" % [i + 1, str(sd.get("nome", "Herói")), str(sd.get("nivel", 1))])
			_linha(card, "ContasSlotArquivo", "user://refugio_save.json")
		else:
			_vazio(card, "ContasSlotVazio_%d" % (i + 1), "Slot %d vazio. O protótipo grava um único arquivo." % (i + 1))
	var ver: Variant = _json("res://data/version.json")
	if ver is Dictionary:
		_linha(extra, "ContasVersao", "Versão %s.%s.%s %s" % [
			str((ver as Dictionary).get("major", 0)),
			str((ver as Dictionary).get("minor", 0)),
			str((ver as Dictionary).get("patch", 0)),
			str((ver as Dictionary).get("build", "")),
		])
	_vazio(extra, "ContasApagarAviso", "Apagar conta ainda não tem sistema ligado.")


static func abreviar(n: int) -> String:
	if absi(n) > 100000:
		return "%.1f mil" % (float(n) / 1000.0)
	return Tema.fmt_int(n)


static func _card_moeda(host: Node, eco: Node, moeda: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Moeda_%s" % moeda
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 88)
	Tema.apply_inner(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var icone := TextureRect.new()
	icone.custom_minimum_size = Vector2(36, 36)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.texture = Icones.textura(moeda)
	row.add_child(icone)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var nome := moeda
	var saldo := 0
	if eco != null and eco.has_method("currency_def"):
		var def: Variant = eco.call("currency_def", moeda)
		if def is Dictionary and str((def as Dictionary).get("nome", "")) != "":
			nome = str((def as Dictionary).get("nome", moeda))
	if eco != null and eco.has_method("get_balance"):
		saldo = int(eco.call("get_balance", moeda))
	else:
		saldo = int(_save(host).get(moeda, 0))
	_linha(col, "MoedaSaldo_%s" % moeda, "%s  %s" % [nome, abreviar(saldo)])
	var fonte: Dictionary = FONTES.get(moeda, {})
	_linha(col, "MoedaGanha_%s" % moeda, "Ganha: %s" % str(fonte.get("ganha", "—")))
	_linha(col, "MoedaGasta_%s" % moeda, "Gasta: %s" % str(fonte.get("gasta", "—")))
	card.tooltip_text = "%s\nSaldo %s\nGanha: %s\nGasta: %s" % [nome, abreviar(saldo), str(fonte.get("ganha", "—")), str(fonte.get("gasta", "—"))]
	card.focus_mode = Control.FOCUS_ALL
	return card


static func _card_cronica(row: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	var n := int(row.get("n", row.get("nivel", 0)))
	card.name = "Cronica_%s" % str(row.get("id", n))
	Tema.apply_inner(card)
	var col := VBoxContainer.new()
	card.add_child(col)
	var titulo := str(row.get("titulo", "Crônica"))
	var progresso := int(row.get("progresso", 0))
	var meta := int(row.get("meta", 1))
	var estado := "bloqueada"
	if bool(row.get("resgatada", false)):
		estado = "resgatada"
	elif bool(row.get("concluida", false)):
		estado = "pronta"
	elif bool(row.get("desbloqueada", false)):
		estado = "em andamento"
	_linha(col, "CronicaTitulo", "%s" % titulo)
	_linha(col, "CronicaMeta", "Nv. %s · %s %s/%s · %s" % [
		str(row.get("nivel", 1)), str(row.get("tipo", "")), str(progresso), str(meta), estado,
	])
	var premio: Variant = row.get("premio", {})
	if premio is Dictionary and not (premio as Dictionary).is_empty():
		_linha(col, "CronicaPremio", "Prêmio: %s" % _premio_texto(premio as Dictionary))
	card.tooltip_text = "%s\n%s %s/%s\n%s" % [titulo, str(row.get("tipo", "")), str(progresso), str(meta), estado]
	card.focus_mode = Control.FOCUS_ALL
	return card


static func _cronicas(host: Node) -> Array:
	var dm := host.get_node_or_null("/root/DailyMissions")
	if dm != null and dm.has_method("_missoes_sys"):
		var sys: Variant = dm.call("_missoes_sys")
		if sys is Object and (sys as Object).has_method("listar_cronicas"):
			var lista: Variant = (sys as Object).call("listar_cronicas")
			if lista is Array:
				return lista as Array
	var scr: Variant = load("res://scripts/systems/MissoesManager.gd")
	if scr != null and scr.has_method("obter"):
		var mgr: Variant = scr.obter()
		if mgr is Object and (mgr as Object).has_method("listar_cronicas"):
			var lista2: Variant = (mgr as Object).call("listar_cronicas")
			if lista2 is Array:
				return lista2 as Array
	return []


static func _cronicas_do_mapa() -> Array:
	var out: Array = []
	for row in V99.CHRONICLES:
		var item: Dictionary = (row as Dictionary).duplicate(true)
		item["progresso"] = 0
		item["desbloqueada"] = int(item.get("n", 0)) == 1
		out.append(item)
	return out


static func _historico(host: Node) -> Array:
	var sd := _save(host)
	var eco: Variant = sd.get("economia", {})
	if eco is Dictionary:
		var hist: Variant = (eco as Dictionary).get("historico", [])
		if hist is Array:
			return hist as Array
	return []


static func _texto_movimento(row: Dictionary) -> String:
	var tipo := str(row.get("tipo", "movimento"))
	var moeda := str(row.get("moeda", row.get("id", "")))
	var qtd := str(row.get("qtd", row.get("valor", "")))
	return "%s · %s %s" % [tipo, moeda, qtd]


static func _premio_texto(premio: Dictionary) -> String:
	var partes: PackedStringArray = []
	var grau := int(premio.get("gema_grau", 0))
	for key in premio.keys():
		if str(key) == "gema_grau":
			continue
		var qtd: Variant = premio[key]
		var n := str(int(qtd)) if typeof(qtd) in [TYPE_INT, TYPE_FLOAT] else str(qtd)
		var nome := _nome_premio(str(key))
		if str(key).begins_with("gema_"):
			nome = "%s %s" % [nome, ["I", "II", "III"][clampi(grau, 0, 2)]]
		partes.append("%s %s" % [n, nome])
	return ", ".join(partes)


static func _nome_premio(chave: String) -> String:
	var nomes := {
		"pedra": "Pedra +1",
		"perola": "Pérola",
		"selo": "Selo",
		"broca": "Broca",
		"cristais": "Cristais",
		"gema_dragao": "Gema do Dragão",
		"gema_fenix": "Gema da Fênix",
		"gema_furia": "Gema da Fúria",
		"gema_tartaruga": "Gema da Tartaruga",
	}
	return str(nomes.get(chave, chave.replace("_", " ")))


static func _save(host: Node) -> Dictionary:
	var sm := host.get_node_or_null("/root/SaveManager")
	if sm == null:
		return {}
	var sd: Variant = sm.get("save_data")
	return sd if sd is Dictionary else {}


static func _classe(sd: Dictionary) -> String:
	var Catalog := preload("res://ui/lobby/lobby_tab_catalog.gd")
	return Catalog.class_name_pt(sd)


static func _json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed != null else {}


static func _card(pai: Node, nome: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.name = nome
	Tema.apply_inner(card)
	pai.add_child(card)
	var col := VBoxContainer.new()
	card.add_child(col)
	return col


static func _titulo(pai: Node, texto: String, nome: String) -> void:
	var lbl := Label.new()
	lbl.name = nome
	lbl.text = texto
	Tema.style_label(lbl, true)
	pai.add_child(lbl)


static func _linha(pai: Node, nome: String, texto: String) -> void:
	var lbl := Label.new()
	lbl.name = nome
	lbl.text = texto
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Tema.style_label(lbl, false)
	pai.add_child(lbl)


static func _vazio(pai: Node, nome: String, texto: String) -> void:
	var lbl := Label.new()
	lbl.name = nome
	lbl.text = texto
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Tema.style_label(lbl, false)
	lbl.add_theme_color_override("font_color", Tema.TEXT_DIM)
	pai.add_child(lbl)
