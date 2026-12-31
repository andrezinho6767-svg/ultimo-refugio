extends Node
class_name SistemasIntegracao
## Integração central dos sistemas v99 (Loteria, Trajes, Metamorfose, Ranking, Sets).
## Chamado pelo combate e pelo lobby para aplicar bônus e eventos.
## Sem autoload obrigatório: SistemasIntegracao.obter().

signal bonus_recalculado(fonte: String, bonus: Dictionary)

static var _instancia = null


static func obter() -> SistemasIntegracao:
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("SistemasIntegracao")
		if n != null and n is SistemasIntegracao:
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = SistemasIntegracao.new()
	return _instancia


func aplicar_todos_bonus() -> Dictionary:
	var total := {}
	_acumular(total, _bonus_trajes())
	_acumular(total, _bonus_sets())
	_acumular(total, _bonus_metamorfose())
	bonus_recalculado.emit("todos", total)
	return total


func on_kill() -> void:
	var meta := MetamorfoseManager.obter()
	if meta != null:
		meta.adicionar_furia(5.0)


func on_lobby_aberto() -> void:
	aplicar_todos_bonus()


func _bonus_trajes() -> Dictionary:
	var t := TrajesManager.obter()
	return t.bonus_ativo() if t != null else {}


func _bonus_sets() -> Dictionary:
	var s := SetManager.obter() if ClassDB.class_exists("SetManager") else null
	if s != null and s.has_method("bonus_ativos"):
		return s.bonus_ativos()
	return {}


func _bonus_metamorfose() -> Dictionary:
	var m := MetamorfoseManager.obter()
	if m == null or not m.ativa:
		return {}
	return {
		"dmg_mult": m.mult_dano(),
		"vel_mult": m.mult_vel(),
	}


func _acumular(destino: Dictionary, origem: Dictionary) -> void:
	for k in origem:
		if origem[k] is float or origem[k] is int:
			destino[k] = float(destino.get(k, 0.0)) + float(origem[k])
		else:
			destino[k] = origem[k]
