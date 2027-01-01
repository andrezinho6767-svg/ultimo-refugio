extends Node
## Overlay dos painéis sobre o Lobby Altar existente.
## Não cria lobby novo e não troca o visual dos botões AR / HUD.
## Nesta branch: HERÓI abre o painel Herói; a Oficina abre pelos botões
## AbrirOficina / OficinaBtn já presentes na Forja e na Mochila.
## LOJA, FORJA, ITENS, JOGAR e Habilidades permanecem no fluxo original
## até a unificação com as factories das outras branches.

const OficinaScene := preload("res://scenes/ui/Oficina.tscn")
const HeroiScene := preload("res://scenes/ui/Heroi.tscn")

const LAYER := 22
const BOTOES_HEROI: PackedStringArray = ["NavTab_heroi", "Tab_heroi"]
const BOTOES_OFICINA: PackedStringArray = ["AbrirOficina", "OficinaBtn"]

## Mapa para a unificação. `ativo` só liga o que já existe nesta branch.
## As factories abaixo ainda não estão neste checkout.
const ROTAS_UNIFICACAO := {
	"jogar": {
		"botoes": ["NavTab_jogar", "Tab_jogar", "NavLutar", "NavAbrirModos"],
		"painel": "Modos",
		"factory": "res://scripts/ui/modos/modos_jogo_factory.gd",
		"pr": 59,
		"ativo": false,
	},
	"heroi": {
		"botoes": ["NavTab_heroi", "Tab_heroi"],
		"painel": "Heroi",
		"factory": "res://scripts/ui/HeroPanelFactory.gd",
		"pr": 64,
		"ativo": true,
	},
	"mochila": {
		"botoes": ["NavTab_itens", "Tab_mochila"],
		"painel": "Mochila",
		"factory": "res://scripts/ui/mochila/mochila_factory.gd",
		"pr": 58,
		"ativo": false,
	},
	"loja": {
		"botoes": ["NavTab_loja", "Tab_loja"],
		"painel": "Loja",
		"factory": "res://scripts/ui/loja/loja_factory.gd",
		"pr": 60,
		"ativo": false,
	},
	"forja": {
		"botoes": ["NavTab_forja", "Tab_ferreiro", "NavForjar"],
		"painel": "Forja",
		"factory": "res://scripts/ui/forja/forja_factory.gd",
		"pr": 62,
		"ativo": false,
	},
	"habilidades": {
		"botoes": ["Tab_habilidades"],
		"painel": "Habilidades",
		"factory": "res://scripts/ui/habilidades/habilidades_factory.gd",
		"pr": 61,
		"ativo": false,
	},
	"oficina": {
		"botoes": ["AbrirOficina", "OficinaBtn"],
		"painel": "Oficina",
		"factory": "res://scenes/ui/Oficina.tscn",
		"pr": 57,
		"ativo": true,
		"nota": "Na unificação, a aba Oficina da Loja (#60) deve emitir open_workshop_requested e chamar open_oficina.",
	},
}

var _layer: CanvasLayer
var _host: Control
var _oficina: Control = null
var _heroi: Control = null
var _aberto: String = ""


func _ready() -> void:
	name = "LobbyPainelRouter"
	call_deferred("_boot")


func _boot() -> void:
	_ensure_layer()
	_rewire_buttons()


func _process(_delta: float) -> void:
	_rewire_buttons()
	_substituir_oficina_antiga()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if _aberto != "":
			close_panel(_aberto)
			if get_viewport() != null:
				get_viewport().set_input_as_handled()


func rotas_unificacao() -> Dictionary:
	return ROTAS_UNIFICACAO.duplicate(true)


func open_oficina(aba: String = "pedras") -> Control:
	_fechar_overlays_alheios()
	_fechar_heroi()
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
	_fechar_overlays_alheios()
	_fechar_oficina()
	_ensure_layer()
	if _heroi != null and is_instance_valid(_heroi):
		_aberto = "heroi"
		_marcar_nav("heroi")
		return _heroi
	_heroi = HeroiScene.instantiate() as Control
	_heroi.name = "HeroiPanel"
	_host.add_child(_heroi)
	if _heroi.has_method("setup_as_overlay"):
		_heroi.call("setup_as_overlay", self)
	if _heroi.has_signal("closed") and not _heroi.is_connected("closed", _on_heroi_closed):
		_heroi.connect("closed", _on_heroi_closed)
	_aberto = "heroi"
	_marcar_nav("heroi")
	return _heroi


func close_panel(panel_id: String = "") -> void:
	if panel_id == "" or panel_id == "oficina":
		_fechar_oficina()
	if panel_id == "" or panel_id == "heroi":
		_fechar_heroi()
	if _oficina == null and _heroi == null:
		_aberto = ""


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
	for nome in BOTOES_HEROI:
		_ligar(lobby.find_child(nome, true, false) as Button, "heroi")
	for nome in BOTOES_OFICINA:
		_ligar_oficina_existente(lobby, nome)


func _ligar_oficina_existente(lobby: Node, nome: String) -> void:
	for node in lobby.find_children(nome, "Button", true, false):
		_ligar(node as Button, "oficina")


func _ligar(btn: Button, destino: String) -> void:
	if btn == null:
		return
	if btn.has_meta("painel_router_wired"):
		return
	for conn in btn.pressed.get_connections():
		var cb: Callable = conn.get("callable", Callable())
		if cb.is_valid():
			btn.pressed.disconnect(cb)
	if destino == "oficina":
		btn.pressed.connect(_on_oficina_pressed)
	else:
		btn.pressed.connect(_on_heroi_pressed)
	btn.set_meta("painel_router_wired", true)


func _substituir_oficina_antiga() -> void:
	var lobby := get_parent()
	if lobby == null:
		return
	for node in lobby.find_children("OficinaPanel", "Control", true, false):
		if node == _oficina:
			continue
		if _host != null and _host.is_ancestor_of(node):
			continue
		var script: Variant = node.get_script()
		var path := str(script.resource_path) if script != null else ""
		if path.ends_with("oficina_panel.gd"):
			node.queue_free()
			open_oficina("pedras")
			return


func _on_oficina_closed() -> void:
	close_panel("oficina")


func _on_heroi_closed() -> void:
	close_panel("heroi")


func _on_oficina_pressed() -> void:
	if _aberto == "oficina":
		close_panel("oficina")
		return
	open_oficina("pedras")


func _on_heroi_pressed() -> void:
	if _aberto == "heroi":
		close_panel("heroi")
		return
	open_heroi()


func _fechar_oficina() -> void:
	if _oficina != null and is_instance_valid(_oficina):
		_oficina.queue_free()
	_oficina = null
	if _aberto == "oficina":
		_aberto = ""


func _fechar_heroi() -> void:
	if _heroi != null and is_instance_valid(_heroi):
		_heroi.queue_free()
	_heroi = null
	if _aberto == "heroi":
		_aberto = ""


func _fechar_overlays_alheios() -> void:
	var lobby := get_parent()
	if lobby == null:
		return
	var tabs := lobby.get_node_or_null("LobbyTabs")
	if tabs != null and tabs.has_method("close_tab"):
		tabs.call("close_tab")
	var leftover := lobby.find_child("CharacterEquipment", true, false)
	if leftover != null and (_heroi == null or not _heroi.is_ancestor_of(leftover)):
		leftover.queue_free()


func _marcar_nav(tab_id: String) -> void:
	var lobby := get_parent()
	if lobby == null:
		return
	var top := lobby.find_child("NavTopBar", true, false)
	if top != null and top.has_method("marcar"):
		top.call("marcar", tab_id)
