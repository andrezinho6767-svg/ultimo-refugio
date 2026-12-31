extends "res://scripts/systems/SetManager.gd"
class_name SetBonusManager
# Set Bonus v99 — aplica o bônus da combinação vencedora da seção 2.4.
# Reutiliza SetManager: effR, contagem, limiares 3/5/8 e maior produto.
# Sem autoload: SetBonusManager.obter(). Registro futuro:
#   SetBonusManager="*res://scripts/systems/SetBonusManager.gd"
#
# A seção 2.4 não define o bônus de atributo. Os valores por limiar 3/5/8
# e a escala linear por r estão em data/sets.json → dragao.bonus_v99
# (origem: escolhido/sem seção).
#
# API Visual:
#   calcular(equipados) -> {tier, r, qtd, bonus}
#   aplicar_em_stats(stats, equipados) -> stats
#   sinal set_mudou

signal set_mudou(resultado: Dictionary)

const Sets := preload("res://scripts/systems/SetManager.gd")
const PCT_PARA_STAT := {
	"atk_pct": ["atk", "dano", "atk_mag"],
	"def_pct": ["def"],
}
const FLAT_PARA_STAT := {
	"vida": ["vida", "hp"],
	"vel": ["vel"],
	"crit": ["crit"],
}
const FALLBACK_BONUS_V99 := {
	"origem": "escolhido/sem seção",
	"escala": "linear_r",
	"formula_escala": "valor * (1 + 0.10 * r)",
	"passo_r": 0.10,
	"limiares": {
		"3": {"atk_pct": 0.05, "def_pct": 0.05, "vida": 40},
		"5": {"atk_pct": 0.10, "def_pct": 0.08, "vida": 80, "crit": 0.03},
		"8": {"atk_pct": 0.18, "def_pct": 0.12, "vida": 150, "crit": 0.06, "vel": 8},
	},
}

static var _bonus_instancia = null

var _ultimo: Dictionary = {}
var _tabela: Dictionary = {}


static func obter():
	var t := Pay.tree()
	if t != null and t.root != null:
		var n := t.root.get_node_or_null("SetBonusManager")
		if n != null and n.get_script() == load("res://scripts/systems/SetBonusManager.gd"):
			return n
	if _bonus_instancia == null or not is_instance_valid(_bonus_instancia):
		_bonus_instancia = load("res://scripts/systems/SetBonusManager.gd").new()
		_bonus_instancia.load_data()
	return _bonus_instancia


func _init() -> void:
	super._init()
	_tabela = _ler_tabela()


func load_data() -> void:
	super.load_data()
	_tabela = _ler_tabela()


func sets() -> Node:
	# Instância compartilhada do SetManager (autoload opcional ou obter()).
	return Sets.obter()


func _ler_tabela() -> Dictionary:
	# Não cria chave nova no topo de sets.json: o lobby itera todas as chaves.
	for sid in set_ids():
		var def := def_set(sid)
		var bloco: Variant = def.get("bonus_v99", {})
		if bloco is Dictionary and (bloco as Dictionary).has("limiares"):
			return (bloco as Dictionary).duplicate(true)
	var topo: Variant = data.get("bonus_v99", {})
	if topo is Dictionary and (topo as Dictionary).has("limiares"):
		return (topo as Dictionary).duplicate(true)
	return FALLBACK_BONUS_V99.duplicate(true)


func tabela_bonus() -> Dictionary:
	if _tabela.is_empty():
		_tabela = _ler_tabela()
	return _tabela.duplicate(true)


func origem_bonus() -> String:
	return str(tabela_bonus().get("origem", "escolhido/sem seção"))


func _bonus_base(tier: int) -> Dictionary:
	var limiares: Variant = tabela_bonus().get("limiares", {})
	if not (limiares is Dictionary):
		return {}
	var row: Variant = (limiares as Dictionary).get(str(tier), {})
	return (row as Dictionary).duplicate(true) if row is Dictionary else {}


func _passo_r() -> float:
	return float(tabela_bonus().get("passo_r", 0.10))


func _escalar_por_r(base: Dictionary, raridade: int) -> Dictionary:
	# escolhido/sem seção: o mapa não escala o bônus por r; usamos
	# valor * (1 + passo_r * r) para a raridade vencedora pesar no atributo.
	var fator := 1.0 + _passo_r() * float(maxi(raridade, 0))
	var out: Dictionary = {}
	for k in base:
		var v: Variant = base[k]
		if v is int or v is float:
			out[k] = float(v) * fator
		else:
			out[k] = v
	out["fator_r"] = fator
	out["r"] = raridade
	return out


func calcular(equipados: Dictionary = {}) -> Dictionary:
	# Seção 2.4 via SetManager.melhor_combinacao; o bônus de atributo é o da tabela.
	var combo: Dictionary = sets().melhor_combinacao(equipados)
	var ativo := bool(combo.get("ativo", false))
	var tier := int(combo.get("quantidade", 0)) if ativo else 0
	var raridade := int(combo.get("raridade", 0)) if ativo else 0
	var qtd := int(combo.get("pecas", 0))
	if not ativo:
		qtd = sets().itens_equipados(equipados).size()
	var bonus: Dictionary = {}
	if ativo and tier > 0:
		bonus = _escalar_por_r(_bonus_base(tier), raridade)
	var res := {
		"tier": tier,
		"r": raridade,
		"qtd": qtd,
		"bonus": bonus,
		"produto": int(combo.get("produto", 0)),
		"ativo": ativo,
		"quantidade": tier,
		"raridade": raridade,
		"pecas": qtd,
		"origem_bonus": origem_bonus(),
		"regra": "v99 seção 2.4",
	}
	_publicar_se_mudou(res)
	return res


func aplicar_em_stats(stats: Dictionary, equipados: Dictionary = {}) -> Dictionary:
	var out: Dictionary = stats.duplicate(true)
	var calc := calcular(equipados)
	var bonus: Dictionary = calc.get("bonus", {})
	if bonus.is_empty() or not bool(calc.get("ativo", false)):
		return out
	for pct_key in PCT_PARA_STAT:
		if not bonus.has(pct_key):
			continue
		var pct := float(bonus[pct_key])
		for stat_key in PCT_PARA_STAT[pct_key]:
			if not out.has(stat_key):
				continue
			var atual: Variant = out[stat_key]
			if atual is int or atual is float:
				var novo := float(atual) * (1.0 + pct)
				out[stat_key] = int(roundf(novo)) if atual is int or float(atual) >= 1.0 else novo
	for flat_key in FLAT_PARA_STAT:
		if not bonus.has(flat_key):
			continue
		var flat := float(bonus[flat_key])
		for stat_key in FLAT_PARA_STAT[flat_key]:
			if not out.has(stat_key):
				if str(flat_key) == "vida":
					out[stat_key] = 0
				else:
					continue
			var atual_f: Variant = out[stat_key]
			if atual_f is int or atual_f is float:
				var somado := float(atual_f) + flat
				if str(stat_key) == "crit" and float(atual_f) < 1.0:
					out[stat_key] = somado
				else:
					out[stat_key] = int(roundf(somado)) if atual_f is int or float(atual_f) >= 1.0 else somado
	return out


func _assinatura(res: Dictionary) -> String:
	return "%s|%s|%s|%s|%s" % [
		str(res.get("tier", 0)),
		str(res.get("r", 0)),
		str(res.get("qtd", 0)),
		str(res.get("produto", 0)),
		str(res.get("ativo", false)),
	]


func _publicar_se_mudou(res: Dictionary) -> void:
	var agora := _assinatura(res)
	var antes := _assinatura(_ultimo) if not _ultimo.is_empty() else ""
	_ultimo = res.duplicate(true)
	if agora != antes:
		set_mudou.emit(res.duplicate(true))
		bonus_mudou.emit(res.get("bonus", {}))
