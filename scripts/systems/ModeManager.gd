extends Node
# ModeManager — modos e fases do mapa v99, seção 5.
# Sem class_name. Não é autoload: ModeManager.obter().
# Energia de entrada: ENERGIA_BASE=10, CUSTO_ARENA=10, pulo gasta metade.
# Vitória devolve a energia fora da arena.

const Energia := preload("res://scripts/systems/EnergiaCampanha.gd")
const SAVE_KEY := "modos_v99"

const TORRE_ANDARES := 300
const CAMPANHA_FASES := 300
const CHEFE_A_CADA_FASES := 5

static var _instancia: Node = null

var current_mode: String = ""
var current_phase: int = 1
var in_run: bool = false
var custo_pago: int = 0
var progresso: Dictionary = {}


func _ready() -> void:
	_instancia = self
	carregar()


static func obter() -> Node:
	if _instancia != null and is_instance_valid(_instancia):
		return _instancia
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore != null and arvore.root != null:
		var existente := arvore.root.get_node_or_null("ModeManager")
		if existente != null:
			_instancia = existente
			return _instancia
	var no := new()
	no.name = "ModeManager"
	_instancia = no
	no.carregar()
	if arvore != null and arvore.root != null:
		if arvore.root.is_inside_tree():
			arvore.root.add_child(no)
		else:
			arvore.root.add_child.call_deferred(no)
	return no


func carregar() -> void:
	var save := _save()
	progresso = {}
	if save != null and save.save_data.get(SAVE_KEY, null) is Dictionary:
		progresso = (save.save_data[SAVE_KEY] as Dictionary).duplicate(true)
	if not progresso.has("torre"):
		progresso["torre"] = 0
	if not progresso.has("campanha"):
		progresso["campanha"] = 1
	if not progresso.has("ascensao"):
		progresso["ascensao"] = 0


func persistir() -> void:
	var save := _save()
	if save == null:
		return
	save.save_data[SAVE_KEY] = progresso.duplicate(true)
	if save.has_method("store"):
		save.store()


func hp_torre(andar: int) -> int:
	var n := clampi(andar, 1, TORRE_ANDARES)
	var cresc := pow(1.072, float(mini(n, 100) - 1))
	var depois := pow(1.02, float(maxi(0, n - 100)))
	var marco := 1.0 if n % 10 != 0 else 1.6
	return int(round(8000.0 + 900.0 * 3.5 * cresc * depois * marco))


func dano_torre(andar: int) -> int:
	var n := clampi(andar, 1, TORRE_ANDARES)
	return int(round(8.0 + float(mini(n, 100)) * 0.6 + float(maxi(0, n - 100)) * 0.15))


func tiros_torre(andar: int) -> int:
	var n := clampi(andar, 1, TORRE_ANDARES)
	return mini(20, 6 + int(n / 8))


func patente_torre(andar: int) -> String:
	var nomes := ["Recruta", "Guarda", "Cavaleiro", "Capitão", "General", "Campeão", "Mestre", "Grão-Mestre", "Lenda", "Imortal", "Soberano do Refúgio"]
	var idx := clampi(int(andar / 10), 0, nomes.size() - 1)
	return nomes[idx]


func fraqueza_chefe(indice: int) -> String:
	var ciclo := ["trojan", "archer", "taoist", "ninja", "warrior", "monk"]
	return ciclo[posmod(indice, ciclo.size())]


func entrar(modo_id: String, fase: int = 1, pulo: bool = false) -> Dictionary:
	var energia := Energia.obter()
	var gasto: Dictionary = energia.gastar_entrada(modo_id, pulo)
	if not bool(gasto.get("ok", false)):
		return gasto
	current_mode = modo_id
	current_phase = maxi(1, fase)
	in_run = true
	custo_pago = int(gasto.get("custo", 0))
	return {"ok": true, "modo": current_mode, "fase": current_phase, "custo": custo_pago, "energia": int(gasto.get("energia", 0))}


func concluir(vitoria: bool) -> Dictionary:
	if not in_run:
		return {"ok": false, "motivo": "sem_run"}
	var energia := Energia.obter()
	var devolucao := {"devolvido": 0}
	if vitoria:
		devolucao = energia.devolver_vitoria(current_mode, custo_pago)
		if current_mode == "torre":
			progresso["torre"] = maxi(int(progresso.get("torre", 0)), current_phase)
		elif current_mode == "campanha":
			progresso["campanha"] = maxi(int(progresso.get("campanha", 1)), current_phase + 1)
		elif current_mode == "ascensao":
			progresso["ascensao"] = int(progresso.get("ascensao", 0)) + 1
		persistir()
	in_run = false
	var modo := current_mode
	current_mode = ""
	custo_pago = 0
	return {"ok": true, "vitoria": vitoria, "modo": modo, "energia": energia.saldo(), "devolvido": int(devolucao.get("devolvido", 0))}


func _save() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/SaveManager")
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		return t.root.get_node_or_null("SaveManager")
	return null
