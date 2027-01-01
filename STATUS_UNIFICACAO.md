# Status da unificação — Último Refúgio

Documento de preparação. Não altera código, cenas, temas, `scripts/systems/`, `data/` nem `project.godot`.

- Verificação: **2027-01-01 21:43 UTC** (`git fetch --all --prune` + GitHub).
- Base: `cursor/integracao-lobby-forja-economia-e6e7` @ `32fe83071730e14f9b586450af7b0e7efd549c6c` (2027-01-01 17:56:42 -0300, “Merge PR #54: Triagem 5A”).
- Branch deste arquivo: `cursor/ui-status-unificacao`.
- Legenda: 🟢 feito e verificado no código ou em execução headless · 🟡 parcial · 🔴 falta. O que não foi executado no jogo fica marcado como **estimativa**.

## Checklist executável (topo)

Use esta lista na branch de unificação. Não comece o merge enquanto o item 0 estiver aberto.

0. [ ] `git fetch --all --prune` e anotar o SHA de cada uma das 7 branches de UI. Em 21:43 UTC só existia `cursor/ui-paineis-funcionais`.
1. [ ] Criar a branch de unificação a partir de `cursor/integracao-lobby-forja-economia-e6e7` @ `32fe830`.
2. [ ] Resolver o caminho do mapa: o arquivo pedido `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md` **não existe**. O mapa oficial encontrado está em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. Na unificação, aplicar o status da seção B **diretamente** em `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md` (criar a pasta e mover ou copiar o arquivo atual para esse caminho, sem reescrever títulos).
3. [ ] Merge de `cursor/ui-paineis-funcionais` (PR #57) por primeiro, porque já mexe em `scenes/lobby/Lobby.tscn`, no tema e em `CHANGELOG_UI.md`.
4. [ ] Antes de aceitar o #57: o painel Herói precisa ficar com alpha ~0.7. A reexecução headless deu **57 pass, 1 fail** (`Herói com fundo ~0.7 (0.30)`).
5. [ ] Unificar transparência: um único contrato em `themes/` + um helper. Hoje convivem `ui/theme/panel_theme.gd` (`PANEL_ALPHA = 0.30`) e, no #57, `themes/painel_overlay.tres` + `scripts/ui/PainelTema.gd` (`0.70`).
6. [ ] Renomear o painel novo da Oficina. O #57 e a base usam o mesmo nome de nó `OficinaPanel` para telas diferentes.
7. [ ] Merge das outras 6 branches, uma de cada vez, nesta ordem: Herói → Habilidades → Mochila → Forja → Loja → Modos. Se alguma ainda não existir, pular e registrar.
8. [ ] Em cada merge: juntar seções de `CHANGELOG_UI.md` (não deixar um arquivo sobrescrever o outro); não duplicar seleção de classe; Gemas da Oficina de compra ≠ Gemas da Forja (encaixe/fusão).
9. [ ] Religar o Lobby: cada botão abre um painel só; Voltar e ESC fecham; LOJA não pode perder Mercado / Loteria / Moedas sem uma rota explícita.
10. [ ] Parse headless dos scripts tocados e `godot --headless --path . -s res://scenes/ui/validate_oficina_heroi.gd` (depois de corrigir o fail do Herói).
11. [ ] Validar no Lobby: JOGAR, HERÓI, ITENS, LOJA, FORJA, e os painéis novos; fechar cada um; o altar continua visível.
12. [ ] Aplicar a seção B deste arquivo no mapa oficial, item a item.

---

## A) Status por branch

Fetch em 2027-01-01 21:42 UTC e de novo às 21:43 UTC. Seis das sete branches de UI ainda não estão no remoto e não têm PR.

| # | Branch | Remoto | Último commit inspecionado | PR |
|---|---|---|---|---|
| 1 | `cursor/ui-paineis-funcionais` | sim | `6213aa0c906ba3ed0522758774fd2375ffb56081` · 2027-01-01 21:39:01 +0000 · “Ligar botões do Lobby aos painéis Oficina e Herói” | [#57](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/57) aberto, base da integração, mergeable clean |
| 2 | `cursor/ui-painel-heroi` | **não** | — | nenhum |
| 3 | `cursor/ui-modos-jogo` | **não** | — | nenhum |
| 4 | `cursor/ui-mochila` | **não** | — | nenhum |
| 5 | `cursor/ui-forja` | **não** | — | nenhum |
| 6 | `cursor/ui-loja` | **não** | — | nenhum |
| 7 | `cursor/ui-habilidades` | **não** | — | nenhum |

### 1. `cursor/ui-paineis-funcionais` — existe, incompleta para a unificação

Diff contra a base: 19 arquivos, +1463 / −1. `CHANGELOG_UI.md` existe só nesta branch.

**Implementado de fato (lido no diff e reexecutado):**

- `LobbyPainelRouter` entra em `scenes/lobby/Lobby.tscn` e religa `NavTab_loja`, `Tab_loja`, `NavTab_heroi`, `Tab_heroi`.
- LOJA abre `scenes/ui/Oficina.tscn` (`scripts/ui/OficinaPanel.gd`) nas abas Pedras, Gemas e Materiais. A troca de aba muda a grade e o rótulo `OficinaAbaAtiva`.
- HERÓI abre `scenes/ui/Heroi.tscn`, que instancia `CharacterEquipment`.
- Voltar da Oficina fecha o painel. Reabrir não duplica. Abrir um fecha o outro. `close_panel` deixa o Lobby.
- Compra chama `EconomyManager.buy_shop_item` quando há `shop_id`. Fusão chama `ForgeSys.fuse_stones` / `fuse_gems`.
- Fundo da Oficina medido em alpha **0.70**.

**Placeholder / pendência (o próprio `CHANGELOG_UI.md` da branch e o código):**

- Vender só escreve “Venda de materiais ainda não tem API no EconomyManager.”
- Pedras +6 a +12 e gemas não têm `shop_id`; Comprar fica sem oferta.
- Sub-abas da referência `Mercado | Oficina | Loteria | Moedas` não foram recriadas. O CHANGELOG diz que Mercado, Loteria e Moedas “continuam nas rotas já existentes”.
- O painel Herói **não** é uma ficha nova: é um wrapper. A ficha, os slots e a seleção de classe continuam os de `ui/character/character_equipment.gd`.

**Arquivos principais:** `scripts/ui/LobbyPainelRouter.gd`, `OficinaPanel.gd`, `OficinaCatalogo.gd`, `HeroiPanel.gd`, `PainelTema.gd`, `themes/painel_overlay.tres`, `scenes/ui/Oficina.tscn`, `scenes/ui/Heroi.tscn`, `scenes/lobby/Lobby.tscn`, `CHANGELOG_UI.md`.

**Reexecução nesta verificação (worktree do commit `6213aa0`, Godot 4.8):**

```text
godot --headless --path . --check-only --script res://scripts/ui/OficinaPanel.gd   # exit 0
godot --headless --path . --check-only --script res://scripts/ui/HeroiPanel.gd     # exit 0
godot --headless --path . --check-only --script res://scripts/ui/LobbyPainelRouter.gd
godot --headless --path . -s res://scenes/ui/validate_oficina_heroi.gd
RESULT: 57 pass, 1 fail
FAIL: Herói com fundo ~0.7 (0.30)
```

O PR #57 afirma 58 pass, 0 fail. Essa afirmação **não se repetiu** nesta máquina. O `HeroiPanel.gd` reaplica o tema em `_process`, mas o binder `ui/theme/visual_theme_binder.gd` recoloca alpha 0.30 no `CharacterEquipment`.

O validador **não clica** em `NavTab_loja` nem em `NavTab_heroi`: chama `router.open_oficina` / `open_heroi`. Também não dispara ESC. A ligação do clique ficou sem prova de execução.

**Riscos de conflito:** ver seção própria. Os principais são `CHANGELOG_UI.md`, tema 0.30 vs 0.70, nome `OficinaPanel` duplicado, e LOJA deixando de abrir a loja em texto de `lobby_tabs.gd`.

### 2–7. Branches ainda ausentes

Para cada uma: remoto **não**, sem commit, sem `CHANGELOG_UI.md`, sem PR. O status abaixo é o que a **base** já tem, não o trabalho prometido da branch.

| Branch prometida | O que a base já tem | O que continua placeholder na base |
|---|---|---|
| `cursor/ui-painel-heroi` | `scenes/ui/CharacterEquipment.tscn` + `ui/character/character_equipment.gd`: classes lidas de `data/classes.json` (inclui `monk`), slots de `data/slots.json` (18), grava `save.classe`, mostra Poder e stats | Retrato em `class_portrait.gd` é silhueta placeholder. Branch dedicada ausente. |
| `cursor/ui-modos-jogo` | `ui/modos/modos_panel.gd` já abre pelo botão Modos / aba JOGAR. Campanha e Sobrevivência caem em `scenes/combat/Combat.tscn`. | Torre, Titã, Arena, Arena Espiritual, Ascensão e Mundo Aberto: `cena_do_modo` devolve vazio e o botão mostra **Em breve**. Não há cenas `scenes/torre`, `arena`, `titan`, `ascensao`, `mundo`. |
| `cursor/ui-mochila` | `ui/bag/bag_overlay_factory.gd` abre `scenes/ui/Bag.tscn`. `BagUI.gd` tem grade, filtros, equipar, vender, usar. | Quebrar item: nenhuma função `quebrar` encontrada. Branch dedicada ausente. PR #17 ainda aberto e em conflito com a base atual. |
| `cursor/ui-forja` | Altar em `ui/forja/altar_panel.gd` chama forja. `ForgeSys` tem `forge`, `fuse_stones`, `open_socket`, `insert_gem`, `bless_item`, `upgrade_quality`, `forge_spiritual`, `evolve_rarity`, `compose_spiritual`, `polish_pd`, `fuse_gems`. | O altar lido não expõe as rodas Aprimorar / Gemas / Bênção / Qualidade / Refino da referência `p7`. A Oficina antiga (`ui/oficina/oficina_panel.gd`) lista essas operações. |
| `cursor/ui-loja` | Aba `loja` de `lobby_tabs.gd` monta texto e abre `scenes/ui/Shop.tscn`. Oficina antiga abre por “Abrir Oficina v99”. | Não há painel Mercado / Oficina / Loteria / Moedas como na referência `p1`–`p3`. O #57 faz LOJA abrir a Oficina de compra e deixa a loja antiga sem esse botão. |
| `cursor/ui-habilidades` | `ui/skills/skills_panel.gd` lista 4 slots, níveis 0–3, seleção incluindo Monge em `skills_v99.gd`. `SkillSystem.upgrade` delega a `HabilidadesManager.upar`. | `HabilidadesManager.CLASSES` tem só 5 classes (sem `monk`). Na worktree limpa do #57 o script `HabilidadesManager.gd` falhou ao compilar (`Identifier not found: HabilidadesManager`). Branch dedicada ausente. |

Pendências comuns enquanto as branches não existem: não há o que mesclar; qualquer status 🟢 de painel novo dessas frentes seria falso.

---

## Revisão de PRs

Revisão só documental. Nada foi comentado nem aprovado no GitHub.

PRs abertos em 2027-01-01 21:43 UTC (4):

| PR | Base | Head | Papel |
|---|---|---|---|
| [#57](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/57) | `cursor/integracao-lobby-forja-economia-e6e7` | `cursor/ui-paineis-funcionais` | única frente de UI com PR |
| [#16](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/16) | `main` | `cursor/integracao-lobby-forja-economia-e6e7` | base atual da unificação; não é frente de UI nova |
| [#17](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/17) | integração (SHA antigo `d6567e3`) | `cursor/fix-mochila-icones-37cc` | Mochila / ícones; conflito com a base atual |
| [#20](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/20) | integração (SHA antigo `d6567e3`) | `cursor/sistema-gemas-v99-8544` | lógica de gemas; merge-tree sem conflito de conteúdo |

As branches `cursor/ui-painel-heroi`, `cursor/ui-modos-jogo`, `cursor/ui-mochila`, `cursor/ui-forja`, `cursor/ui-loja` e `cursor/ui-habilidades` não têm PR.

### PR #57 — Painéis funcionais

**Pastas.** Os arquivos novos estão em `scripts/ui/`, `scenes/ui/`, `scenes/lobby/Lobby.tscn`, `themes/` e `CHANGELOG_UI.md`. Não toca `scripts/systems/`, `data/` nem `project.godot`. Isso bate com o recorte de UI.

**Scripts de teste no lugar errado.** `scenes/ui/validate_oficina_heroi.gd` e `scenes/ui/capture_oficina_heroi.gd` são SceneTree de validação/captura. A suíte do repositório guarda testes em `tests/` (`tests/test_*.gd`). Há precedente de validates em `scenes/ui/` e `scenes/lobby/`, então o lugar é o padrão visual recente, mas não é `tests/`. O capture depende de display; não serve como teste headless.

**Qualidade verificada.**

- Parse headless dos 4 scripts novos: exit 0.
- Validação reexecutada: **57 pass, 1 fail**. O fail é o alpha do Herói (0.30). O texto do PR (58/0) está desatualizado em relação a esta execução.
- O teste não clica nos botões; só confere que `NavTab_loja` e `NavTab_heroi` existem e depois chama o roteador.
- O teste não cobre ESC, apesar do CHANGELOG dizer que ESC fecha.
- `_process` do roteador religa botões por 24 frames e desconecta handlers anteriores. Isso compete com `ui/nav/nav_boot.gd` e `ui/nav/top_bar.gd`.
- `HeroiPanel._process` reaplica estilo todo frame para vencer o binder. Frágil.
- `Oficina.tscn` e `Heroi.tscn` são cascas: o layout inteiro nasce no script.

**Duplicações.**

- Nome de nó `OficinaPanel` já é o painel de operações em `ui/oficina/oficina_panel.gd` / `oficina_factory.gd` (`PANEL_NAME := "OficinaPanel"`). O painel novo de compra usa o mesmo nome. O roteador, ao abrir, dá `queue_free` em qualquer `OficinaPanel` que não seja o seu.
- Catálogo novo `scripts/ui/OficinaCatalogo.gd` duplica listas que já existem em `ui/oficina/oficina_catalog.gd` e `data/materials.json` / `data/gems.json`.
- Tema novo `themes/painel_overlay.tres` + `PainelTema.gd` duplica `ui/theme/panel_theme.gd` e `themes/main_theme.tres`. Alphas diferentes: 0.70 contra 0.30.
- Herói novo só reempacota `CharacterEquipment`, que a aba Herói de `lobby_tabs.gd` já abre.

**Comportamento de produto.** LOJA passa a abrir a Oficina de Pedras/Gemas/Materiais. Na base, `nav_boot.gd` mapeia `loja` → aba `loja`, que mostra a loja em texto e o botão da loja completa. Depois do #57 esse caminho deixa de ser o do botão LOJA.

**Fora do permitido:** não encontrado neste diff.

### PR #16 — Integração Lobby + Forja + Economia

Não é uma das 7 frentes. É a base. Aberto contra `main`, 90 commits, 1891 arquivos, mergeable clean na consulta. Não revisar aqui como painel de UI. A unificação deve partir desta branch, não de `main`.

### PR #17 — ItemSlot Nil e ícones

Ainda aberto. `mergeable: false`, `mergeable_state: dirty`. A base do PR é `d6567e3`, anterior ao head atual `32fe830`.

`git merge-tree` contra a integração atual conflita em:

- `scripts/ui/BagUI.gd`
- `scripts/ui/ForgePanel.gd`
- `scripts/systems/ItemIconResolver.gd.uid`
- `scripts/systems/ItemStructure.gd.uid`

A base atual **já contém** `scripts/systems/ItemIconResolver.gd` e `data/icones_itens.json`. Parte do PR já foi absorvida por outro caminho. `BagUI.gd` e `ForgePanel.gd` da base ainda fazem `preload("res://scenes/ui/ItemSlot.tscn")`, e `ItemData.from_dict` ainda usa `ItemData.new()`. Na execução do validador do #57 apareceu `Invalid call. Nonexistent function 'new' in base 'GDScript'`.

Testes deste PR estão em `tests/` (`test_itemslot_cast.gd`, `test_icones_itens.gd`) — lugar certo. O PR altera `scripts/systems/` e `data/`, fora de um recorte só de UI. Não mesclar às cegas na unificação dos painéis: primeiro decidir se o conserto do slot ainda falta na base.

### PR #20 — Gemas v99

Ainda aberto. Head `7446b9c6eaf4b7fe83986d444d8192c3f5d55fea`. Arquivos: `data/gemas.json`, `scripts/systems/GemaManager.gd`, `tests/test_gemas_v99.gd`. `GemaManager.gd` **não** está na base atual.

`git merge-tree` contra o head atual da integração não mostrou conflito de conteúdo. O PR está empilhado no SHA antigo `d6567e3`; o GitHub devolveu `mergeable_state: unknown` nesta consulta.

Divergência com o mapa, lida no corpo do PR: graus 1–5 e bônus diferentes da seção 3.3 (4 tipos × 3 graus, valores 5/10/15, 5/10/15, 2/4/6, 5/10/15). A base já tem `data/gems.json` com os 3 graus do mapa e `ForgeSys.fuse_gems` / `open_socket` (1º Pérola 100%, 2º Broca 50%). Unir o #20 sem reconciliar cria duas regras de gema. A Oficina do #57 funde pelo `ForgeSys`, não pelo `GemaManager`.

Teste em `tests/` — lugar certo. Sem UI.

---

## B) Status no mapa oficial

**Blocker de caminho.** O arquivo pedido, `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md`, não existe na base, em nenhuma branch remota, nem no GitHub (`docs/mapa` → 404). O mapa com o mesmo nome e o mesmo conteúdo está em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md` (blob `3a74c5f`). A seção abaixo segue **esse** arquivo, na mesma ordem e com os mesmos títulos. Não é um mapa novo.

Na unificação, o status será aplicado diretamente em `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md`.

Contagem dos 41 itens das seções 1–12, pela cor do conjunto de cada item: **1 verde, 31 amarelos, 9 vermelhos**. O único verde de conjunto é o nível de conta (1.4). Várias lógicas internas estão verdes e o conjunto fica amarelo porque a UI ou a cena não fecha o item. Seções 13 e 14 ficam fora dessa conta. Destaques pedidos: Forja, Oficina, Herói, Mochila, Loja, Habilidades, Modos e Economia estão todos **amarelos** no conjunto UI+lógica, salvo a lógica de Economia e a de Loteria, marcadas à parte.

### 1. PERSONAGEM

#### 1.1 Classes (6) — 🟡

Lógica 🟡: `data/classes.json` tem as 6 classes e os multiplicadores do mapa, inclusive Monk. `HabilidadesManager.CLASSES` exclui Monk (“omitido por decisão do dono”). UI 🟡: `character_data.class_ids()` lê o JSON, então o Herói pode listar Monk se o JSON carregar; o fallback sem JSON são 5 classes. Origem: base `32fe830`, `data/classes.json`, `ui/character/character_data.gd`, `scripts/systems/HabilidadesManager.gd`. Branch `cursor/ui-painel-heroi` ausente.

#### 1.2 Habilidades (HAB + TIPOS + PASSIVA) — 🟡

Lógica 🟡: `data/habilidades.json` e `HabilidadesManager` têm 4 slots, níveis 0–3 e pontos `nível+2−soma`, com teste `tests/test_habilidades_v99.gd`. Monk está no JSON (`classes_ativas`) e fora de `CLASSES` do manager. Na worktree limpa o manager não compilou. UI 🟡: `ui/skills/skills_panel.gd` mostra os 4 slots; `SkillSystem.upgrade` chama `HabilidadesManager.upar`. Branch `cursor/ui-habilidades` ausente.

#### 1.3 Metamorfose — 🟡

Lógica 🟢: `MetamorfoseManager` autoload, fúria 100, 10 s, cura 30%, 4 formas. UI 🟡: a auditoria visual cita barra de fúria; esta verificação não abriu o combate. **Estimativa** de UI. Origem: base, `scripts/systems/MetamorfoseManager.gd`.

#### 1.4 Nível de conta — 🟢

Lógica verificada: `AccountLevel.gd` devolve `1 + floor(sqrt(xp / 40))`. UI mostra nível no Herói e na barra. Origem: base.

#### 1.5 Trajes (5) — 🟡

Lógica 🟢: `TrajesManager` autoload com compra, equipar e combo. UI 🟡: `ui/trajes/trajes_panel.gd` existe; compra não foi reexecutada aqui. Origem: base.

### 2. EQUIPAMENTO

#### 2.1 Slots — 🟡

`data/slots.json` tem os 18 slots do mapa (9 principais, 6 extras, orbe/tomo/totem). UI do Herói monta slots a partir desse JSON. Não reexecutei equipar/desequipar. Origem: base.

#### 2.2 Raridades — 🟡

A auditoria visual registra que a legenda antiga do Herói ainda usa nomes de protótipo. Oficina e Loteria citam o mapa. Não reli a legenda linha a linha nesta passagem. **Estimativa** amarela. Origem: base, `docs/AUDITORIA_VISUAL_v99.md`.

#### 2.3 Fórmula de stats do item — 🟡

Lógica 🟢 no trecho lido: `ItemStats.gd` aplica `0.08`, flat e `mult_evo`. UI de tooltip não foi reexecutada. Origem: base, `scripts/systems/ItemStats.gd`.

#### 2.4 Set Bonus — 🟡

Lógica 🟢 no manager: `SetManager.melhor_combinacao` e limiares 3/5/8. O próprio README dos managers diz que o mapa não define o bônus de atributo. UI do Herói chama `_fill_sets`. Origem: base.

### 3. CONSUMÍVEIS E FORJA

#### 3.1 Pedras de Aprimoramento (+1 a +12) — 🟡

Lógica 🟢: `ForgeManager.refine` / `forge` sem falha; `data/materials.json` tem `PEDRA_CUSTO` e `PEDRA_FUSAO` iguais ao mapa; `fuse_stones` usa a razão. UI 🟡: altar `ui/forja/altar_panel.gd` chama forja; a referência `p7` (roda) não está reproduzida no altar lido. Branch `cursor/ui-forja` ausente. Compra +6..+12 ausente no catálogo da loja (CHANGELOG do #57).

#### 3.2 Pedra Encaixada — 🟡

Lógica 🟢: `polish_pd` com `PD_BONUS` e `PD_CHANCE` do mapa, pedra gasta na falha. UI 🟡: a Oficina antiga lista a ação `pd`; o painel novo do #57 não é essa tela. Origem: base.

#### 3.3 Gemas (4 tipos × 3 graus) — 🟡

Lógica 🟢 na base: `data/gems.json` com graus 0.05/0.10/0.15 etc.; `fuse_gems` 3→1; `open_socket` gasta Pérola no 1º (100%) e Broca no 2º (50%). A auditoria `docs/auditoria-v99.md` ainda diz que o 1º soquete usa Broca — o código atual de `ForgeManager.open_socket` já segue Pérola/Broca. UI 🟡: #57 mostra as 12 gemas e funde; não compra gema; não abre soquete. PR #20 propõe outra tabela (graus 1–5) e ainda não está na base. Conflito de regra se os dois entrarem.

#### 3.4 Materiais — 🟡

Lógica 🟡: `EconomyManager.trocar_fragmentos` e `ForgeSys.trocar_fragmentos` existem; preços de Pérola/Broca/Selo foram alinhados segundo a auditoria. UI 🟡: #57 lista materiais e compra os que têm `shop_id`; Vender não tem API. Origem: base + #57.

#### 3.5 Fragmentos de Item (frit) — 🔴

Não há função de subir grau nem de unir fragmentos. `ui/oficina/oficina_catalog.gd` deixa a ação `grau` com API vazia. Origem: base.

#### 3.6 Bênção — 🟡

Lógica 🟢: `bless_item` com redução 1/3/5/7, selos e ouro do mapa, máximo 4. UI 🟡: ação na Oficina antiga; altar lido não mostrou o botão. Origem: base.

#### 3.7 Polimento / Qualidade — 🟡

Lógica 🟡: `ForgeManager.upgrade_quality` cobra Jade `5×(N+1)` e fragmentos `20×(N+1)`, máximo 5, +5%, sem falha. `QualidadeManager` também existe e lê `chance` 1.0 em `data/qualidade.json` — duas APIs. UI 🟡. Origem: base.

#### 3.8 Refino (Forja Espiritual) — 🟡

Lógica 🟡: `forge_spiritual` sobe até 20 com fragmentos `1+floor(q/4)` e ouro `100×(q+1)`. Constantes legadas `SPIRIT_MAX := 10` e `REFINE_BONUS := 0.12` ainda estão no mesmo arquivo. `RefinoManager` é uma segunda API, chance 1.0. UI 🟡. Origem: base.

#### 3.9 Evolução por Estrelas — 🔴

Nenhuma função de evoluir estrela encontrada. A ação `estrelas` da Oficina antiga tem API vazia. `ItemStats` só lê `star` se o campo existir. Origem: base.

#### 3.10 Evolução de Raridade — 🟡

Lógica 🟢: `evolve_rarity` com requisitos +9/+11/+12, XP e essência do mapa. UI 🟡: ação na Oficina antiga. Origem: base.

#### 3.11 Compose Espiritual (+13 a +20) — 🟡

Lógica 🟢 para o compose: `compose_spiritual` e a tabela `COMPOSE_PONTOS` batem com o mapa. Quebra para pontos ou 3 fragmentos: 🔴, sem função. UI 🟡. Origem: base.

### 4. COMBATE EM RUN

#### 4.1 Melhorias de partida (UPS) — 🔴

`CombatRegrasV99.gd` diz que UPS e combos ficam para o próximo bloco. Não há as 14 melhorias do mapa. Origem: base.

#### 4.2 Combos — 🔴

`ComboSystem.gd` é multiplicador por acertos seguidos, não os 5 combos nomeados do mapa. Origem: base.

### 5. MODOS DE JOGO

Painel de Modos na base: 🟡. Branch `cursor/ui-modos-jogo` ausente.

#### 5.1 Configs globais de combate — 🟡

`data/combate.json` tem `ENERGIA_BASE` 10, `CUSTO_ARENA` 10, `CHEFE_VIDA_MULT` 30, `BONUS_FRAQUEZA` 1.75. `ModeManager.entrar` gasta energia via `EnergiaCampanha`. A luta completa por modo não foi executada. Origem: base.

#### 5.2 Bosses clássicos (6) — 🟡

Os 6 chefes do mapa estão em `data/combate.json`. `data/bosses.json` é outra lista (Guardião da Floresta etc.). Qual lista o combate usa não foi executado. **Estimativa** amarela. Origem: base.

#### 5.3 Torre do Abismo — 🟡

Lógica 🟡: `ModeManager.hp_torre` / `dano_torre` / `patente_torre` e 300 andares. UI/cena 🔴: sem cena; o painel mostra Em breve. Origem: base.

#### 5.4 Campanha / Acampamento — 🟡

Campanha entra em `Combat.tscn` via `GameFlow.start_stage`. Acampamento cai em `start_endless`. As 300 fases e as ondas do mapa não foram executadas. Origem: base, `ui/modos/modos_catalog.gd`.

#### 5.5 Ascensão — 🔴

`ModeManager` guarda progresso de ascensão, mas não há cena e o botão mostra Em breve. Fórmulas `ASC_*` não foram encontradas em execução. Origem: base.

#### 5.6 Arena — 🔴

Sem cena de Arena. `RankingManager` lê limite de lutas pelo nível de passe. O botão mostra Em breve. Origem: base.

#### 5.7 Super Chefe / Titã — 🔴

Sem cena. Botão Em breve. Origem: base, `ui/modos/modos_panel.gd`.

#### 5.8 Pulo de batalha — 🟡

`EnergiaCampanha.custo_pulo` existe. O painel de modos gasta energia e escreve que o modo foi pulado, sem resolver a luta. Percentuais por passe não foram executados. Origem: base.

Mundo Aberto (fora da numeração 5.3–5.7, presente na referência `p8` e no painel): 🔴 jogável — sem `scenes/mundo/MundoAberto.tscn`, botão Em breve. Listado de novo em “fora do mapa” só se o mapa não o nomear; o mapa seção 5 não tem subseção própria, a referência visual tem.

### 6. LOTERIA — 🟡

Lógica 🟢: `LoteriaManager` autoload, 4 caixas, preços 50/120/250/500, tabelas de +, topo 10%, jackpot 1%, entrega em `save.lot`. `data/lottery.json` é um sorteio antigo em ouro e não é a tabela do manager. UI 🟡: `ui/lottery/lottery_panel.gd` chama `LoteriaManager.girar`; giro não reexecutado. Origem: base.

### 7. MISSÕES E CRÔNICAS

#### 7.1 Missões diárias — 🟡

Lógica 🟡: `data/missoes.json` tem os IDs do mapa; `MissoesManager.resgatar` e `DailyMissions.claim_id` existem. `DailyMissions` ainda mantém a lista antiga (“Derrote 30 inimigos”). UI 🔴/🟡: `ui/missions/missions_panel.gd` ainda diz TODO, resgata só `DailyMissions.claim` por índice e não chama `claim_id`. Origem: base.

#### 7.2 Missões por nível (Escudos / ESC) — 🟡

Catálogo e `listar_escudos` / `resgatar` existem no manager. A UI de missões ainda marca ESC como TODO. Origem: base.

#### 7.3 Crônicas — 🟡

Os 9 capítulos estão em `data/missoes.json`. Resgate existe no manager. A UI ainda diz que crônica não tem API. Origem: base.

#### 7.4 Marcos (PB) — 🟡

Catálogo no JSON e `resgatar_marco` no `DailyMissions`. `ui/ranking/ranking_panel.gd` deixa o botão de recompensa desligado com TODO. Origem: base.

### 8. PODER DE BATALHA E ÁRVORE

#### 8.1 Fórmula de Poder — 🟡

Lógica 🟢: `PoderBatalha.calcular` usa os pesos 65/10/7/6/4/8 e teto 50.000.000. UI 🟡: Ranking e Herói mostram poder; caixa de batalha não foi executada. Origem: base.

#### 8.2 Árvore da Linhagem — 🟡

Lógica 🟢: `ArvoreLinhagem` com custo, pai e `upar`. UI 🟡: `ui/linhagem/linhagem_panel.gd` existe; upar não reexecutado. Origem: base.

### 9. PASSE DE BATALHA — 🔴

`RankingManager._passe_nivel` só lê `passe` 0–3. Não há compra de Básico/Prata/Máximo. A aba Jogar só escreve os preços. Origem: base.

### 10. DROPS EM BATALHA — 🔴

`data/drops.json` usa outra tabela (`base_chance` 0.1). `LootSystem.gd` sorteia equipamento por onda. As chances `DROP_PEDRA_CHANCE` 0.01 etc. do mapa não estão nesses arquivos. Origem: base.

### 11. ECONOMIA RESUMIDA — 🟡

Lógica 🟢: `EconomyManager` autoload; ouro, cristais, jade, PB, pontos, fragmentos, essência e energia em `data/economia.json`; início 300 ouro e 20 cristais. Jade inicial no JSON é 50 (o mapa não fixa jade inicial na linha “Start”). Energia: teto 100 e 1/min são escolha de `data/energy.json`, dita no próprio JSON. UI 🟡: aba Moedas é texto em `lobby_tabs.gd`; a barra superior mostra saldos. Origem: base.

### 12. LOBBY / NAVEGAÇÃO — 🟡

A base tem 15 abas em `lobby_tab_catalog.gd` e barra superior JOGAR / HERÓI / ITENS / LOJA / FORJA / JORNADA / PRÊMIOS (`ui/nav/top_bar.gd`). Isso não é o dock “Início · Torre · Set · Ferreiro · Mais” da seção 12; é a navegação posterior das referências. O #57 religa só LOJA e HERÓI. Ferreiro abre o altar; Forja Espiritual ainda é texto + botão da Oficina antiga. Origem: base + #57.

### 13. CHECKLIST DE PORTAÇÃO 1:1

Cada linha abaixo é o estado verificado, não uma promessa.

**Forja / consumíveis**

- Pedra +N e +0→+1 gasta 2: 🟢 lógica (`PEDRA_CUSTO`, `ForgeManager`).
- Fusão 10×+1 e depois 3×: 🟢 lógica (`PEDRA_FUSAO`, `fuse_stones`).
- Pedra Encaixada pd 0–5: 🟢 lógica (`polish_pd`).
- 3 gemas iguais → grau superior: 🟢 lógica (`fuse_gems`).
- 1º socket Pérola 100% · 2º Broca 50%: 🟢 lógica (`open_socket` atual).
- Bênção 0–4: 🟢 lógica (`bless_item`).
- Polimento +5%: 🟡 (duas APIs; a do `ForgeSys` cobra o mapa).
- Grau via fragmentos: 🔴.
- Refino 4 attrs até 20: 🟡 (`forge_spiritual` sim; constante legada `SPIRIT_MAX = 10` no mesmo arquivo).
- Estrelas +20%: 🔴.
- Evolução Divino→Primordial: 🟢 lógica (`evolve_rarity`).
- Compose +13–20: 🟢 lógica (`compose_spiritual`).
- Quebra → pontos ou 3 fragmentos: 🔴.

**Classes / combate**

- 6 classes: 🟡 (dados sim; manager de habilidades sem Monk).
- 4 skills + passiva: 🟡.
- 4 formas de metamorfose: 🟢 lógica.
- 14 UPS + 5 combos: 🔴.
- Fraqueza ×1.75: 🟡 (dado e `CombatRegrasV99`; combate não executado).

**Progressão**

- Torre 300: 🟡 fórmula, 🔴 cena.
- Campanha 300 + acampamento: 🟡.
- Ascensão: 🔴 jogável.
- Arena limites por passe: 🟡 leitura, 🔴 cena.
- Loteria 4 caixas: 🟢 lógica.
- Missões + ESC + 9 crônicas + marcos: 🟡 lógica, UI ainda em TODO.
- Árvore 10 nós: 🟢 lógica.
- Fórmula de Poder: 🟢 lógica.
- Passe 4 níveis: 🔴 compra.
- Drops e energia: energia 🟡; drops do mapa 🔴.

### 14. HISTÓRICO COMPLETO DE VERSÕES

Documento de referência, não sistema jogável. Presente no mapa em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. Sem cor de implementação.

### Fora do mapa

Itens que a base ou o #57 têm e que a estrutura do mapa não nomeia como seção própria:

- Oficina de compra Pedras/Gemas/Materiais do #57 (o mapa cita Oficina dentro da seção 12, sem seção própria).
- Tema de transparência e `LobbyPainelRouter`.
- Transmog (`ui/transmog/`), tutorial, VFX, contas/login da v99.
- Missões semanais (`data/missoes.json`, origem “escolhido”).
- Mundo Aberto e Arena Espiritual como botões do painel de modos (a referência `p8` mostra; a seção 5 do mapa detalha Arena, não “Mundo Aberto” como fórmula própria).
- `GemaManager` do PR #20, graus 1–5, fora da seção 3.3.

### Tabela resumo

| Sistema | UI | Lógica | Cor do conjunto | Origem |
|---|---|---|---|---|
| Forja | 🟡 altar sem a roda da referência | 🟢 +1..+12, fusão, bênção, evolução, compose | 🟡 | base; branch `ui-forja` ausente |
| Oficina | 🟡 duas telas com o mesmo nome de nó | 🟡 compra parcial no #57 | 🟡 | base + #57 |
| Herói | 🟡 `CharacterEquipment`; alpha 0.30 no #57 | 🟡 classe gravada no save | 🟡 | base + #57 |
| Mochila | 🟡 grade, filtro, equipar, vender | 🟡 inventário; quebra ausente | 🟡 | base; `ui-mochila` ausente |
| Loja | 🟡 texto + `Shop.tscn`; LOJA do #57 abre Oficina | 🟢 `buy_shop_item` | 🟡 | base + #57 |
| Habilidades | 🟡 painel 4 slots | 🟡 manager; compile falhou na worktree limpa | 🟡 | base; `ui-habilidades` ausente |
| Modos | 🟡 painel; 6 entradas Em breve | 🟡 `ModeManager` + energia | 🟡 | base; `ui-modos-jogo` ausente |
| Economia | 🟡 aba em texto | 🟢 `EconomyManager` | 🟡 | base |
| Loteria | 🟡 painel | 🟢 `LoteriaManager` | 🟡 | base |
| Lobby | 🟡 15 abas; #57 religa 2 botões | — | 🟡 | base + #57 |

```mermaid
flowchart LR
  classDef verde fill:#1f7a3a,color:#fff,stroke:#0d3
  classDef amarelo fill:#a67c00,color:#fff,stroke:#fc0
  classDef vermelho fill:#8a1f1f,color:#fff,stroke:#f66

  Forja["Forja 🟡"]:::amarelo
  Oficina["Oficina 🟡"]:::amarelo
  Heroi["Herói 🟡"]:::amarelo
  Mochila["Mochila 🟡"]:::amarelo
  Loja["Loja 🟡"]:::amarelo
  Hab["Habilidades 🟡"]:::amarelo
  Modos["Modos 🟡"]:::amarelo
  Eco["Economia 🟡"]:::amarelo
  Lot["Loteria 🟡"]:::amarelo
  Nivel["Nível de conta 🟢"]:::verde
  Grau["Grau / frit 🔴"]:::vermelho
  Estrelas["Estrelas 🔴"]:::vermelho
  Quebra["Quebra 🔴"]:::vermelho
  UPS["UPS e combos 🔴"]:::vermelho
  Titan["Titã / Arena / Ascensão 🔴"]:::vermelho
  Passe["Passe 🔴"]:::vermelho
  Drops["Drops do mapa 🔴"]:::vermelho

  Eco --> Loja
  Eco --> Forja
  Eco --> Oficina
  Eco --> Lot
  Heroi --> Hab
  Mochila --> Forja
  Modos --> Titan
```

---

## C) Inventário de referências para o pacote final

`docs/referencias/ui_prints/` **não existe** em nenhuma branch remota. As capturas estão em `docs/referencias/`.

| Caminho | O que mostra | Painel / sistema | Estado |
|---|---|---|---|
| `docs/referencias/p1_loja_oficina_materiais.png` | LOJA → Oficina, aba Materiais, compra/venda, sub-abas Mercado/Oficina/Loteria/Moedas | Loja, Oficina | presente |
| `docs/referencias/p2_loja_oficina_gemas.png` | Oficina, aba Gemas, 4 tipos × graus I–III | Oficina, Gemas | presente |
| `docs/referencias/p3_loja_oficina_pedras.png` | Oficina, aba Pedras +1..+12 | Oficina, Pedras | presente |
| `docs/referencias/p4_heroi_personagem.png` | Herói: ficha, 6 classes, equipamentos, sub-abas Personagem/Habilidades/Trajes | Herói, Classes | presente |
| `docs/referencias/p5_itens_meuset.png` | ITENS → Meu Set, grade, detalhes, Ferreiro, Quebrar | Mochila | presente |
| `docs/referencias/p6_itens_meuset_equipamentos.png` | Meu Set com faixa Equipamentos aberta | Mochila, Herói | presente |
| `docs/referencias/p7_forja_espiritual.png` | FORJA → Forja Espiritual: Compose, Evolução, Refino | Forja | presente |
| `docs/referencias/p8_jogar_modos.png` | JOGAR: Campanha, Titã, Mundo Aberto, Ascensão, Sobrevivência, Arena, Arena Espiritual, cenários | Modos | presente |
| `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md` | Mapa oficial de sistemas v99 | todos | presente **neste** caminho |
| `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md` | caminho pedido para a unificação | todos | **ausente** |
| `docs/referencias/ui_prints/` | pasta citada no pedido | prints | **ausente** |
| `data/classes.json` | 6 classes, multiplicadores, kit, passiva | Classes, Herói | presente |
| `data/habilidades.json` | 4 slots, níveis, Monk em `classes_ativas` | Habilidades | presente |
| `data/modes.json` | modos e custo de energia 10 | Modos | presente |
| `data/combate.json` | constantes 5.1 e 6 chefes 5.2 | Combate, Modos | presente |
| `data/economia.json` | moedas, loja, trocas | Economia, Loja | presente |
| `data/materials.json` | pedras, fusão, preços +1..+5 | Forja, Oficina | presente |
| `data/gems.json` | 4 gemas × 3 graus | Gemas | presente |
| `data/missoes.json` | diárias, extras, escudos, crônicas, marcos | Missões | presente |
| `data/slots.json` | 18 slots | Herói, Mochila | presente |
| `docs/AUDITORIA_VISUAL_v99.md` | status visual anterior | UI | presente; parte do texto está atrás do código (soquete) |
| `docs/NAVEGACAO_HUD.md` | navegação e modos; cita `p8` | Lobby, Modos | presente; diz que energia não é moeda, mas `economia.json` já registra `energia` |
| `docs/auditoria-v99.md` | auditoria de sistemas | lógica | presente; a linha do soquete não bate com `open_socket` atual |
| `docs/triagem-5a.md` | ganchos resolvidos na base | sistemas | presente |
| `assets/modos/*.png` | floresta, vilarejo, templo, montanhas, campo, acampamento | Modos | presente |
| Referência visual da Forja do Ferreiro (roda Aprimorar/Gemas/Bênção/Qualidade) | citada pelo mapa seção 12 | Forja | **sem print próprio** em `docs/referencias/` (só `p7` da Forja Espiritual) |
| Referência de Habilidades | citada pelo pedido da branch | Habilidades | **ausente** em `docs/referencias/` |
| Referência de Mochila/Bag além de `p5`/`p6` | — | Mochila | `p5` e `p6` cobrem Meu Set; não há print separado da Bag |

Os `.png.import` ao lado de cada print também estão no repositório.

---

## Riscos de conflito entre branches

1. **`CHANGELOG_UI.md`.** Só o #57 criou o arquivo. A base não tem. A próxima branch que criar o mesmo arquivo gera conflito add/add. Resolução: um arquivo com uma seção por frente, sem apagar as outras.
2. **Tema / StyleBox.** Base: `ui/theme/panel_theme.gd` com `PANEL_ALPHA = 0.30` e `project.godot` aponta `themes/main_theme.tres`. #57: `themes/painel_overlay.tres` com alpha 0.7 e `PainelTema.gd`. O binder visual reaplica 0.30 e venceu no painel Herói (fail medido). Resolução: um alpha só, documentado, e o binder deixa de sobrescrever o painel aberto.
3. **Botões do Lobby.** Base: `top_bar.gd` emite `aba_pedida`; `nav_boot.gd` manda LOJA para a aba `loja`. #57 desconecta os pressed de `NavTab_loja` / `Tab_loja` e abre a Oficina. Qualquer branch que também religue LOJA, HERÓI ou `Lobby.tscn` conflita. Resolução: um roteador só, com tabela botão → painel, e LOJA com sub-rotas Mercado / Oficina / Loteria / Moedas.
4. **Nome `OficinaPanel`.** Base e #57 usam o mesmo nome para telas diferentes. O roteador do #57 apaga o outro. Resolução: nomes distintos (`OficinaCompraPanel` vs `OficinaOperacoesPanel`) antes do merge das outras frentes.
5. **Duas seleções de classe.** Herói (`character_equipment.gd`, JSON com Monk) e Habilidades (`skills_v99.gd` com Monk; manager sem Monk). Resolução: um componente, uma lista de classes.
6. **Gemas da Oficina vs Gemas da Forja.** #57 funde e mostra estoque. Forja encaixa e abre soquete. PR #20 traz `GemaManager` com graus 1–5. Resolução: uma API de fusão e uma de encaixe; não ativar as duas tabelas.
7. **`Lobby.tscn`.** Só o #57 adicionou o nó do roteador. Branches futuras que editem a mesma cena conflitam. Resolução: o roteador fica; as outras frentes só registram painéis nele.
8. **PR #17** já conflita com a base em `BagUI.gd` e `ForgePanel.gd`. A branch `cursor/ui-mochila`, quando existir, provavelmente mexe nos mesmos arquivos.

---

## D) Plano de consolidação

O status da seção B será aplicado diretamente em `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. Hoje esse caminho não existe; o conteúdo oficial está em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. A unificação cria o caminho pedido a partir desse arquivo e só então anota 🟢/🟡/🔴. Esta branch de status não edita o mapa.

Ordem segura, passo a passo:

1. **Congelar SHAs.** Fetch. Se as 6 branches continuarem ausentes, a unificação só pode absorver o #57 e o que já está na base.
2. **Mapa.** Copiar `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md` para `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md` sem mudar títulos. Aplicar a seção B.
3. **Tema.** Escolher um alpha. Até a decisão, não misturar 0.30 e 0.70 no mesmo painel. Corrigir o Herói para o alpha escolhido passar no validador. Ajustar o binder para não desfazer o tema do painel aberto.
4. **Merge #57.** Resolver `Lobby.tscn` mantendo o roteador. Renomear o `OficinaPanel` novo. Não apagar `ui/oficina/` nem a aba loja em texto até existir rota de Mercado.
5. **`CHANGELOG_UI.md`.** Manter o arquivo do #57 e acrescentar seções. Não substituir o arquivo inteiro.
6. **Herói (`cursor/ui-painel-heroi`).** Se a branch trouxer outra ficha, ficar com uma só. O wrapper do #57 pode permanecer como casca se a ficha continuar sendo `CharacterEquipment`. Uma seleção de classe.
7. **Habilidades.** Ligar o painel ao mesmo seletor de classe. Decidir Monk: dados e UI já mostram; `HabilidadesManager` recusa. Não criar segundo seletor.
8. **Mochila.** Não mesclar o PR #17 sem resolver `BagUI.gd` / `ForgePanel.gd`. Quebrar continua pendência de sistema se a branch só fizer placeholder.
9. **Forja.** A roda Aprimorar / Gemas / Bênção / Qualidade / Refino deve chamar `ForgeSys`, não recriar regra. Gemas de encaixe ficam aqui; gemas de compra ficam na Oficina.
10. **Loja.** Restaurar o caminho Mercado / Loteria / Moedas. LOJA não pode ser só a Oficina se a referência `p1`–`p3` pede as quatro sub-abas.
11. **Modos.** Manter Em breve onde não há cena. Não inventar cena de Titã, Arena, Torre, Ascensão ou Mundo Aberto no merge de UI.
12. **PRs laterais #17 e #20.** Fora da fila das 7 frentes. #17 só depois de rebase na base atual. #20 só depois de decidir se a regra de gema é a do mapa (3 graus) ou a do PR (5 graus).
13. **Validação final.**
    - Parse headless dos scripts tocados.
    - `validate_oficina_heroi.gd` com 0 fail, e o teste passa a clicar no botão, não só chamar o roteador.
    - Cada botão do Lobby abre o painel certo: JOGAR → Modos, HERÓI → Herói, ITENS → Mochila, LOJA → Loja/Oficina conforme a rota escolhida, FORJA → Forja.
    - Voltar e ESC fecham e o Lobby permanece.
    - Um painel por vez; reabrir não duplica.
    - Fundo com o alpha único escolhido, inclusive no Herói.

Não mesclar `main` no meio desta fila. O PR #16 continua sendo a integração da base, separado da unificação dos painéis.
