extends Control
## Cena de teste independente do painel de Consumíveis.

const Factory := preload("res://ui/consumables/consumables_factory.gd")


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.05, 0.09, 1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var panel := Factory.instantiate_panel()
	if panel != null:
		panel.name = "ConsumablesPanel"
		add_child(panel)
