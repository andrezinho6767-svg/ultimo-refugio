extends Node
class_name MetamorfoseManager
## Metamorfose v99 — seção 1.3 do mapa.
## Barra de fúria enche com kills. Ativa com 100. Forma depende da evo da arma da mesma classe.
## Ao ativar: cura 30% da vida máxima, dura 10 s.
## Sem autoload obrigatório: MetamorfoseManager.obter().

signal furia_mudou(atual: float, maximo: float)
signal metamorfose_ativada(forma: Dictionary)
signal metamorfose_encerrada()

const FURIA_MAX := 100.0
const DURACAO_SEG := 10.0
const CURA_PCT := 0.30

const FORMAS := {
	0: {"nome": "Espírito do Tigre", "cor": "#ffa53b", "mult_dano": 1.5, "mult_vel": 1.15},
	1: {"nome": "Dragão Celestial", "cor": "#7ff3ff", "mult_dano": 2.0, "mult_vel": 1.25},
	2: {"nome": "Fênix Ancestral", "cor": "#ffe066", "mult_dano": 2.5, "mult_vel": 1.35},
	3: {"nome": "Divindade Primordial", "cor": "#ff4df0", "mult_dano": 3.2, "mult_vel": 1.5},
}

static var _instancia = null

var furia: float = 0.0
var ativa: bool = false
var _tempo_restante: float = 0.0


static func obter() -> MetamorfoseManager:
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("MetamorfoseManager")
		if n != null and n is MetamorfoseManager:
			return n
	if _instancia == null or not is_instance_valid(_instancia):
		_instancia = MetamorfoseManager.new()
	return _instancia


func _process(delta: float) -> void:
	if not ativa:
		return
	_tempo_restante -= delta
	if _tempo_restante <= 0.0:
		encerrar()


func adicionar_furia(quantidade: float) -> void:
	if ativa:
		return
	furia = minf(FURIA_MAX, furia + quantidade)
	furia_mudou.emit(furia, FURIA_MAX)


func pode_ativar() -> bool:
	return not ativa and furia >= FURIA_MAX


func ativar() -> Dictionary:
	if not pode_ativar():
		return {"ok": false, "motivo": "furia_insuficiente" if furia < FURIA_MAX else "ja_ativa"}

	var evo := _evo_arma_classe()
	var forma: Dictionary = FORMAS.get(evo, FORMAS[0]).duplicate()
	forma["evo"] = evo

	ativa = true
	furia = 0.0
	_tempo_restante = DURACAO_SEG

	# Cura 30% da vida máxima
	_aplicar_cura()

	metamorfose_ativada.emit(forma)
	furia_mudou.emit(furia, FURIA_MAX)
	return {"ok": true, "forma": forma, "duracao": DURACAO_SEG}


func encerrar() -> void:
	if not ativa:
		return
	ativa = false
	_tempo_restante = 0.0
	metamorfose_encerrada.emit()


func mult_dano() -> float:
	if not ativa:
		return 1.0
	var evo := _evo_arma_classe()
	return float(FORMAS.get(evo, FORMAS[0]).get("mult_dano", 1.0))


func mult_vel() -> float:
	if not ativa:
		return 1.0
	var evo := _evo_arma_classe()
	return float(FORMAS.get(evo, FORMAS[0]).get("mult_vel", 1.0))


func _evo_arma_classe() -> int:
	var sd := _save_data()
	var eq: Dictionary = sd.get("eq", {}) if sd is Dictionary else {}
	var arma: Dictionary = eq.get("arma", {}) if eq is Dictionary else {}
	return int(arma.get("evo", 0))


func _aplicar_cura() -> void:
	# Integração futura com o sistema de vida do personagem.
	# Por enquanto apenas emite o evento; o combate aplica a cura.
	pass


func _save_data() -> Dictionary:
	var save := _save()
	if save == null:
		return {}
	return save.get("save_data") if save.has_method("get") else {}


func _save() -> Node:
	var t := Engine.get_main_loop() as SceneTree
	return t.root.get_node_or_null("SaveManager") if t != null else null
