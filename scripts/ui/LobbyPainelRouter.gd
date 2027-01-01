extends Node
## Liga os medalhões laterais já existentes do Lobby Altar aos painéis.
## Não cria botão, menu nem lobby novo. Só aplica ícone nos medalhões
## e abre o painel correspondente como overlay translúcido.

const Icones := preload("res://scripts/ui/IconeMaterialCatalogo.gd")
const Medalha := preload("res://scripts/ui/MedalhaAR.gd")
const MedalhaScript := preload("res://ui/lobby/ar_tab_icon.gd")
const OficinaScene := preload("res://scenes/ui/Oficina.tscn")
const HeroFactory := preload("res://scripts/ui/HeroPanelFactory.gd")
const MochilaFactory := preload("res://scripts/ui/mochila/mochila_factory.gd")
const ModosFactory := preload("res://scripts/ui/modos/modos_jogo_factory.gd")
const LojaFactory := preload("res://scripts/ui/loja/loja_factory.gd")
const HabilidadesFactory := preload("res://scripts/ui/habilidades/habilidades_factory.gd")
const ForjaFactory := preload("res://scripts/ui/forja/forja_factory.gd")
const TrajesFactory := preload("res://ui/trajes/trajes_factory.gd")
const LotteryFactory := preload("res://ui/lottery/lottery_factory.gd")
const RankingFactory := preload("res://ui/ranking/ranking_factory.gd")
const MissionsFactory := preload("res://ui/missions/missions_factory.gd")
const DailyScene := preload("res://scenes/ui/Daily.tscn")
const Overlay := preload("res://scripts/ui/OverlayConsistencia.gd")
const Navegacao := preload("res://scripts/ui/NavegacaoFoco.gd")

const LAYER := 22

## Medalhões laterais do altar (LobbyTabs) e os controles originais que já abriam o mesmo destino.
const ROTAS := {
	"jogar": {
		"botoes": ["Tab_jogar"],
		"painel": "ModosJogoPanel",
		"lado": "esquerda",
		"rotulo": "Jogar",
	},
	"heroi": {
		"botoes": ["Tab_heroi"],
		"painel": "HeroPanel",
		"lado": "esquerda",
		"rotulo": "Herói",
	},
	"loja": {
		"botoes": ["Tab_loja"],
		"painel": "LojaMercadoPanel",
		"lado": "direita",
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
		"botoes": ["Tab_set"],
		"painel": "MochilaPanel",
		"lado": "esquerda",
		"rotulo": "Set",
		"aba": "meu_set",
	},
	"habilidades": {
		"botoes": ["Tab_habilidades"],
		"painel": "HabilidadesPanelNovo",
		"lado": "esquerda",
		"rotulo": "Habilidades",
	},
	"forja": {
		"botoes": ["Tab_ferreiro"],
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
		"secao": "compose",
		"origem": "espiritual",
	},
	"oficina": {
		"botoes": ["AbrirOficina", "OficinaBtn"],
		"painel": "OficinaPanel",
		"lado": "atalho",
		"rotulo": "Oficina",
	},
	"diario": {
		"botoes": ["Tab_diario"],
		"painel": "DailyPanel",
		"lado": "direita",
		"rotulo": "Diário",
	},
	"trajes": {
		"botoes": ["Tab_trajes"],
		"painel": "TrajesPanel",
		"lado": "esquerda",
		"rotulo": "Trajes",
	},
	"loteria": {
		"botoes": ["Tab_loteria"],
		"painel": "LotteryPanel",
		"lado": "direita",
		"rotulo": "Loteria",
	},
	"ranking": {
		"botoes": ["Tab_ranking"],
		"painel": "RankingPanel",
		"lado": "direita",
		"rotulo": "Ranking",
	},
	"missoes": {
		"botoes": ["Tab_missoes"],
		"painel": "MissionsPanel",
		"lado": "direita",
		"rotulo": "Missões",
	},
	"moedas": {
		"botoes": ["Tab_moedas"],
		"painel": "TabPanelHost",
		"lado": "direita",
		"rotulo": "Moedas",
		"info": true,
	},
	"cronicas": {
		"botoes": ["Tab_cronicas"],
		"painel": "TabPanelHost",
		"lado": "direita",
		"rotulo": "Crônicas",
		"info": true,
	},
	"contas": {
		"botoes": ["Tab_contas"],
		"painel": "TabPanelHost",
		"lado": "direita",
		"rotulo": "Contas",
		"info": true,
	},
}

## Destinos sem cena própria. O conteúdo continua no painel de informação do altar.
const SEM_PAINEL_NOVO := {}

const ICONES_LATERAIS: PackedStringArray = [
	"jogar", "heroi", "habilidades", "trajes", "set", "mochila", "ferreiro", "forja_espiritual",
	"loja", "moedas", "loteria", "diario", "missoes", "cronicas", "ranking", "contas",
]

const COLUNA_ESQUERDA: PackedStringArray = [
	"jogar", "heroi", "habilidades", "trajes", "set", "mochila", "ferreiro", "forja_espiritual",
]
const COLUNA_DIREITA: PackedStringArray = [
	"loja", "moedas", "loteria", "diario", "missoes", "cronicas", "ranking", "contas",
]

var _layer: CanvasLayer
var _host: Control
var _oficina: Control = null
var _aberto: String = ""
var _fechando: bool = false
var _trocando: bool = false
const Tema := preload("res://scripts/ui/PainelTema.gd")
var _forja_indice: int = -1


func _ready() -> void:
	name = "LobbyPainelRouter"
	call_deferred("_boot")


func _boot() -> void:
	_ensure_layer()
	_garantir_medalhas_extras()
	_limpar_hud_duplicado()
	_rewire_buttons()
	_aplicar_icones_laterais()
	_aplicar_medalhas()
	_reorganizar_medalhas()
	_ajustar_rotulos_laterais()


func _process(_delta: float) -> void:
	_garantir_medalhas_extras()
	_limpar_hud_duplicado()
	_rewire_buttons()
	_aplicar_icones_laterais()
	_aplicar_medalhas()
	_reorganizar_medalhas()
	_ajustar_rotulos_laterais()


func _unhandled_input(event: InputEvent) -> void:
	if Navegacao.tratar(self, event):
		if get_viewport() != null:
			get_viewport().set_input_as_handled()
		return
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
	return out


func mapa_icones_laterais() -> Dictionary:
	var out := {}
	for tab_id in ICONES_LATERAIS:
		out[tab_id] = Icones.arquivo_botao_lobby(tab_id)
	return out


func open_oficina(aba: String = "pedras") -> Control:
	_trocando = true
	_fechar_overlays_alheios()
	_fechar_paineis_novos()
	_trocando = false
	_ensure_layer()
	if _oficina != null and is_instance_valid(_oficina):
		if _oficina.has_method("mostrar_aba"):
			_oficina.call("mostrar_aba", aba)
		_aberto = "oficina"
		return _oficina
	_oficina = OficinaScene.instantiate() as Control
	_oficina.name = "OficinaPanel"
	_host.add_child(_oficina)
	Overlay.aplicar(_oficina, close_panel.bind("oficina"))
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
	_trocando = true
	_fechar_overlays_alheios()
	_fechar_paineis_novos()
	_trocando = false
	_ensure_layer()
	var spec: Dictionary = ROTAS[rota_id]
	var painel: Control = null
	match rota_id:
		"jogar":
			painel = ModosFactory.open_overlay(_host)
		"diario":
			painel = _abrir_diario()
		"trajes":
			painel = TrajesFactory.open_overlay(_host)
		"loteria":
			painel = LotteryFactory.open_overlay(_host)
		"ranking":
			painel = RankingFactory.open_overlay(_host)
		"missoes":
			painel = MissionsFactory.open_overlay(_host)
		"moedas", "cronicas", "contas":
			painel = _abrir_info(rota_id)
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
			_ligar_mochila(painel)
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
	Overlay.aplicar(painel, close_panel.bind(rota_id))
	if bool(spec.get("info", false)):
		var fechar_info := painel.find_child("CloseBtn", true, false) as Button
		if fechar_info != null and not fechar_info.has_meta("router_fecha_info"):
			fechar_info.pressed.connect(close_panel.bind(rota_id))
			fechar_info.set_meta("router_fecha_info", true)
	_aberto = rota_id
	_marcar_nav(rota_id)
	return painel


func close_panel(panel_id: String = "") -> void:
	if _fechando:
		return
	var alvo := panel_id if panel_id != "" else _aberto
	var painel := _painel_visivel_atual()
	if not _trocando and painel != null and is_instance_valid(painel) and painel.visible:
		_fechando = true
		Tema.sair(painel, _concluir_fechamento.bind(alvo))
		return
	_concluir_fechamento(alvo)


func _concluir_fechamento(alvo: String) -> void:
	_fechando = true
	if alvo == "" or alvo == "oficina":
		_fechar_oficina()
	if alvo == "" or alvo != "oficina":
		_fechar_paineis_novos()
	_fechar_overlays_alheios()
	_aberto = ""
	_fechando = false


func _painel_visivel_atual() -> Control:
	if _aberto == "oficina" and _oficina != null and is_instance_valid(_oficina):
		return _oficina
	if _aberto in ["moedas", "cronicas", "contas"]:
		var lobby := get_parent()
		if lobby != null:
			return lobby.find_child("TabPanelHost", true, false) as Control
	if _host == null:
		return null
	for nome in ["DailyPanel", "TrajesPanel", "LotteryPanel", "RankingPanel", "MissionsPanel", "ModosJogoPanel", "HeroPanel", "LojaMercadoPanel", "MochilaPanel", "HabilidadesPanelNovo", "ForjaPanel", "OficinaPanel"]:
		var painel := _host.find_child(nome, true, false) as Control
		if painel != null and painel.visible:
			return painel
	return null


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


func _soltar_medalha_acampamento() -> void:
	var lobby := get_parent()
	if lobby == null:
		return
	var btn := lobby.find_child("Tab_acampamento", true, false)
	if btn == null:
		return
	var pai := btn.get_parent()
	if pai != null:
		pai.remove_child(btn)
	btn.queue_free()


func _garantir_medalhas_extras() -> void:
	_garantir_medalha("diario", "Diário", "✦", "Recompensa diária", Color(1.0, 0.86, 0.44))
	_soltar_medalha_acampamento()


func _garantir_medalha(id: String, rotulo: String, glifo: String, dica: String, accent: Color) -> void:
	var lobby := get_parent()
	if lobby == null or lobby.find_child("Tab_" + id, true, false) != null:
		return
	var tabs := lobby.get_node_or_null("LobbyTabs")
	if tabs == null:
		return
	var camada := tabs.find_child("TabIcons", true, false)
	if camada == null:
		return
	var icon: Button = MedalhaScript.new()
	icon.setup(id, rotulo, glifo, accent, Color(0.98, 0.84, 0.42), dica)
	camada.add_child(icon)


func _limpar_hud_duplicado() -> void:
	var lobby := get_parent()
	if lobby == null:
		return
	var hub := lobby.find_child("VisualLobbyHubCanvas", true, false)
	if hub == null:
		return
	## A faixa TopARBar repetia título, fase e Diário por baixo da NavTopBar.
	var barra := hub.find_child("TopARBar", true, false) as CanvasItem
	if barra != null:
		barra.visible = false
	for label in hub.find_children("*", "Label", true, false):
		var texto := (label as Label).text
		if "SANTU" in texto or texto.ends_with("DO REFÚGIO"):
			(label as CanvasItem).visible = false
	var diario := hub.find_child("TopDailyPill", true, false) as CanvasItem
	if diario != null:
		diario.visible = false
	var fase := hub.find_child("TopStagePill", true, false) as CanvasItem
	if fase != null:
		fase.visible = false


func _aplicar_medalhas() -> void:
	var lobby := get_parent()
	if lobby == null:
		return
	for tab_id in ICONES_LATERAIS:
		var btn := lobby.find_child("Tab_" + tab_id, true, false) as Button
		if btn != null:
			Medalha.aplicar(btn)


func _reorganizar_medalhas() -> void:
	var lobby := get_parent()
	if lobby == null or lobby.get_viewport() == null:
		return
	var vp := lobby.get_viewport().get_visible_rect().size
	if vp.x < 100.0:
		return
	var esquerda: PackedStringArray = COLUNA_ESQUERDA
	var direita: PackedStringArray = COLUNA_DIREITA
	var topo := 58.0
	var base := vp.y - 10.0
	var escala := Medalha.escala_para(base - topo, maxi(esquerda.size(), direita.size()))
	var tam := Medalha.tamanho(escala)
	_posicionar_coluna(lobby, esquerda, 8.0, topo, base, tam)
	_posicionar_coluna(lobby, direita, vp.x - tam.x - 8.0, topo, base, tam)


func _posicionar_coluna(lobby: Node, ids: PackedStringArray, x: float, topo: float, base: float, tam: Vector2) -> void:
	var n := ids.size()
	var passo := tam.y
	if n > 1:
		passo = (base - topo - tam.y) / float(n - 1)
	for i in n:
		var btn := lobby.find_child("Tab_" + ids[i], true, false) as Control
		if btn == null:
			continue
		var y := topo + passo * float(i)
		btn.custom_minimum_size = tam
		btn.position = Vector2(x, y)
		btn.size = tam
		btn.pivot_offset = tam * 0.5
		var fx := btn.get_node_or_null("MedalhaARFx")
		if fx != null and fx.has_method("marcar_base_y"):
			fx.call("marcar_base_y", y)
		_ajustar_miolo(btn, tam)


func _ajustar_miolo(btn: Control, tam: Vector2) -> void:
	var plate := btn.get_node_or_null("HoloPlate") as Control
	var glyph := btn.get_node_or_null("Glyph") as Control
	var icone := btn.find_child("IconeLobby", true, false) as Control
	var meia := tam.x * 0.28
	for no in [plate, glyph]:
		if no == null:
			continue
		no.offset_left = -meia
		no.offset_right = meia
		no.offset_bottom = tam.y - 22.0
	if icone != null:
		icone.offset_left = -meia + 4.0
		icone.offset_right = meia - 4.0
		icone.offset_top = 8.0
		icone.offset_bottom = tam.y - 26.0
	var fx := btn.get_node_or_null("MedalhaARFx")
	if fx != null and fx.has_method("padronizar_rotulo"):
		fx.call("padronizar_rotulo")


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


func _ajustar_rotulos_laterais() -> void:
	## Sem a barra inferior, o limite é a borda da tela. Sobe o rótulo só se ele sair da área visível.
	var lobby := get_parent()
	if lobby == null:
		return
	var limite := 0.0
	if get_viewport() != null:
		limite = get_viewport().get_visible_rect().size.y - 4.0
	for tab_id in ICONES_LATERAIS:
		var btn := lobby.find_child("Tab_" + tab_id, true, false) as Control
		if btn == null:
			continue
		var caption := btn.get_node_or_null("Caption") as Label
		if caption == null:
			continue
		var base_top := -20.0
		caption.offset_top = base_top
		caption.offset_bottom = 0.0
		if limite <= 0.0:
			continue
		var fundo := caption.global_position.y + caption.size.y
		if fundo > limite:
			var sobe := fundo - limite + 2.0
			caption.offset_top = base_top - sobe
			caption.offset_bottom = -sobe
			btn.set_meta("rotulo_ajustado", true)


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
	if painel.has_method("apply_combat_sheet"):
		var CatalogoHeroi := preload("res://scripts/ui/HeroPanelCatalog.gd")
		painel.call("apply_combat_sheet", CatalogoHeroi.sheet_do_lobby(get_parent()))


func _ligar_mochila(painel: Control) -> void:
	if painel == null or painel.has_meta("mochila_equip_ligado"):
		return
	if painel.has_signal("item_equip_requested"):
		painel.connect("item_equip_requested", _on_mochila_equipar)
	painel.set_meta("mochila_equip_ligado", true)


func _on_mochila_equipar(item_id: String) -> void:
	var painel := _host.find_child("MochilaPanel", true, false) if _host != null else null
	var item := {}
	if painel != null and painel.has_method("get_items"):
		for row in painel.call("get_items"):
			if row is Dictionary and str((row as Dictionary).get("uid", "")) == item_id:
				item = row
				break
	var indice := int(item.get("inv_index", -1))
	var slot := str(item.get("slot", ""))
	var equip := get_node_or_null("/root/ItemEquip")
	if equip != null and equip.has_method("equip_from_inventory") and indice >= 0 and slot != "":
		equip.call("equip_from_inventory", indice, slot)
	if painel != null and painel.has_method("set_items"):
		painel.call("set_items", _itens_mochila())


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
	_forja_indice = _indice_item_forja()
	_aplicar_item_forja(painel)
	if painel.has_signal("action_requested") and not painel.has_meta("forja_acao_ligada"):
		painel.connect("action_requested", _on_forja_acao)
		painel.set_meta("forja_acao_ligada", true)
	if painel.has_signal("open_workshop_requested"):
		var cb_oficina := Callable(self, "_on_loja_oficina")
		if not painel.is_connected("open_workshop_requested", cb_oficina):
			painel.connect("open_workshop_requested", cb_oficina)


func _on_forja_acao(section: String, action: String) -> void:
	var forge := get_node_or_null("/root/ForgeSys")
	var painel := _host.find_child("ForjaPanel", true, false) if _host != null else null
	if action == "escolher_item":
		_forja_indice = _proximo_item_forja(_forja_indice)
		_aplicar_item_forja(painel)
		_aviso_forja(painel, "Item alvo atualizado." if _forja_indice >= 0 else "Nenhum equipamento no inventário.")
		return
	var indice := _forja_indice if _forja_indice >= 0 else _indice_item_forja()
	if section == "compose" and action == "compose":
		if forge == null or not forge.has_method("compose_spiritual") or indice < 0:
			_aviso_forja(painel, "Compose indisponível: escolha um item +12 no inventário.")
			return
		var res: Variant = forge.call("compose_spiritual", indice)
		_aviso_forja(painel, str(res.get("msg", res) if res is Dictionary else res))
		_atualizar_forja(painel)
		return
	if section == "evolucao" and action == "evoluir_raridade":
		if forge == null or not forge.has_method("evolve_rarity") or indice < 0:
			_aviso_forja(painel, "Evolução indisponível: escolha um item Divino no inventário.")
			return
		var evo: Variant = forge.call("evolve_rarity", indice)
		_aviso_forja(painel, str(evo.get("msg", evo) if evo is Dictionary else evo))
		_atualizar_forja(painel)
		return
	if section == "evolucao" and action == "evoluir_estrela":
		_aviso_forja(painel, "Evolução por estrelas ainda não tem sistema ligado.")
		return
	if section == "refino" and action == "refinar":
		if forge == null or not forge.has_method("forge_spiritual") or indice < 0:
			_aviso_forja(painel, "Refino indisponível: escolha um item no inventário.")
			return
		var attr := "atk"
		if painel != null and painel.has_method("get_selected_refine_attr"):
			attr = str(painel.call("get_selected_refine_attr"))
		var refino: Variant = forge.call("forge_spiritual", indice, attr)
		_aviso_forja(painel, str(refino.get("msg", refino) if refino is Dictionary else refino))
		_atualizar_forja(painel)


func _aviso_forja(painel: Node, texto: String) -> void:
	if painel != null and painel.has_method("set_status"):
		painel.call("set_status", texto, false)


func _atualizar_forja(painel: Node) -> void:
	if painel == null:
		return
	if painel.has_method("set_material_counts"):
		painel.call("set_material_counts", _contagens_forja())
	_aplicar_item_forja(painel)


func _aplicar_item_forja(painel: Node) -> void:
	if painel == null or not painel.has_method("set_target_item"):
		return
	var item := _item_forja(_forja_indice)
	if item.is_empty():
		return
	painel.call("set_target_item", item)


func _item_forja(indice: int) -> Dictionary:
	if indice < 0:
		return {}
	var inv := get_node_or_null("/root/InventorySys")
	if inv == null or not inv.has_method("get_raw_inventory"):
		return {}
	var itens: Variant = inv.call("get_raw_inventory")
	if not (itens is Array) or indice >= (itens as Array).size():
		return {}
	var bruto: Variant = (itens as Array)[indice]
	if not (bruto is Dictionary):
		return {}
	var item: Dictionary = (bruto as Dictionary).duplicate(true)
	item["inv_index"] = indice
	if str(item.get("nome", "")) == "":
		item["nome"] = str(item.get("name", item.get("id", "Item")))
	return item


func _proximo_item_forja(atual: int) -> int:
	var inv := get_node_or_null("/root/InventorySys")
	if inv == null or not inv.has_method("get_raw_inventory"):
		return -1
	var itens: Variant = inv.call("get_raw_inventory")
	if not (itens is Array) or (itens as Array).is_empty():
		return -1
	var n := (itens as Array).size()
	for passo in n:
		var i := (atual + 1 + passo) % n
		var item: Variant = (itens as Array)[i]
		if item is Dictionary and str((item as Dictionary).get("slot", "")) != "":
			return i
	return -1


func _indice_item_forja() -> int:
	return _proximo_item_forja(-1)


func _abrir_diario() -> Control:
	_ensure_layer()
	var existente := _host.find_child("DailyPanel", true, false) as Control
	if existente != null:
		return existente
	var painel := DailyScene.instantiate() as Control
	if painel == null:
		return null
	painel.name = "DailyPanel"
	painel.set_meta("overlay_lobby", true)
	painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_host.add_child(painel)
	if painel.has_method("setup_as_overlay"):
		painel.call("setup_as_overlay", self)
	return painel


func _abrir_info(rota_id: String) -> Control:
	var lobby := get_parent()
	var tabs := lobby.get_node_or_null("LobbyTabs") if lobby != null else null
	if tabs == null or not tabs.has_method("mostrar_aba_info"):
		return null
	return tabs.call("mostrar_aba_info", rota_id) as Control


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
	TrajesFactory.close_overlay(_host)
	LotteryFactory.close_overlay(_host)
	RankingFactory.close_overlay(_host)
	MissionsFactory.close_overlay(_host)
	_soltar(_host.find_child("DailyPanel", true, false))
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
	var hub := lobby.find_child("VisualLobbyHubController", true, false)
	if hub != null and hub.has_method("close_active_window"):
		hub.call("close_active_window")
	var leftover := lobby.find_child("CharacterEquipment", true, false)
	if leftover != null:
		leftover.queue_free()


func _marcar_nav(_rota_id: String) -> void:
	pass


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
		"frag", "selo", "perola", "broca", "essencia", "jade", "pontos_espirituais",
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
	var eq: Variant = _save().get("eq", {})
	if eq is Dictionary:
		for slot in (eq as Dictionary).keys():
			var peca: Variant = (eq as Dictionary)[slot]
			if not (peca is Dictionary) or (peca as Dictionary).is_empty():
				continue
			var row: Dictionary = (peca as Dictionary).duplicate(true)
			row["equipado"] = true
			row["slot"] = str(row.get("slot", slot))
			if str(row.get("uid", "")) == "":
				row["uid"] = "eq_%s" % str(slot)
			out.append(row)
	return out
