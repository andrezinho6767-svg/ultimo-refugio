extends RefCounted
## Lê os ganchos do tutorial de forma defensiva.
## Se o sistema ainda não expõe flag, sinal ou método, usa só memória da sessão.
## Não escreve no save e não altera scripts/systems.

const FLAGS := {
	"forja": "tutorial_forja_visto",
	"loteria": "tutorial_loteria_visto",
	"missao": "tutorial_missao_visto",
}
const SINAIS := {
	"forja": "primeira_forja_concluida",
	"loteria": "primeira_loteria_concluida",
	"missao": "primeira_missao_concluida",
}
const FONTES := [
	"/root/SaveManager",
	"/root/ForgeSys",
	"/root/LoteriaManager",
	"/root/DailyMissions",
	"/root/SistemasIntegracao",
]

static var _sessao: Dictionary = {}


static func flag_nome(chave: String) -> String:
	return str(FLAGS.get(chave, ""))


static func sinal_nome(chave: String) -> String:
	return str(SINAIS.get(chave, ""))


static func gancho_existe(tree: SceneTree, chave: String) -> bool:
	return _fonte_com_flag(tree, chave) != null or _fonte_com_sinal(tree, chave) != null or _fonte_com_metodo(tree, "tutorial_visto") != null


static func ja_viu(chave: String, tree: SceneTree = null) -> bool:
	if bool(_sessao.get(chave, false)):
		return true
	if tree == null:
		return false
	var metodo := _fonte_com_metodo(tree, "tutorial_visto")
	if metodo != null:
		return bool(metodo.call("tutorial_visto", chave))
	var fonte := _fonte_com_flag(tree, chave)
	if fonte != null:
		return bool(fonte.get(flag_nome(chave)))
	var save := tree.root.get_node_or_null("/root/SaveManager")
	if save != null and save.get("save_data") is Dictionary:
		var dados := save.save_data as Dictionary
		if dados.has(flag_nome(chave)):
			return bool(dados.get(flag_nome(chave), false))
	return false


static func marcar(chave: String, tree: SceneTree = null) -> void:
	_sessao[chave] = true
	if tree == null:
		return
	var metodo := _fonte_com_metodo(tree, "marcar_tutorial_visto")
	if metodo != null:
		metodo.call("marcar_tutorial_visto", chave)


static func limpar() -> void:
	_sessao = {"forja": false, "loteria": false, "missao": false}


static func fontes(tree: SceneTree) -> Array[Node]:
	var lista: Array[Node] = []
	if tree == null:
		return lista
	for caminho in FONTES:
		var no := tree.root.get_node_or_null(caminho)
		if no != null:
			lista.append(no)
	return lista


static func _fonte_com_flag(tree: SceneTree, chave: String) -> Node:
	var nome := flag_nome(chave)
	if nome == "":
		return null
	for no in fontes(tree):
		if nome in no:
			return no
	return null


static func _fonte_com_sinal(tree: SceneTree, chave: String) -> Node:
	var nome := sinal_nome(chave)
	if nome == "":
		return null
	for no in fontes(tree):
		if no.has_signal(nome):
			return no
	return null


static func _fonte_com_metodo(tree: SceneTree, metodo: String) -> Node:
	for no in fontes(tree):
		if no.has_method(metodo):
			return no
	return null
