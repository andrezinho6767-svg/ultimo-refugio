# Changelog de UI

Registro das frentes visuais. Não substitui o `CHANGELOG.md` principal.

## Painel Modos de Jogo

Estrutura base isolada do painel de modos. Não altera o Lobby, o painel antigo em `ui/modos/` nem o tema compartilhado.

### O que entrou
- Cena instanciável `scenes/ui/modos/ModosJogoPanel.tscn` com script `scripts/ui/modos/modos_jogo_panel.gd`.
- Catálogo único em `scripts/ui/modos/modos_jogo_catalog.gd`: Campanha, Sobrevivência, Arena, Torre do Abismo, Titã Imortal, Ascensão e Mundo Aberto, com nome e descrição curta da lista informativa.
- Grade consistente de cartões (ícone, nome, descrição curta e botão Entrar), em duas colunas no desktop e uma no estreito. O último modo ocupa a linha inteira. Layout próprio, sem copiar o print de referência.
- Cada botão emite `mode_selected(mode_id)` e mostra o placeholder **Em breve**.
- Fundo do painel com ~30% de transparência (`alpha 0.70`) e botão Fechar (também Esc). Margens compactas para os sete cartões caberem em 1280×720, com a barra superior do Lobby ainda visível.
- Tema próprio em `themes/modos_jogo_theme.tres` e `scripts/ui/modos/modos_jogo_theme.gd`. Unificar depois com o tema compartilhado do Lobby.
- Fábrica `scripts/ui/modos/modos_jogo_factory.gd` pronta para o Lobby instanciar o overlay numa `CanvasLayer` (layer 24, acima do HUD).
- Cena de prévia `scenes/ui/modos/ModosJogoPreview.tscn` para abrir o painel sem o Lobby.

### Como testar
```
godot --headless --path . --script res://scenes/ui/modos/validate_modos_jogo.gd
godot --path . --scene res://scenes/ui/modos/ModosJogoPreview.tscn
```

### Como ligar ao Lobby (depois, em outra frente)
Não conectar nesta branch. Quando a frente do Lobby estiver livre:

```
const ModosJogoFactory := preload("res://scripts/ui/modos/modos_jogo_factory.gd")

func _abrir_modos() -> void:
	# `self` pode ser o Lobby (Node3D) ou outro host. A fábrica cria a CanvasLayer.
	var painel := ModosJogoFactory.open_overlay(self)
	if painel == null:
		return
	if not painel.mode_selected.is_connected(_on_modo_escolhido):
		painel.mode_selected.connect(_on_modo_escolhido)
	if not painel.closed.is_connected(_on_modos_fechado):
		painel.closed.connect(_on_modos_fechado)

func _on_modo_escolhido(mode_id: String) -> void:
	# Entrada real do modo. Hoje o painel só mostra "Em breve".
	pass

func _on_modos_fechado() -> void:
	pass
```

A fábrica evita duplicar o painel se `ModosJogoPanel` já estiver no host. `close_overlay(host)` remove o overlay.

### Pendências
- Ligar o botão JOGAR / Modos do Lobby a esta cena.
- Trocar o placeholder **Em breve** pela entrada real de cada modo.
- Unificar `themes/modos_jogo_theme.tres` com o tema compartilhado (~30% de transparência).
- Possível conflito de merge em `CHANGELOG_UI.md` se as frentes Oficina e Herói também criarem este arquivo.
