# Changelog UI — painéis Oficina e Herói

Branch: `cursor/ui-lobby-botoes-laterais`  
Base do PR: `cursor/integracao-lobby-forja-economia-e6e7`  
Partiu de: `cursor/ui-paineis-funcionais` (#57), com merge de #64, #58, #59, #60, #61 e #62.

Este arquivo registra só o trabalho de UI. O `CHANGELOG.md` principal não foi alterado.

## Meu Set intacto, aba Equipar e tooltip de comparação

A aba Meu Set continua com a grade, os filtros e a faixa EQUIPAMENTOS. O layout da referência p9 entrou como terceira aba, **Equipar**, no mesmo toggle: Meu Set | Bag | Equipar. O nome Equipar combina com a ação da tela, que veste o item da bag no slot. Guarda-Roupa ficaria só com aparência.

Equipar mostra os sets à esquerda, o herói com slots nas laterais e as armas embaixo, e a grade dos itens da bag compatíveis com o slot, com paginação e o botão Equipar.

O hover na Bag, no Meu Set e em Equipar abre `TooltipComparacao`: item novo, item equipado e a diferença de atributos em verde, vermelho ou cinza. O detalhe da Bag e do Meu Set repete essa comparação sem mudar o layout.

## Medalhões AR, transição e resoluções

Os medalhões usam o shader holográfico do altar, com halo, sombra e pulso leve aplicados por `MedalhaAR`.

Os overlays abrem com fade e escala em 0,15 s e fecham com o inverso, pelo `PainelTema`. Trocar de painel fecha o atual na hora, sem piscar o altar.

Os painéis se encaixam em 1024x576, 1280x720 e 1920x1080. O validador confere se medalhões e painéis cabem em cada resolução.

Não há arquivos de áudio de clique, hover, abrir ou fechar. Os ganchos ficam em `MedalhaAR` e `PainelTema`. Clique, abrir e fechar usam o som procedural já existente em `VisualUISound`. Hover fica só no gancho.

## Moedas, Crônicas, Contas e navegação

Moedas lê o saldo no `EconomyManager` e mostra, para cada moeda do mapa §11, de onde ela vem e onde é gasta. Sem histórico no save, o painel diz que nenhum movimento foi registrado.

Crônicas lista o capítulo sequencial do mapa §7.3 com progresso do `MissoesManager` quando ele responde, e os registros de lore. Sem progresso, a estrutura do mapa aparece em estado vazio.

Contas mostra perfil, nível, XP, slots de save e versão. Apagar conta continua sem sistema ligado, e o painel informa isso.

Setas e D-pad percorrem os medalhões e os itens do painel aberto. Confirmar abre e voltar fecha.

A revisão de Oficina, Loja, Modos, Habilidades e Mochila acrescentou tooltip com raridade e stats, borda de raridade na Loja e estado vazio quando a lista não tem item.

## Overlays do fluxo original, Oficina e ícones

Trajes, Loteria, Ranking e Missões abrem as cenas que já existiam (`Trajes.tscn`, `Lottery.tscn`, `Ranking.tscn`, `Missions.tscn`) como overlay sobre o lobby. Diário abre `Daily.tscn` no mesmo esquema, sem trocar de cena. Moedas, Crônicas e Contas continuam no painel de informação do altar, agora com o mesmo tema, Fechar, ESC e clique fora.

Todos esses destinos usam `PainelTema` / `themes/painel_overlay.tres`, alpha 0.70, um overlay por vez e foco ao abrir. Nenhum medalhão desta lista ficou sem destino real.

A Oficina continua sem botão no lobby. A aba Oficina da Loja abre o painel, e o Ferreiro ganhou o link Abrir Oficina na seção Gemas.

A vitrine da Loja passou a usar arte de slot para Anel de Ferro, Colar de Prata, Botas de Couro, Lâmina do Crepúsculo e Couraça de Aço, e arte de moeda para o pacote de cristais. Nenhum item da Oficina, da Mochila, da Forja ou da Loja ficou sem textura nem caiu no ícone genérico `materiais`. Continuam sem arte própria, em variante da família: consumíveis, gemas de grau 3+, caixas Rara/Épica/Lendária e os trajes listados em `data/icones_itens.json`.

O validador do lobby abre e fecha os 16 medalhões em sequência e confere que não sobra overlay nem nó no host.

## Simetria, ícones e overlays

Os medalhões ficaram 8 de cada lado. À esquerda, progressão e itens: Jogar, Herói, Habilidades, Trajes, Set, Mochila, Ferreiro e Forja Espiritual. À direita, social e meta: Loja, Moedas, Loteria, Diário, Missões, Crônicas, Ranking e Contas. O medalhão Acampamento saiu porque abria o mesmo painel de Modos que Jogar, e 17 medalhões não fecham 8/8 nem 9/9.

Cada medalhão usa um ícone próprio de `ui/icons/`: Mochila `r/gemas`, Missões `r/selo`, Diário `r/bencao`. Loteria continua com `r/caixa`.

Os overlays usam o tema base `PainelTema` / `themes/painel_overlay.tres`, alpha 0.70, Fechar no cabeçalho, ESC, clique fora e foco ao abrir. Abrir outro destino fecha o overlay atual. Os temas de Mochila, Forja, Loja, Modos e Habilidades derivam desse tema base.

`scenes/ui/Heroi.tscn` e `scripts/ui/HeroiPanel.gd` foram removidos porque nenhum código os instancia. `scenes/forge/Forge.tscn` e `ui/forja/` continuam referenciados e não foram apagados.

## Polimento do título, medalhões e Forja Espiritual

A faixa `TopARBar` do santuário ficou oculta. O topo mostra só **Último Refúgio**, moedas, nível e configurações. O chip Diário saiu do HUD e virou o medalhão `Tab_diario`. O chip Fase 1 também saiu: a escolha de fase fica em Jogar.

Os rótulos dos medalhões usam fonte 16 e contorno 3 em `MedalhaAR`. O `UiScale` deixou de tratar Loteria, Set, Mochila, Habilidades, Trajes, Missões e Ranking como títulos.

Não existe cena `Acampamento.tscn`. O mapa §5.4 descreve o modo de ondas, e o painel original de modos chama `start_endless`. O medalhão Acampamento continua abrindo o painel de Modos.

A Forja Espiritual abre a roda Compose / Evolução / Refino. Compose e Evolução de raridade chamam `ForgeSys` sem alterar systems. Evoluir estrela fica desabilitado, com aviso.

Fragmentos usam `frit0`/`frit1`/`frit2`. Consumíveis e gemas de grau 3+ usam ícones reais da mesma família em `ui/icons/`, com tint e marca.

Os painéis Herói, Meu Set e Forja ficaram alinhados às referências p4–p7, com alpha 0.70. O #65 entrou neste branch.

## Integração: medalhões laterais do Lobby Altar

O Lobby continua sendo `scenes/lobby/Lobby.tscn`. Não há lobby, menu lateral nem barra novos. O `LobbyPainelRouter` usa os medalhões AR que já existiam.

Cada medalhão lateral recebeu um ícone de `assets/icons/` / `ui/icons/`, sem mudar posição nem tamanho. O clique abre o painel correspondente como overlay com alpha ~0.70. Fechar ou ESC devolve o altar.

| Medalhão | Lado | Ícone | Painel |
|---|---|---|---|
| `Tab_jogar` Jogar | esquerda | `r/modo_campanha` | Modos (`modos_jogo_factory`) |
| `Tab_heroi` Herói | esquerda | `classes/retrato-<classe>` | Herói (`HeroPanelFactory`) |
| `Tab_loja` Loja | esquerda | `r/vender` | Loja (`loja_factory`). A aba Oficina abre a Oficina |
| `Tab_mochila` Mochila | esquerda | `r/materiais` | Mochila (`mochila_factory`) |
| `Tab_habilidades` Habilidades | esquerda | `i/tomo-x-3` | Habilidades (`habilidades_factory`) |
| `Tab_ferreiro` Ferreiro | direita | `r/aprimorar` | Forja normal, seção Aprimorar |
| `Tab_forja_espiritual` Forja Espiritual | direita | `r/modo_espiritual` | Roda Compose / Evolução / Refino |
| `Tab_loteria`, `Tab_set`, `Tab_moedas` | esquerda | `r/caixa`, `i/reliquia-x-3`, `r/ouro` | Fluxo original do altar |
| `Tab_trajes`, `Tab_cronicas`, `Tab_missoes`, `Tab_ranking`, `Tab_contas` | direita | `i/armadura-x-n2`, `i/tomo-x-1`, `r/pontos`, `r/pb`, `r/login` | Fluxo original do altar |

Decisão da Forja, pelo mapa: Ferreiro é a Forja normal (Aprimorar, Gemas, Bênção, Qualidade). Forja Espiritual abre a roda Compose, Evolução e Refino, como em `docs/referencias/p7_forja_espiritual.png`. Compose e Evolução são estrutura visual e emitem sinais placeholder.

Fragmentos Menor, Médio e Maior usam `frit0`, `frit1` e `frit2`. Consumíveis e gemas de grau 3+ não têm arte própria: o catálogo aplica tint e marca de grau sobre o ícone da mesma família. O rótulo Habilidades sobe dentro do medalhão quando a barra inferior o cobriria, sem mover o lobby.

## Barras removidas e medalhões

A barra superior de navegação e o submenu Modos saíram. Permanecem título, moedas, nível e configurações. A barra inferior também saiu: retrato, nível, vida, mana, XP, Lutar, Forjar, Acampamento e slots 1–4. Os slots do lobby só mostravam um aviso; o combate continua com `SkillBar` próprio.

Nível, vida, mana e XP passaram para a ficha de combate do painel Herói, lidos do save e do `HabilidadesManager`.

Destinos das barras e medalhões:
- JOGAR, Modos e Lutar: medalhão Jogar
- HERÓI: medalhão Herói
- ITENS / Meu Set: medalhão Set, adaptado
- LOJA: medalhão Loja
- FORJA e Forjar: medalhão Ferreiro
- JORNADA: medalhão Missões, já existente
- PRÊMIOS: medalhão Loteria, já existente
- Acampamento: medalhão novo `Tab_acampamento`, que abre os modos

Os medalhões ficaram cerca de 20% maiores, com hover, foco, pulso de clique e flutuação leve em `scripts/ui/MedalhaAR.gd`.

## Pendências que esta entrega fecha

## Correção do Lobby Altar

Os controles originais da barra e do HUD (`NavTab_*`, `NavLutar`, `NavForjar`, `NavAbrirModos`) abrem o mesmo painel do medalhão correspondente. A Oficina continua acessível pela aba Oficina da Loja.

Ícones de materiais, gemas, consumíveis e medalhões passam por `scripts/ui/IconeMaterialCatalogo.gd`, preferindo `res://ui/icons`. Oficina, Forja, Mochila, Loja e contadores usam esse catálogo.

A tela de itens segue `docs/referencias/p5_itens_meuset.png` e `p6_itens_meuset_equipamentos.png`: abas **Meu Set** e **Bag**. O botão original **ITENS** abre Meu Set. O medalhão **Mochila** abre a Bag. A pasta `docs/referencias/ui_prints/` não existe em nenhuma branch remota após `git fetch --all`; as referências usadas são as de `docs/referencias/`.

O #57 só tinha acrescentado o nó invisível `LobbyPainelRouter` em `Lobby.tscn`. Os PRs #58–#62 e #64 não alteraram o lobby. Nenhum menu paralelo precisou ser removido nesta integração.

## Correção do Lobby Altar

## Correção do Lobby Altar

A primeira entrega redirecionou o botão **LOJA** para a Oficina e reescreveu cliques da barra/medalhões. Isso desviava o Lobby Altar existente.

O Lobby principal continua sendo `scenes/lobby/Lobby.tscn`: altar 3D, herói, medalhões AR de `LobbyTabs` e HUD já presentes na base. Não há lobby novo nem lobby paralelo. O `LobbyPainelRouter` só abre overlays por cima desse altar.

- **LOJA** voltou a abrir a Loja original (`LobbyTabs.open_tab("loja")`).
- **HERÓI** abre o painel Herói como overlay; Voltar/ESC devolvem o altar.
- A Oficina abre pelos botões já existentes **AbrirOficina** (Forja) e **OficinaBtn** (Mochila), não pelo botão LOJA.
- O altar, os medalhões AR e o HUD permanecem visíveis atrás do painel translúcido.

## Mapeamento botão → painel

| Botão existente | Painel nesta branch | Unificação |
|---|---|---|
| `NavTab_heroi`, `Tab_heroi` | Herói (`scenes/ui/Heroi.tscn`) | Trocar para `HeroPanelFactory` do PR #64 |
| `AbrirOficina`, `OficinaBtn` | Oficina Pedras/Gemas/Materiais | Manter; a Loja do PR #60 deve emitir `open_workshop_requested` e chamar `open_oficina` |
| `NavTab_loja`, `Tab_loja` | Loja original da base | `scripts/ui/loja/loja_factory.gd` do PR #60 |
| `NavTab_forja`, `Tab_ferreiro`, `NavForjar` | Forja do Altar já existente | `scripts/ui/forja/forja_factory.gd` do PR #62 |
| `NavTab_itens`, `Tab_mochila` | Mochila já existente | `scripts/ui/mochila/mochila_factory.gd` do PR #58 |
| `NavTab_jogar`, `Tab_jogar`, `NavLutar` | Modos já existentes | `scripts/ui/modos/modos_jogo_factory.gd` do PR #59 |
| `Tab_habilidades` | Habilidades já existentes | `scripts/ui/habilidades/habilidades_factory.gd` do PR #61 |

As factories dos PRs #58–#62 e #64 **não** foram copiadas para esta branch. O mapa fica em `LobbyPainelRouter.ROTAS_UNIFICACAO`.

## O que foi feito

- Painel Oficina com abas Pedras, Gemas e Materiais, troca de conteúdo e aba ativa visível.
- Painel Herói reusando `CharacterEquipment`, com Voltar/ESC e sem duplicata.
- Fundo alpha **0.7** (~30% transparente) em `themes/painel_overlay.tres`.
- Compra via `EconomyManager.buy_shop_item` quando o item existe no catálogo. Fusão chama `ForgeSys` quando o método existe.

## Arquivos tocados

- `scenes/lobby/Lobby.tscn` — nó invisível `LobbyPainelRouter` sobre o altar existente
- `scenes/ui/Oficina.tscn`, `scenes/ui/Heroi.tscn`
- `scenes/ui/validate_oficina_heroi.gd`, `scenes/ui/capture_oficina_heroi.gd`
- `scripts/ui/LobbyPainelRouter.gd`, `OficinaPanel.gd`, `OficinaCatalogo.gd`, `HeroiPanel.gd`, `PainelTema.gd`
- `themes/painel_overlay.tres`
- `CHANGELOG_UI.md`

Não foram alterados `scripts/systems/`, `data/` nem `project.godot`.

## Como testar

1. Rodar `scenes/lobby/Lobby.tscn`. O altar, os medalhões AR e o HUD devem aparecer como na base.
2. **LOJA** abre a Loja original, não a Oficina.
3. **FORJA** / Ferreiro abre a Forja; **Oficina v99** abre a Oficina nova com as três abas.
4. **HERÓI** abre o painel de personagem sobre o altar.
5. **Voltar** / **ESC** fecham o overlay e devolvem o altar.

```bash
godot --headless --path . --check-only --script res://scripts/ui/OficinaPanel.gd
godot --headless --path . --check-only --script res://scripts/ui/HeroiPanel.gd
godot --headless --path . --check-only --script res://scripts/ui/LobbyPainelRouter.gd
godot --headless --path . -s res://scenes/ui/validate_oficina_heroi.gd
godot --path . -s res://scenes/ui/capture_oficina_heroi.gd
```

Resultado desta correção: parse OK nos scripts novos; `validate_oficina_heroi.gd` → 52 pass, 0 fail.

## O que falta

- Ligar as factories dos PRs #58, #59, #60, #61, #62 e #64 no roteador, sem mudar o visual do altar.
- A Loja do PR #60 deve abrir a Oficina pela aba Oficina (`open_workshop_requested`).
- Pedras +6 a +12 e gemas sem oferta no `EconomyManager`.
- Venda de materiais sem API.
- Ícones de fragmentos de item podem cair no fallback do catálogo.

## Efeito no PR #64

O #64 usa esta branch como base. Depois desta correção, **HERÓI** continua abrindo `Heroi.tscn`. O #64 pode trocar essa rota para `HeroPanelFactory` sem recriar o Lobby. `CHANGELOG_UI.md` segue sendo o arquivo compartilhado que pode conflitar.

## Blockers

Nenhum blocker impede abrir a Oficina pelos botões existentes, abrir o Herói e fechar de volta ao altar.

Nenhum blocker impede abrir, trocar abas e fechar os painéis. As pendências acima são de sistema/economia, fora das pastas permitidas nesta tarefa.

## Painel Herói

Trabalho da branch `cursor/ui-painel-heroi`, sobre a base da Oficina.

- Nova cena isolada `scenes/ui/HeroPanel.tscn` com subcenas em `scenes/ui/hero/` para a ficha de combate, a seleção de classe e o quadro de equipamentos.
- Layout alinhado à referência `docs/referencias/p4_heroi_personagem.png` (o arquivo `docs/referencias/ui_prints/05_heroi_personagem.png` ainda não está nesta base): ficha à esquerda, classes e slots no centro, ações à direita.
- Ficha de combate com Poder de Batalha e grupos Sobrevivência, Ofensivo, Mobilidade e Progresso, todos com valores placeholder.
- Quinze slots visuais (capacete, armadura, cinto, luvas, botas, arma, secundária, colar, anel, pulseira, asas, montaria, relíquia, mascote, acessório) e poses Auto / Parado / Andar / Atacar / Habilidade.
- Seleção de classe com seis cartões (Guerreiro, Troiano, Arqueiro, Taoísta, Ninja, Monge), navegação anterior/próxima e prévia do retrato.
- Sub-abas Personagem, Habilidades e Trajes. Habilidades e Trajes mostram só a estrutura visual.
- Fundo do painel com cerca de 30% de transparência (alpha 0.70), reutilizando `PainelTema` e `themes/painel_overlay.tres`. Botão Fechar e ESC ocultam o painel.
- Sem lógica de systems: valores placeholder, e os botões só emitem sinais.
- Pontos de ligação para systems: `apply_combat_sheet`, `apply_equipment`, `apply_class_state`, `select_section`, `select_slot`, `preview_class`, `open`, `close`; sinais `closed`, `section_changed`, `class_previewed`, `class_confirm_requested`, `slot_selected`, `pose_selected`, `stat_focused`, `equip_best_requested`, `unequip_all_requested`, `evolution_tree_requested`.
- `scripts/ui/HeroPanelFactory.gd` abre e fecha o overlay. O botão HERÓI do Lobby continua abrindo `Heroi.tscn` / `CharacterEquipment`, para não alterar o roteador da Oficina.
- Validação em `scenes/ui/validate_hero_panel.gd` e captura em `scenes/ui/capture_hero_panel.gd`.
- Arquivos que podem conflitar com `cursor/ui-paineis-funcionais`: `CHANGELOG_UI.md`. Os demais arquivos desta seção são novos.
>>>>>>> origin/cursor/ui-painel-heroi

## Painel Mochila

Estrutura base isolada do painel de Mochila / Inventário (Bag). Não altera o Lobby, o overlay antigo `Bag.tscn` nem a lógica de `scripts/systems/`.

### O que entrou
- Cena `scenes/ui/mochila/MochilaPanel.tscn` com grade de slots, filtros e área de detalhe.
- Slot reutilizável `scenes/ui/mochila/MochilaSlot.tscn` com estado vazio, ocupado e selecionado.
- Filtros **Todos**, **Equipamentos**, **Consumíveis** e **Materiais** (gemas entram em Materiais).
- Detalhe do item selecionado com botões placeholder **Equipar**, **Desequipar** e **Quebrar**.
- Fundo do painel com ~30% de transparência (`alpha 0.70`) em tema próprio.
- Preview isolado em `scenes/ui/mochila/MochilaPreview.tscn`.
- Slots e detalhe usam ícones já existentes em `assets/icons` / `ui/icons` via `IconCatalog`, com glifo de fallback.

### Tema próprio (unificar depois)
- `scripts/ui/mochila/mochila_theme.gd` e `themes/mochila_theme.tres`.
- Não usa `ui/theme/panel_theme.gd` nem `themes/main_theme.tres`, para não conflitar com a frente de painéis funcionais.
- Quando o tema compartilhado fechar o valor comum de transparência, unificar este recurso com ele.

### API para systems / Lobby (ainda não ligada)
Métodos:
- `set_items(items: Array)` — popula a grade com dicionários no formato do inventário (`uid`, `nome`, `categoria`, `slot`, `raridade`, `forge`, `quantidade`, `stats`, `equipado`).
- `select_item(id)`, `set_filter(filter_id)`, `open_panel()`, `close_panel()`.
- `get_selected_id()`, `get_selected_item()`, `get_items()`, `get_filter()`.

Sinais:
- `item_selected(id)`
- `item_equip_requested(id)`
- `item_unequip_requested(id)`
- `item_break_requested(id)`
- `filter_changed(filter_id)`
- `opened` / `closed`

Factory (pronta, sem chamada no Lobby):
- `MochilaFactory.instantiate_panel()`
- `MochilaFactory.open_overlay(host, items = [])`
- `MochilaFactory.close_overlay(host)`

### Como testar
```
godot --headless --path . --script res://scenes/ui/mochila/validate_mochila_panel.gd
godot --path . --scene res://scenes/ui/mochila/MochilaPreview.tscn
```

### Como ligar ao Lobby depois
1. Na aba `mochila` de `ui/lobby/lobby_tabs.gd`, trocar o factory antigo por `res://scripts/ui/mochila/mochila_factory.gd`.
2. Em `open_overlay`, chamar `set_items()` com a lista unificada do inventário (itens + materiais + gemas).
3. Conectar `item_equip_requested` / `item_unequip_requested` / `item_break_requested` aos systems (`ItemEquip`, `EquipSys`, quebra).
4. Conectar `closed` a `close_tab` do Lobby.
5. Unificar o tema de transparência com o recurso compartilhado.

Esta branch **não** faz esses passos, para não cruzar com as frentes de Lobby, Herói e Modos.

### Referências
- `docs/referencias/p5_itens_meuset.png` (aba Bag: grade à esquerda, detalhes à direita).
- `docs/referencias/p6_itens_meuset_equipamentos.png`.
- A pasta `docs/referencias/ui_prints/` não existe nesta base.

### Pendências
- Ligação real com inventário, equipamento e quebra.
- Ícones específicos por uid (hoje o slot resolve pelo slot/raridade/material do catálogo).
- Unificação do tema com os outros painéis.
- Substituição do overlay antigo da aba Mochila.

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

## Painel Loja/Mercado

Estrutura base isolada do painel da Loja. Não liga o Lobby, não altera `scripts/systems/`, `data/` nem `project.godot`. A cena antiga `scenes/ui/Shop.tscn` permanece como estava, para o fluxo atual do Lobby continuar abrindo a loja legada.

### O que entrou
- Painel overlay `scenes/ui/loja/LojaMercadoPanel.tscn` com abas **Mercado**, **Oficina**, **Loteria** e **Moedas**. A aba ativa fica destacada.
- Aba **Oficina** é só atalho: emite `open_workshop_requested`. Não importa nem edita arquivos da Oficina.
- Aba **Mercado**: grade de cards reutilizáveis (`LojaItemCard`) com nome, preço e ícone placeholder; botões **Comprar** e **Vender** emitem `buy_requested(item_id)` e `sell_requested(item_id)`.
- Aba **Loteria**: quatro caixas placeholder e botão **Sortear** (`lottery_draw_requested`).
- Aba **Moedas**: saldos, pacotes e conversões placeholder (`currency_pack_requested`, `currency_convert_requested`).
- Contadores de Ouro, Cristais, Jade e Pontos Espirituais via `set_currencies(dict)`.
- Fundo do painel com alpha **0.70** (~30% de transparência) em `themes/loja_mercado_theme.tres` e `scripts/ui/loja/loja_theme.gd`. Esse tema é próprio da Loja e deve ser unificado depois com o tema compartilhado dos outros painéis.
- Fechar pelo botão **Fechar** ou ESC (`close_requested`, `closed`).

### Arquivos
- `scenes/ui/loja/LojaMercadoPanel.tscn`
- `scenes/ui/loja/LojaItemCard.tscn`
- `scenes/ui/loja/LojaPreview.tscn`
- `scripts/ui/loja/loja_mercado_panel.gd`
- `scripts/ui/loja/loja_item_card.gd`
- `scripts/ui/loja/loja_catalog.gd`
- `scripts/ui/loja/loja_theme.gd`
- `scripts/ui/loja/loja_factory.gd`
- `scripts/ui/loja/loja_preview.gd`
- `themes/loja_mercado_theme.tres`
- `scenes/ui/validate_loja_mercado.gd`
- `scenes/ui/capture_loja_mercado.gd`

### Como testar
```
godot --headless --path . --script res://scenes/ui/validate_loja_mercado.gd
godot --path . --scene res://scenes/ui/loja/LojaPreview.tscn
```

### Como ligar ao Lobby (depois, em outra frente)
Não conectar neste PR. Quando a integração for feita:

1. Instanciar `res://scenes/ui/loja/LojaMercadoPanel.tscn` (ou `LojaFactory.open_overlay(host)`).
2. Chamar `setup_as_overlay(host)`.
3. Alimentar `set_currencies({...})`, `set_market_items([...])` e `set_sell_items([...])`.
4. Conectar:
   - `buy_requested(item_id)` / `sell_requested(item_id)` aos systems de economia/loja
   - `open_workshop_requested` para abrir o painel da Oficina
   - `lottery_draw_requested(box_id)` à Loteria
   - `currency_pack_requested(pack_id)` / `currency_convert_requested(conversion_id)` às moedas
   - `closed` para limpar o overlay
5. Trocar o atalho atual de `Shop.tscn` só nessa integração, sem misturar com as outras branches de painéis.

### Pendências
- Ligar systems (compra, venda, sorteio, pacotes, conversão).
- Ícones reais no lugar dos glyphs placeholder.
- Unificar o tema da Loja com o tema compartilhado quando as outras frentes fecharem.
- Substituir a loja legada `Shop.tscn` depois da ligação ao Lobby.

## Painel Habilidades

Estrutura base isolada do painel de Habilidades. Não liga o Lobby, não altera systems e não mexe nos outros painéis.

- Cenas novas em `scenes/ui/habilidades/`: painel, seletor de classe, slot e preview.
- Scripts novos em `scripts/ui/habilidades/`: mock local, tema próprio, seletor, slot, painel e factory de overlay.
- Tema próprio em `themes/habilidades_panel.tres` com fundo alpha 0.70 (~30% de transparência). Unificar depois com o tema compartilhado dos outros painéis.
- Seleção de classe própria (Guerreiro, Troiano, Arqueiro, Taoísta, Ninja, Monge). Trocar a classe atualiza os slots. Unificar depois com o seletor do painel Herói.
- Por classe: 4 slots ativos + 1 passiva visualmente distinta (borda violeta).
- Cada habilidade mostra nível 0–3 (texto + 3 marcas) e botão **Upar** placeholder. O botão emite sinal e fica desabilitado no nível 3. Sem lógica de systems.
- Área de detalhe com nome, tipo, nível e descrição. Dados mock locais; nomes das classes e das skills vêm do mapa v99 / `data/habilidades.json`. O 4º slot ativo é placeholder, porque o mapa atual lista 3 ativas + 1 passiva.
- Fechar pelo botão **Fechar** ou ESC. Emite `close_requested`.
- API para systems: `set_class_skills(class_id, skills)`, `set_skill_level(class_id, skill_id, level)`, `set_current_class(class_id)`, `set_skill_points(points)`, sinais `class_selected`, `skill_selected`, `skill_upgrade_requested`, `close_requested`.

### Como abrir o preview

```
godot --path . res://scenes/ui/habilidades/HabilidadesPreview.tscn
```

### Como ligar no Lobby (ainda não aplicado)

```
const Factory := preload("res://scripts/ui/habilidades/habilidades_factory.gd")
var panel := Factory.open_overlay(host)
panel.set_current_class(classe_atual)
panel.set_class_skills(classe_atual, skills_da_classe)
panel.class_selected.connect(_on_habilidade_classe)
panel.skill_upgrade_requested.connect(_on_habilidade_upar)
panel.close_requested.connect(_on_habilidade_fechar)
```

Cada item de `skills` aceita `id`, `nome`, `descricao`, `slot`, `tipo` (`ativa`/`passiva`) e `nivel` (0–3).

## Painel Forja

Estrutura base visual do painel de Forja, isolada para ligação posterior. Não abre pelo Lobby nesta entrega.

### O que entrou
- Cena `res://scenes/ui/forja/ForjaPanel.tscn` com cinco seções: **Aprimorar (+)**, **Gemas**, **Bênção**, **Qualidade/Polimento** e **Refino**.
- Navegação por abas, teclas 1–5 e setas. A aba ativa fica com borda dourada.
- Layout comum: slot do item alvo, slots de insumo da seção, botões de ação placeholder e contadores de materiais.
- Fundo do casco com alpha **0.70** (~30% de transparência). Tema próprio em `res://themes/forja_panel_theme.tres`. Unificar depois com o tema compartilhado dos outros painéis, se a diretriz visual pedir o mesmo valor.
- Fechar pelo botão **Fechar** ou Esc. O painel oculta e emite `closed`; não troca de cena.
- Placeholders de item e materiais para a cena abrir sozinha. `set_target_item` e `set_material_counts` substituem esses valores.

### Arquivos
- `scenes/ui/forja/ForjaPanel.tscn`
- `scenes/ui/forja/ForjaSlot.tscn`
- `scenes/ui/forja/ForjaPanelPreview.tscn`
- `scenes/ui/forja/forja_preview.gd`
- `scenes/ui/forja/validate_forja_panel.gd`
- `scenes/ui/forja/capture_forja_panel.gd`
- `scripts/ui/forja/forja_panel.gd`
- `scripts/ui/forja/forja_slot.gd`
- `scripts/ui/forja/forja_theme.gd`
- `scripts/ui/forja/forja_icons.gd`
- `scripts/ui/forja/forja_catalog.gd`
- `scripts/ui/forja/forja_factory.gd`
- `themes/forja_panel_theme.tres`

A Forja antiga (`scenes/forge/Forge.tscn`, `ui/forja/`, Altar) permanece intacta. A seção **Gemas** desta Forja encaixa gema no item; a aba Gemas da Oficina continua sendo compra/fusão e não foi reaproveitada.

### API para systems
Sinais:
- `action_requested(section: String, action: String)`
- `section_changed(section: String)`
- `opened()`
- `close_requested()`
- `closed()`
- `target_slot_pressed()`
- `input_slot_pressed(slot_id: String)`
- `gem_chosen(gem_id: String, grade: int)`
- `refine_attr_chosen(attr_id: String)`

Métodos:
- `open(section: String = "")`
- `close()` / `fechar()`
- `setup_as_overlay(host: Node)`
- `set_section(section: String)` / `get_section()`
- `set_target_item(item: Dictionary)` / `clear_target_item()` / `get_target_item()`
- `set_material_counts(counts: Dictionary)` / `get_material_counts()`
- `set_input_slot(slot_id: String, data: Dictionary)` / `clear_input_slot(slot_id: String)`
- `set_status(text: String, ok: bool = true)`
- `set_action_enabled(section: String, action: String, enabled: bool)`
- `get_selected_gem()` / `get_selected_refine_attr()`

Ações emitidas:
- `aprimorar`: `aprimorar`, `fundir_pedras`, `escolher_item`
- `gemas`: `abrir_soquete`, `encaixar_gema`, `remover_gema`, `escolher_item`
- `bencao`: `abencoar`, `escolher_item`
- `qualidade`: `polir`, `escolher_item`
- `refino`: `refinar`, `escolher_item`

Chaves úteis de `set_target_item`: `nome`, `forge` ou `plus`, `raridade`, `qualidade`, `bencao`, `sockets`, `gems`, `espiritual` (`atk`/`def`/`vida`/`vel`), `glyph`, `icone`.

Chaves úteis de `set_material_counts`: `ouro`, `jade`, `frag`, `selo`, `perola`, `broca`, `essencia`, `pedra_1`…`pedra_12`, `dragao`/`fenix`/`tartaruga`/`furia` e `*_g0`…`*_g2`.

### Como ligar ao Lobby depois
Não há ligação nesta branch. O painel deve ir para um `CanvasLayer` acima do HUD do Lobby. Quando o Lobby puder abrir o painel:

```gdscript
const ForjaFactory := preload("res://scripts/ui/forja/forja_factory.gd")

func abrir_forja(host: Node) -> void:
	var camada := host.get_node_or_null("ForjaLayer") as CanvasLayer
	if camada == null:
		camada = CanvasLayer.new()
		camada.name = "ForjaLayer"
		camada.layer = 30
		host.add_child(camada)
	var painel := ForjaFactory.open_overlay(camada, "aprimorar")
	if painel == null:
		return
	painel.action_requested.connect(_on_forja_acao)
	painel.closed.connect(_on_forja_fechada)
	painel.set_target_item(item_atual)
	painel.set_material_counts(saldos)

func _on_forja_acao(section: String, action: String) -> void:
	# Systems validam custo, aplicam o resultado e devolvem o estado.
	pass

func _on_forja_fechada() -> void:
	pass
```

`ForjaFactory.close_overlay(host)` fecha o painel já aberto.

### Como testar
```
godot --headless --path . --script res://scenes/ui/forja/validate_forja_panel.gd
godot --path . --scene res://scenes/ui/forja/ForjaPanelPreview.tscn
godot --path . --script res://scenes/ui/forja/capture_forja_panel.gd -- /opt/cursor/artifacts
```

### Referências
- `docs/referencias/p7_forja_espiritual.png` (abas, item, ações)
- `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md` §3.3 a §3.8 e §12 (Ferreiro)
- Ícones já existentes em `ui/icons/r/`

### Pendências
- Ligar ao Lobby e aos botões Forjar / aba FORJA.
- Ligar `action_requested` a ForgeSys, BencaoManager, QualidadeManager e RefinoManager.
- Unificar o tema com os outros painéis.
- Trocar placeholders por inventário real.
