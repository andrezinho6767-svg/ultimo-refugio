extends RefCounted
# Pool de mana, regeneração e custo de habilidades. Valores em data/combate.json.

const _Data := preload("res://scripts/systems/CombatData.gd")

signal mana_changed(atual: float, maximo: float)
signal sem_mana(custo: float, atual: float)

var mana: float = 100.0
var max_mana: float = 100.0
var regen: float = 5.0
var classe: String = "warrior"


func configurar(hero_class: String, bonus_max: float = 0.0) -> void:
	_Data.ensure_loaded()
	classe = hero_class.to_lower()
	var cfg := _Data.section("mana")
	var por: Dictionary = cfg.get("por_classe", {})
	var row: Dictionary = por.get(classe, {})
	max_mana = float(row.get("max", cfg.get("fallback_max", 100.0))) + maxf(0.0, bonus_max)
	regen = float(row.get("regen", cfg.get("fallback_regen", 5.0)))
	mana = max_mana
	mana_changed.emit(mana, max_mana)


func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	var before := mana
	mana = minf(max_mana, mana + regen * delta)
	if not is_equal_approx(before, mana):
		mana_changed.emit(mana, max_mana)


func pode_pagar(custo: float) -> bool:
	return mana + 0.0001 >= maxf(0.0, custo)


func gastar(custo: float) -> bool:
	var c := maxf(0.0, custo)
	if not pode_pagar(c):
		sem_mana.emit(c, mana)
		return false
	mana = maxf(0.0, mana - c)
	mana_changed.emit(mana, max_mana)
	return true


func restaurar(quantidade: float) -> float:
	var before := mana
	mana = clampf(mana + maxf(0.0, quantidade), 0.0, max_mana)
	if not is_equal_approx(before, mana):
		mana_changed.emit(mana, max_mana)
	return mana - before


func definir(atual: float, maximo: float = -1.0) -> void:
	if maximo > 0.0:
		max_mana = maximo
	mana = clampf(atual, 0.0, max_mana)
	mana_changed.emit(mana, max_mana)
