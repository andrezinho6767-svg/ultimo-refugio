extends Resource
class_name UpgradeForja
## Definição visual de um upgrade. O painel trabalha com cópias e nunca
## desconta recursos nem altera o recurso original do jogo.

@export var id: String = ""
@export var nome: String = ""
@export var icone: Texture2D
## Usado quando não há textura: espada, escudo, chama, cristal, coracao,
## raio, gota, olho, estrela, asa, martelo ou moeda.
@export var simbolo: String = "martelo"
@export var nivel: int = 0
@export var nivel_max: int = 5
## {"Ouro": 120, "Ferro": 3}. Vazio = gratuito.
@export var custo: Dictionary = {}
@export_multiline var descricao: String = ""
## Alterações aplicadas pelo próximo nível: {"Dano": 8, "Crítico": 2.5}.
@export var deltas_stats: Dictionary = {}
@export var bloqueado: bool = false
@export var motivo_bloqueio: String = ""
## Alternativa para a lógica externa informar falta de recursos sem enviar o saldo.
@export var sem_recursos: bool = false


static func de_variante(dado: Variant) -> UpgradeForja:
	var u := UpgradeForja.new()
	if dado is UpgradeForja:
		var origem: UpgradeForja = dado as UpgradeForja
		u.id = origem.id
		u.nome = origem.nome
		u.icone = origem.icone
		u.simbolo = origem.simbolo
		u.nivel = origem.nivel
		u.nivel_max = origem.nivel_max
		u.custo = origem.custo.duplicate(true)
		u.descricao = origem.descricao
		u.deltas_stats = origem.deltas_stats.duplicate(true)
		u.bloqueado = origem.bloqueado
		u.motivo_bloqueio = origem.motivo_bloqueio
		u.sem_recursos = origem.sem_recursos
		return u
	if dado is Dictionary:
		var d: Dictionary = dado as Dictionary
		if not d.has("id") or str(d["id"]).is_empty():
			push_warning("Forja: upgrade sem id foi ignorado.")
			return null
		u.aplicar(d)
		return u
	push_warning("Forja: upgrade inválido ignorado (use UpgradeForja ou Dictionary).")
	return null


func aplicar(d: Dictionary) -> void:
	if d.has("id"):
		id = str(d["id"])
	if d.has("nome"):
		nome = str(d["nome"])
	if d.has("icone"):
		var v: Variant = d["icone"]
		icone = v as Texture2D if v is Texture2D else null
	if d.has("simbolo"):
		simbolo = str(d["simbolo"])
	if d.has("nivel"):
		nivel = maxi(0, int(d["nivel"]))
	if d.has("nivel_max"):
		nivel_max = maxi(0, int(d["nivel_max"]))
	if d.has("custo"):
		var c: Variant = d["custo"]
		if c is Dictionary:
			custo = (c as Dictionary).duplicate(true)
		elif c is int or c is float:
			custo = {} if float(c) <= 0.0 else {"Ouro": c}
		else:
			custo = {}
	if d.has("descricao"):
		descricao = str(d["descricao"])
	for chave: String in ["deltas_stats", "stat_deltas", "deltas"]:
		if d.has(chave) and d[chave] is Dictionary:
			deltas_stats = (d[chave] as Dictionary).duplicate(true)
	if d.has("bloqueado"):
		bloqueado = bool(d["bloqueado"])
	if d.has("motivo_bloqueio"):
		motivo_bloqueio = str(d["motivo_bloqueio"])
	if d.has("sem_recursos"):
		sem_recursos = bool(d["sem_recursos"])
	if nome.is_empty():
		nome = id


func maximizado() -> bool:
	return nivel >= nivel_max
