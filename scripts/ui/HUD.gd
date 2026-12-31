extends Control

@onready var health_bar = $HealthBar
@onready var xp_bar = $XPBar
@onready var level_label = $LevelLabel
@onready var gold_label = $GoldLabel

func _process(_delta: float) -> void:
	update_hud()

func update_hud() -> void:
	if not has_node("/root/SaveManager"):
		return
	var save = get_node("/root/SaveManager").save_data
	level_label.text = "Nv. %d" % save.get("nivel", 1)
	gold_label.text = "Ouro: %d" % save.get("ouro", 0)
	if has_node("/root/Progression"):
		var prog = get_node("/root/Progression")
		var to_next = prog.get_xp_to_next()
		xp_bar.max_value = 100
		xp_bar.value = 100 - (to_next % 100)
