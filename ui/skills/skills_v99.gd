extends RefCounted
## Tabelas da seção 1.2 do mapa v99 (docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md
## na branch cursor/integracao-lobby-forja-economia-e6e7). Não altera data/*.json.

const MISSING := "—"
const MIN_LEVEL := 0
const MAX_LEVEL := 3
const SLOT_COUNT := 4
const POINT_COST := 1

## Skill points = nível_da_conta + 2 − soma_de_todos_os_níveis_de_skill
const POINTS_BASE := 2

const CLASS_ORDER: PackedStringArray = ["warrior", "trojan", "archer", "taoist", "ninja", "monk"]
const CLASS_PT := {
	"warrior": "Guerreiro",
	"trojan": "Troiano",
	"archer": "Arqueiro",
	"taoist": "Taoísta",
	"ninja": "Ninja",
	"monk": "Monge",
}

## Índice 0 Ofensiva, 1 Defensiva, 2 Mobilidade, 3 Passiva.
const TYPE_NAMES: PackedStringArray = ["Ofensiva", "Defensiva", "Mobilidade", "Passiva"]
const TYPE_ENERGY: Array[int] = [35, 30, 20, 0]
const TYPE_CD: Array[float] = [6.0, 12.0, 4.0, 0.0]

## Efeito por nível 0/1/2 da tabela de tipos. Nível 3 não está na tabela.
const OFFENSE_DMG: Array[float] = [3.0, 4.5, 6.0]
const OFFENSE_AREA: Array[int] = [100, 135, 180]
const DEFENSE_REDUCE: Array[int] = [60, 70, 80]
const DEFENSE_DURATION: Array[int] = [3, 4, 5]
const MOVE_DISTANCE: Array[int] = [90, 130, 180]

const SKILL_NAMES := {
	"warrior": ["Golpe do Dragão", "Muralha de Bronze", "Investida", "Vigor do General"],
	"trojan": ["Ciclone Duplo", "Guarda Cruzada", "Salto Feroz", "Fúria Dupla"],
	"archer": ["Chuva de Flechas", "Véu de Folhas", "Recuo Ágil", "Mira Serena"],
	"taoist": ["Tempestade de Selos", "Escudo Arcano", "Passo Etéreo", "Fluxo Espiritual"],
	"ninja": ["Leque de Sombras", "Cortina de Fumaça", "Passo Fantasma", "Lâmina Silenciosa"],
	"monk": ["Palma do Vazio", "Sino Dourado", "Salto da Garça", "Corpo Iluminado"],
}

## Passivas: valores nos níveis 1/2/3. Nível 0 = sem bônus listado.
const PASSIVES := {
	"warrior": {"attr": "vida", "values": [40, 80, 140], "unit": ""},
	"trojan": {"attr": "ataque %", "values": [6, 12, 20], "unit": "%"},
	"archer": {"attr": "crítico %", "values": [6, 12, 20], "unit": "%"},
	"taoist": {"attr": "ataque %", "values": [6, 12, 20], "unit": "%"},
	"ninja": {"attr": "velocidade", "values": [10, 20, 35], "unit": ""},
	"monk": {"attr": "defesa", "values": [10, 20, 35], "unit": ""},
}


static func class_ids() -> PackedStringArray:
	return CLASS_ORDER


static func class_label(class_id: String) -> String:
	return str(CLASS_PT.get(class_id, class_id.capitalize()))


static func skill_names(class_id: String) -> PackedStringArray:
	var raw: Variant = SKILL_NAMES.get(class_id, [])
	var out: PackedStringArray = []
	if raw is Array:
		for n in raw:
			out.append(str(n))
	while out.size() < SLOT_COUNT:
		out.append(MISSING)
	return out


static func type_name(index: int) -> String:
	if index < 0 or index >= TYPE_NAMES.size():
		return MISSING
	return TYPE_NAMES[index]


static func energy_of(index: int) -> String:
	if index < 0 or index >= TYPE_ENERGY.size():
		return MISSING
	return str(TYPE_ENERGY[index])


static func cooldown_of(index: int) -> String:
	if index < 0 or index >= TYPE_CD.size():
		return MISSING
	return str(TYPE_CD[index])


static func effect_at(class_id: String, index: int, level: int) -> String:
	var lv := clampi(level, MIN_LEVEL, MAX_LEVEL)
	match index:
		0:
			if lv <= 2:
				var extra := " · explosão elemental" if lv == 2 else ""
				return "Dano em área %sx · alcance %d%s" % [str(OFFENSE_DMG[lv]), OFFENSE_AREA[lv], extra]
			return MISSING
		1:
			if lv <= 2:
				return "Reduz %d%% do dano por %d s" % [DEFENSE_REDUCE[lv], DEFENSE_DURATION[lv]]
			return MISSING
		2:
			if lv <= 2:
				var extra := " · invulnerável 1 s" if lv == 2 else ""
				return "Avança %d%s" % [MOVE_DISTANCE[lv], extra]
			return MISSING
		3:
			return passive_effect(class_id, lv)
		_:
			return MISSING


static func passive_effect(class_id: String, level: int) -> String:
	var row: Variant = PASSIVES.get(class_id, {})
	if not (row is Dictionary):
		return MISSING
	if level <= 0:
		return "Sem bônus (nível 0)"
	var values: Array = (row as Dictionary).get("values", [])
	var idx := level - 1
	if idx < 0 or idx >= values.size():
		return MISSING
	var unit := str((row as Dictionary).get("unit", ""))
	var attr := str((row as Dictionary).get("attr", MISSING))
	var prefix := "+" if unit == "%" or attr in ["vida", "velocidade", "defesa"] else "+"
	return "%s %s%s%s" % [attr, prefix, str(values[idx]), unit]


static func tooltip_for(class_id: String, index: int, level: int) -> String:
	var names := skill_names(class_id)
	var nome := names[index] if index >= 0 and index < names.size() else MISSING
	var lv := clampi(level, MIN_LEVEL, MAX_LEVEL)
	var lines: PackedStringArray = []
	lines.append(nome)
	lines.append("Tipo: %s · Energia %s · Recarga %s s" % [type_name(index), energy_of(index), cooldown_of(index)])
	lines.append("Nível atual: %d" % lv)
	lines.append("Efeito atual: %s" % effect_at(class_id, index, lv))
	if lv >= MAX_LEVEL:
		lines.append("Próximo nível: máximo (%d)" % MAX_LEVEL)
		lines.append("Efeito no próximo nível: %s" % MISSING)
	else:
		lines.append("Próximo nível: %d" % (lv + 1))
		lines.append("Efeito no próximo nível: %s" % effect_at(class_id, index, lv + 1))
	lines.append("Custo: %d ponto de habilidade" % POINT_COST)
	lines.append("Fonte: mapa v99 §1.2")
	return "\n".join(lines)


static func upgrade_label(level: int) -> String:
	if level >= MAX_LEVEL:
		return "Nível máximo %d" % MAX_LEVEL
	return "Melhorar Nível %d → %d" % [level, level + 1]
