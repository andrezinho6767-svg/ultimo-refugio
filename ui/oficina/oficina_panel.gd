extends Control
## Oficina v99: uma tela por operação do mapa (Forja, Bênção, Qualidade, Refino, Evolução, Compose).
## Chama ForgeSys quando o método existe. Sem API, mostra o campo do mapa e não altera o save.

signal closed

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const Catalog := preload("res://ui/oficina/oficina_catalog.gd")
const Icons := preload("res://ui/forja/altar_catalog.gd")
const Motion := preload("res://ui/theme/panel_motion.gd")
const Vfx := preload("res://ui/vfx/vfx_efeitos.gd")

var _overlay_host: Node = null
var _acao: String = "aprimorar"
var _item_index: int = 0
var _list: VBoxContainer
var _detail: RichTextLabel
var _status: Label
var _action: Button


func _ready() -> void:
	name = "OficinaPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = ThemeKit.shared_theme()
	_build()
	refresh()
	Motion.fade_in(self)


func setup_as_overlay(host: Node) -> void:
	_overlay_host = host


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_go_back()
		get_viewport().set_input_as_handled()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.04, 0.07, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var shell := PanelContainer.new()
	shell.name = "OficinaShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.offset_left = 24
	shell.offset_top = 64
	shell.offset_right = -24
	shell.offset_bottom = -16
	ThemeKit.style_panel(shell)
	add_child(shell)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)
	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.name = "Title"
	title.text = "Oficina v99"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeKit.style_label(title, true)
	head.add_child(title)
	var back := Button.new()
	back.text = "Voltar"
	back.pressed.connect(_go_back)
	ThemeKit.style_button(back, false)
	head.add_child(back)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(248, 0)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "OficinaAcoes"
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)
	for row in Catalog.ACOES:
		var btn := Button.new()
		btn.name = "Acao_%s" % str(row.get("id", ""))
		btn.text = str(row.get("nome", ""))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.icon = Icons.icon_for(str(row.get("icon", row.get("id", ""))))
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 32)
		btn.custom_minimum_size = Vector2(0, 40)
		ThemeKit.style_button(btn, false)
		var id := str(row.get("id", ""))
		btn.pressed.connect(func() -> void:
			_acao = id
			refresh()
		)
		_list.add_child(btn)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	_detail = RichTextLabel.new()
	_detail.name = "OficinaDetalhe"
	_detail.bbcode_enabled = true
	_detail.fit_content = false
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.scroll_active = true
	var detail_box := PanelContainer.new()
	detail_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeKit.style_panel(detail_box)
	detail_box.add_child(_detail)
	right.add_child(detail_box)
	_action = Button.new()
	_action.name = "OficinaExecutar"
	_action.text = "Executar"
	ThemeKit.style_button(_action, true)
	_action.pressed.connect(_executar)
	right.add_child(_action)
	_status = Label.new()
	_status.name = "OficinaStatus"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_status, false)
	root.add_child(_status)


func refresh() -> void:
	for child in _list.get_children():
		if child is Button:
			ThemeKit.style_button(child as Button, str(child.name) == "Acao_%s" % _acao)
	_detail.clear()
	_detail.append_text(_texto_da_acao())
	var api := _api_da_acao()
	var forge := get_node_or_null("/root/ForgeSys")
	var ready := api != "" and forge != null and forge.has_method(api)
	_action.disabled = not ready
	_action.text = "Executar" if ready else "Sem API — só leitura"
	if _status.text == "":
		_status.text = "Mapa v99. O Lobby continua visível atrás do painel."


func _texto_da_acao() -> String:
	var item := _item()
	var lines: PackedStringArray = []
	lines.append("[b]%s[/b]" % _nome_acao())
	lines.append("Item %d: %s +%d" % [_item_index, str(item.get("nome", "nenhum")), int(item.get("plus", item.get("forge", 0)))])
	match _acao:
		"aprimorar":
			lines.append(Catalog.forge_cost_line(int(item.get("plus", item.get("forge", 0)))))
			lines.append("Regra: Pedra +N só sobe +(N−1) → +N. +0 → +1 gasta 2 Pedra +1.")
			for p in 12:
				lines.append("• " + Catalog.forge_cost_line(p))
		"fusao":
			for lv in range(1, 12):
				lines.append("• " + Catalog.fusion_line(lv))
		"pd":
			lines.append("Campo pd 0–5. Falha perde a pedra e o item não sobe.")
			for i in 5:
				lines.append("• %d→%d  bônus +%d%%  chance %d%%  gasta Pedra +%d" % [i, i + 1, int(Catalog.PD_BONUS[i + 1] * 100.0), int(Catalog.PD_CHANCE[i] * 100.0), i + 1])
			lines.append("pd atual: %s" % str(item.get("pd", 0)))
		"socket":
			lines.append("1º socket: 1 Pérola do Dragão, 100%.")
			lines.append("2º socket: 1 Broca Estelar, 50%. A broca gasta mesmo se falhar.")
			lines.append("Máximo 2. Sockets atuais: %s" % str(item.get("sockets", 0)))
		"gemas":
			lines.append("4 tipos × 3 graus. Fusão: 3 iguais → 1 do grau seguinte. Venda: 80 / 260 / 800 ouro.")
			for g in Catalog.GEMAS:
				lines.append("• %s — %s — %d / %d / %d" % [g["nome"], g["efeito"], g["n"], g["r"], g["s"]])
			lines.append("Remover gema devolve ela ao inventário.")
		"bencao":
			lines.append("Máximo 4. Redução bênção + tartaruga limitada a 60%.")
			for n in range(1, 5):
				lines.append("• %d→%d  −%d%%  %d Selo + %d ouro" % [n - 1, n, Catalog.BENCAO[n], n, n * 200])
			lines.append("Bênção atual: %s" % str(item.get("bencao", 0)))
		"qualidade":
			lines.append("+5% vida e dano por nível. Máximo 5.")
			lines.append("Nível N+1: Jade 5×(N+1) e Fragmentos 20×(N+1).")
			lines.append("Qualidade atual: %s" % str(item.get("qualidade_nivel", item.get("qualidade", 0))))
		"grau":
			lines.append("Grau 0→1: 10 Fragmentos Menores, ×1.15")
			lines.append("Grau 1→2: 20 Fragmentos Médios, ×1.35")
			lines.append("Grau 2→3: 35 Fragmentos Maiores, ×1.60")
			lines.append("Unir 5 fragmentos → 1 do grau seguinte. Jade: 2 / 4 / 6.")
			lines.append("Depende de sistema: não há método de grau no ForgeSys.")
		"refino":
			lines.append("Máximo 20 por atributo. Custo do nível q+1: fragmentos 1+floor(q/4), ouro 100×(q+1).")
			for r in Catalog.REFINO:
				lines.append("• %s — %s +%d" % [r["nome"], r["attr"], r["ganho"]])
		"estrelas":
			lines.append("Só slots novos. Até 10 estrelas. Cada estrela +20% (exceto vel em algumas builds).")
			lines.append("Estrela e+1: fragmentos 3+e×3, ouro 300×(e+1).")
			lines.append("Depende de sistema: não há método de estrelas no ForgeSys.")
		"evolucao":
			lines.append("Só itens Divinos.")
			for e in Catalog.EVO:
				lines.append("• %s → %s  +%d  XP %d  Essência %d  ×%s" % [e["de"], e["para"], e["plus"], e["xp"], e["ess"], str(e["mult"])])
		"compose":
			lines.append("Depois do +12 só sobe com Pontos Espirituais.")
			for plus in range(12, 20):
				lines.append("• +%d → +%d  %s pontos" % [plus, plus + 1, str(Catalog.COMPOSE[plus])])
			lines.append("Pontos no save: %s" % str(_save().get("pontos_espirituais", 0)))
		"trocas":
			lines.append("5 Fragmentos Espirituais → 1 Pedra +1")
			lines.append("40 Fragmentos Espirituais → 1 Pérola")
			lines.append("Depende de sistema: troca ainda sem método público.")
		"quebra":
			lines.append("Quebrar item rende Pontos Espirituais pela tabela QUEBRA_PONTOS, ou 3 Fragmentos de Item.")
			lines.append("A Mochila continua sendo o lugar de vender. A quebra ainda não tem API.")
		_:
			lines.append("Operação do mapa.")
	return "\n".join(lines)


func _executar() -> void:
	var forge := get_node_or_null("/root/ForgeSys")
	var api := _api_da_acao()
	if forge == null or api == "" or not forge.has_method(api):
		_status.text = "Sem API. Save intacto."
		Motion.flash_label(_status, false)
		Vfx.clarao(self, false)
		return
	var result: Variant = null
	match _acao:
		"aprimorar":
			result = forge.call("forge", _item_index)
		"fusao":
			result = forge.call("fuse_stones", 1)
		"pd":
			result = forge.call("polish_pd", _item_index)
		"socket":
			result = forge.call("open_socket", _item_index)
		"gemas":
			result = forge.call("fuse_gems", "dragao", 0, 1)
		"bencao":
			result = forge.call("bless_item", _item_index)
		"qualidade":
			result = forge.call("upgrade_quality", _item_index)
		"refino":
			result = forge.call("forge_spiritual", _item_index, "atk")
		"evolucao":
			result = forge.call("evolve_rarity", _item_index)
		"compose":
			result = forge.call("compose_spiritual", _item_index)
	var ok := false
	var msg := "Sem retorno."
	if result is Dictionary:
		ok = bool((result as Dictionary).get("success", (result as Dictionary).get("ok", false)))
		msg = str((result as Dictionary).get("msg", msg))
	_status.text = msg
	Motion.pulse(_action, ok)
	Motion.flash_label(_status, ok)
	Vfx.clarao(self, ok)
	refresh()


func _api_da_acao() -> String:
	for row in Catalog.ACOES:
		if str(row.get("id", "")) == _acao:
			return str(row.get("api", ""))
	return ""


func _nome_acao() -> String:
	for row in Catalog.ACOES:
		if str(row.get("id", "")) == _acao:
			return str(row.get("nome", _acao))
	return _acao


func _item() -> Dictionary:
	var inv: Variant = _save().get("inv", [])
	if inv is Array and _item_index >= 0 and _item_index < (inv as Array).size() and (inv as Array)[_item_index] is Dictionary:
		return (inv as Array)[_item_index]
	return {}


func _save() -> Dictionary:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.get("save_data") is Dictionary:
		return sm.save_data
	return {}


func _go_back() -> void:
	closed.emit()
	var host := _overlay_host if _overlay_host != null else get_parent()
	if host != null:
		var altar := host.find_child("ForgeAltarPanel", true, false) as CanvasItem
		if altar != null:
			altar.visible = true
	queue_free()
