extends Control
## Preview isolado do painel de Habilidades. Não abre o Lobby.


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var panel := get_node_or_null("HabilidadesPanel")
	if panel != null and panel.has_method("set_skill_points"):
		panel.set_skill_points(3)
	if panel != null and panel.has_signal("close_requested"):
		panel.close_requested.connect(_on_closed)


func _on_closed() -> void:
	var hint := get_node_or_null("LobbyHint") as Label
	if hint != null:
		hint.visible = true
		hint.text = "Painel fechado. Reabra a cena de preview para testar de novo."
