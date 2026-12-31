extends Node
# Consumables (autoload) — poções de vida e de mana.
#   Enter: poção de vida (se não houver, usa a de mana) — comportamento anterior
#   Q: poção de vida      E: poção de mana
# Cada tipo tem recarga própria (POTION_COOLDOWN). Poções vêm dos itens iniciais,
# da loja, do loot de inimigos e das recompensas de onda.

signal potion_used(kind: String, amount: float)
signal potion_failed(kind: String, reason: String)
signal potions_changed

const POTION_COOLDOWN := 3.0

var cd_vida: float = 0.0
var cd_mana: float = 0.0


func _process(delta: float) -> void:
	if cd_vida > 0.0:
		cd_vida = maxf(0.0, cd_vida - delta)
	if cd_mana > 0.0:
		cd_mana = maxf(0.0, cd_mana - delta)


func _unhandled_input(event: InputEvent) -> void:
	if not _in_combat():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Q:
			use_health_potion()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_E:
			use_mana_potion_keyed()
			get_viewport().set_input_as_handled()


func _in_combat() -> bool:
	return not get_tree().get_nodes_in_group("player").is_empty()


func _player() -> Node:
	var players := get_tree().get_nodes_in_group("player")
	return players[0] if not players.is_empty() else null


func _inv() -> Array:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return []
	var inv = save.save_data.get("inv", [])
	return inv if inv is Array else []


func count_health_potions() -> int:
	var n := 0
	for it in _inv():
		if it is Dictionary and it.get("efeito") == "cura":
			n += 1
	return n


func count_mana_potions() -> int:
	var n := 0
	for it in _inv():
		if it is Dictionary and it.get("efeito") == "energia":
			n += 1
	return n


## Compatibilidade: Enter usa a poção de vida. Retorna false se não usou.
func use_potion() -> bool:
	return use_health_potion()


func use_health_potion() -> bool:
	var p := _player()
	if p == null or ("is_dead" in p and p.is_dead):
		return false
	if cd_vida > 0.0:
		potion_failed.emit("vida", "recarga")
		return false
	if "health" in p and "max_health" in p and p.health >= p.max_health:
		potion_failed.emit("vida", "vida_cheia")
		return false
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return false
	var inv := _inv()
	for i in inv.size():
		if inv[i] is Dictionary and inv[i].get("efeito") == "cura":
			var valor := float(inv[i].get("valor", 50))
			inv.remove_at(i)
			if "health" in p and "max_health" in p:
				var gained := minf(p.max_health - p.health, valor)
				p.health = minf(p.max_health, p.health + valor)
				var fb := get_node_or_null("/root/FeedbackService")
				if fb and fb.has_method("show_heal") and p is Node3D and gained >= 1.0:
					fb.show_heal(p as Node3D, gained)
			cd_vida = POTION_COOLDOWN
			save.store()
			if has_node("/root/Audio"): get_node("/root/Audio").play_sfx("potion")
			potion_used.emit("vida", valor)
			potions_changed.emit()
			return true
	potion_failed.emit("vida", "sem_pocao")
	return false


## Enter quando não há poção de vida: usa poção de mana, se houver (comportamento anterior).
func use_mana_potion() -> bool:
	return _use_mana(false)


func use_mana_potion_keyed() -> bool:
	return _use_mana(true)


func _use_mana(report_fail: bool) -> bool:
	var p := _player()
	if p == null or ("is_dead" in p and p.is_dead):
		return false
	var sys := get_node_or_null("/root/SkillSystem")
	if sys == null:
		return false
	if cd_mana > 0.0:
		if report_fail:
			potion_failed.emit("mana", "recarga")
		return false
	if sys.mana >= sys.max_mana:
		if report_fail:
			potion_failed.emit("mana", "mana_cheia")
		return false
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return false
	var inv := _inv()
	for i in inv.size():
		if inv[i] is Dictionary and inv[i].get("efeito") == "energia":
			var valor := float(inv[i].get("valor", 30))
			inv.remove_at(i)
			sys.restore_mana(valor)
			var combat_script := load("res://scripts/systems/CombatSys.gd")
			if combat_script != null and p != null:
				var combat = combat_script.atual(p)
				if combat != null and combat.has_method("restaurar_mana"):
					combat.restaurar_mana(valor)
			var fb := get_node_or_null("/root/FeedbackService")
			if fb and fb.has_method("show_mana") and p is Node3D:
				fb.show_mana(p as Node3D, valor)
			cd_mana = POTION_COOLDOWN
			save.store()
			if has_node("/root/Audio"): get_node("/root/Audio").play_sfx("potion")
			potion_used.emit("mana", valor)
			potions_changed.emit()
			return true
	if report_fail:
		potion_failed.emit("mana", "sem_pocao")
	return false


static func make_health_potion() -> Dictionary:
	return {"nome": "Poção de Vida", "tipo": "consumivel", "efeito": "cura", "valor": 50, "forge": 0}


static func make_mana_potion() -> Dictionary:
	return {"nome": "Poção de Mana", "tipo": "consumivel", "efeito": "energia", "valor": 30, "forge": 0}


## Adiciona uma poção ao inventário (loot / recompensa de onda).
func add_potion(kind: String) -> void:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return
	if not (save.save_data.get("inv", null) is Array):
		save.save_data["inv"] = []
	save.save_data.inv.append(make_mana_potion() if kind == "mana" else make_health_potion())
	save.store()
	potions_changed.emit()
