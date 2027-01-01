extends Node
## Liga os medalhões laterais já existentes do Lobby Altar aos painéis.
## Não cria botão, menu nem lobby novo. Só aplica ícone nos medalhões
## e abre o painel correspondente como overlay translúcido.

const Icones := preload("res://scripts/ui/IconeMaterialCatalogo.gd")
const OficinaScene := preload("res://scenes/ui/Oficina.tscn")
const HeroFactory := preload("res://scripts/ui/HeroPanelFactory.gd")
const MochilaFactory := preload("res://scripts/ui/mochila/mochila_factory.gd")
const ModosFactory := preload("res://scripts/ui/modos/modos_jogo_factory.gd")
const LojaFactory := preload("res://scripts/ui/loja/loja_factory.gd")
const HabilidadesFactory := preload("res://scripts/ui/habilidades/habilidades_factory.gd")
const ForjaFactory := preload("res://scripts/ui/forja/forja_factory.gd")

const LAYER := 22

## Medalhões laterais do altar (LobbyTabs) e os controles originais que já abriam o mesmo destino.
const ROTAS := {
	"jogar": {
		"botoes": ["Tab_jogar", "NavTab_jogar", "NavLutar", "NavAbrirModos"],
		"painel": "ModosJogoPanel",
		"lado": "esquerda",
		"rotulo": "Jogar",
	},
	"heroi": {
		"botoes": ["Tab_heroi", "NavTab_heroi"],
		"painel": "HeroPanel",
		"lado": "esquerda",
		"rotulo": "Herói",
	},
	"loja": {
		"botoes": ["Tab_loja", "NavTab_loja"],
		"painel": "LojaMercadoPanel",
		"lado": "esquerda",
		"rotulo": "Loja",
	},
	"mochila": {
		"botoes": ["Tab_mochila"],
		"painel": "MochilaPanel",
		"lado": "esquerda",
		"rotulo": "Mochila",
		"aba": "bag",
	},
	"itens": {
		"botoes": ["NavTab_itens"],
		"painel": "MochilaPanel",
		"lado": "barra",
		"rotulo": "Itens",
		"aba": "meu_set",
	},
	"habilidades": {
		"botoes": ["Tab_habilidades"],
		"painel": "HabilidadesPanelNovo",
		"lado": "esquerda",
		"rotulo": "Habilidades",
	},
	"forja": {
		"botoes": ["Tab_ferreiro", "NavTab_forja", "NavForjar"],
		"painel": "ForjaPanel",
		"lado": "direita",
		"rotulo": "Ferreiro",
		"secao": "aprimorar",
		"origem": "ferreiro",
	},
	"forja_espiritual": {
		"botoes": ["Tab_forja_espiritual"],
		"painel": "ForjaPanel",
		"lado": "direita",
		"rotulo": "Forja Espiritual",
		"secao": "refino",
		"origem": "espiritual",
	},
	"oficina": {
		"botoes": ["AbrirOficina", "OficinaBtn"],
		"painel": "OficinaPanel",
		"lado": "atalho",
		"rotulo": "Oficina",
	},
}

## Medalhões laterais sem painel novo nesta integração. Continuam no fluxo original.
const SEM_PAINEL_NOVO := {
	"loteria": {"lado": "esquerda", "rotulo": "Loteria"},
	"set": {"lado": "esquerda", "rotulo": "Set"},
	"moedas": {"lado": "esquerda", "rotulo": "Moedas"},
	"trajes": {"lado": "direita", "rotulo": "Trajes"},
	"cronicas": {"lado": "direita", "rotulo": "Crônicas"},
	"missoes": {"lado": "direita", "rotulo": "Missões"},
	"ranking": {"lado": "direita", "rotulo": "Ranking"},
	"contas": {"lado": "direita", "rotulo": "Contas"},
}

const ICONES_LATERAIS: PackedStringArray = [
	"jogar", "heroi", "loja", "loteria", "set", "mochila", "moedas", "habilidades",
	"trajes", "ferreiro", "forja_espiritual", "cronicas", "missoes", "ranking", "contas",
]

var _layer: CanvasLayer
var _host: Control
var _oficina: Control = null
var _aberto: String = ""
var _fechando: bool = false


func _ready() -> void:
	name = "LobbyPainelRouter"
	call_deferred("_boot")


func _boot() -> void:
	_ensure_layer()
	_rewire_buttons()
	_aplicar_icones_laterais()


func _process(_delta: float) -> void:
	_rewire_buttons()
	_aplicar_icones_laterais()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _aberto != "":
			close_panel(_aberto)
			if get_viewport() != null:
				get_viewport().set_input_as_handled()


func rotas_unificacao() -> Dictionary:
	var out := {}
	for key in ROTAS.keys():
		var row: Dictionary = (ROTAS[key] as Dictionary).duplicate(true)
		row["ativo"] = true
		out[key] = row
	for key in SEM_PAINEL_NOVO.keys():
		var row: Dictionary = (SEM_PAINEL_NOVO[key] as Dictionary).duplicate(true)
		row["ativo"] = false
		row["painel"] = "original"
		out[key] = row
	return out


func mapa_icones_laterais() -> Dictionary:
	var out := {}
	for tab_id in ICONES_LATERAIS:
		out[tab_id] = Icones.arquivo_botao_lobby(tab_id)
	return out


func open_oficina(aba: String = "pedras") -> Control:
	_fechar_overlays_alheios()
	_fechar_paineis_novos()
	_ensure_layer()
	if _oficina != null and is_instance_valid(_oficina):
		if _oficina.has_method("mostrar_aba"):
			_oficina.call("mostrar_aba", aba)
		_aberto = "oficina"
		return _oficina
	_oficina = OficinaScene.instantiate() as Control
	_oficina.name = "OficinaPanel"
	_host.add_child(_oficina)
	if _oficina.has_method("setup_as_overlay"):
		_oficina.call("setup_as_overlay", self)
	if _oficina.has_method("mostrar_aba"):
		_oficina.call("mostrar_aba", aba)
	if _oficina.has_signal("closed") and not _oficina.is_connected("closed", _on_oficina_closed):
		_oficina.connect("closed", _on_oficina_closed)
	_aberto = "oficina"
	return _oficina


func open_heroi() -> Control:
	return open_rota("heroi")


func open_rota(rota_id: String) -> Control:
	if rota_id == "oficina":
		return open_oficina("pedras")
	if not ROTAS.has(rota_id):
		return null
	_fechar_overlays_alheios()
	_fechar_paineis_novos()
	_ensure_layer()
	var spec: Dictionary = ROTAS[rota_id]
	var painel: Control = null
	match rota_id:
		"jogar":
			painel = ModosFactory.open_overlay(_host)
		"heroi":
			painel = HeroFactory.open_overlay(_host)
			_preparar_heroi(painel)
		"loja":
			painel = LojaFactory.open_overlay(_host)
			_preparar_loja(painel)
		"mochila", "itens":
			painel = MochilaFactory.open_overlay(_host, _itens_mochila())
			if painel != null and painel.has_method("mostrar_aba"):
				painel.call("mostrar_aba", str(spec.get("aba", "bag")))
		"habilidades":
			painel = HabilidadesFactory.open_overlay(_host)
			_preparar_habilidades(painel)
		"forja", "forja_espiritual":
			painel = ForjaFactory.open_overlay(_host, str(spec.get("secao", "aprimorar")))
			_preparar_forja(painel, str(spec.get("origem", "ferreiro")))
	if painel == null:
		_aberto = ""
		return null
	_ligar_fechamento(painel, rota_id)
	_aberto = rota_id
	_marcar_nav(rota_id)
	return painel


func close_panel(panel_id: String = "") -> void:
	if _fechando:
		return
	_fechando = true
	var alvo := panel_id if panel_id != "" else _aberto
	if alvo == "" or alvo == "oficina":
		_fechar_oficina()
	if alvo == "" or alvo != "oficina":
		_fechar_paineis_novos()
	_aberto = ""
	_fechando = false


func painel_aberto() -> String:
	return _aberto


func _ensure_layer() -> void:
	if _layer != null and is_instance_valid(_layer):
		return
	_layer = CanvasLayer.new()
	_layer.name = "LobbyPainelLayer"
	_layer.layer = LAYER
	add_child(_layer)
	_host = Control.new()
	_host.name = "LobbyPainelHost"
	_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_host)


func _rewire_buttons() -> void:
	var lobby := get_parent()
	if lobby == null:
		return
	for rota_id in ROTAS.keys():
		var botoes: Array = (ROTAS[rota_id] as Dictionary).get("botoes", [])
		for nome in botoes:
			for node in lobby.find_children(str(nome), "Button", true, false):
				_ligar(node as Button, str(rota_id))


func _ligar(btn: Button, rota_id: String) -> void:
	if btn == null:
		return
	if btn.has_meta("painel_router_wired") and str(btn.get_meta("painel_router_wired")) == rota_id:
		return
	for conn in btn.pressed.get_connections():
		var cb: Callable = conn.get("callable", Callable())
		if cb.is_valid():
			btn.pressed.disconnect(cb)
	btn.pressed.connect(_on_rota_pressed.bind(rota_id))
	btn.set_meta("painel_router_wired", rota_id)


func _aplicar_icones_laterais() -> void:
	var lobby := get_parent()
	if lobby == null:
		return
	var classe := _classe_atual()
	for tab_id in ICONES_LATERAIS:
		var btn := lobby.find_child("Tab_" + tab_id, true, false) as Button
		if btn == null or btn.has_meta("icone_lobby_aplicado"):
			continue
		var tex := Icones.icone_botao_lobby(tab_id, classe)
		if tex == null:
			continue
		var glyph := btn.get_node_or_null("Glyph") as CanvasItem
		if glyph != null:
			glyph.visible = false
		var icone := TextureRect.new()
		icone.name = "IconeLobby"
		icone.texture = tex
		icone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icone.set_anchors_preset(Control.PRESET_CENTER_TOP)
		icone.offset_left = -20.0
		icone.offset_right = 20.0
		icone.offset_top = 8.0
		icone.offset_bottom = 48.0
		btn.add_child(icone)
		btn.set_meta("icone_lobby_aplicado", true)
		btn.set_meta("icone_lobby_arquivo", Icones.arquivo_botao_lobby(tab_id))


func _on_rota_pressed(rota_id: String) -> void:
	if _aberto == rota_id:
		close_panel(rota_id)
		return
	open_rota(rota_id)


func _ligar_fechamento(painel: Control, rota_id: String) -> void:
	if painel == null:
		return
	var cb := Callable(self, "_on_painel_fechado").bind(rota_id)
	if painel.has_signal("closed") and not painel.is_connected("closed", cb):
		painel.connect("closed", cb)
	if painel.has_signal("close_requested"):
		var cb_req := Callable(self, "_on_painel_fechado").bind(rota_id)
		if not painel.is_connected("close_requested", cb_req):
			painel.connect("close_requested", cb_req)


func _on_painel_fechado(rota_id: String) -> void:
	if _aberto == rota_id or _aberto == "":
		close_panel(rota_id)


func _on_oficina_closed() -> void:
	close_panel("oficina")


func _preparar_heroi(painel: Control) -> void:
	if painel == null:
		return
	if painel.has_method("apply_class_state"):
		painel.call("apply_class_state", _classe_atual())


func _preparar_loja(painel: Control) -> void:
	if painel == null:
		return
	if painel.has_method("set_currencies"):
		painel.call("set_currencies", _saldos())
	if painel.has_signal("open_workshop_requested"):
		var cb := Callable(self, "_on_loja_oficina")
		if not painel.is_connected("open_workshop_requested", cb):
			painel.connect("open_workshop_requested", cb)
	if painel.has_signal("buy_requested"):
		var cb_buy := Callable(self, "_on_loja_comprar")
		if not painel.is_connected("buy_requested", cb_buy):
			painel.connect("buy_requested", cb_buy)


func _preparar_forja(painel: Control, origem: String) -> void:
	if painel == null:
		return
	if painel.has_method("definir_origem"):
		painel.call("definir_origem", origem)
	if painel.has_method("set_material_counts"):
		painel.call("set_material_counts", _contagens_forja())


func _preparar_habilidades(painel: Control) -> void:
	if painel == null:
		return
	if painel.has_method("set_current_class"):
		painel.call("set_current_class", _classe_atual())


func _on_loja_oficina() -> void:
	open_oficina("pedras")


func _on_loja_comprar(item_id: String) -> void:
	var eco := get_node_or_null("/root/EconomyManager")
	var loja := _host.find_child("LojaMercadoPanel", true, false) if _host != null else null
	if eco != null and eco.has_method("buy_shop_item"):
		var res: Variant = eco.call("buy_shop_item", item_id)
		if loja != null and loja.has_method("set_status"):
			loja.call("set_status", str(res))
		if loja != null and loja.has_method("set_currencies"):
			loja.call("set_currencies", _saldos())
		return
	if loja != null and loja.has_method("set_status"):
		loja.call("set_status", "Compra indisponível para %s." % item_id)


func _fechar_oficina() -> void:
	if _oficina != null and is_instance_valid(_oficina):
		var pai := _oficina.get_parent()
		if pai != null:
			pai.remove_child(_oficina)
		_oficina.queue_free()
	_oficina = null
	if _aberto == "oficina":
		_aberto = ""


func _fechar_paineis_novos() -> void:
	if _host == null:
		return
	HeroFactory.close_overlay(_host)
	MochilaFactory.close_overlay(_host)
	ModosFactory.close_overlay(_host)
	LojaFactory.close_overlay(_host)
	HabilidadesFactory.close_overlay(_host)
	_soltar(_host.find_child("ForjaPanel", true, false))
	_soltar(_host.find_child("HeroPanel", true, false))
	_soltar(_host.find_child("HeroPanel2", true, false))
	if _aberto != "oficina":
		_aberto = ""


func _soltar(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	var pai := node.get_parent()
	if pai != null:
		pai.remove_child(node)
	node.queue_free()


func _fechar_overlays_alheios() -> void:
	var lobby := get_parent()
	if lobby == null:
		return
	var tabs := lobby.get_node_or_null("LobbyTabs")
	if tabs != null and tabs.has_method("close_tab"):
		tabs.call("close_tab")
	var leftover := lobby.find_child("CharacterEquipment", true, false)
	if leftover != null:
		leftover.queue_free()


func _marcar_nav(rota_id: String) -> void:
	var lobby := get_parent()
	if lobby == null:
		return
	var top := lobby.find_child("NavTopBar", true, false)
	if top == null or not top.has_method("marcar"):
		return
	var mapa := {
		"jogar": "jogar",
		"heroi": "heroi",
		"mochila": "itens",
		"itens": "itens",
		"loja": "loja",
		"forja": "forja",
		"forja_espiritual": "forja",
	}
	if mapa.has(rota_id):
		top.call("marcar", str(mapa[rota_id]))


func _save() -> Dictionary:
	var sm := get_node_or_null("/root/SaveManager")
	if sm == null:
		return {}
	var sd: Variant = sm.get("save_data")
	return sd if sd is Dictionary else {}


func _classe_atual() -> String:
	return str(_save().get("classe", "warrior")).to_lower()


func _saldos() -> Dictionary:
	var sd := _save()
	var eco := get_node_or_null("/root/EconomyManager")
	var out := {
		"ouro": int(sd.get("ouro", 0)),
		"cristais": int(sd.get("cristais", 0)),
		"jade": int(sd.get("jade", 0)),
		"pontos_espirituais": int(sd.get("pontos_espirituais", sd.get("esp", 0))),
	}
	if eco != null and eco.has_method("get_balance"):
		for key in out.keys():
			out[key] = int(eco.call("get_balance", key))
	return out


func _contagens_forja() -> Dictionary:
	var out := _saldos()
	var forge := get_node_or_null("/root/ForgeSys")
	var ids: PackedStringArray = [
		"frag", "selo", "perola", "broca", "essencia", "jade",
		"pedra", "pedra_1", "pedra_2", "pedra_3", "pedra_4", "pedra_5", "pedra_6",
		"pedra_7", "pedra_8", "pedra_9", "pedra_10", "pedra_11", "pedra_12",
	]
	for mat_id in ids:
		if forge != null and forge.has_method("get_mat_count"):
			out[mat_id] = int(forge.call("get_mat_count", mat_id))
	for gem_id in ["dragao", "fenix", "tartaruga", "furia"]:
		for grau in 3:
			var chave := "%s_g%d" % [gem_id, grau]
			if forge != null and forge.has_method("get_gema_por_grau"):
				out[chave] = int(forge.call("get_gema_por_grau", gem_id, grau))
			out[gem_id] = int(out.get(gem_id, 0)) + int(out.get(chave, 0))
	return out


func _itens_mochila() -> Array:
	var out: Array = []
	var inv := get_node_or_null("/root/InventorySys")
	if inv != null and inv.has_method("get_entries"):
		var entries: Variant = inv.call("get_entries", "todos")
		if entries is Array:
			for entry in entries:
				if not (entry is Dictionary):
					continue
				var item: Variant = (entry as Dictionary).get("item", null)
				var row: Dictionary = {}
				if item is Object and item.has_method("to_dict"):
					row = item.call("to_dict")
				elif item is Dictionary:
					row = (item as Dictionary).duplicate(true)
				if row.is_empty():
					continue
				if str(row.get("uid", row.get("id", ""))) == "":
					row["uid"] = "%s_%s" % [str((entry as Dictionary).get("kind", "inv")), str((entry as Dictionary).get("inv_index", out.size()))]
					if str(row.get("mat_id", "")) != "":
						row["uid"] = "mat_%s" % str(row.get("mat_id", ""))
					elif str(row.get("gem_id", "")) != "":
						row["uid"] = "gem_%s" % str(row.get("gem_id", ""))
				row["inv_index"] = int((entry as Dictionary).get("inv_index", -1))
				out.append(row)
	if out.is_empty():
		var sd := _save()
		var bag: Variant = sd.get("inv", [])
		if bag is Array:
			for item in bag:
				if item is Dictionary:
					out.append(item)
	return out
