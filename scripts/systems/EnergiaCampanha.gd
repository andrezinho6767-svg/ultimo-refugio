extends Node
# Energia de campanha do mapa v99 (seções 5.1 e 11).
# Não é a mana das habilidades. Sem class_name e sem autoload.
# Regeneração: data/energy.json regen_por_minuto=1 e max=100.
# O mapa diz que energia vem do tempo e do passe, sem tabela de regeneração.

const ENERGY_PATH := "res://data/energy.json"
const SAVE_TS := "energia_ts"

const ENERGIA_BASE := 10
const CUSTO_ARENA := 10
const PULO_CONSUMO := 0.5
const VITORIA_NAO_GASTA_ENERGIA := true

static var _instancia: Node = null

var _now_unix: int = -1
var cfg: Dictionary = {}


func _ready() -> void:
	_instancia = self
	load_cfg()
	regenerar()


static func obter() -> Node:
	if _instancia != null and is_instance_valid(_instancia):
		return _instancia
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore != null and arvore.root != null:
		var existente := arvore.root.get_node_or_null("EnergiaCampanha")
		if existente != null:
			_instancia = existente
			return _instancia
	var no := new()
	no.name = "EnergiaCampanha"
	_instancia = no
	no.load_cfg()
	if arvore != null and arvore.root != null:
		if arvore.root.is_inside_tree():
			arvore.root.add_child(no)
		else:
			arvore.root.add_child.call_deferred(no)
	return no


func load_cfg() -> void:
	cfg = {}
	if FileAccess.file_exists(ENERGY_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ENERGY_PATH))
		if parsed is Dictionary:
			cfg = parsed


func set_now_unix(ts: int) -> void:
	_now_unix = ts


func now_unix() -> int:
	if _now_unix >= 0:
		return _now_unix
	return int(Time.get_unix_time_from_system())


func maximo() -> int:
	return maxi(1, int(cfg.get("max", 100)))


func regen_por_minuto() -> int:
	return maxi(0, int(cfg.get("regen_por_minuto", 1)))


func custo_modo(modo_id: String) -> int:
	var id := modo_id.strip_edges().to_lower()
	if id in ["arena", "espiritual"]:
		return CUSTO_ARENA
	return ENERGIA_BASE


func custo_pulo(modo_id: String) -> int:
	return int(round(float(custo_modo(modo_id)) * PULO_CONSUMO))


func saldo() -> int:
	regenerar()
	var save := _save()
	if save == null:
		return 0
	return maxi(0, int(save.save_data.get("energia", 0)))


func regenerar() -> int:
	var save := _save()
	if save == null:
		return 0
	var agora := now_unix()
	var ts := int(save.save_data.get(SAVE_TS, 0))
	if ts <= 0:
		save.save_data[SAVE_TS] = agora
		if not save.save_data.has("energia"):
			save.save_data["energia"] = ENERGIA_BASE
		return int(save.save_data.get("energia", 0))
	var minutos := int((agora - ts) / 60)
	if minutos <= 0:
		return maxi(0, int(save.save_data.get("energia", 0)))
	var atual := maxi(0, int(save.save_data.get("energia", 0)))
	var novo := mini(maximo(), atual + minutos * regen_por_minuto())
	save.save_data["energia"] = novo
	save.save_data[SAVE_TS] = ts + minutos * 60
	_espelhar_economia(novo)
	return novo


func gastar_entrada(modo_id: String, pulo: bool = false) -> Dictionary:
	regenerar()
	var custo := custo_pulo(modo_id) if pulo else custo_modo(modo_id)
	var atual := saldo()
	if atual < custo:
		return {"ok": false, "motivo": "energia", "energia": atual, "custo": custo}
	_definir(atual - custo)
	return {"ok": true, "energia": saldo(), "custo": custo, "modo": modo_id, "pulo": pulo}


func devolver_vitoria(modo_id: String, custo_pago: int) -> Dictionary:
	var id := modo_id.strip_edges().to_lower()
	if id in ["arena", "espiritual"]:
		return {"ok": true, "devolvido": 0, "energia": saldo(), "motivo": "arena"}
	if not VITORIA_NAO_GASTA_ENERGIA:
		return {"ok": true, "devolvido": 0, "energia": saldo()}
	var atual := saldo()
	_definir(mini(maximo(), atual + maxi(0, custo_pago)))
	return {"ok": true, "devolvido": custo_pago, "energia": saldo()}


func _definir(valor: int) -> void:
	var save := _save()
	if save == null:
		return
	var v := clampi(valor, 0, maximo())
	save.save_data["energia"] = v
	save.save_data[SAVE_TS] = now_unix()
	_espelhar_economia(v)
	if save.has_method("store"):
		save.store()


func _espelhar_economia(valor: int) -> void:
	var eco := _no("EconomyManager")
	if eco != null and eco.has_method("get_balance") and eco.has_method("add") and eco.has_method("spend"):
		var atual := int(eco.get_balance("energia"))
		if valor > atual:
			eco.add("energia", valor - atual, "energia_campanha")
		elif valor < atual:
			eco.spend("energia", atual - valor, "energia_campanha")


func _save() -> Node:
	return _no("SaveManager")


func _no(nome: String) -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/" + nome)
	var t := Engine.get_main_loop() as SceneTree
	if t != null and t.root != null:
		return t.root.get_node_or_null(nome)
	return null
