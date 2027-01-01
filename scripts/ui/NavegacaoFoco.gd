extends RefCounted
## Setas, D-pad, confirmar e voltar para os medalhões e os itens do painel aberto.

const ESQUERDA: PackedStringArray = [
	"jogar", "heroi", "habilidades", "trajes", "set", "mochila", "ferreiro", "forja_espiritual",
]
const DIREITA: PackedStringArray = [
	"loja", "moedas", "loteria", "diario", "missoes", "cronicas", "ranking", "contas",
]


static func tratar(router: Node, event: InputEvent) -> bool:
	if router == null or event == null or event.is_echo():
		return false
	if event.is_action_pressed("ui_cancel"):
		if str(router.call("painel_aberto")) != "":
			router.call("close_panel")
			return true
		return false
	var passo := _passo(event)
	var confirma := event.is_action_pressed("ui_accept")
	if passo == Vector2i.ZERO and not confirma:
		return false
	if str(router.call("painel_aberto")) == "":
		return _medalhas(router, passo, confirma)
	return _painel(router, passo, confirma)


static func focar_primeira_medalha(lobby: Node) -> void:
	var btn := _medalha(lobby, ESQUERDA[0])
	if btn != null:
		btn.grab_focus()


static func _passo(event: InputEvent) -> Vector2i:
	if event.is_action_pressed("ui_down"):
		return Vector2i(0, 1)
	if event.is_action_pressed("ui_up"):
		return Vector2i(0, -1)
	if event.is_action_pressed("ui_right"):
		return Vector2i(1, 0)
	if event.is_action_pressed("ui_left"):
		return Vector2i(-1, 0)
	return Vector2i.ZERO


static func _medalhas(router: Node, passo: Vector2i, confirma: bool) -> bool:
	var lobby := router.get_parent()
	if lobby == null:
		return false
	var atual := _foco_medalha(lobby)
	if atual == "":
		focar_primeira_medalha(lobby)
		atual = ESQUERDA[0]
	if confirma:
		var btn := _medalha(lobby, atual)
		if btn != null:
			btn.pressed.emit()
			return true
		return false
	var prox := _vizinha(atual, passo)
	var alvo := _medalha(lobby, prox)
	if alvo != null:
		alvo.grab_focus()
		return true
	return false


static func _painel(router: Node, passo: Vector2i, confirma: bool) -> bool:
	var raiz := _raiz_painel(router)
	if raiz == null:
		return false
	var itens := _focaveis(raiz)
	if itens.is_empty():
		return false
	var foco := raiz.get_viewport().gui_get_focus_owner() if raiz.get_viewport() != null else null
	var idx := itens.find(foco)
	if idx < 0:
		idx = 0
	if confirma:
		var atual := itens[idx]
		if atual is BaseButton:
			(atual as BaseButton).pressed.emit()
			return true
		return false
	var delta := 1 if passo.y > 0 or passo.x > 0 else -1
	var prox := itens[(idx + delta + itens.size()) % itens.size()]
	prox.grab_focus()
	return true


static func _raiz_painel(router: Node) -> Control:
	var aberto := str(router.call("painel_aberto"))
	var lobby := router.get_parent()
	if lobby == null:
		return null
	if aberto in ["moedas", "cronicas", "contas"]:
		return lobby.find_child("TabPanelHost", true, false) as Control
	var host := router.find_child("LobbyPainelHost", true, false)
	if host == null:
		return null
	for nome in ["OficinaPanel", "ModosJogoPanel", "HeroPanel", "LojaMercadoPanel", "MochilaPanel", "HabilidadesPanelNovo", "ForjaPanel", "TrajesPanel", "LotteryPanel", "RankingPanel", "MissionsPanel", "DailyPanel"]:
		var painel := host.find_child(nome, true, false) as Control
		if painel != null and painel.visible:
			return painel
	return host as Control


static func _focaveis(raiz: Node) -> Array[Control]:
	var out: Array[Control] = []
	for node in raiz.find_children("*", "Control", true, false):
		var ctrl := node as Control
		if ctrl == null or not ctrl.visible or ctrl.focus_mode == Control.FOCUS_NONE:
			continue
		if ctrl is BaseButton and (ctrl as BaseButton).disabled:
			continue
		if ctrl is BaseButton or ctrl.focus_mode == Control.FOCUS_ALL:
			out.append(ctrl)
	return out


static func _foco_medalha(lobby: Node) -> String:
	var foco := lobby.get_viewport().gui_get_focus_owner() if lobby.get_viewport() != null else null
	if foco == null:
		return ""
	var nome := str(foco.name)
	if nome.begins_with("Tab_"):
		return nome.substr(4)
	return ""


static func _medalha(lobby: Node, tab_id: String) -> Button:
	return lobby.find_child("Tab_" + tab_id, true, false) as Button


static func _vizinha(atual: String, passo: Vector2i) -> String:
	var coluna := ESQUERDA if atual in ESQUERDA else DIREITA
	var idx := coluna.find(atual)
	if idx < 0:
		return ESQUERDA[0]
	if passo.x != 0:
		var outra := DIREITA if coluna == ESQUERDA else ESQUERDA
		return outra[mini(idx, outra.size() - 1)]
	if passo.y != 0:
		return coluna[(idx + passo.y + coluna.size()) % coluna.size()]
	return atual
