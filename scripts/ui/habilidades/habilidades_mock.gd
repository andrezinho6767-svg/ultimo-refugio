extends RefCounted
## Catálogo placeholder do painel de Habilidades.
## Nomes das classes e das skills vêm do mapa v99 / data/habilidades.json, só como mock de UI.
## O 4º slot ativo é placeholder: o mapa atual lista 3 ativas + 1 passiva.
## Systems deve substituir estes dados via set_class_skills().

const MIN_LEVEL := 0
const MAX_LEVEL := 3
const ACTIVE_SLOT_COUNT := 4
const PASSIVE_SLOT_COUNT := 1

const CLASS_ORDER: PackedStringArray = [
	"warrior", "trojan", "archer", "taoist", "ninja", "monk"
]

const CLASS_LABELS := {
	"warrior": "Guerreiro",
	"trojan": "Troiano",
	"archer": "Arqueiro",
	"taoist": "Taoísta",
	"ninja": "Ninja",
	"monk": "Monge",
}

const SLOT_LABELS := {
	"ofensiva": "Ofensiva",
	"defensiva": "Defensiva",
	"mobilidade": "Mobilidade",
	"especial": "Especial",
	"passiva": "Passiva",
}

## Níveis iniciais mistos para o preview mostrar 0–3 e o botão travado no máximo.
const _SKILLS := {
	"warrior": [
		{"id": "golpe_do_dragao", "nome": "Golpe do Dragão", "slot": "ofensiva", "tipo": "ativa", "nivel": 1,
			"descricao": "Golpe em área à frente do Guerreiro. Placeholder visual; o efeito real vem de systems."},
		{"id": "muralha_de_bronze", "nome": "Muralha de Bronze", "slot": "defensiva", "tipo": "ativa", "nivel": 0,
			"descricao": "Reduz o dano recebido por alguns segundos. Placeholder visual; o efeito real vem de systems."},
		{"id": "investida", "nome": "Investida", "slot": "mobilidade", "tipo": "ativa", "nivel": 2,
			"descricao": "Avanço curto na direção do alvo. Placeholder visual; o efeito real vem de systems."},
		{"id": "warrior_especial", "nome": "Rugido do Leão", "slot": "especial", "tipo": "ativa", "nivel": 3,
			"descricao": "Quarto slot ativo reservado. Nome placeholder até systems definir a habilidade."},
		{"id": "vigor_do_general", "nome": "Vigor do General", "slot": "passiva", "tipo": "passiva", "nivel": 1,
			"descricao": "Passiva de vida do Guerreiro. Placeholder visual; o bônus real vem de systems."},
	],
	"trojan": [
		{"id": "ciclone_duplo", "nome": "Ciclone Duplo", "slot": "ofensiva", "tipo": "ativa", "nivel": 2,
			"descricao": "Cortes giratórios em área. Placeholder visual; o efeito real vem de systems."},
		{"id": "guarda_cruzada", "nome": "Guarda Cruzada", "slot": "defensiva", "tipo": "ativa", "nivel": 1,
			"descricao": "Postura defensiva com as duas lâminas. Placeholder visual; o efeito real vem de systems."},
		{"id": "salto_feroz", "nome": "Salto Feroz", "slot": "mobilidade", "tipo": "ativa", "nivel": 0,
			"descricao": "Salto ofensivo até o alvo. Placeholder visual; o efeito real vem de systems."},
		{"id": "trojan_especial", "nome": "Lâminas Gêmeas", "slot": "especial", "tipo": "ativa", "nivel": 3,
			"descricao": "Quarto slot ativo reservado. Nome placeholder até systems definir a habilidade."},
		{"id": "furia_dupla", "nome": "Fúria Dupla", "slot": "passiva", "tipo": "passiva", "nivel": 0,
			"descricao": "Passiva de ataque do Troiano. Placeholder visual; o bônus real vem de systems."},
	],
	"archer": [
		{"id": "chuva_de_flechas", "nome": "Chuva de Flechas", "slot": "ofensiva", "tipo": "ativa", "nivel": 0,
			"descricao": "Saraivada em área no ponto marcado. Placeholder visual; o efeito real vem de systems."},
		{"id": "veu_de_folhas", "nome": "Véu de Folhas", "slot": "defensiva", "tipo": "ativa", "nivel": 1,
			"descricao": "Véu que reduz o dano recebido. Placeholder visual; o efeito real vem de systems."},
		{"id": "recuo_agil", "nome": "Recuo Ágil", "slot": "mobilidade", "tipo": "ativa", "nivel": 2,
			"descricao": "Recuo rápido para manter distância. Placeholder visual; o efeito real vem de systems."},
		{"id": "archer_especial", "nome": "Flecha Perfurante", "slot": "especial", "tipo": "ativa", "nivel": 1,
			"descricao": "Quarto slot ativo reservado. Nome placeholder até systems definir a habilidade."},
		{"id": "mira_serena", "nome": "Mira Serena", "slot": "passiva", "tipo": "passiva", "nivel": 3,
			"descricao": "Passiva de crítico do Arqueiro. Placeholder visual; o bônus real vem de systems."},
	],
	"taoist": [
		{"id": "tempestade_de_selos", "nome": "Tempestade de Selos", "slot": "ofensiva", "tipo": "ativa", "nivel": 1,
			"descricao": "Selos espirituais em área. Placeholder visual; o efeito real vem de systems."},
		{"id": "escudo_arcano", "nome": "Escudo Arcano", "slot": "defensiva", "tipo": "ativa", "nivel": 3,
			"descricao": "Escudo que reduz o dano recebido. Placeholder visual; o efeito real vem de systems."},
		{"id": "passo_etereo", "nome": "Passo Etéreo", "slot": "mobilidade", "tipo": "ativa", "nivel": 0,
			"descricao": "Deslocamento curto entre selos. Placeholder visual; o efeito real vem de systems."},
		{"id": "taoist_especial", "nome": "Selo do Trovão", "slot": "especial", "tipo": "ativa", "nivel": 2,
			"descricao": "Quarto slot ativo reservado. Nome placeholder até systems definir a habilidade."},
		{"id": "fluxo_espiritual", "nome": "Fluxo Espiritual", "slot": "passiva", "tipo": "passiva", "nivel": 1,
			"descricao": "Passiva de ataque do Taoísta. Placeholder visual; o bônus real vem de systems."},
	],
	"ninja": [
		{"id": "leque_de_sombras", "nome": "Leque de Sombras", "slot": "ofensiva", "tipo": "ativa", "nivel": 2,
			"descricao": "Lâminas em leque à frente. Placeholder visual; o efeito real vem de systems."},
		{"id": "cortina_de_fumaca", "nome": "Cortina de Fumaça", "slot": "defensiva", "tipo": "ativa", "nivel": 0,
			"descricao": "Cortina que reduz o dano recebido. Placeholder visual; o efeito real vem de systems."},
		{"id": "passo_fantasma", "nome": "Passo Fantasma", "slot": "mobilidade", "tipo": "ativa", "nivel": 1,
			"descricao": "Passo rápido pelas sombras. Placeholder visual; o efeito real vem de systems."},
		{"id": "ninja_especial", "nome": "Clone Sombrio", "slot": "especial", "tipo": "ativa", "nivel": 0,
			"descricao": "Quarto slot ativo reservado. Nome placeholder até systems definir a habilidade."},
		{"id": "lamina_silenciosa", "nome": "Lâmina Silenciosa", "slot": "passiva", "tipo": "passiva", "nivel": 2,
			"descricao": "Passiva de velocidade do Ninja. Placeholder visual; o bônus real vem de systems."},
	],
	"monk": [
		{"id": "palma_do_vazio", "nome": "Palma do Vazio", "slot": "ofensiva", "tipo": "ativa", "nivel": 1,
			"descricao": "Palma de chi em área. Placeholder visual; o efeito real vem de systems."},
		{"id": "sino_dourado", "nome": "Sino Dourado", "slot": "defensiva", "tipo": "ativa", "nivel": 2,
			"descricao": "Sino que reduz o dano recebido. Placeholder visual; o efeito real vem de systems."},
		{"id": "salto_da_garca", "nome": "Salto da Garça", "slot": "mobilidade", "tipo": "ativa", "nivel": 0,
			"descricao": "Salto leve até o alvo. Placeholder visual; o efeito real vem de systems."},
		{"id": "monk_especial", "nome": "Onda de Chi", "slot": "especial", "tipo": "ativa", "nivel": 1,
			"descricao": "Quarto slot ativo reservado. Nome placeholder até systems definir a habilidade."},
		{"id": "corpo_iluminado", "nome": "Corpo Iluminado", "slot": "passiva", "tipo": "passiva", "nivel": 0,
			"descricao": "Passiva de defesa do Monge. Placeholder visual; o bônus real vem de systems."},
	],
}


static func class_ids() -> PackedStringArray:
	return CLASS_ORDER


static func class_label(class_id: String) -> String:
	var key := class_id.to_lower()
	return str(CLASS_LABELS.get(key, class_id.capitalize()))


static func slot_label(slot_id: String) -> String:
	return str(SLOT_LABELS.get(slot_id, slot_id.capitalize()))


static func clamp_level(level: int) -> int:
	return clampi(level, MIN_LEVEL, MAX_LEVEL)


static func skills_for(class_id: String) -> Array[Dictionary]:
	var key := class_id.to_lower()
	var rows: Array[Dictionary] = []
	if not _SKILLS.has(key):
		return rows
	for item in _SKILLS[key]:
		rows.append(copy_skill(item as Dictionary))
	return rows


static func default_catalog() -> Dictionary:
	var catalog := {}
	for class_id in CLASS_ORDER:
		catalog[class_id] = skills_for(class_id)
	return catalog


static func split_slots(skills: Array) -> Dictionary:
	var active: Array[Dictionary] = []
	var passive: Array[Dictionary] = []
	for item in skills:
		if not (item is Dictionary):
			continue
		var row := copy_skill(item as Dictionary)
		if str(row.get("tipo", "")) == "passiva" or str(row.get("slot", "")) == "passiva":
			passive.append(row)
		else:
			active.append(row)
	return {"active": active, "passive": passive}


static func find_skill(skills: Array, skill_id: String) -> Dictionary:
	for item in skills:
		if item is Dictionary and str((item as Dictionary).get("id", "")) == skill_id:
			return copy_skill(item as Dictionary)
	return {}


static func copy_skill(src: Dictionary) -> Dictionary:
	var tipo := str(src.get("tipo", "ativa"))
	var slot := str(src.get("slot", "especial" if tipo != "passiva" else "passiva"))
	if tipo == "passiva":
		slot = "passiva"
	return {
		"id": str(src.get("id", "")),
		"nome": str(src.get("nome", "—")),
		"descricao": str(src.get("descricao", "")),
		"slot": slot,
		"tipo": "passiva" if tipo == "passiva" or slot == "passiva" else "ativa",
		"nivel": clamp_level(int(src.get("nivel", 0))),
	}
