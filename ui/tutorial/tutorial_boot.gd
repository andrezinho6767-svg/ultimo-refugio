extends Node
## Tutorial da primeira forja, loteria e missão.
## Lê ganchos se existirem. Sem gancho, guarda só a sessão. Não escreve no save.

const Prefs := preload("res://ui/tutorial/tutorial_prefs.gd")
const OverlayScript := preload("res://ui/tutorial/tutorial_overlay.gd")

const ROTEIROS := {
	"forja": [
		{"titulo": "Primeira forja", "corpo": "A Forja do Altar sobe o item de +1 a +12. Cada nível pede a Pedra do mesmo número e ouro.", "alvo": "ForgeAltarPanel"},
		{"titulo": "Pedra certa", "corpo": "Escolha a pedra na grade, coloque nas entradas e toque em Forjar. Do +0 para o +1 gastam-se 2 Pedras +1.", "alvo": "AltarForgeBtn"},
		{"titulo": "Oficina v99", "corpo": "Bênção, qualidade, refino e evolução ficam na Oficina v99, sem sair do Lobby.", "alvo": "AbrirOficina"},
	],
	"loteria": [
		{"titulo": "Primeira loteria", "corpo": "Há quatro caixas: Comum, Rara, Épica e Lendária. Cada giro gasta cristais.", "alvo": "LotteryPanel"},
		{"titulo": "Girar com cuidado", "corpo": "Girar pede confirmação antes de gastar cristais. O jackpot é raro e aparece no quadro de prêmios.", "alvo": "LotterySpin"},
	],
	"missao": [
		{"titulo": "Primeira missão", "corpo": "As missões diárias, a história e os marcos ficam neste painel. O progresso vem do combate e do Lobby.", "alvo": "MissionsPanel"},
		{"titulo": "Resgate", "corpo": "Quando a missão termina, o resgate entrega ouro, cristais ou materiais. Algumas recompensas ainda dependem do sistema.", "alvo": "MissionsPanel"},
	],
}

var _accum: float = 0.0
var _overlay: Control
var _chave: String = ""
var _passo: int = 0
var _sinais_ligados: Dictionary = {}


func _ready() -> void:
	name = "TutorialBoot"
	process_mode = Node.PROCESS_MODE_ALWAYS
	Prefs.limpar()
	_ligar_sinais()
	set_process(true)


func _process(delta: float) -> void:
	_accum += delta
	if _accum < 0.15:
		return
	_accum = 0.0
	_ligar_sinais()
	if _overlay != null and is_instance_valid(_overlay):
		return
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	_tentar(tree.current_scene, "ForgeAltarPanel", "forja")
	_tentar(tree.current_scene, "LotteryPanel", "loteria")
	_tentar(tree.current_scene, "MissionsPanel", "missao")


func abrir(chave: String) -> void:
	if not ROTEIROS.has(chave):
		return
	_chave = chave
	_passo = 0
	_mostrar()


func _tentar(scene: Node, nome: String, chave: String) -> void:
	if Prefs.ja_viu(chave, get_tree()):
		return
	if scene.find_child(nome, true, false) == null:
		return
	abrir(chave)


func _ligar_sinais() -> void:
	var tree := get_tree()
	if tree == null:
		return
	for chave in ["forja", "loteria", "missao"]:
		if bool(_sinais_ligados.get(chave, false)):
			continue
		var nome := Prefs.sinal_nome(chave)
		for fonte in Prefs.fontes(tree):
			if fonte.has_signal(nome) and not fonte.is_connected(nome, _on_primeira.bind(chave)):
				fonte.connect(nome, _on_primeira.bind(chave))
				_sinais_ligados[chave] = true


func _on_primeira(chave: String) -> void:
	if Prefs.ja_viu(chave, get_tree()):
		return
	if _overlay != null and is_instance_valid(_overlay):
		return
	abrir(chave)


func _mostrar() -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var passos: Array = ROTEIROS[_chave]
	if _passo >= passos.size():
		_fechar(true)
		return
	if _overlay == null or not is_instance_valid(_overlay):
		var camada := tree.current_scene.find_child("TutorialLayer", true, false) as CanvasLayer
		if camada == null:
			camada = CanvasLayer.new()
			camada.name = "TutorialLayer"
			camada.layer = 95
			tree.current_scene.add_child(camada)
		_overlay = OverlayScript.new()
		camada.add_child(_overlay)
		if _overlay.has_method("_ajustar_tamanho"):
			_overlay.call("_ajustar_tamanho")
		_overlay.avancou.connect(_avancar)
		_overlay.pulou.connect(func() -> void: _fechar(true))
	var passo: Dictionary = passos[_passo]
	var alvo := tree.current_scene.find_child(str(passo.get("alvo", "")), true, false) as Control
	_overlay.call("mostrar", str(passo.get("titulo", "")), str(passo.get("corpo", "")), "Passo %d de %d" % [_passo + 1, passos.size()], alvo)


func _avancar() -> void:
	_passo += 1
	_mostrar()


func _fechar(marcar: bool) -> void:
	if marcar and _chave != "":
		Prefs.marcar(_chave, get_tree())
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null
	_chave = ""
	_passo = 0
