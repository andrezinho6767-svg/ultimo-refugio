# Status da unificação — Último Refúgio

Documento de preparação. Não altera código, cenas, temas, `scripts/systems/`, `data/` nem `project.godot`.

- Verificação: **2027-01-01 21:46 UTC** (`git fetch --all --prune` + GitHub). A verificação anterior, às 21:43 UTC, fica registrada abaixo onde o SHA não mudou.
- Base: `cursor/integracao-lobby-forja-economia-e6e7` @ `32fe83071730e14f9b586450af7b0e7efd549c6c` (2027-01-01 17:56:42 -0300, “Merge PR #54: Triagem 5A”).
- Branch deste arquivo: `cursor/ui-status-unificacao`.
- Legenda: 🟢 feito e verificado no código ou em execução headless · 🟡 parcial · 🔴 falta. O que não foi executado no jogo fica marcado como **estimativa**.
- Mapa oficial: o documento escrito `Ultimo-Refugio_Mapa-Completo-Sistemas.md`. Caminho real confirmado na base e na branch `cursor/ui-forja`: `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. O caminho `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md` **não existe**. Este arquivo de status não edita o mapa. As cores 🟢/🟡/🔴 só entram no mapa no fim, na unificação, sem reescrever a descrição do jogo.

## Checklist executável (topo)

Use esta lista na branch de unificação. Não comece o merge enquanto o item 0 estiver aberto.

0. [ ] `git fetch --all --prune` e anotar o SHA de cada uma das 7 branches de UI. Em 21:46 UTC as 7 existem. `cursor/ui-painel-heroi` está empilhada em `cursor/ui-paineis-funcionais`, não na base.
1. [ ] Criar a branch de unificação a partir de `cursor/integracao-lobby-forja-economia-e6e7` @ `32fe830`.
2. [ ] Não editar o mapa agora. O documento oficial é `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. A divergência com `docs/mapa/` fica registrada e não se cria pasta nova nesta preparação.
3. [ ] Merge de `cursor/ui-paineis-funcionais` (PR #57) por primeiro, porque já mexe em `scenes/lobby/Lobby.tscn`, no tema e em `CHANGELOG_UI.md`.
4. [ ] Antes de aceitar o #57: o painel Herói precisa ficar com alpha ~0.7. A reexecução headless deu **57 pass, 1 fail** (`Herói com fundo ~0.7 (0.30)`).
5. [ ] Unificar transparência num tema só. Candidato: `themes/painel_overlay.tres` + `scripts/ui/PainelTema.gd` (alpha 0.70). Hoje também existem `ui/theme/panel_theme.gd` (0.30), `themes/forja_panel_theme.tres` (0.70) e `themes/loja_mercado_theme.tres`.
6. [ ] Renomear o painel novo da Oficina. O #57 e a base usam o mesmo nome de nó `OficinaPanel` para telas diferentes.
7. [ ] Merge das outras branches, uma de cada vez: Herói (#64, depois do #57) → Habilidades → Mochila → Forja (#62) → Loja (#60) → Modos.
8. [ ] Em cada merge: juntar seções de `CHANGELOG_UI.md`; não duplicar seleção de classe; Gemas da Oficina de compra ≠ Gemas da Forja (encaixe).
9. [ ] Religar o Lobby. O #57 faz LOJA abrir a Oficina e deixa de abrir a loja antiga em texto. O #60 tem a aba Oficina só como atalho (`open_workshop_requested`). A unificação precisa das duas coisas: LOJA abre a Loja, e a aba Oficina abre a Oficina.
10. [ ] Mover validates e captures de `scenes/ui/` para uma pasta de ferramentas, se a unificação adotar essa pasta. Hoje estão em `scenes/ui/` e `scenes/ui/forja/`.
11. [ ] Parse headless e validação. No #62, a worktree limpa não repetiu os 88 checks do PR: `ForjaIcons` / `ForjaTheme` não declarados e o validador travou depois do parse.
12. [ ] Validar no Lobby: JOGAR, HERÓI, ITENS, LOJA, FORJA; fechar cada painel; o altar continua visível. A Forja antiga (`scenes/forge/Forge.tscn`, `ui/forja/`) continua até a troca explícita.
13. [ ] Só no fim: aplicar a seção B no documento do mapa `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`, item a item, destacando feito e falta. Não reescrever a descrição do jogo (pedras, gemas, materiais, regras).

---

## A) Status por branch

Fetch em 2027-01-01 21:46 UTC. As 7 branches existem. A revisão detalhada desta rodada cobre o #57 e o #62. As outras entram na tabela com SHA e PR; o diff completo delas fica para a próxima atualização, salvo o conflito da Loja, lido no PR #60 e no `CHANGELOG_UI.md` dessa branch.

| # | Branch | Remoto | Último commit inspecionado | PR |
|---|---|---|---|---|
| 1 | `cursor/ui-paineis-funcionais` | sim | `6213aa0c906ba3ed0522758774fd2375ffb56081` · 2027-01-01 21:39:01 +0000 · “Ligar botões do Lobby aos painéis Oficina e Herói” | [#57](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/57) aberto, base da integração, mergeable clean |
| 2 | `cursor/ui-painel-heroi` | sim | `9ccbd804db4151de717d66411a75f7394977018e` · 2027-01-01 21:45:39 +0000 · “Registrar o painel Herói no changelog de UI sem apagar a seção da Oficina” | [#64](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/64) aberto, **base `cursor/ui-paineis-funcionais`** |
| 3 | `cursor/ui-modos-jogo` | sim | `8e079ff63f1dee89b6e3445382b0a43e1ef8d1f4` · 2027-01-01 21:42:54 +0000 · “Adicionar estrutura base isolada do painel de Modos de Jogo” | [#59](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/59) |
| 4 | `cursor/ui-mochila` | sim | `85ef2c29e8e293109fcb0ea3ced73f8936e243c3` · 2027-01-01 21:42:37 +0000 · “Adicionar estrutura base isolada do painel da Mochila” | [#58](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/58) |
| 5 | `cursor/ui-forja` | sim | `b2e67f253bd0f8c47b80d02fe0ddfe5ef7e8710d` · 2027-01-01 21:44:38 +0000 · “Adicionar estrutura visual isolada do Painel Forja” | [#62](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/62) aberto, base da integração, mergeable clean |
| 6 | `cursor/ui-loja` | sim | `427eef2f9fa7f63b60edbfd2ae8dfc5eaa97075a` · 2027-01-01 21:43:36 +0000 · “Adicionar estrutura base do painel Loja/Mercado” | [#60](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/60) |
| 7 | `cursor/ui-habilidades` | sim | `438bad877f70e8e16bf7099ecac82bd0fea12299` · 2027-01-01 21:44:02 +0000 · “Adicionar estrutura base isolada do painel de Habilidades” | [#61](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/61) |

### 1. `cursor/ui-paineis-funcionais` — PR #57, terminada, incompleta para a unificação

Releitura do PR #57 e do diff em 21:46 UTC. O head continua `6213aa0`. Diff contra a base: 19 arquivos, +1463 / −1.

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

**Pontos do #57 para a unificação, relidos no PR e no diff:**

- O botão **LOJA** do Lobby agora abre a Oficina (Pedras / Gemas / Materiais) e deixa de abrir a loja antiga em texto. Isso conflita com `cursor/ui-loja` (PR #60): nessa branch a aba **Oficina** é só atalho e emite `open_workshop_requested`. O #60 não liga o Lobby. Se o #57 entrar sozinho, LOJA deixa de ser a Loja.
- Tema compartilhado candidato: `themes/painel_overlay.tres` + `scripts/ui/PainelTema.gd`, alpha 0.70. O #64 do Herói já reutiliza esse par. A Forja e a Loja criaram temas próprios.
- `scenes/ui/validate_oficina_heroi.gd` e `scenes/ui/capture_oficina_heroi.gd` ficaram em `scenes/ui/`. Podem ir para uma pasta de ferramentas na unificação. O capture precisa de display.
- Pendências de economia, lidas no código e no `CHANGELOG_UI.md` do #57: Pedras +6 a +12 e gemas sem oferta no `EconomyManager` (`shop_id` vazio); venda de materiais sem API — o botão Vender só informa a pendência e não altera o save.

**Riscos de conflito:** ver seção própria. Os principais são `CHANGELOG_UI.md`, tema 0.30 vs 0.70, nome `OficinaPanel` duplicado, e LOJA deixando de abrir a loja em texto de `lobby_tabs.gd`.

### 5. `cursor/ui-forja` — PR #62, estrutura visual, sem ligação

Commit `b2e67f253bd0f8c47b80d02fe0ddfe5ef7e8710d`. Diff contra a base: 23 arquivos, +2076 / −0. Só arquivos novos: `CHANGELOG_UI.md`, `scenes/ui/forja/`, `scripts/ui/forja/`, `themes/forja_panel_theme.tres`.

**Implementado de fato (lido no diff):**

- Cinco seções: Aprimorar (+), Gemas, Bênção, Qualidade/Polimento, Refino.
- `ForjaPanel` só desenha e emite `action_requested`. Não chama `ForgeSys`, `BencaoManager`, `QualidadeManager` nem `RefinoManager`.
- Item e contadores começam em placeholder (`forja_catalog.gd`).
- Fecha com Fechar ou Esc. `ForjaFactory.open_overlay` instancia o painel; o Lobby não chama essa fábrica.
- Tema próprio: `themes/forja_panel_theme.tres` com `bg_color` alpha 0.7 e `forja_theme.gd` com `PANEL_ALPHA := 0.70`.
- O `CHANGELOG_UI.md` desta branch cita o mapa no caminho real `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`.

**Coexistência:** `git diff` da base para `cursor/ui-forja` em `scenes/forge/`, `ui/forja/`, `scenes/lobby/`, `scripts/systems/`, `data/` e `project.godot` saiu vazio. A Forja antiga (`scenes/forge/Forge.tscn`, altar em `ui/forja/`) permanece. O painel novo vive em `scenes/ui/forja/` e `scripts/ui/forja/`. Os dois caminhos coexistem.

**Placeholder:** ações, item alvo e materiais. A ligação pedida pelo próprio changelog é `action_requested` → ForgeSys, BencaoManager, QualidadeManager e RefinoManager.

**Validação:** o PR afirma 88 checks, 0 falhas. Nesta máquina, worktree limpa do commit `b2e67f2`, sem cache `.godot`: o tema carregou e o alpha 0.70 passou; em seguida `forja_slot.gd` falhou o parse (`ForjaIcons` e `ForjaTheme` não declarados) e o painel instanciou como `Control` sem script. O validador não terminou e foi interrompido. Os 88/0 **não se repetiram** aqui. Os `class_name` existem nos arquivos; a falha é de cache de classe global numa árvore limpa, o mesmo tipo de problema já visto no PR #17.

**Arquivos principais:** `scripts/ui/forja/forja_panel.gd`, `forja_factory.gd`, `forja_theme.gd`, `forja_catalog.gd`, `scenes/ui/forja/ForjaPanel.tscn`, `themes/forja_panel_theme.tres`, `CHANGELOG_UI.md`.

**Riscos:** `CHANGELOG_UI.md` add/add com as outras frentes; tema próprio a unificar; Gemas desta Forja encaixam, Gemas da Oficina do #57 compram/fundem; FORJA do Lobby ainda abre o altar antigo.

### 2–4, 6 e 7. Outras branches já no remoto

Revisão de diff completa ainda não feita nesta rodada, exceto o ponto de conflito da Loja. O que a base já tinha continua válido até essa leitura.

| Branch | O que a base já tem | Nota desta verificação |
|---|---|---|
| `cursor/ui-painel-heroi` | `scenes/ui/CharacterEquipment.tscn` + `ui/character/character_equipment.gd`: classes lidas de `data/classes.json` (inclui `monk`), slots de `data/slots.json` (18), grava `save.classe`, mostra Poder e stats | A branch existe e o PR #64 está aberto, com base no #57. O próprio PR diz que HERÓI do Lobby continua abrindo `CharacterEquipment`. Diff completo ainda não revisado nesta rodada. |
| `cursor/ui-modos-jogo` | `ui/modos/modos_panel.gd` já abre pelo botão Modos / aba JOGAR. Campanha e Sobrevivência caem em `scenes/combat/Combat.tscn`. | Torre, Titã, Arena, Arena Espiritual, Ascensão e Mundo Aberto: `cena_do_modo` devolve vazio e o botão mostra **Em breve**. Não há cenas `scenes/torre`, `arena`, `titan`, `ascensao`, `mundo`. |
| `cursor/ui-mochila` | `ui/bag/bag_overlay_factory.gd` abre `scenes/ui/Bag.tscn`. `BagUI.gd` tem grade, filtros, equipar, vender, usar. | Quebrar item: nenhuma função `quebrar` encontrada na base. A branch `cursor/ui-mochila` e o PR #58 existem; o diff ainda não foi revisado nesta rodada. PR #17 continua aberto e em conflito com a base atual. |
| `cursor/ui-forja` | Ver seção própria acima. A Forja antiga continua na base e na branch. | Painel novo é visual e isolado. |
| `cursor/ui-loja` | Aba `loja` de `lobby_tabs.gd` monta texto e abre `scenes/ui/Shop.tscn`. | PR #60: abas Mercado, Oficina, Loteria e Moedas. A aba Oficina só emite `open_workshop_requested`. Não liga o Lobby. Conflito de produto com o #57, que faz LOJA abrir a Oficina direto. |
| `cursor/ui-habilidades` | `ui/skills/skills_panel.gd` lista 4 slots, níveis 0–3, seleção incluindo Monge em `skills_v99.gd`. `SkillSystem.upgrade` delega a `HabilidadesManager.upar`. | `HabilidadesManager.CLASSES` tem só 5 classes (sem `monk`). Na worktree limpa do #57 o script `HabilidadesManager.gd` falhou ao compilar. A branch `cursor/ui-habilidades` e o PR #61 existem; o diff ainda não foi revisado nesta rodada. |

A branch `cursor/ui-modos-jogo` e o PR #59 também existem; o diff ainda não foi revisado nesta rodada. O painel de modos da base continua sendo a referência até essa leitura.

---

## Revisão de PRs

Revisão só documental. Nada foi comentado nem aprovado no GitHub.

PRs abertos em 2027-01-01 21:46 UTC (11):

| PR | Base | Head | Papel |
|---|---|---|---|
| [#57](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/57) | integração | `cursor/ui-paineis-funcionais` | Oficina e ligação LOJA/HERÓI |
| [#58](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/58) | integração | `cursor/ui-mochila` | Mochila; diff ainda não revisado nesta rodada |
| [#59](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/59) | integração | `cursor/ui-modos-jogo` | Modos; diff ainda não revisado nesta rodada |
| [#60](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/60) | integração | `cursor/ui-loja` | Loja; aba Oficina é atalho |
| [#61](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/61) | integração | `cursor/ui-habilidades` | Habilidades; diff ainda não revisado nesta rodada |
| [#62](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/62) | integração | `cursor/ui-forja` | Forja visual isolada |
| [#63](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/63) | integração | `cursor/ui-status-unificacao` | este documento |
| [#64](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/64) | `cursor/ui-paineis-funcionais` | `cursor/ui-painel-heroi` | Herói, empilhado no #57 |
| [#16](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/16) | `main` | integração | base da unificação |
| [#17](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/17) | integração (SHA antigo `d6567e3`) | `cursor/fix-mochila-icones-37cc` | conflito com a base atual |
| [#20](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/20) | integração (SHA antigo `d6567e3`) | `cursor/sistema-gemas-v99-8544` | lógica de gemas |

### PR #57 — Painéis funcionais

**Pastas.** Os arquivos novos estão em `scripts/ui/`, `scenes/ui/`, `scenes/lobby/Lobby.tscn`, `themes/` e `CHANGELOG_UI.md`. Não toca `scripts/systems/`, `data/` nem `project.godot`. Isso bate com o recorte de UI.

**Scripts de validação e captura.** `scenes/ui/validate_oficina_heroi.gd` e `scenes/ui/capture_oficina_heroi.gd` ficaram em `scenes/ui/`. Não são cena jogável. Na unificação podem ir para uma pasta de ferramentas. O capture depende de display.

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

**Comportamento de produto.** LOJA passa a abrir a Oficina de Pedras/Gemas/Materiais, no lugar da loja antiga em texto. Na base, `nav_boot.gd` mapeia `loja` → aba `loja`. Depois do #57 esse caminho deixa de ser o do botão LOJA. O PR #60 espera que a aba Oficina da Loja seja só um atalho. Os dois desenhos não podem valer ao mesmo tempo sem uma rota explícita.

**Pendências de economia do #57.** Pedras +6 a +12 sem `shop_id`; gemas sem oferta de compra no `EconomyManager`; venda sem API.

**Fora do permitido:** não encontrado neste diff.

### PR #62 — Painel Forja

**Pastas.** Só arquivos novos em `scenes/ui/forja/`, `scripts/ui/forja/`, `themes/forja_panel_theme.tres` e `CHANGELOG_UI.md`. Não altera `scenes/forge/Forge.tscn`, `ui/forja/`, Lobby, systems, data nem `project.godot`.

**Placeholder.** O painel emite sinais e não chama ForgeSys, BencaoManager, QualidadeManager nem RefinoManager. O changelog da branch lista essa ligação como pendência.

**Tema.** Tema próprio com alpha 0.70. Candidato a ser absorvido pelo tema compartilhado do #57, não a ficar como terceiro tema.

**Validação.** O PR diz 88/0. A reexecução em worktree limpa falhou o parse de `class_name` e o validador travou. Não marcar a Forja nova como verde.

**Coexistência.** A Forja antiga continua. O botão FORJA do Lobby ainda não abre o painel novo.

**Scripts.** `validate_forja_panel.gd` e `capture_forja_panel.gd` estão em `scenes/ui/forja/`, o mesmo padrão do #57.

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

**Caminho real, confirmado em 21:46 UTC.** O mapa oficial é o documento escrito `Ultimo-Refugio_Mapa-Completo-Sistemas.md`: descrição do jogo, o que cada pedra, gema e material faz, e as regras. Na base e na branch `cursor/ui-forja` o arquivo está em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. `docs/mapa/` não existe na base nem na branch da Forja (GitHub 404 em `docs/mapa` na branch da Forja). A divergência fica registrada. Este status não edita o mapa.

A seção abaixo segue esse arquivo, na mesma ordem e com os mesmos títulos. As cores ficam só aqui até a unificação. No fim, o status será aplicado no próprio documento do mapa, destacando feito e falta, sem reescrever a descrição do jogo.

Contagem dos 41 itens das seções 1–12, pela cor do conjunto de cada item: **1 verde, 31 amarelos, 9 vermelhos**. O único verde de conjunto é o nível de conta (1.4). Várias lógicas internas estão verdes e o conjunto fica amarelo porque a UI ou a cena não fecha o item. Seções 13 e 14 ficam fora dessa conta. Destaques pedidos: Forja, Oficina, Herói, Mochila, Loja, Habilidades, Modos e Economia estão todos **amarelos** no conjunto UI+lógica, salvo a lógica de Economia e a de Loteria, marcadas à parte.

### 1. PERSONAGEM

#### 1.1 Classes (6) — 🟡

Lógica 🟡: `data/classes.json` tem as 6 classes e os multiplicadores do mapa, inclusive Monk. `HabilidadesManager.CLASSES` exclui Monk (“omitido por decisão do dono”). UI 🟡: `character_data.class_ids()` lê o JSON, então o Herói pode listar Monk se o JSON carregar; o fallback sem JSON são 5 classes. Origem: base `32fe830`, `data/classes.json`, `ui/character/character_data.gd`, `scripts/systems/HabilidadesManager.gd`. A branch `cursor/ui-painel-heroi` existe (PR #64, base no #57); o diff completo ainda não foi revisado nesta rodada.

#### 1.2 Habilidades (HAB + TIPOS + PASSIVA) — 🟡

Lógica 🟡: `data/habilidades.json` e `HabilidadesManager` têm 4 slots, níveis 0–3 e pontos `nível+2−soma`, com teste `tests/test_habilidades_v99.gd`. Monk está no JSON (`classes_ativas`) e fora de `CLASSES` do manager. Na worktree limpa o manager não compilou. UI 🟡: `ui/skills/skills_panel.gd` mostra os 4 slots; `SkillSystem.upgrade` chama `HabilidadesManager.upar`. A branch `cursor/ui-habilidades` existe (PR #61); o diff ainda não foi revisado nesta rodada.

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

Lógica 🟢: `ForgeManager.refine` / `forge` sem falha; `data/materials.json` tem `PEDRA_CUSTO` e `PEDRA_FUSAO` iguais ao mapa; `fuse_stones` usa a razão. UI 🟡: altar `ui/forja/altar_panel.gd` chama forja; a referência `p7` (roda) não está reproduzida no altar lido. A branch `cursor/ui-forja` (PR #62) acrescenta um painel visual com as cinco seções, ainda sem chamar os managers. A Forja antiga continua. Compra +6..+12 ausente no catálogo da loja (CHANGELOG do #57).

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

Painel de Modos na base: 🟡. A branch `cursor/ui-modos-jogo` existe (PR #59); o diff ainda não foi revisado nesta rodada.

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
| Forja | 🟡 altar antigo intacto; painel novo do #62 ainda placeholder e sem Lobby | 🟢 +1..+12, fusão, bênção, evolução, compose | 🟡 | base + #62 |
| Oficina | 🟡 duas telas com o mesmo nome de nó | 🟡 compra parcial no #57 | 🟡 | base + #57 |
| Herói | 🟡 `CharacterEquipment`; alpha 0.30 no #57 | 🟡 classe gravada no save | 🟡 | base + #57 |
| Mochila | 🟡 grade, filtro, equipar, vender | 🟡 inventário; quebra ausente | 🟡 | base; PR #58 ainda sem revisão de diff |
| Loja | 🟡 #57 faz LOJA abrir a Oficina; #60 tem Loja isolada com aba Oficina de atalho | 🟢 `buy_shop_item` | 🟡 | base + #57 + #60 |
| Habilidades | 🟡 painel 4 slots | 🟡 manager; compile falhou na worktree limpa | 🟡 | base; PR #61 ainda sem revisão de diff |
| Modos | 🟡 painel; 6 entradas Em breve | 🟡 `ModeManager` + energia | 🟡 | base; PR #59 ainda sem revisão de diff |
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
| `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md` | Mapa oficial escrito: regras, pedras, gemas, materiais | todos | presente **neste** caminho, na base e na branch da Forja |
| `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md` | caminho citado em pedido anterior | todos | **ausente**; divergência registrada |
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

1. **`CHANGELOG_UI.md`.** A base não tem o arquivo. #57, #60 e #62 criam o arquivo inteiro: conflito add/add. O #64 já acrescenta uma seção em cima do #57. Resolução: um arquivo com uma seção por frente.
2. **Tema / StyleBox.** Base: `ui/theme/panel_theme.gd` com alpha 0.30. #57: `themes/painel_overlay.tres` + `PainelTema.gd`, alpha 0.70, candidato a tema único. #62: `themes/forja_panel_theme.tres`, alpha 0.70. #60: `themes/loja_mercado_theme.tres`. O binder visual reaplica 0.30 e venceu no Herói do #57 (fail medido).
3. **Botões do Lobby.** #57 faz LOJA abrir a Oficina e deixa de abrir a loja antiga em texto. #60 não liga o Lobby e trata a aba Oficina como atalho `open_workshop_requested`. Na unificação, LOJA abre a Loja; a aba Oficina abre a Oficina do #57. FORJA ainda abre o altar antigo; o painel do #62 não está ligado.
4. **Nome `OficinaPanel`.** Base e #57 usam o mesmo nome para telas diferentes. O roteador do #57 apaga o outro. Resolução: nomes distintos (`OficinaCompraPanel` vs `OficinaOperacoesPanel`) antes do merge das outras frentes.
5. **Duas seleções de classe.** Herói (`character_equipment.gd`, JSON com Monk) e Habilidades (`skills_v99.gd` com Monk; manager sem Monk). Resolução: um componente, uma lista de classes.
6. **Gemas da Oficina vs Gemas da Forja.** #57 funde e mostra estoque. Forja encaixa e abre soquete. PR #20 traz `GemaManager` com graus 1–5. Resolução: uma API de fusão e uma de encaixe; não ativar as duas tabelas.
7. **`Lobby.tscn`.** Só o #57 adicionou o nó do roteador. Branches futuras que editem a mesma cena conflitam. Resolução: o roteador fica; as outras frentes só registram painéis nele.
8. **PR #17** já conflita com a base em `BagUI.gd` e `ForgePanel.gd`. A branch `cursor/ui-mochila`, quando existir, provavelmente mexe nos mesmos arquivos.

---

## D) Plano de consolidação

O mapa oficial é `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. `docs/mapa/` não existe. Esta preparação não edita o mapa. O status por item fica só neste arquivo, na ordem das seções do mapa.

Passo explícito do fim da unificação: aplicar a seção B no documento `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`, item a item, destacando o que está feito e o que falta. Não reescrever a descrição do jogo.

Ordem segura, passo a passo:

1. **Congelar SHAs.** Fetch. As 7 branches já existem em 21:46 UTC. Anotar o SHA de cada uma antes do merge.
2. **Mapa, só no fim.** Não mexer no mapa durante os merges. Depois da validação, aplicar o status da seção B em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`, destacando feito e falta, sem reescrever regras, pedras, gemas ou materiais.
3. **Tema.** Escolher um alpha. Até a decisão, não misturar 0.30 e 0.70 no mesmo painel. Corrigir o Herói para o alpha escolhido passar no validador. Ajustar o binder para não desfazer o tema do painel aberto.
4. **Merge #57.** Resolver `Lobby.tscn` mantendo o roteador. Renomear o `OficinaPanel` novo. Não apagar `ui/oficina/` nem a aba loja em texto até existir rota de Mercado.
5. **`CHANGELOG_UI.md`.** Manter o arquivo do #57 e acrescentar seções. Não substituir o arquivo inteiro.
6. **Herói (`cursor/ui-painel-heroi`).** Se a branch trouxer outra ficha, ficar com uma só. O wrapper do #57 pode permanecer como casca se a ficha continuar sendo `CharacterEquipment`. Uma seleção de classe.
7. **Habilidades.** Ligar o painel ao mesmo seletor de classe. Decidir Monk: dados e UI já mostram; `HabilidadesManager` recusa. Não criar segundo seletor.
8. **Mochila.** Não mesclar o PR #17 sem resolver `BagUI.gd` / `ForgePanel.gd`. Quebrar continua pendência de sistema se a branch só fizer placeholder.
9. **Forja (#62).** Manter a Forja antiga até a troca. Ligar `action_requested` a ForgeSys, BencaoManager, QualidadeManager e RefinoManager. Unificar `themes/forja_panel_theme.tres` no tema compartilhado. Gemas desta Forja encaixam; gemas da Oficina compram ou fundem. Corrigir o parse de `class_name` em árvore limpa antes de aceitar o validador.
10. **Loja (#60).** LOJA abre a Loja com Mercado / Oficina / Loteria / Moedas. A aba Oficina dispara o painel da Oficina do #57. Desfazer o atalho do #57 que faz LOJA pular a Loja.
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
