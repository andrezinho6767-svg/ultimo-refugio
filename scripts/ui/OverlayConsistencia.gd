extends RefCounted
## Fecha, foco e clique fora iguais para os overlays do Lobby.
## O tema base continua em PainelTema / themes/painel_overlay.tres.

const PainelTema := preload("res://scripts/ui/PainelTema.gd")


static func aplicar(painel: Control, fechar: Callable) -> void:
	if painel == null:
		return
	painel.theme = PainelTema.shared_theme()
	_aplicar_alpha(painel)
	_normalizar_fechar(painel, fechar)
	_ligar_fundo(painel, fechar)
	PainelTema.encaixar(painel)
	PainelTema.entrar(painel)
	_focar(painel)


static func _aplicar_alpha(painel: Control) -> void:
	if painel is Panel or painel is PanelContainer:
		PainelTema.apply_panel(painel)
	for filho in painel.get_children():
		if not (filho is Panel or filho is PanelContainer):
			continue
		var nome := str(filho.name)
		if nome.ends_with("Shell") or nome in ["TabPanel", "Panel", "Shell"]:
			PainelTema.apply_panel(filho as Control)


static func _normalizar_fechar(painel: Control, fechar: Callable) -> void:
	var btn := _botao_fechar(painel)
	if btn == null:
		return
	if btn.name in ["", "TabBack", "PanelBack", "BackBtn", "Back"]:
		btn.name = "CloseBtn"
	if btn.text.strip_edges() in ["Voltar", ""]:
		btn.text = "Fechar"
	if fechar.is_valid() and not btn.has_meta("overlay_fechar_ligado"):
		for conn in btn.pressed.get_connections():
			var cb: Callable = conn.get("callable", Callable())
			if cb.is_valid():
				btn.pressed.disconnect(cb)
		btn.pressed.connect(fechar)
		btn.set_meta("overlay_fechar_ligado", true)


static func _ligar_fundo(painel: Control, fechar: Callable) -> void:
	var fundo := _fundo(painel)
	if fundo == null:
		fundo = ColorRect.new()
		fundo.name = "OverlayDim"
		fundo.color = PainelTema.SCENE_DIM
		fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
		painel.add_child(fundo)
		painel.move_child(fundo, 0)
	fundo.mouse_filter = Control.MOUSE_FILTER_STOP
	if fundo.has_meta("overlay_fecha_fora"):
		return
	fundo.gui_input.connect(_on_fundo.bind(fechar))
	fundo.set_meta("overlay_fecha_fora", true)


static func _fundo(painel: Control) -> ColorRect:
	for filho in painel.get_children():
		if filho is ColorRect:
			return filho as ColorRect
	return painel.find_child("Dim", true, false) as ColorRect


static func _on_fundo(event: InputEvent, fechar: Callable) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if fechar.is_valid():
			fechar.call()


static func _focar(painel: Control) -> void:
	var alvo := _botao_fechar(painel)
	if alvo == null:
		alvo = _primeiro_botao(painel)
	if alvo != null:
		alvo.grab_focus()


static func _botao_fechar(painel: Control) -> Button:
	for nome in ["CloseBtn", "CloseButton", "HeroClose", "ModosJogoFechar", "OficinaVoltar", "TabBack", "PanelBack", "BackBtn"]:
		var btn := painel.find_child(nome, true, false) as Button
		if btn != null:
			return btn
	for btn in painel.find_children("*", "Button", true, false):
		var texto := (btn as Button).text.strip_edges()
		if texto == "Fechar" or texto == "Voltar":
			return btn as Button
	return null


static func _primeiro_botao(painel: Control) -> Button:
	for btn in painel.find_children("*", "Button", true, false):
		if (btn as Button).visible and not (btn as Button).disabled:
			return btn as Button
	return null
