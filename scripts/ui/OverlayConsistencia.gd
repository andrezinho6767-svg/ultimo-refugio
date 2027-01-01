extends RefCounted
## Fecha, foco e clique fora iguais para os overlays do Lobby.
## O tema base continua em PainelTema / themes/painel_overlay.tres.

const PainelTema := preload("res://scripts/ui/PainelTema.gd")


static func aplicar(painel: Control, fechar: Callable) -> void:
	if painel == null:
		return
	painel.theme = PainelTema.shared_theme()
	_ligar_fundo(painel, fechar)
	_focar(painel)


static func _ligar_fundo(painel: Control, fechar: Callable) -> void:
	for filho in painel.get_children():
		if not (filho is ColorRect):
			continue
		var fundo := filho as ColorRect
		fundo.mouse_filter = Control.MOUSE_FILTER_STOP
		if fundo.has_meta("overlay_fecha_fora"):
			continue
		fundo.gui_input.connect(_on_fundo.bind(fechar))
		fundo.set_meta("overlay_fecha_fora", true)
		break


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
	for nome in ["CloseBtn", "CloseButton", "HeroClose", "ModosJogoFechar", "OficinaVoltar"]:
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
