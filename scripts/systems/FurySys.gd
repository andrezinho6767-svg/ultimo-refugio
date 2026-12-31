extends RefCounted
# Fúria: acumula ao causar/receber dano, decai, entra em estado e é consumida por habilidades.

const _Data := preload("res://scripts/systems/CombatData.gd")

signal furia_changed(atual: float, maximo: float)
signal furia_cheia
signal furia_estado(ativo: bool)
signal furia_insuficiente(custo: float, atual: float)

var furia: float = 0.0
var max_furia: float = 100.0
var ganho_mult: float = 1.0
var classe: String = "warrior"
var em_estado: bool = false
var estado_restante: float = 0.0
var _ocioso: float = 0.0
var _cheia_emitida: bool = false


func configurar(hero_class: String, bonus_max: float = 0.0, bonus_ganho: float = 0.0) -> void:
	_Data.ensure_loaded()
	classe = hero_class.to_lower()
	var cfg := _Data.section("furia")
	var por: Dictionary = cfg.get("por_classe", {})
	var row: Dictionary = por.get(classe, {})
	max_furia = float(row.get("max", cfg.get("max", 100))) + maxf(0.0, bonus_max)
	ganho_mult = float(row.get("ganho_mult", 1.0)) + maxf(0.0, bonus_ganho)
	furia = 0.0
	em_estado = false
	estado_restante = 0.0
	_ocioso = 0.0
	_cheia_emitida = false
	furia_changed.emit(furia, max_furia)


func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	var cfg := _Data.section("furia")
	if em_estado:
		estado_restante = maxf(0.0, estado_restante - delta)
		var consumo := float(cfg.get("consumo_estado_por_segundo", 6.0)) * delta
		_definir(furia - consumo)
		if estado_restante <= 0.0 or furia <= 0.0:
			_sair_estado()
		return
	_ocioso += delta
	if _ocioso >= float(cfg.get("atraso_decaimento", 3.0)):
		_definir(furia - float(cfg.get("decaimento_por_segundo", 4.0)) * delta)


func ganhar_golpe() -> void:
	var cfg := _Data.section("furia")
	ganhar(float(cfg.get("ganho_por_golpe", 5)) * ganho_mult)


func ganhar_dano_causado(dano: float) -> void:
	var cfg := _Data.section("furia")
	ganhar(float(cfg.get("ganho_por_golpe", 5)) * ganho_mult + maxf(0.0, dano) * float(cfg.get("ganho_por_dano_causado", 0.08)) * ganho_mult)


func ganhar_dano_recebido(dano: float) -> void:
	var cfg := _Data.section("furia")
	ganhar(maxf(0.0, dano) * float(cfg.get("ganho_por_dano_recebido", 0.12)) * ganho_mult)


func ganhar_esquiva() -> void:
	var cfg := _Data.section("furia")
	ganhar(float(cfg.get("ganho_por_esquiva", 10)) * ganho_mult)


func ganhar(quantidade: float) -> void:
	if quantidade <= 0.0:
		return
	_ocioso = 0.0
	_definir(furia + quantidade)


func custo_habilidade(skill_id: String) -> float:
	var custos: Dictionary = _Data.section("furia").get("custo_habilidade", {})
	return float(custos.get(skill_id, 0.0))


func pode_gastar(custo: float) -> bool:
	return furia + 0.0001 >= maxf(0.0, custo)


func gastar(custo: float) -> bool:
	var c := maxf(0.0, custo)
	if c <= 0.0:
		return true
	if not pode_gastar(c):
		furia_insuficiente.emit(c, furia)
		return false
	_definir(furia - c)
	if em_estado and furia <= 0.0:
		_sair_estado()
	return true


func ativar_estado() -> bool:
	var cfg := _Data.section("furia")
	if furia + 0.0001 < float(cfg.get("limiar_estado", max_furia)):
		return false
	if em_estado:
		return true
	em_estado = true
	estado_restante = float(cfg.get("duracao_estado", 15))
	furia_estado.emit(true)
	return true


func multiplicador() -> float:
	var niveis: Dictionary = _Data.section("furia").get("niveis", {})
	var best := 1.0
	if em_estado:
		var n3: Dictionary = niveis.get("3", {})
		return float(n3.get("mult", 2.0))
	for k in ["1", "2", "3"]:
		var row: Variant = niveis.get(k, {})
		if row is Dictionary and furia + 0.0001 >= float(row.get("min", 9999)):
			best = float(row.get("mult", best))
	return best


func _definir(valor: float) -> void:
	var before := furia
	furia = clampf(valor, 0.0, max_furia)
	if not is_equal_approx(before, furia):
		furia_changed.emit(furia, max_furia)
	if furia + 0.0001 >= max_furia:
		if not _cheia_emitida:
			_cheia_emitida = true
			furia_cheia.emit()
	else:
		_cheia_emitida = false


func _sair_estado() -> void:
	if not em_estado:
		return
	em_estado = false
	estado_restante = 0.0
	furia_estado.emit(false)
