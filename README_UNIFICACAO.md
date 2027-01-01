# Unificação — Último Refúgio

Guia curto da consolidação dos painéis. O detalhe, o índice e o checklist estão em `STATUS_UNIFICACAO.md`.

Esta preparação não altera código do jogo. O mapa oficial continua em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. A pasta `docs/mapa/` não existe.

## Regra permanente do Lobby

Nunca criar ou substituir o lobby. O único lobby jogável é `scenes/lobby/Lobby.tscn`: altar 3D com botões flutuantes estilo AR. Forja, Oficina, Herói, Mochila, Modos, Loja e Habilidades abrem como overlay com cerca de 30% de transparência (alpha 0.70) por cima desse altar, ligados aos botões que já existem.

A primeira entrega do PR #57 desviou esse altar. A correção publicada em `9b5370d` mantém o Lobby Altar. LOJA abre a Loja original. HERÓI abre o overlay do personagem. A Oficina abre por `AbrirOficina` e `OficinaBtn`. O mapa botão → painel da unificação está em `LobbyPainelRouter.ROTAS_UNIFICACAO` e no status.

## Regra do mapa

Só a branch `cursor/ui-status-unificacao` edita o mapa. As outras frentes não mexem nesse arquivo, para não gerar conflito entre branches.

Cada mudança de UI entra como uma linha curta começando com asterisco, junto ao item correspondente. O texto original do jogo não se reescreve nem se apaga. Exemplo: `*Implementado abertura do painel Oficina a partir do Lobby Altar com 30% de transparência.`

As cores 🟢/🟡/🔴 já estão no mapa real, uma linha `Status:` por item, sem reescrever o texto do jogo. O caminho `docs/mapa/` não existe; o arquivo colorido é `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. Quando uma frente publicar mudança nova, o asterisco correspondente é acrescentado nesta branch. A correção do PR #57 foi publicada em `9b5370d` e já está marcada no mapa.

## Organização

A base atual é `cursor/integracao-lobby-forja-economia-e6e7`. Os painéis novos estão em branches separadas:

| Frente | Branch | Onde está o painel |
|---|---|---|
| Oficina e roteador do Lobby | `cursor/ui-paineis-funcionais` | `scenes/ui/Oficina.tscn`, `scripts/ui/LobbyPainelRouter.gd` |
| Herói | `cursor/ui-painel-heroi` | `scenes/ui/HeroPanel.tscn`, `scripts/ui/HeroPanel.gd`. Base do PR: `cursor/ui-paineis-funcionais`. Só entra depois do #57. |
| Loja | `cursor/ui-loja` | `scenes/ui/loja/`, `scripts/ui/loja/` |
| Forja | `cursor/ui-forja` | `scenes/ui/forja/`, `scripts/ui/forja/` |
| Mochila | `cursor/ui-mochila` | `scenes/ui/mochila/`, `scripts/ui/mochila/` |
| Habilidades | `cursor/ui-habilidades` | `scenes/ui/habilidades/`, `scripts/ui/habilidades/` |
| Modos | `cursor/ui-modos-jogo` | `scenes/ui/modos/`, `scripts/ui/modos/` |
| Capturas | `cursor/ui-capturas` | `docs/referencias/capturas_estado_atual/`. PR #65. Não é painel e não altera o Lobby. |

A Forja antiga segue em `scenes/forge/Forge.tscn` e `ui/forja/`. A Mochila jogável de hoje ainda é `scenes/ui/Bag.tscn`, aberta pela aba `mochila` de `ui/lobby/lobby_tabs.gd`. O painel novo do PR #58 não liga o Lobby.

Forja Normal é o nome real do aprimoramento +1 a +12 (`scripts/ui/ForgeUI.gd`). Não existe “Forja Anorma”. A Forja Espiritual do mapa (§3.8–§3.11) é a aba `forja_espiritual` do Lobby Altar, não o painel do #62.

Hoje coexistem dois painéis Herói: `Heroi.tscn` do #57 e `HeroPanel.tscn` do #64. O botão HERÓI ainda abre o do #57. Na unificação fica o `HeroPanel` do #64, e o roteador passa a chamar `HeroPanelFactory.open_overlay`. O seletor que fica é `HeroClassSelect`, com as 6 classes; o seletor das Habilidades cede a ele. A referência usada é `docs/referencias/p4_heroi_personagem.png`. `05_heroi_personagem.png` não existe.

Os managers ficam em `scripts/systems/`. O autoload da forja chama-se `ForgeSys`.

## Abrir e testar

1. Godot 4.8, renderer Forward+.
2. Importar a pasta do projeto.
3. A cena principal é `scenes/MainMenu.tscn`. O Lobby é `scenes/lobby/Lobby.tscn`.

```bash
godot --headless --path . --check-only --script scripts/ui/mochila/mochila_panel.gd
godot --headless --path . -s res://scenes/ui/mochila/validate_mochila_panel.gd
```

Na worktree limpa do commit `85ef2c2`, esse validador deu 45 pass, 0 fail. Ele não abre o Lobby.

## Como testar os painéis após a unificação

```bash
godot --headless --path . --import
godot --headless --path . --check-only --script res://scripts/ui/loja/loja_mercado_panel.gd
godot --headless --path . -s res://scenes/ui/validate_loja_mercado.gd
godot --headless --path . -s res://scenes/ui/validate_oficina_heroi.gd
godot --headless --path . -s res://scenes/ui/validate_hero_panel.gd
godot --headless --path . -s res://scenes/ui/forja/validate_forja_panel.gd
godot --headless --path . -s res://scenes/ui/mochila/validate_mochila_panel.gd
godot --headless --path . -s res://scenes/ui/habilidades/validate_habilidades_panel.gd
godot --headless --path . -s res://scenes/ui/modos/validate_modos_jogo.gd
```

Preview da Loja, com display: `godot --path . --scene res://scenes/ui/loja/LojaPreview.tscn`. Os outros previews e o parse de cada script estão no status.

Já reexecutados: #57 corrigido 52/0, #58 45/0, #59 44 OK, #60 48/0, #61 40/0, #64 39/0. O #62 não repetiu 88/0. No Lobby, LOJA abre a Loja e a aba Oficina abre a Oficina. O seletor de classe do #61 deve unificar com o do Herói.

## Ligar um painel novo ao Lobby

O botão já existe no Lobby Altar. O painel entra como overlay. A cena do lobby não muda.

| Botão existente | Unificação |
|---|---|
| `NavTab_jogar`, `Tab_jogar`, `NavLutar`, `NavAbrirModos` | Modos, `modos_jogo_factory.gd` (#59) |
| `NavTab_heroi`, `Tab_heroi` | Herói, `HeroPanelFactory` (#64) |
| `NavTab_itens`, `Tab_mochila` | Mochila, `mochila_factory.gd` (#58) |
| `NavTab_loja`, `Tab_loja` | Loja, `loja_factory.gd` (#60) |
| `NavTab_forja`, `Tab_ferreiro`, `NavForjar` | Forja Normal, `forja_factory.gd` (#62) |
| `Tab_habilidades` | Habilidades, `habilidades_factory.gd` (#61) |
| `AbrirOficina`, `OficinaBtn` | Oficina. A aba Oficina da Loja chama `open_oficina` |
| `Tab_forja_espiritual` | Continua a aba Forja Espiritual do altar |

O botão ITENS é `NavTab_itens`. Hoje ele abre a Bag antiga. O painel novo entra pelo roteador, no padrão do #57, ou pela factory isolada do #58.

```gdscript
const MochilaFactory := preload("res://scripts/ui/mochila/mochila_factory.gd")

func abrir_mochila(host: Node, itens: Array) -> Control:
	return MochilaFactory.open_overlay(host, itens)
```

1. O painel expõe `setup_as_overlay(host)` e um sinal de fechar (`closed` ou `close_requested`).
2. O roteador instancia o painel no clique, guarda a instância e fecha o painel anterior.
3. LOJA abre a Loja. A aba Oficina da Loja emite `open_workshop_requested` e o roteador abre a Oficina.
4. O painel emite o pedido; o adaptador chama o manager. A tabela está na seção G do status.
5. `Bag.tscn` só sai depois que a Mochila nova cobrir o que a Bag antiga ainda faz.

O snippet completo está na seção J do status.

## Tema, referências e mapa

- Pedido visual: cerca de 30% de transparência, alpha **0.70**.
- Tema antigo da base: `ui/theme/panel_theme.gd`, alpha **0.30**. O binder ainda aplica 0.30 na Bag e no `CharacterEquipment`.
- Painéis novos: alpha 0.70, cada frente com tema próprio. O candidato a tema único é `themes/painel_overlay.tres` + `scripts/ui/PainelTema.gd`. A Mochila usa `themes/mochila_theme.tres`, também 0.70.
- Prints reais: `docs/referencias/p1_loja_oficina_materiais.png` até `p8_jogar_modos.png`. A pasta `docs/referencias/ui_prints/` não existe. A Mochila usa `p5_itens_meuset.png` e `p6_itens_meuset_equipamentos.png`.
- Capturas do estado atual, só no PR #65: `docs/referencias/capturas_estado_atual/` (`lobby_altar`, `mochila_inventario`, `heroi_stats`, `loja`, `forja_espiritual`, `forja_anorma`) e o README dessa pasta. O arquivo `forja_anorma.png` mostra a Forja Normal. O único lobby jogável continua `scenes/lobby/Lobby.tscn`.
- Mapa: `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. Os asteriscos marcam o que a UI já mostrou. As cores 🟢/🟡/🔴 já estão aplicadas. `docs/mapa/` não existe.

## Continuar depois da unificação

1. Painel em `scenes/ui/<painel>/` e `scripts/ui/<painel>/`. Validate em pasta de ferramentas, quando ela existir.
2. Não editar systems, data nem `project.godot` numa tarefa só de UI, salvo API marcada como falta na seção G.
3. Validar com import headless, validate do painel e o aceite do Lobby. Conferir alpha 0.70 no painel aberto.
4. Documentar a frente em `CHANGELOG_UI.md` e atualizar `STATUS_UNIFICACAO.md` com o que foi medido.
5. Referências em `docs/referencias/p1` a `p8`. As capturas do #65 ficam em `docs/referencias/capturas_estado_atual/` quando essa branch entrar.

## Dependências

Prints em `docs/referencias/p1` a `p8`. Fontes em `ui/forja/fontes/`. Ícones de modo, material e moeda em `ui/icons/r/`. O tema candidato é `themes/painel_overlay.tres`, só no #57. Faltam arquivos próprios de Fragmento Menor, Médio e Maior. A tabela completa está no status.

## Próximos passos recomendados após a unificação

1. Manter o Lobby Altar e ligar os botões existentes: LOJA abre a Loja; a aba Oficina abre a Oficina; os outros painéis entram como overlay.
2. Ligar os sinais aos managers. Venda de material e quebra esperam API.
3. Tirar os mocks e validar o Lobby.
4. Só depois: tema único, ícones e polimento visual.
5. Se o estado de um item mudar, atualizar a linha `Status:` no mapa, sem reescrever as regras.

Ordem de merge final: #57, rebase e merge do #64, #60, #62, #58, #61, #59. O #64 só entra depois do #57, e o rebase conserva o roteador de `9b5370d`. O #65 pode entrar fora dessa fila. Em nenhum passo se cria ou se substitui o lobby. O mapa continua em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`.

## Como o usuário pode validar o progresso atual

Abrir os PRs #63, #57, #64, #60, #62, #58, #61, #59 e #65 e olhar as capturas no corpo de cada um. Em cada branch, depois do import headless, rodar o `validate_*.gd` listado no status. No #57, abrir `scenes/lobby/Lobby.tscn`: o altar e os medalhões AR continuam, LOJA abre a Loja original e HERÓI abre o overlay. Os outros painéis novos ainda não estão ligados ao Lobby. Os comandos git da unificação estão na seção D do status.
