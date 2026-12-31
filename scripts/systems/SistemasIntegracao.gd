extends Node
## Integração central dos sistemas v99 (Loteria, Trajes, Metamorfose, Ranking, Sets).
## Chamado pelo combate e pelo lobby para aplicar bônus e eventos.
## Sem autoload obrigatório: SistemasIntegracao.obter().

signal bonus_recalculado(fonte: String, bonus: Dictionary)

static var _instancia = null


static func obter():
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("SistemasIntegracao")
		if n != null and n.get_script() == load("res://scripts/systems/SistemasIntegracao.gd"):
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = load("res://scripts/systems/SistemasIntegracao.gd").new()
	return _instancia


func aplicar_todos_bonus(_save_ref: Node = null) -> Dictionary:
	var total := {}
	_acumular(total, _bonus_trajes())
	_acumular(total, _bonus_arvore())
	_acumular(total, _bonus_sets())
	_acumular(total, _bonus_set_definido())
	_acumular(total, _bonus_metamorfose())
	_ultimo_bonus = total.duplicate(true)
	bonus_recalculado.emit("todos", total)
	return total


func on_kill(quantidade: int = 1, _save_ref: Node = null) -> Dictionary:
	var qtd := maxi(1, quantidade)
	var meta = load("res://scripts/systems/MetamorfoseManager.gd").obter()
	if meta != null and meta.has_method("adicionar_furia"):
		meta.adicionar_furia(5.0 * float(qtd))
	var missoes = load("res://scripts/systems/MissoesManager.gd").obter()
	if missoes != null and missoes.has_method("registrar_evento"):
		missoes.registrar_evento("kills", qtd)
	_eventos["kills"] = int(_eventos.get("kills", 0)) + qtd
	var resumo := {"kills": qtd, "furia": meta.furia if meta != null else 0.0}
	evento_integrado.emit("kill", resumo)
	return resumo


func on_lobby_aberto() -> void:
	aplicar_todos_bonus()


func _bonus_trajes() -> Dictionary:
	var t: Node = load("res://scripts/systems/TrajesManager.gd").obter()
	return t.bonus_ativo() if t != null else {}


func _bonus_sets() -> Dictionary:
	var s: Node = load("res://scripts/systems/SetManager.gd").obter() if ClassDB.class_exists("SetManager") else null
	if s != null and s.has_method("bonus_ativos"):
		return s.bonus_ativos()
	if s != null and s.has_method("bonus_personagem"):
		return s.bonus_personagem()
	return {}


func _bonus_metamorfose() -> Dictionary:
	var m: Node = load("res://scripts/systems/MetamorfoseManager.gd").obter()
	if m == null or not bool(m.get("ativa")):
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


signal evento_integrado(tipo: String, resumo: Dictionary)

const FURIA_POR_KILL := 5.0
var _save_override: Node = null
var _eco_override: Node = null
var _ultimo_bonus: Dictionary = {}
var _eventos: Dictionary = {
	"kills": 0,
	"vitorias": 0,
	"arena_vitorias": 0,
	"chefes": 0,
}


func configurar(save_ref: Node = null, eco_ref: Node = null) -> void:
	_save_override = save_ref
	_eco_override = eco_ref


func on_vitoria(save_ref: Node = null) -> Dictionary:
	var poder = load("res://scripts/systems/PoderBatalha.gd").obter()
	var pb_ganho: int = int(poder.pb_ganho_vitoria()) if poder != null and poder.has_method("pb_ganho_vitoria") else 2
	_creditar_pb(pb_ganho, "vitoria", save_ref)
	var missoes = load("res://scripts/systems/MissoesManager.gd").obter()
	if missoes != null and missoes.has_method("registrar_evento"):
		missoes.registrar_evento("vitoria", 1)
	_eventos["vitorias"] = int(_eventos.get("vitorias", 0)) + 1
	var resumo := {"pb_ganho": pb_ganho}
	evento_integrado.emit("vitoria", resumo)
	return resumo


func on_arena_vitoria(save_ref: Node = null) -> Dictionary:
	var poder = load("res://scripts/systems/PoderBatalha.gd").obter()
	var pb_ganho: int = int(poder.pb_ganho_arena()) if poder != null and poder.has_method("pb_ganho_arena") else 5
	_creditar_pb(pb_ganho, "arena", save_ref)
	var missoes = load("res://scripts/systems/MissoesManager.gd").obter()
	if missoes != null and missoes.has_method("registrar_evento"):
		missoes.registrar_evento("arena", 1)
	_eventos["arena_vitorias"] = int(_eventos.get("arena_vitorias", 0)) + 1
	var resumo := {"pb_ganho": pb_ganho}
	evento_integrado.emit("arena", resumo)
	return resumo


func on_chefe_derrotado(save_ref: Node = null) -> Dictionary:
	var poder = load("res://scripts/systems/PoderBatalha.gd").obter()
	var p_atual: int = int(poder.calcular(save_ref)) if poder != null and poder.has_method("calcular") else 1
	var pb_ganho: int = int(poder.pb_ganho_chefe(p_atual)) if poder != null and poder.has_method("pb_ganho_chefe") else 100
	_creditar_pb(pb_ganho, "chefe", save_ref)
	var missoes = load("res://scripts/systems/MissoesManager.gd").obter()
	if missoes != null and missoes.has_method("registrar_evento"):
		missoes.registrar_evento("boss", 1)
	_eventos["chefes"] = int(_eventos.get("chefes", 0)) + 1
	var resumo := {"pb_ganho": pb_ganho, "poder": p_atual}
	evento_integrado.emit("chefe", resumo)
	return resumo


func serialize() -> Dictionary:
	return {
		"versao": 1,
		"ultimo_bonus": _ultimo_bonus.duplicate(true),
		"eventos": {
			"kills": maxi(0, int(_eventos.get("kills", 0))),
			"vitorias": maxi(0, int(_eventos.get("vitorias", 0))),
			"arena_vitorias": maxi(0, int(_eventos.get("arena_vitorias", 0))),
			"chefes": maxi(0, int(_eventos.get("chefes", 0))),
		},
	}


func deserialize(raw: Variant) -> void:
	reset_estado()
	if not (raw is Dictionary):
		return
	var d: Dictionary = raw
	if d.get("ultimo_bonus", null) is Dictionary:
		_ultimo_bonus = (d["ultimo_bonus"] as Dictionary).duplicate(true)
	if d.get("eventos", null) is Dictionary:
		var ev: Dictionary = d["eventos"]
		for k in ["kills", "vitorias", "arena_vitorias", "chefes"]:
			_eventos[k] = maxi(0, int(ev.get(k, 0)))


func reset_estado() -> void:
	_ultimo_bonus = {}
	_eventos = {"kills": 0, "vitorias": 0, "arena_vitorias": 0, "chefes": 0}


func _bonus_arvore() -> Dictionary:
	var a = load("res://scripts/systems/ArvoreLinhagem.gd").obter()
	return a.bonus_total() if a != null and a.has_method("bonus_total") else {}


func _bonus_set_definido() -> Dictionary:
	var sd = load("res://scripts/systems/SetBonusDefinido.gd").obter()
	return sd.bonus_ativo() if sd != null and sd.has_method("bonus_ativo") else {}


func _creditar_pb(qtd: int, motivo: String, save_ref: Node = null) -> void:
	if qtd <= 0:
		return
	var eco := _eco_override
	if eco == null:
		var t := Engine.get_main_loop() as SceneTree
		eco = t.root.get_node_or_null("EconomyManager") if t != null and t.root != null else null
	if eco != null and eco.has_method("add"):
		eco.add("pb", qtd, "integracao_" + motivo)
		return
	var save := save_ref if save_ref != null else _save_override
	if save == null:
		var t2 := Engine.get_main_loop() as SceneTree
		save = t2.root.get_node_or_null("SaveManager") if t2 != null and t2.root != null else null
	if save != null and save.get("save_data") is Dictionary:
		save.save_data["pb"] = int(save.save_data.get("pb", 0)) + qtd
