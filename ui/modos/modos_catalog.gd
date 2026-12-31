extends RefCounted
## Catálogo visual dos modos de batalha e dos cenários.
## Lê data/modes.json e cenas em scenes/. Não edita sistemas.

const Nav := preload("res://ui/nav/nav_catalog.gd")

const CENARIOS: Array[Dictionary] = [
	{"id": "modo", "nome": "Por modo", "arquivo": ""},
	{"id": "floresta", "nome": "Floresta", "arquivo": "res://assets/modos/floresta.png"},
	{"id": "vilarejo", "nome": "Vilarejo abandonado", "arquivo": "res://assets/modos/vilarejo.png"},
	{"id": "templo", "nome": "Templo", "arquivo": "res://assets/modos/templo.png"},
	{"id": "montanhas", "nome": "Montanhas", "arquivo": "res://assets/modos/montanhas.png"},
	{"id": "campo", "nome": "Campo de batalha", "arquivo": "res://assets/modos/campo.png"},
]

const CENARIO_POR_MODO := {
	"campanha": "floresta",
	"titan": "campo",
	"mundo": "floresta",
	"ascensao": "montanhas",
	"sobrevivencia": "campo",
	"arena": "templo",
	"espiritual": "templo",
	"torre": "montanhas",
	"acampamento": "acampamento",
}


static func modos_json() -> Dictionary:
	var path := "res://data/modes.json"
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


static func custo_energia(modo_id: String, fallback: int) -> int:
	var modes := modos_json()
	var chave := modo_id
	if modo_id == "titan":
		chave = "tita"
	elif modo_id == "mundo":
		chave = "campanha"
	elif modo_id == "espiritual":
		chave = "espiritual"
	if modes.has(chave) and modes[chave] is Dictionary:
		return int((modes[chave] as Dictionary).get("energia", fallback))
	return fallback


static func cena_do_modo(modo_id: String) -> String:
	## Só devolve cena se o arquivo existir em scenes/.
	var candidatas: Array[String] = []
	match modo_id:
		"campanha":
			candidatas = [
				"res://scenes/campaign/Campaign.tscn",
				"res://scenes/combat/Combat.tscn",
			]
		"sobrevivencia":
			candidatas = [
				"res://scenes/sobrevivencia/Sobrevivencia.tscn",
				"res://scenes/combat/Combat.tscn",
			]
		"acampamento":
			candidatas = [
				"res://scenes/acampamento/Acampamento.tscn",
				"res://scenes/combat/Combat.tscn",
			]
		"torre":
			candidatas = ["res://scenes/torre/Torre.tscn", "res://scenes/ui/Torre.tscn"]
		"titan":
			candidatas = ["res://scenes/titan/Titan.tscn", "res://scenes/ui/Titan.tscn"]
		"arena":
			candidatas = ["res://scenes/arena/Arena.tscn", "res://scenes/ui/Arena.tscn"]
		"espiritual":
			candidatas = ["res://scenes/arena/ArenaEspiritual.tscn"]
		"ascensao":
			candidatas = ["res://scenes/ascensao/Ascensao.tscn", "res://scenes/ui/Ascensao.tscn"]
		"mundo":
			candidatas = ["res://scenes/mundo/MundoAberto.tscn"]
		_:
			candidatas = []
	for path in candidatas:
		if ResourceLoader.exists(path):
			return path
	return ""


static func cenario_arquivo(cenario_id: String, modo_id: String = "campanha") -> String:
	var escolhido := cenario_id
	if escolhido == "modo" or escolhido == "":
		escolhido = str(CENARIO_POR_MODO.get(modo_id, "floresta"))
	if escolhido == "acampamento":
		return "res://assets/modos/acampamento.png"
	for c in CENARIOS:
		if str(c["id"]) == escolhido:
			return str(c["arquivo"])
	return "res://assets/modos/floresta.png"


static func fase_campanha(host: Node) -> int:
	var sd := Nav.save_data(host)
	if sd.has("fase"):
		return maxi(1, int(sd.get("fase", 1)))
	var flow := host.get_node_or_null("/root/GameFlow") if host != null else null
	if flow != null and flow.has_method("current_stage"):
		return int(flow.call("current_stage"))
	return 1


static func bonus_ouro_vitorias(host: Node) -> int:
	## Sem API de bônus por nível; usa o nível atual como leitura visual estável.
	return Nav.nivel(host) * 5
