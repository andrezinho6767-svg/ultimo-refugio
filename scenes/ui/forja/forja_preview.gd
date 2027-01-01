extends Control
## Prévia isolada do Painel Forja. Não liga o Lobby e não chama sistemas.


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var panel := get_node_or_null("ForjaPanel")
	if panel != null and panel.has_method("open"):
		panel.call("open", "aprimorar")
