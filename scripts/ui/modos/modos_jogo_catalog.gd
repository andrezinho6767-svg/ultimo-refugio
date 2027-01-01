extends RefCounted
## Catálogo único do painel de Modos de Jogo.
## Nomes e descrições curtas vêm da lista informativa (data/modes.json, mapa v99 §5 e docs de navegação).
## Não lê nem altera scripts/systems/.

const ICON_ROOTS: PackedStringArray = ["res://ui/icons/r", "res://assets/icons/r"]
const ICON_EXTS: PackedStringArray = [".webp", ".png"]

## Ordem de exibição do painel. Um único lugar para id, nome, descrição, ícone e texto do botão.
const MODOS: Array[Dictionary] = [
	{
		"id": "campanha",
		"nome": "Campanha",
		"descricao": "Progressão linear de cerca de 300 fases, com chefes e acampamento de ondas.",
		"icone": "modo_campanha",
		"botao": "Entrar",
	},
	{
		"id": "sobrevivencia",
		"nome": "Sobrevivência",
		"descricao": "Ondas infinitas, sem limite de fases.",
		"icone": "modo_sobrevivencia",
		"botao": "Entrar",
	},
	{
		"id": "arena",
		"nome": "Arena",
		"descricao": "Combate contra rivais, com limite diário e ranking.",
		"icone": "modo_arena",
		"botao": "Entrar",
	},
	{
		"id": "torre",
		"nome": "Torre do Abismo",
		"descricao": "300 andares progressivos, com chefe a cada 10 andares.",
		"icone": "modo_torre",
		"botao": "Entrar",
	},
	{
		"id": "titan",
		"nome": "Titã Imortal",
		"descricao": "Superchefe. O prêmio vem do dano causado em cada tentativa.",
		"icone": "modo_titan",
		"botao": "Entrar",
	},
	{
		"id": "ascensao",
		"nome": "Ascensão",
		"descricao": "10 cavernas em sequência, 360 segundos, com escudo.",
		"icone": "modo_ascensao",
		"botao": "Entrar",
	},
	{
		"id": "mundo",
		"nome": "Mundo Aberto",
		"descricao": "Exploração livre. A entrada gasta energia de exploração.",
		"icone": "modo_mundo",
		"botao": "Entrar",
	},
]


static func modos() -> Array[Dictionary]:
	return MODOS.duplicate(true)


static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for modo in MODOS:
		out.append(str(modo.get("id", "")))
	return out


static func por_id(mode_id: String) -> Dictionary:
	for modo in MODOS:
		if str(modo.get("id", "")) == mode_id:
			return modo.duplicate(true)
	return {}


static func nome(mode_id: String) -> String:
	var modo := por_id(mode_id)
	if modo.is_empty():
		return mode_id.capitalize()
	return str(modo.get("nome", mode_id))


static func icone(mode_id: String) -> Texture2D:
	var modo := por_id(mode_id)
	var arquivo := str(modo.get("icone", ""))
	if arquivo == "":
		return null
	for root in ICON_ROOTS:
		for ext in ICON_EXTS:
			var path := "%s/%s%s" % [root, arquivo, ext]
			if ResourceLoader.exists(path):
				return load(path) as Texture2D
	return null
