extends Node
## Telas de sistema: título, carregamento, opções e confirmações.
## Só UI. Não edita scripts/systems, data nem tests.

const Prefs := preload("res://ui/telas/visual_prefs.gd")
const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Confirm := preload("res://ui/telas/confirm_dialog.gd")
const LoadingScript := preload("res://ui/telas/loading_overlay.gd")

var _accum: float = 0.0
var _last_scene: Node = null
var _loading: CanvasLayer
var _loading_tween: Tween
var _busy_confirm: bool = false


func _ready() -> void:
	name = "TelasBoot"
	process_mode = Node.PROCESS_MODE_ALWAYS
	Prefs.ensure_loaded()
	Prefs.apply_font_scale()
	TranslationServer.set_locale("en" if Prefs.language == "en" else "pt_BR")
	_ensure_loading()
	var tree := get_tree()
	if tree != null:
		tree.auto_accept_quit = false
	set_process(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_ask_quit()


func _process(delta: float) -> void:
	_accum += delta
	if _accum < 0.12:
		return
	_accum = 0.0
	_tick()


func _tick() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var scene := tree.current_scene
	if scene != _last_scene:
		_last_scene = scene
		_flash_loading(scene)
	_polish_title(tree.root)
	_polish_settings(tree.root)
	_polish_pause(tree.root)
	_wrap_exit(tree.root)
	_wrap_sell(tree.root)
	_wrap_premium(tree.root)


func show_loading_preview(dest: String = "Santuário") -> void:
	_ensure_loading()
	if _loading != null and _loading.has_method("show_loading"):
		_loading.call("show_loading", dest, 68.0)


func hide_loading_preview() -> void:
	if _loading_tween != null and is_instance_valid(_loading_tween):
		_loading_tween.kill()
	_loading_tween = null
	if _loading != null and _loading.has_method("hide_loading"):
		_loading.call("hide_loading")


func _ensure_loading() -> void:
	if _loading != null and is_instance_valid(_loading):
		return
	_loading = LoadingScript.new()
	add_child(_loading)


func _flash_loading(scene: Node) -> void:
	if scene == null:
		return
	_ensure_loading()
	var dest := str(scene.name)
	if scene.scene_file_path.ends_with("Lobby.tscn"):
		dest = Prefs.t("Santuário", "Sanctuary")
	elif scene.scene_file_path.ends_with("Combat.tscn"):
		dest = Prefs.t("Campo de Batalha", "Battlefield")
	elif scene.scene_file_path.ends_with("MainMenu.tscn"):
		dest = Prefs.t("Menu", "Menu")
	elif scene.scene_file_path.ends_with("Settings.tscn"):
		dest = Prefs.t("Configurações", "Settings")
	if _loading != null and _loading.has_method("show_loading"):
		_loading.call("show_loading", dest, 36.0)
	if _loading_tween != null and is_instance_valid(_loading_tween):
		_loading_tween.kill()
	_loading_tween = create_tween()
	_loading_tween.tween_method(func(v: float) -> void:
		if _loading != null and _loading.has_method("show_loading"):
			_loading.call("show_loading", dest, v)
	, 36.0, 100.0, 0.28)
	_loading_tween.tween_callback(func() -> void:
		if _loading != null and _loading.has_method("hide_loading"):
			_loading.call("hide_loading")
	)


func _polish_title(root: Node) -> void:
	var sair := root.find_child("BtnSair", true, false) as Button
	if sair != null:
		sair.text = Prefs.t("SAIR", "QUIT")
	var jogar := root.find_child("BtnJogar", true, false) as Button
	if jogar != null and Prefs.language == "en":
		if jogar.text.contains("CONTINUAR"):
			jogar.text = "▶  CONTINUE"
		elif jogar.text.contains("JOGAR"):
			jogar.text = "▶  PLAY"
	var novo := root.find_child("BtnNovoJogo", true, false) as Button
	if novo != null:
		novo.text = Prefs.t("✦  NOVO JOGO", "✦  NEW GAME")
	var opts := root.find_child("BtnOpcoes", true, false) as Button
	if opts != null:
		opts.text = Prefs.t("OPÇÕES", "OPTIONS")
	var cred := root.find_child("BtnCreditos", true, false) as Button
	if cred != null:
		cred.text = Prefs.t("CRÉDITOS", "CREDITS")
	_ensure_options_extras(root)


func _ensure_options_extras(root: Node) -> void:
	var modal := root.find_child("OptionsModal", true, false) as PanelContainer
	if modal == null:
		return
	if modal.find_child("TelasIdioma", true, false) != null:
		return
	var box: VBoxContainer = null
	for child in modal.get_children():
		if child is VBoxContainer:
			box = child as VBoxContainer
			break
	if box == null:
		return
	modal.offset_top = -250.0
	modal.offset_bottom = 250.0
	var extras := _make_access_rows()
	var close := box.get_child(box.get_child_count() - 1)
	box.add_child(extras)
	if close != null:
		box.move_child(extras, close.get_index())


func _polish_settings(root: Node) -> void:
	var tree := get_tree()
	var settings := tree.current_scene if tree != null else null
	if settings == null or str(settings.scene_file_path) != "res://scenes/ui/Settings.tscn":
		return
	var panel := settings.find_child("Panel", true, false) as PanelContainer
	if panel == null:
		return
	if panel.find_child("TelasIdioma", true, false) != null:
		return
	var box := panel.get_child(0) as VBoxContainer
	if box == null:
		return
	panel.custom_minimum_size = Vector2(620, 640)
	var extras := _make_access_rows()
	box.add_child(extras)
	box.move_child(extras, 1)
	if panel.find_child("TelasSettingsScroll", true, false) == null and box.get_child_count() > 2:
		var foot := box.get_child(box.get_child_count() - 1)
		var scroll := ScrollContainer.new()
		scroll.name = "TelasSettingsScroll"
		scroll.custom_minimum_size = Vector2(580, 500)
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var body := VBoxContainer.new()
		body.name = "TelasSettingsBody"
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_theme_constant_override("separation", 12)
		var moving: Array[Node] = []
		for child in box.get_children():
			if child != foot:
				moving.append(child)
		for child in moving:
			box.remove_child(child)
			body.add_child(child)
		scroll.add_child(body)
		box.add_child(scroll)
		box.move_child(scroll, 0)
		if foot != null:
			box.move_child(foot, box.get_child_count() - 1)


func _make_access_rows() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "TelasAcesso"
	box.add_theme_constant_override("separation", 8)

	var lang_row := HBoxContainer.new()
	lang_row.add_theme_constant_override("separation", 12)
	box.add_child(lang_row)
	var lang_lbl := Label.new()
	lang_lbl.text = Prefs.t("Idioma", "Language")
	lang_lbl.custom_minimum_size = Vector2(180, 0)
	ThemeKit.style_label(lang_lbl, false)
	lang_row.add_child(lang_lbl)
	var lang := OptionButton.new()
	lang.name = "TelasIdioma"
	lang.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lang.add_item("Português")
	lang.add_item("English")
	lang.select(1 if Prefs.language == "en" else 0)
	lang.item_selected.connect(func(idx: int) -> void:
		Prefs.set_language("en" if idx == 1 else "pt")
	)
	lang_row.add_child(lang)

	var font_row := HBoxContainer.new()
	font_row.add_theme_constant_override("separation", 12)
	box.add_child(font_row)
	var font_lbl := Label.new()
	font_lbl.name = "TelasFonteLabel"
	font_lbl.text = Prefs.t("Escala da fonte: %d%%", "Font scale: %d%%") % int(round(Prefs.font_scale * 100.0))
	font_lbl.custom_minimum_size = Vector2(180, 0)
	ThemeKit.style_label(font_lbl, false)
	font_row.add_child(font_lbl)
	var slider := HSlider.new()
	slider.name = "TelasFonte"
	slider.min_value = Prefs.SCALE_MIN
	slider.max_value = Prefs.SCALE_MAX
	slider.step = 0.05
	slider.value = Prefs.font_scale
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float) -> void:
		Prefs.set_font_scale(v)
		font_lbl.text = Prefs.t("Escala da fonte: %d%%", "Font scale: %d%%") % int(round(Prefs.font_scale * 100.0))
	)
	font_row.add_child(slider)
	return box


func _polish_pause(root: Node) -> void:
	var pause := root.find_child("PauseMenu", true, false) as Control
	if pause == null:
		return
	var panel := pause.get_node_or_null("Panel") as Panel
	if panel != null:
		ThemeKit.style_panel(panel)
	var resume := pause.get_node_or_null("Resume") as Button
	if resume != null:
		resume.text = Prefs.t("Continuar", "Resume")
		ThemeKit.style_button(resume, true)
	var quit := pause.get_node_or_null("Quit") as Button
	if quit != null:
		quit.text = Prefs.t("Sair", "Quit")
		ThemeKit.style_button(quit, false)


func _wrap_exit(root: Node) -> void:
	_rewire_button(root.find_child("BtnSair", true, false) as Button, "exit", func() -> void:
		_ask_quit()
	)
	var pause := root.find_child("PauseMenu", true, false)
	if pause != null:
		_rewire_button(pause.get_node_or_null("Quit") as Button, "exit_pause", func() -> void:
			_ask_quit()
		)


func _wrap_sell(root: Node) -> void:
	var sell := root.find_child("SellBtn", true, false) as Button
	if sell == null:
		return
	_rewire_button(sell, "sell", func() -> void:
		_confirm_then(
			Prefs.t("Vender item", "Sell item"),
			Prefs.t("Vender o item selecionado? O ouro entra na hora.", "Sell the selected item? Gold is granted immediately."),
			func() -> void:
				var bag := sell.get_parent()
				while bag != null and not bag.has_method("_on_sell") and not bag.has_method("sell_item"):
					bag = bag.get_parent()
				if bag != null and bag.has_method("_on_sell"):
					bag.call("_on_sell")
				elif bag != null and bag.has_method("sell_item"):
					bag.call("sell_item", 0)
		)
	)


func _wrap_premium(root: Node) -> void:
	var spin := root.find_child("LotterySpin", true, false) as Button
	if spin != null:
		_wrap_hold(spin, "premium_spin", func() -> void:
			_confirm_then(
				Prefs.t("Gastar cristais", "Spend crystals"),
				Prefs.t("Girar esta caixa e gastar cristais?", "Spin this box and spend crystals?"),
				func() -> void:
					var lottery := _owner_with(spin, "spin_once")
					if lottery != null:
						lottery.call("spin_once", true)
			)
		)
	var spin10 := root.find_child("LotterySpin10", true, false) as Button
	_rewire_button(spin10, "premium_spin10", func() -> void:
		_confirm_then(
			Prefs.t("Gastar cristais", "Spend crystals"),
			Prefs.t("Girar 10 vezes e gastar cristais?", "Spin 10 times and spend crystals?"),
			func() -> void:
				var lottery := _owner_with(spin10, "spin_batch")
				if lottery != null:
					lottery.call("spin_batch", 10, true)
		)
	)
	var qty := root.find_child("LotteryQuantity", true, false)
	if qty != null and qty.has_signal("confirmed") and not qty.has_meta("telas_qty"):
		qty.set_meta("telas_qty", true)
		for conn in qty.confirmed.get_connections():
			qty.confirmed.disconnect(conn.callable)
		qty.confirmed.connect(func(amount: int) -> void:
			_confirm_then(
				Prefs.t("Gastar cristais", "Spend crystals"),
				Prefs.t("Girar %d vezes e gastar cristais?", "Spin %d times and spend crystals?") % amount,
				func() -> void:
					var lottery := _owner_with(qty, "spin_batch")
					if lottery != null:
						lottery.call("spin_batch", amount, true)
			)
		)
	var buy := root.find_child("BuyTraje", true, false) as Button
	if buy != null:
		_wrap_hold(buy, "premium_traje", func() -> void:
			_confirm_then(
				Prefs.t("Gastar cristais", "Spend crystals"),
				Prefs.t("Comprar este traje com cristais?", "Buy this outfit with crystals?"),
				func() -> void:
					var panel := _owner_with(buy, "buy_selected")
					if panel != null:
						panel.call("buy_selected")
			)
		)


func _wrap_hold(btn: Button, key: String, cb: Callable) -> void:
	if btn == null or btn.has_meta("telas_" + key):
		return
	var hold: Node = null
	for child in btn.get_children():
		if child.has_signal("unit_requested"):
			hold = child
			break
	if hold == null:
		return
	btn.set_meta("telas_" + key, true)
	for conn in hold.unit_requested.get_connections():
		hold.unit_requested.disconnect(conn.callable)
	hold.unit_requested.connect(cb)


func _rewire_button(btn: Button, key: String, cb: Callable) -> void:
	if btn == null or btn.has_meta("telas_" + key):
		return
	btn.set_meta("telas_" + key, true)
	for conn in btn.pressed.get_connections():
		btn.pressed.disconnect(conn.callable)
	btn.pressed.connect(cb)


func _owner_with(node: Node, method: String) -> Node:
	var cur := node
	while cur != null:
		if cur.has_method(method):
			return cur
		cur = cur.get_parent()
	return null


func _confirm_then(title: String, body: String, on_ok: Callable) -> void:
	if _busy_confirm:
		return
	_busy_confirm = true
	var ok: bool = await Confirm.ask(get_tree(), title, body)
	_busy_confirm = false
	if ok and on_ok.is_valid():
		on_ok.call()


func _ask_quit() -> void:
	_confirm_then(
		Prefs.t("Sair do jogo", "Quit game"),
		Prefs.t("Fechar Último Refúgio agora?", "Close Last Refuge now?"),
		func() -> void:
			get_tree().quit()
	)
