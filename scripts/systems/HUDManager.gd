extends Control
# HUDManager — mantém o nó HUD e SkillBar ativos, ocultando os rótulos/barras legados
# duplicados no canto superior esquerdo (substituídos pelo painel unificado do CombatDirector).

const LEGACY_NODES := ["HealthBar", "XPBar", "Level", "Gold", "XP", "Wave"]


func _ready() -> void:
	for n in LEGACY_NODES:
		if has_node(n):
			get_node(n).visible = false


func _process(_delta: float) -> void:
	if not has_node("/root/SaveManager"):
		return
	var s = get_node("/root/SaveManager").save_data
	if has_node("Level"):
		$Level.text = "Nível " + str(s.get("nivel", 1))
	if has_node("Gold"):
		$Gold.text = "Ouro: " + str(s.get("ouro", 0))
	if has_node("XP"):
		$XP.text = "XP: " + str(s.get("xp", 0))
	var waves = get_tree().get_nodes_in_group("wave_manager")
	if not waves.is_empty() and has_node("Wave"):
		$Wave.text = "Onda: " + str(waves[0].wave)
