extends CanvasLayer
## Lobby completo com as 15 abas do mapa v99.
## Mantém o altar 3D e a barra AR atuais; os medalhões antigos são ocultados
## para não duplicar entradas. Mochila e Ferreiro abrem as telas do PR #1.

const Catalog := preload("res://ui/lobby/lobby_tab_catalog.gd")
const IconCatalog := preload("res://ui/icons/IconCatalog.gd")
const Motion := preload("res://ui/theme/panel_motion.gd")
const IconScript := preload("res://ui/lobby/ar_tab_icon.gd")
const HERO_SCENE := preload("res://scenes/ui/CharacterEquipment.tscn")
const HOLO_SHADER := "res://shaders/ar_holo_panel.gdshader"
## Caminhos dos PRs #26 e #28. Sem preload: os arquivos ainda não estão nesta base.
const LOTTERY_FACTORY_PATH := "res://ui/lottery/lottery_factory.gd"
const RANKING_FACTORY_PATH := "res://ui/ranking/ranking_factory.gd"
const SKILLS_FACTORY_PATH := "res://ui/skills/skills_factory.gd"
const MISSIONS_FACTORY_PATH := "res://ui/missions/missions_factory.gd"
const LINHAGEM_FACTORY_PATH := "res://ui/linhagem/linhagem_factory.gd"
const TRAJES_FACTORY_PATH := "res://ui/trajes/trajes_factory.gd"
const FORGE_FACTORY_PATH := "res://ui/forja/altar_factory.gd"
const BAG_FACTORY_PATH := "res://ui/bag/bag_overlay_factory.gd"
const TRANSMOG_FACTORY_PATH := "res://ui/transmog/transmog_factory.gd"
const TransmogFactory := preload("res://ui/transmog/transmog_factory.gd")
const ROUTED_OVERLAYS := {
	"loteria": LOTTERY_FACTORY_PATH,
	"ranking": RANKING_FACTORY_PATH,
	"habilidades": SKILLS_FACTORY_PATH,
	"missoes": MISSIONS_FACTORY_PATH,
	"set": LINHAGEM_FACTORY_PATH,
	"trajes": TRAJES_FACTORY_PATH,
	"ferreiro": FORGE_FACTORY_PATH,
	"mochila": BAG_FACTORY_PATH,
}

var _root: Control
var _icon_layer: Control
var _panel_host: Control
var _panel: PanelContainer
var _title: Label
var _body: RichTextLabel
var _actions: HBoxContainer
var _extra: VBoxContainer
var _status: Label
var _icons: Dictionary = {}
var _hero_panel: Control = null
var _active_id: String = ""
var _lottery_msg: String = ""
var _shop_msg: String = ""
var _spirit_msg: String = ""
var _mission_msg: String = ""
var _hide_tries: int = 0


func _ready() -> void:
	_build_shell()
	call_deferred("_after_hub")


func _after_hub() -> void:
	_hide_legacy_entries()
	_layout_icons()
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_layout_icons):
		get_viewport().size_changed.connect(_layout_icons)


func _process(_delta: float) -> void:
	if _hide_tries < 12:
		_hide_tries += 1
		_hide_legacy_entries()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _active_id != "":
			close_tab()
			get_viewport().set_input_as_handled()


func open_tab(tab_id: String) -> void:
	if _active_id == tab_id:
		close_tab()
		return
	_close_routed_overlays()
	if _try_open_routed_overlay(tab_id):
		return
	_active_id = tab_id
	_refresh_icon_states()
	_show_panel(tab_id)
	if tab_id == "heroi":
		_show_hero_panel()
	else:
		_hide_hero_panel()


func close_tab() -> void:
	_active_id = ""
	_refresh_icon_states()
	_hide_hero_panel()
	_close_routed_overlays()
	if _panel_host != null:
		_panel_host.visible = false
	if _panel != null:
		_panel.visible = false


func _try_open_routed_overlay(tab_id: String) -> bool:
	if not ROUTED_OVERLAYS.has(tab_id):
		return false
	var path := String(ROUTED_OVERLAYS[tab_id])
	if not ResourceLoader.exists(path):
		return false
	var factory: Variant = load(path)
	if factory == null or not factory.has_method("open_overlay"):
		return false
	_hide_hero_panel()
	if _panel_host != null:
		_panel_host.visible = false
	if _panel != null:
		_panel.visible = false
	_active_id = tab_id
	_refresh_icon_states()
	var overlay: Variant = factory.open_overlay(self)
	if overlay == null:
		_active_id = ""
		_refresh_icon_states()
		return false
	if overlay is Object and (overlay as Object).has_signal("closed"):
		var cb := Callable(self, "close_tab")
		if not (overlay as Object).is_connected("closed", cb):
			(overlay as Object).connect("closed", cb)
	if overlay is CanvasItem:
		Motion.fade_in(overlay as CanvasItem)
	return true


func _close_routed_overlays() -> void:
	for tab_id in ROUTED_OVERLAYS.keys():
		var path := String(ROUTED_OVERLAYS[tab_id])
		if not ResourceLoader.exists(path):
			continue
		var factory: Variant = load(path)
		if factory != null and factory.has_method("close_overlay"):
			factory.close_overlay(self)
	TransmogFactory.close_overlay(self)
	var OficinaFactory := load("res://ui/oficina/oficina_factory.gd")
	if OficinaFactory != null:
		OficinaFactory.close_overlay(self)


func _show_hero_panel() -> void:
	_hide_hero_panel()
	_hero_panel = HERO_SCENE.instantiate() as Control
	_hero_panel.name = "CharacterEquipment"
	_hero_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_hero_panel)
	if _hero_panel.has_method("setup_as_overlay"):
		_hero_panel.call("setup_as_overlay", self)
	Motion.fade_in(_hero_panel)


func _hide_hero_panel() -> void:
	if _hero_panel != null and is_instance_valid(_hero_panel):
		_hero_panel.queue_free()
	_hero_panel = null


func _build_shell() -> void:
	_root = Control.new()
	_root.name = "LobbyTabsRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_icon_layer = Control.new()
	_icon_layer.name = "TabIcons"
	_icon_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_icon_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_icon_layer)

	for spec in Catalog.TABS:
		var icon: Button = IconScript.new()
		icon.setup(
			String(spec["id"]),
			String(spec["label"]),
			String(spec["glyph"]),
			spec["accent"] as Color,
			spec["gold"] as Color,
			String(spec["tip"])
		)
		var tid := String(spec["id"])
		icon.pressed.connect(func() -> void: open_tab(tid))
		_icon_layer.add_child(icon)
		_icons[tid] = icon

	_panel_host = Control.new()
	_panel_host.name = "TabPanelHost"
	_panel_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_host.visible = false
	_root.add_child(_panel_host)

	_panel = PanelContainer.new()
	_panel.name = "TabPanel"
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_style_panel(_panel)
	_panel_host.add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var head := HBoxContainer.new()
	vbox.add_child(head)
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	head.add_child(_title)
	var back := Button.new()
	back.name = "TabBack"
	back.text = "Voltar"
	back.custom_minimum_size = Vector2(96, 32)
	_style_button(back)
	back.pressed.connect(close_tab)
	head.add_child(back)

	_body = RichTextLabel.new()
	_body.name = "TabBody"
	_body.bbcode_enabled = true
	_body.fit_content = false
	_body.scroll_active = true
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.custom_minimum_size = Vector2(0, 220)
	_body.add_theme_font_size_override("normal_font_size", 17)
	_body.add_theme_font_size_override("bold_font_size", 18)
	_body.add_theme_color_override("default_color", Color(0.92, 0.95, 1.0))
	vbox.add_child(_body)

	_extra = VBoxContainer.new()
	_extra.name = "TabExtra"
	_extra.add_theme_constant_override("separation", 6)
	vbox.add_child(_extra)

	_status = Label.new()
	_status.name = "TabStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", Color(0.70, 0.96, 0.86))
	vbox.add_child(_status)

	_actions = HBoxContainer.new()
	_actions.name = "TabActions"
	_actions.add_theme_constant_override("separation", 8)
	vbox.add_child(_actions)


func _show_panel(tab_id: String) -> void:
	_clear_dynamic()
	_status.text = ""
	var spec := Catalog.tab_by_id(tab_id)
	_title.text = String(spec.get("label", tab_id))
	_panel_host.visible = true
	_panel.visible = true
	_layout_panel()
	_panel.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_panel, "modulate:a", 1.0, 0.16)
	match tab_id:
		"jogar":
			_fill_jogar()
		"heroi":
			_fill_heroi()
		"loja":
			_fill_loja()
		"loteria":
			_fill_loteria()
		"set":
			_fill_set()
		"moedas":
			_fill_moedas()
		"habilidades":
			_fill_habilidades()
		"trajes":
			_fill_trajes()
		"forja_espiritual":
			_fill_spirit()
		"cronicas":
			_fill_cronicas()
		"missoes":
			_fill_missoes()
		"ranking":
			_fill_ranking()
		"contas":
			_fill_contas()
		_:
			_body.text = "Painel indisponível."


func _fill_jogar() -> void:
	var sd := Catalog.save_data(self)
	var flow := get_node_or_null("/root/GameFlow")
	var stage := 1
	var sname := "Fase 1"
	if flow != null:
		if flow.has_method("current_stage"):
			stage = int(flow.call("current_stage"))
		if flow.has_method("stage_name"):
			sname = String(flow.call("stage_name", stage))
	var unlocked: Array = sd.get("fases_desbloqueadas", [1])
	var lines: PackedStringArray = []
	lines.append("[b]Fluxo atual de partida[/b]")
	lines.append("Classe: %s  ·  Nv. %d" % [Catalog.class_name_pt(sd), int(sd.get("nivel", 1))])
	lines.append("Fase selecionada: %s" % sname)
	lines.append("Fases desbloqueadas: %s" % str(unlocked))
	lines.append("")
	lines.append("[b]Modos (data/modes.json)[/b]")
	var modes: Variant = Catalog.load_json("res://data/modes.json")
	if modes is Dictionary:
		for k in (modes as Dictionary).keys():
			var m: Dictionary = modes[k]
			lines.append("• %s — %s (energia %s)" % [str(m.get("nome", k)), str(m.get("descricao", "")), str(m.get("energia", "-"))])
	_body.text = "\n".join(lines)
	for i in range(1, 5):
		var b := _action_btn("Fase %d" % i)
		var st := i
		b.disabled = not unlocked.has(i) and not unlocked.has(float(i))
		b.pressed.connect(func() -> void:
			if flow != null and flow.has_method("start_stage"):
				flow.call("start_stage", st)
			_show_panel("jogar")
		)
	var go := _action_btn("Iniciar Combate")
	go.pressed.connect(_start_current_match)
	var inf := _action_btn("Modo Infinito")
	inf.pressed.connect(_start_endless)
	var modes_btn := _action_btn("Modos")
	modes_btn.pressed.connect(func() -> void: _open_scene(Catalog.SCENE_MODES, "Modos"))
	var stages_btn := _action_btn("Fases")
	stages_btn.pressed.connect(func() -> void: _open_scene(Catalog.SCENE_STAGES, "Fases"))
	_fill_mode_icons()
	lines.append("")
	lines.append("[b]Modos do mapa v99 §5[/b]")
	lines.append("• Torre do Abismo — 300 andares, chefe a cada 10 com patente")
	lines.append("• Campanha — 300 fases e acampamento com ondas")
	lines.append("• Ascensão — 10 cavernas, 360 s, escudo 80%")
	lines.append("• Arena — 4 rivais, limites 5/10/15/20 por passe, PB 5")
	lines.append("• Titã Imortal — 5 tentativas, 120 s, prêmio por dano")
	lines.append("• Pulo — 50% / 60% / 75% / 100% conforme o passe")
	lines.append("")
	lines.append("[b]Melhorias de partida (UPS) e combos[/b]")
	lines.append("14 UPS: Força do Dragão, Mãos Ligeiras, Golpe Múltiplo, Perfuração, Olho do Falcão, Presa do Tigre, Selo de Fogo, Lâminas Espirituais, Sopro de Gelo, Passo do Vento, Corpo de Jade, Pele de Ferro, Ímã Espiritual, Meditação.")
	lines.append("Combos: Tempestade de Aço, Fúria do Dragão, Dança das Lâminas, Inferno Congelado, Imortal do Tigre.")
	lines.append("Passe: Gratuito, Básico 100 jade, Prata 500, Máximo 1200.")
	_body.text = "\n".join(lines)


func _fill_heroi() -> void:
	var sd := Catalog.save_data(self)
	var key := Catalog.class_key(sd)
	var classes: Variant = Catalog.load_json("res://data/classes.json")
	var mults: Variant = Catalog.load_json("res://data/class_multipliers.json")
	var cdef: Dictionary = classes.get(key, {}) if classes is Dictionary else {}
	var mdef: Dictionary = mults.get(key, {}) if mults is Dictionary else {}
	var stats: Dictionary = sd.get("estatisticas", {})
	var lines: PackedStringArray = []
	lines.append("[b]%s[/b]  ·  %s  ·  Nv. %d" % [str(sd.get("nome", "Herói")), Catalog.class_name_pt(sd), int(sd.get("nivel", 1))])
	lines.append("XP: %s    Poder: %s    Energia: %s" % [Catalog.fmt_int(int(sd.get("xp", 0))), Catalog.fmt_int(int(sd.get("pb", 0))), str(sd.get("energia", 0))])
	lines.append("Arma da classe: %s    Alcance: %s" % [str(cdef.get("arma", "-")), str(cdef.get("alcance", "-"))])
	lines.append("Multiplicadores — dano %s  vida %s  vel %s  crit %s" % [str(mdef.get("dano", "-")), str(mdef.get("vida", "-")), str(mdef.get("vel", "-")), str(mdef.get("crit", "-"))])
	lines.append("")
	lines.append("[b]Equipado[/b]")
	var eq: Dictionary = sd.get("eq", {})
	if eq.is_empty():
		lines.append("Nenhum item equipado.")
	else:
		for slot in eq.keys():
			var it: Variant = eq[slot]
			if it is Dictionary:
				lines.append("• %s: %s +%d" % [str(slot), str(it.get("nome", "?")), int(it.get("forge", 0))])
	lines.append("")
	lines.append("[b]Carreira[/b]")
	lines.append("Abates %s  ·  Chefes %s  ·  Melhor onda %s  ·  Combo máx. %s" % [
		str(stats.get("kills_total", 0)), str(stats.get("bosses_total", 0)),
		str(sd.get("melhor_onda", 0)), str(stats.get("max_combo", 0))
	])
	_body.text = "\n".join(lines)
	var eqb := _action_btn("Equipamentos")
	eqb.pressed.connect(func() -> void: _open_scene(Catalog.SCENE_EQUIP, "Equipamentos"))


func _fill_loja() -> void:
	var sd := Catalog.save_data(self)
	var lines: PackedStringArray = []
	lines.append("[b]Mercador do Refúgio[/b]    Ouro: %s" % Catalog.fmt_int(int(sd.get("ouro", 0))))
	lines.append("Estoque atual do autoload Shop e catálogo de data/shop.json.")
	_body.text = "\n".join(lines)
	_status.text = _shop_msg
	var shop := get_node_or_null("/root/Shop")
	if shop == null:
		_status.text = "Loja indisponível: o autoload Shop não está nesta cena."
	elif shop.get("stock") is Array:
		var stock: Array = shop.get("stock")
		if stock.is_empty():
			_status.text = "Estoque vazio no momento."
		for i in stock.size():
			var it: Dictionary = stock[i]
			var row := HBoxContainer.new()
			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.text = "%s  —  %s ouro" % [str(it.get("nome", "?")), str(it.get("preco", 0))]
			lbl.add_theme_font_size_override("font_size", 17)
			lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
			row.add_child(lbl)
			var buy := Button.new()
			buy.text = "Comprar"
			_style_button(buy)
			var idx := i
			buy.pressed.connect(func() -> void:
				var ok := false
				if shop.has_method("buy"):
					ok = bool(shop.call("buy", idx))
				_shop_msg = "Compra realizada." if ok else "Ouro insuficiente ou item inválido."
				_show_panel("loja")
			)
			row.add_child(buy)
			_extra.add_child(row)
	var catalog: Variant = Catalog.load_json("res://data/shop.json")
	if catalog is Dictionary:
		var cap := Label.new()
		cap.text = "Catálogo base (shop.json)"
		cap.add_theme_font_size_override("font_size", 17)
		cap.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
		_extra.add_child(cap)
		for it in catalog.get("itens", []):
			if it is Dictionary:
				var l := Label.new()
				l.text = "• %s — %s %s" % [str(it.get("nome", "?")), str(it.get("preco", 0)), str(it.get("moeda", "ouro"))]
				l.add_theme_font_size_override("font_size", 16)
				l.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96))
				_extra.add_child(l)
	var full := _action_btn("Abrir Loja completa")
	full.pressed.connect(func() -> void: _open_scene(Catalog.SCENE_SHOP, "Loja"))


func _fill_loteria() -> void:
	var sd := Catalog.save_data(self)
	var lot: Variant = Catalog.load_json("res://data/lottery.json")
	var extra: Variant = Catalog.load_json("res://data/lottery_extra.json")
	var cost := 100
	var coin := "ouro"
	if lot is Dictionary:
		cost = int(lot.get("custo", 100))
		coin = str(lot.get("moeda", "ouro"))
	var lines: PackedStringArray = []
	lines.append("[b]Loteria do Refúgio[/b]")
	lines.append("Custo: %d %s    Saldo: %s" % [cost, coin, Catalog.fmt_int(int(sd.get(coin, 0)))])
	lines.append("")
	lines.append("[b]Prêmios[/b]")
	if lot is Dictionary:
		for p in lot.get("premios", []):
			if p is Dictionary:
				lines.append("• %s x%s  (%.0f%%)" % [str(p.get("item", "?")), str(p.get("qtd", 1)), float(p.get("chance", 0.0)) * 100.0])
	if extra is Array:
		lines.append("")
		lines.append("[b]Prêmios extras[/b]")
		for p in extra:
			if p is Dictionary:
				lines.append("• %s x%s  (%.0f%%)" % [str(p.get("item", "?")), str(p.get("qtd", 1)), float(p.get("chance", 0.0)) * 100.0])
	_body.text = "\n".join(lines)
	_status.text = _lottery_msg
	var spin := _action_btn("Sortear")
	spin.pressed.connect(_spin_lottery)


func _fill_set() -> void:
	var sd := Catalog.save_data(self)
	var sets: Variant = Catalog.load_json("res://data/sets.json")
	var gems: Variant = Catalog.load_json("res://data/gems.json")
	var lines: PackedStringArray = []
	lines.append("[b]Conjuntos[/b]")
	lines.append("Peças equipadas agora: %d" % (sd.get("eq", {}) as Dictionary).size())
	if sets is Dictionary:
		for k in (sets as Dictionary).keys():
			var s: Dictionary = sets[k]
			lines.append("")
			lines.append("[b]%s[/b]  (%s peças)" % [str(s.get("nome", k)), str(s.get("pecas", 0))])
			var bonus: Dictionary = s.get("bonus", {})
			for bk in bonus.keys():
				lines.append("  • %s: %s" % [str(bk), str(bonus[bk])])
			if gems is Dictionary and (gems as Dictionary).has(k):
				var g: Dictionary = gems[k]
				lines.append("  Gema associada: %s" % str(g.get("nome", k)))
	_body.text = "\n".join(lines)


func _fill_moedas() -> void:
	var sd := Catalog.save_data(self)
	var mat: Dictionary = sd.get("mat", {})
	var gem: Dictionary = sd.get("gem", {})
	var gold_cfg: Variant = Catalog.load_json("res://data/gold.json")
	var lines: PackedStringArray = []
	lines.append("[b]Economia — mapa v99 §11[/b]")
	lines.append("Ouro: %s    Cristais: %s    Jade: %s" % [Catalog.fmt_int(int(sd.get("ouro", 0))), Catalog.fmt_int(int(sd.get("cristais", 0))), Catalog.fmt_int(int(sd.get("jade", 0)))])
	lines.append("PB: %s    Energia: %s    Pontos Espirituais: %s" % [Catalog.fmt_int(int(sd.get("pb", 0))), str(sd.get("energia", 0)), str(sd.get("pontos_espirituais", 0))])
	lines.append("Início do mapa: 300 ouro e 20 cristais.")
	lines.append("")
	lines.append("[b]Ganha / gasta[/b]")
	lines.append("• Ouro — batalhas, venda, missões, calendário / aprimorar, bênção, refino, loja")
	lines.append("• Cristais — chefes, arena, missões, jackpot / itens raros, trajes, loteria")
	lines.append("• Jade — fragmentos, passe / polimento")
	lines.append("• PB — vitórias, arena, chefes, caixas, marcos / árvore")
	lines.append("• Pontos Espirituais — quebrar itens / Compose +13 a +20")
	lines.append("• Energia — tempo e passe / entrar em modos")
	lines.append("• Fragmento Espiritual — fim de luta / refino, estrelas, polimento, trocas")
	lines.append("• Essência — chefes ≥3º / evolução de raridade")
	lines.append("")
	lines.append("[b]Materiais[/b]")
	for k in mat.keys():
		lines.append("• %s: %s" % [str(k), str(mat[k])])
	lines.append("")
	lines.append("[b]Gemas[/b]")
	for k in gem.keys():
		lines.append("• %s: %s" % [str(k), str(gem[k])])
	var graus: Variant = sd.get("gemas_por_grau", {})
	if graus is Dictionary:
		lines.append("")
		lines.append("[b]Gemas por grau[/b]")
		for tipo in (graus as Dictionary).keys():
			lines.append("• %s: %s" % [str(tipo), str((graus as Dictionary)[tipo])])
	if gold_cfg is Dictionary:
		lines.append("")
		lines.append("Ouro base por inimigo: %s    por chefe: %s" % [str(gold_cfg.get("base_por_inimigo", "-")), str(gold_cfg.get("base_por_chefe", "-"))])
	_body.text = "\n".join(lines)
	var oficina := _action_btn("Abrir Oficina v99")
	oficina.pressed.connect(_abrir_oficina)


func _fill_habilidades() -> void:
	var sd := Catalog.save_data(self)
	var key := Catalog.class_key(sd)
	var skills: Variant = Catalog.load_json("res://data/skills.json")
	var lines: PackedStringArray = []
	lines.append("[b]Habilidades — %s[/b]" % Catalog.class_name_pt(sd))
	if skills is Dictionary and (skills as Dictionary).has(key):
		var pack: Dictionary = skills[key]
		var pas: Dictionary = pack.get("passiva", {})
		lines.append("Passiva: %s" % str(pas.get("nome", "-")))
		var bonus: Dictionary = pas.get("bonus", {})
		for bk in bonus.keys():
			lines.append("  • %s %s" % [str(bk), str(bonus[bk])])
		lines.append("")
		var i := 1
		for hab in pack.get("habilidades", []):
			lines.append("%d. %s" % [i, str(hab)])
			i += 1
	var unlocked: Variant = sd.get("skills_desbloqueadas", {})
	lines.append("")
	lines.append("Skills registradas no save: %s" % str(unlocked))
	var talents: Dictionary = sd.get("talentos", {})
	lines.append("Talentos: %s" % ("nenhum" if talents.is_empty() else str(talents)))
	_body.text = "\n".join(lines)
	var tb := _action_btn("Abrir Talentos")
	tb.pressed.connect(func() -> void: _open_scene(Catalog.SCENE_TALENTS, "Habilidades"))


func _fill_trajes() -> void:
	var sd := Catalog.save_data(self)
	var key := Catalog.class_key(sd)
	var garments: Variant = Catalog.load_json("res://data/garments.json")
	var variants: Variant = Catalog.load_json("res://data/garment_variants.json")
	var lines: PackedStringArray = []
	lines.append("[b]Trajes[/b]  ·  classe atual: %s" % Catalog.class_name_pt(sd))
	if garments is Dictionary:
		for k in (garments as Dictionary).keys():
			var g: Dictionary = garments[k]
			var classes: Array = g.get("classe", [])
			var ok := classes.is_empty() or classes.has(key)
			lines.append("")
			lines.append("[b]%s[/b]%s" % [str(g.get("nome", k)), "  ·  compatível" if ok else ""])
			if not classes.is_empty():
				lines.append("  Classes: %s" % ", ".join(PackedStringArray(classes)))
			if g.has("condicao"):
				lines.append("  Condição: %s" % str(g.get("condicao")))
			var bonus: Dictionary = g.get("bonus", {})
			for bk in bonus.keys():
				lines.append("  • %s: %s" % [str(bk), str(bonus[bk])])
	if variants is Dictionary:
		lines.append("")
		lines.append("[b]Variantes[/b]")
		for k in (variants as Dictionary).keys():
			var v: Dictionary = variants[k]
			lines.append("• %s" % str(v.get("nome", k)))
	_body.text = "\n".join(lines)


func _fill_spirit() -> void:
	var sd := Catalog.save_data(self)
	var mat: Dictionary = sd.get("mat", {})
	var lines: PackedStringArray = []
	lines.append("[b]Forja Espiritual — mapa v99 §3.8 a §3.11[/b]")
	lines.append("Essência: %s    Fragmentos: %s    Ouro: %s    Pontos: %s" % [str(mat.get("essencia", 0)), str(mat.get("frag", 0)), Catalog.fmt_int(int(sd.get("ouro", 0))), str(sd.get("pontos_espirituais", 0))])
	lines.append("Refino: Lâmina Afiada, Couraça, Vitalidade, Leveza. Máximo 20. Custo: fragmentos 1+floor(q/4) e ouro 100×(q+1).")
	lines.append("Evolução só em Divino: Celestial +9 / Ancestral +11 / Primordial +12.")
	lines.append("Compose +13 a +20 usa a tabela de Pontos Espirituais. Estrelas: slots novos, +20% cada.")
	lines.append("")
	lines.append("[b]Itens da mochila[/b]")
	var inv: Array = sd.get("inv", [])
	if inv.is_empty():
		lines.append("Mochila vazia.")
	else:
		for i in inv.size():
			var it: Variant = inv[i]
			if it is Dictionary:
				lines.append("%d. %s  esp ATK %s / DEF %s / VIDA %s" % [
					i, str(it.get("nome", "?")),
					str(it.get("esp_atk", 0)), str(it.get("esp_def", 0)), str(it.get("esp_vida", 0))
				])
	_body.text = "\n".join(lines)
	_status.text = _spirit_msg
	if not inv.is_empty():
		for attr_v in ["atk", "def", "vida"]:
			var attr := str(attr_v)
			var b := _action_btn("Infundir %s no 1º item" % attr.to_upper())
			b.pressed.connect(func() -> void: _do_spirit(0, attr))
	var forge_btn := _action_btn("Abrir Ferreiro")
	forge_btn.pressed.connect(func() -> void: open_tab("ferreiro"))
	var oficina := _action_btn("Abrir Oficina v99")
	oficina.pressed.connect(_abrir_oficina)


func _fill_cronicas() -> void:
	var dialogues: Variant = Catalog.load_json("res://data/dialogues.json")
	var stages: Variant = Catalog.load_json("res://data/stages.json")
	var lines: PackedStringArray = []
	lines.append("[b]Crônicas — mapa v99 §7.3[/b]")
	var V99 := load("res://ui/missions/missions_v99.gd")
	if V99 != null:
		for row in V99.CHRONICLES:
			lines.append("%d. %s · Nv. %s · %s %s" % [int(row.get("n", 0)), str(row.get("titulo", "")), str(row.get("nivel", 0)), str(row.get("tipo", "")), str(row.get("meta", 0))])
	lines.append("")
	lines.append("[b]Crônicas da Cidadela Crepuscular[/b]")
	lines.append("Registros do santuário, da forja e das terras além do altar.")
	lines.append("")
	if dialogues is Dictionary:
		for k in (dialogues as Dictionary).keys():
			var d: Dictionary = dialogues[k]
			lines.append("[b]%s[/b] — %s" % [str(d.get("npc", k)), str(d.get("texto", ""))])
	lines.append("")
	lines.append("[b]Terras[/b]")
	if stages is Dictionary:
		for k in (stages as Dictionary).keys():
			var s: Dictionary = stages[k]
			var extra := str(s.get("descricao", ""))
			lines.append("• %s%s" % [str(s.get("nome", k)), (" — " + extra) if extra != "" else ""])
	_body.text = "\n".join(lines)


func _fill_missoes() -> void:
	var quests: Variant = Catalog.load_json("res://data/quests.json")
	var lines: PackedStringArray = []
	lines.append("[b]Missões diárias do sistema[/b]")
	var dm := get_node_or_null("/root/DailyMissions")
	if dm != null and dm.get("missions") is Array:
		var missions: Array = dm.get("missions")
		for i in missions.size():
			var m: Dictionary = missions[i]
			lines.append("• %s  %s/%s%s" % [
				str(m.get("texto", "?")), str(m.get("progresso", 0)), str(m.get("alvo", 1)),
				"  [pronta]" if bool(m.get("concluida", false)) and not bool(m.get("coletada", false)) else ""
			])
	lines.append("")
	lines.append("[b]Catálogo (data/quests.json)[/b]")
	if quests is Dictionary:
		for q in quests.get("diarias", []):
			if q is Dictionary:
				lines.append("• %s (meta %s)" % [str(q.get("texto", "?")), str(q.get("meta", 0))])
		for q in quests.get("permanentes", []):
			if q is Dictionary:
				lines.append("• Permanente: %s" % str(q.get("texto", "?")))
	_body.text = "\n".join(lines)
	_status.text = _mission_msg
	if dm != null and dm.get("missions") is Array:
		var missions2: Array = dm.get("missions")
		for i in missions2.size():
			var m2: Dictionary = missions2[i]
			if bool(m2.get("concluida", false)) and not bool(m2.get("coletada", false)):
				var b := _action_btn("Coletar %d" % (i + 1))
				var idx := i
				b.pressed.connect(func() -> void:
					if dm.has_method("claim"):
						_mission_msg = str(dm.call("claim", idx))
					_show_panel("missoes")
				)
	var daily := _action_btn("Recompensa diária")
	daily.pressed.connect(func() -> void: _open_scene(Catalog.SCENE_DAILY, "Missões"))


func _fill_ranking() -> void:
	var sd := Catalog.save_data(self)
	var tiers: Variant = Catalog.load_json("res://data/ranking_tiers.json")
	var rank_cfg: Variant = Catalog.load_json("res://data/ranking.json")
	var pb := int(sd.get("pb", 0))
	var tier_name := "bronze"
	if tiers is Dictionary:
		var best_min := -1
		for k in (tiers as Dictionary).keys():
			var t: Dictionary = tiers[k]
			var mn := int(t.get("min_pb", 0))
			if pb >= mn and mn >= best_min:
				best_min = mn
				tier_name = str(k)
	var lines: PackedStringArray = []
	lines.append("[b]Ranking[/b]")
	lines.append("Poder de Batalha: %s    Faixa: %s" % [Catalog.fmt_int(pb), tier_name.capitalize()])
	if rank_cfg is Dictionary:
		var pbdef: Dictionary = rank_cfg.get("poder_batalha", {})
		lines.append("Fórmula: %s" % str(pbdef.get("formula", "-")))
	lines.append("")
	lines.append("[b]Faixas[/b]")
	if tiers is Dictionary:
		for k in (tiers as Dictionary).keys():
			var t2: Dictionary = tiers[k]
			lines.append("• %s — PB mínimo %s  ·  bônus %s" % [str(k).capitalize(), str(t2.get("min_pb", 0)), str(t2.get("bonus", 1))])
	lines.append("")
	lines.append("[b]Modo Infinito[/b]")
	var ranking: Array = sd.get("endless_ranking", [])
	if ranking.is_empty():
		lines.append("Nenhuma corrida registrada.")
	else:
		var n := mini(ranking.size(), 8)
		for i in n:
			var r: Dictionary = ranking[i]
			lines.append("%d. Onda %s  ·  %s abates  ·  %s" % [i + 1, str(r.get("onda", 0)), str(r.get("mortes", 0)), str(r.get("classe", "?"))])
	_body.text = "\n".join(lines)


func _fill_contas() -> void:
	var sd := Catalog.save_data(self)
	var cfg: Variant = Catalog.load_json("res://data/save_config.json")
	var ver: Variant = Catalog.load_json("res://data/version.json")
	var lines: PackedStringArray = []
	lines.append("[b]Conta local[/b]")
	lines.append("Nome: %s" % str(sd.get("nome", "Herói")))
	lines.append("Classe: %s    Nível: %s" % [Catalog.class_name_pt(sd), str(sd.get("nivel", 1))])
	lines.append("Save: user://refugio_save.json")
	if cfg is Dictionary:
		lines.append("Slots configurados: %s    Auto-save: %s    Intervalo: %ss" % [
			str(cfg.get("slots", 1)), str(cfg.get("auto_save", true)), str(cfg.get("intervalo", 60))
		])
	if ver is Dictionary:
		lines.append("Versão: %s.%s.%s %s" % [str(ver.get("major", 0)), str(ver.get("minor", 0)), str(ver.get("patch", 0)), str(ver.get("build", ""))])
	lines.append("")
	lines.append("O protótipo usa um único arquivo de save. Os slots extras de data/save_config.json ficam reservados.")
	_body.text = "\n".join(lines)
	var save_btn := _action_btn("Salvar agora")
	save_btn.pressed.connect(func() -> void:
		_persist_feedback("salvando")
		var sm := get_node_or_null("/root/SaveManager")
		if sm != null and sm.has_method("store"):
			sm.call("store")
			_persist_feedback("salvo")
		else:
			_persist_feedback("erro_salvar")
	)
	var load_btn := _action_btn("Carregar save")
	load_btn.pressed.connect(func() -> void:
		_persist_feedback("carregando")
		var sm := get_node_or_null("/root/SaveManager")
		if sm != null and sm.has_method("load_save"):
			sm.call("load_save")
			_restore_saved_transmog()
			_persist_feedback("carregado")
			_fill_contas()
		else:
			_persist_feedback("erro_carregar")
	)


func _persist_feedback(state: String) -> void:
	if _status == null:
		return
	match state:
		"salvando":
			_status.text = "Salvando progresso..."
			_status.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98))
		"salvo":
			_status.text = "Progresso salvo."
			_status.add_theme_color_override("font_color", Color(0.70, 0.96, 0.78))
		"carregando":
			_status.text = "Carregando save..."
			_status.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98))
		"carregado":
			_status.text = "Save carregado."
			_status.add_theme_color_override("font_color", Color(0.70, 0.96, 0.78))
		"erro_salvar":
			_status.text = "Não foi possível salvar."
			_status.add_theme_color_override("font_color", Color(1.0, 0.62, 0.48))
		_:
			_status.text = "Não foi possível carregar o save."
			_status.add_theme_color_override("font_color", Color(1.0, 0.62, 0.48))


func _restore_saved_transmog() -> void:
	if not ResourceLoader.exists("res://scripts/systems/TransmogManager.gd"):
		return
	var script: Variant = load("res://scripts/systems/TransmogManager.gd")
	if script == null or not (script is GDScript) or not (script as GDScript).can_instantiate():
		return
	var mgr: Variant = (script as GDScript).call("obter")
	if mgr is Node and (mgr as Node).has_method("aplicar_no_visual"):
		(mgr as Node).call("aplicar_no_visual")


func _abrir_oficina() -> void:
	var Factory := load("res://ui/oficina/oficina_factory.gd")
	if Factory == null:
		return
	_close_routed_overlays()
	if _panel_host != null:
		_panel_host.visible = false
	if _panel != null:
		_panel.visible = false
	Factory.open_overlay(self)


func _spin_lottery() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm == null:
		_lottery_msg = "SaveManager indisponível."
		_show_panel("loteria")
		return
	var lot: Variant = Catalog.load_json("res://data/lottery.json")
	var cost := 100
	var coin := "ouro"
	var prizes: Array = []
	if lot is Dictionary:
		cost = int(lot.get("custo", 100))
		coin = str(lot.get("moeda", "ouro"))
		prizes = lot.get("premios", [])
	var extra: Variant = Catalog.load_json("res://data/lottery_extra.json")
	if extra is Array:
		prizes = prizes.duplicate()
		for p in extra:
			prizes.append(p)
	if int(sm.save_data.get(coin, 0)) < cost:
		_lottery_msg = "Saldo insuficiente para sortear."
		_show_panel("loteria")
		return
	sm.save_data[coin] = int(sm.save_data.get(coin, 0)) - cost
	var prize := _roll_prize(prizes)
	_grant_prize(sm, prize)
	sm.store()
	_lottery_msg = "Você ganhou %s x%s." % [str(prize.get("item", "?")), str(prize.get("qtd", 1))]
	_show_panel("loteria")


func _roll_prize(prizes: Array) -> Dictionary:
	var total := 0.0
	for p in prizes:
		if p is Dictionary:
			total += float(p.get("chance", 0.0))
	if total <= 0.0:
		return {"item": "frag", "qtd": 1}
	var roll := randf() * total
	var acc := 0.0
	for p in prizes:
		if p is Dictionary:
			acc += float(p.get("chance", 0.0))
			if roll <= acc:
				return p
	return prizes.back() if prizes.back() is Dictionary else {"item": "frag", "qtd": 1}


func _grant_prize(sm: Node, prize: Dictionary) -> void:
	var item := str(prize.get("item", ""))
	var qtd := int(prize.get("qtd", 1))
	if item in ["ouro", "jade", "cristais", "energia"]:
		sm.save_data[item] = int(sm.save_data.get(item, 0)) + qtd
		return
	if not (sm.save_data.get("mat", null) is Dictionary):
		sm.save_data["mat"] = {}
	if item == "item_raro":
		if not (sm.save_data.get("inv", null) is Array):
			sm.save_data["inv"] = []
		sm.save_data.inv.append({"nome": "Relíquia da Loteria", "slot": "anel", "stats": {"atk": 10, "crit": 4}, "forge": 0, "raridade": "raro"})
		return
	sm.save_data.mat[item] = int(sm.save_data.mat.get(item, 0)) + qtd


func _do_spirit(item_index: int, attribute: String) -> void:
	var forge := get_node_or_null("/root/ForgeSys")
	if forge == null or not forge.has_method("forge_spiritual"):
		_spirit_msg = "ForgeSys indisponível."
		_show_panel("forja_espiritual")
		return
	var res: Dictionary = forge.call("forge_spiritual", item_index, attribute)
	_spirit_msg = str(res.get("msg", ""))
	_show_panel("forja_espiritual")


func _start_current_match() -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null:
		flow.set("endless_mode", false)
		if flow.has_method("go_to_scene"):
			flow.call("go_to_scene", Catalog.SCENE_COMBAT, true)
			return
	get_tree().change_scene_to_file(Catalog.SCENE_COMBAT)


func _start_endless() -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("start_endless"):
		flow.call("start_endless")
	if flow != null and flow.has_method("go_to_scene"):
		flow.call("go_to_scene", Catalog.SCENE_COMBAT, true)
		return
	get_tree().change_scene_to_file(Catalog.SCENE_COMBAT)


func _open_scene(path: String, _label: String) -> void:
	var flow := get_node_or_null("/root/GameFlow")
	if flow != null and flow.has_method("open_daily_from"):
		flow.call("open_daily_from", Catalog.LOBBY)
	if flow != null and flow.has_method("go_to_scene"):
		flow.call("go_to_scene", path, true)
		return
	get_tree().change_scene_to_file(path)


func _hide_legacy_entries() -> void:
	var lobby := get_parent()
	if lobby == null:
		return
	var hub := lobby.find_child("VisualLobbyHubCanvas", true, false)
	if hub != null:
		for n in hub.find_children("FloatIcon_*", "Control", true, false):
			(n as CanvasItem).visible = false
	var lobby_ui := lobby.get_node_or_null("LobbyUI")
	if lobby_ui != null:
		for child in lobby_ui.get_children():
			if child is Button:
				(child as CanvasItem).visible = false


func _layout_icons() -> void:
	var vp := Vector2(1280, 720)
	if get_viewport() != null:
		vp = get_viewport().get_visible_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280, 720)
	var left_ids := ["jogar", "heroi", "loja", "loteria", "set", "mochila", "moedas", "habilidades"]
	var right_ids := ["trajes", "ferreiro", "forja_espiritual", "cronicas", "missoes", "ranking", "contas"]
	_place_column(left_ids, 8.0, vp)
	_place_column(right_ids, vp.x - 120.0, vp)


func _place_column(ids: Array, x: float, vp: Vector2) -> void:
	var top := 52.0
	var bottom := vp.y - 78.0
	var n := ids.size()
	var step := 72.0
	if n > 1:
		step = (bottom - top - 70.0) / float(n - 1)
	for i in n:
		var icon: Control = _icons.get(ids[i]) as Control
		if icon == null:
			continue
		icon.position = Vector2(x, top + step * float(i))
		icon.size = Vector2(112, 70)


func _layout_panel() -> void:
	if _panel == null:
		return
	var vp := Vector2(1280, 720)
	if get_viewport() != null:
		vp = get_viewport().get_visible_rect().size
	var w := minf(760.0, vp.x - 180.0)
	var h := minf(500.0, vp.y - 150.0)
	_panel.size = Vector2(w, h)
	_panel.position = Vector2((vp.x - w) * 0.5, 78.0)


func _refresh_icon_states() -> void:
	for id in _icons.keys():
		var icon: Button = _icons[id]
		if icon != null and icon.has_method("set_active"):
			icon.call("set_active", String(id) == _active_id)


func _clear_dynamic() -> void:
	for c in _extra.get_children():
		c.queue_free()
	for c in _actions.get_children():
		c.queue_free()


func _fill_mode_icons() -> void:
	var row := HBoxContainer.new()
	row.name = "ModosIcones"
	row.add_theme_constant_override("separation", 8)
	_extra.add_child(row)
	var modos: Array[Dictionary] = [
		{"id": "campanha", "nome": "Campanha"},
		{"id": "torre", "nome": "Torre"},
		{"id": "ascensao", "nome": "Ascensão"},
		{"id": "arena", "nome": "Arena"},
		{"id": "titan", "nome": "Titã"},
	]
	for modo in modos:
		var btn := Button.new()
		btn.name = "Modo_%s" % str(modo["id"])
		btn.text = str(modo["nome"])
		btn.icon = IconCatalog.texture_for_mode(str(modo["id"]))
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 40)
		btn.custom_minimum_size = Vector2(124, 56)
		_style_button(btn)
		btn.pressed.connect(func() -> void: _open_scene(Catalog.SCENE_MODES, "Modos"))
		row.add_child(btn)


func _action_btn(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 32)
	_style_button(b)
	_actions.add_child(b)
	return b


func _style_panel(panel: PanelContainer) -> void:
	var ThemeKit := preload("res://ui/theme/panel_theme.gd")
	ThemeKit.apply_lobby_chrome(panel)


func _style_button(btn: Button) -> void:
	var ThemeKit := preload("res://ui/theme/panel_theme.gd")
	ThemeKit.style_button(btn, false)
