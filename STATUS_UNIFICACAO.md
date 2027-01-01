# Status da unificação — Último Refúgio

Documento de preparação. Não altera código, cenas, temas, `scripts/systems/`, `data/` nem `project.godot`. O mapa oficial recebe asteriscos e linhas `Status:`, nesta branch. O guia curto da consolidação está em `README_UNIFICACAO.md`.

- Verificação: **2027-01-01 22:12 UTC** (`git fetch` + GitHub). O #57 corrigido continua em `9b5370d`. O #64 continua sujo contra essa correção. O PR #65 de capturas, branch `cursor/ui-capturas` @ `fb0ddf6`, está aberto e merge limpo.
- Base: `cursor/integracao-lobby-forja-economia-e6e7` @ `32fe83071730e14f9b586450af7b0e7efd549c6c` (2027-01-01 17:56:42 -0300, “Merge PR #54: Triagem 5A”).
- Branch deste arquivo: `cursor/ui-status-unificacao`.
- Legenda: 🟢 feito e verificado no código ou em execução headless · 🟡 parcial · 🔴 falta. O que não foi executado no jogo fica marcado como **estimativa**.
- Mapa oficial: o documento escrito `Ultimo-Refugio_Mapa-Completo-Sistemas.md`. Caminho real confirmado na base e na branch `cursor/ui-forja`: `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. O caminho `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md` **não existe**. Esta branch é a única que edita o mapa. As mudanças de UI entram com asterisco. Nesta passada, cada item numerado recebeu 🟢/🟡/🔴, sem reescrever a descrição do jogo. O caminho pedido `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md` não existe; as cores foram aplicadas em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`.

## Regra permanente do Lobby

Nunca criar ou substituir o lobby. O único lobby jogável é `scenes/lobby/Lobby.tscn`: altar 3D, herói e botões flutuantes estilo AR. Forja, Oficina, Herói, Mochila, Modos, Loja e Habilidades abrem como overlay com cerca de 30% de transparência (alpha 0.70) por cima desse altar, ligados aos botões que já existem. Um lobby paralelo, uma cena nova de hub ou a troca do visual AR quebram a unificação.

## Resumo executivo

Estado geral: preparação. O #57 em `9b5370d` mantém o Lobby Altar. LOJA abre a Loja original. A Oficina abre por `AbrirOficina` e `OficinaBtn`. HERÓI abre o overlay do personagem.
Mapa, seções 1–12: **1 verde, 31 amarelos, 9 vermelhos**. O único verde de conjunto é o nível de conta (1.4). Os 41 itens têm status. Lacunas de cobertura estão listadas na seção B.
PRs: #57 merge limpo, validador 52/0. #60 merge limpo, validador 48/0. #64 ficou no #57 antigo `6213aa0` e conflita em `CHANGELOG_UI.md`. #65 só traz capturas. #17 continua sujo.
Validadores reexecutados: #57 52/0, #58 45/0, #59 44 OK, #60 48/0, #61 40/0, #64 39/0. O #62 não repetiu 88/0.
Riscos principais: rebase do #64 sem devolver o roteador antigo, `CHANGELOG_UI.md` add/add, binder em alpha 0.30, e duas regras de gema se o #20 entrar.
Referências reais: `docs/referencias/p1` a `p8`, mais as capturas do #65 em `docs/referencias/capturas_estado_atual/`. `docs/referencias/ui_prints/` não existe.
Próximo passo: unificação a partir de `32fe830`, merge do #57 corrigido, rebase do #64 mantendo o roteador de `9b5370d`, depois ligar cada painel aos botões existentes do altar.

## Pendências críticas

- O #64 está sujo contra o #57 corrigido. Sem rebase, o merge do Herói para em `CHANGELOG_UI.md`. O rebase precisa manter o roteador de `9b5370d`. O roteador antigo, ainda presente no #64, religa LOJA à Oficina.
- `CHANGELOG_UI.md` nasce em várias branches. Cada merge precisa juntar seções, sem substituir o arquivo.
- O validador do #62 não repetiu 88/0 em árvore limpa. A Forja nova não entra como validada.
- O #17 continua sujo. Não mesclar antes de ligar a Mochila.
- O #20 traz graus de gema 1–5, fora do mapa. Não misturar com a regra de 3 graus.
- Os painéis novos, fora Oficina e Herói do #57, ainda não estão ligados aos botões existentes do Lobby Altar.
- Qualquer frente que crie lobby novo, troque `scenes/lobby/Lobby.tscn` por outra cena de hub ou cubra o altar com uma tela opaca fica fora da unificação.
- O binder ainda repõe alpha 0.30 na Bag e no `CharacterEquipment`.
- Venda de material e quebra de item não têm API. Não ligar esses botões ao save.

## Índice

1. [Regra permanente do Lobby](#regra-permanente-do-lobby)
2. [Resumo executivo](#resumo-executivo)
3. [Pendências críticas](#pendências-críticas)
4. [Mapeamento botão → painel](#mapeamento-botão--painel)
5. [Checklist executável](#checklist-executável-topo)
6. [Lista priorizada de PRs](#lista-priorizada-de-prs-e-branches)
7. [Tabela resumida de status](#tabela-resumida-de-status)
8. [A) Status por branch](#a-status-por-branch)
9. [Revisão de PRs](#revisão-de-prs)
10. [B) Status no mapa oficial](#b-status-no-mapa-oficial)
11. [C) Referências, e divergências de caminho e de alpha](#c-inventário-de-referências-para-o-pacote-final)
12. [Riscos de conflito](#riscos-de-conflito-entre-branches)
13. [Riscos restantes e mitigações](#riscos-restantes-e-mitigações)
14. [D) Plano de consolidação](#d-plano-de-consolidação)
15. [E) Pastas propostas](#e-estrutura-de-pastas-proposta-para-o-projeto-unificado)
16. [F) Validação headless](#f-checklist-de-validação-pós-merge-godot-headless)
17. [G) Integração com systems](#g-pontos-de-integração-com-systems)
18. [H) Performance de UI](#h-performance-e-organização-de-ui)
19. [I) Branches e PRs antigos](#i-branches-e-prs-antigos)
20. [J) Como ligar um botão do Lobby](#j-como-ligar-um-botão-do-lobby-a-um-painel)
21. [K) Recursos visuais prioritários](#k-recursos-visuais-prioritários-que-faltam)
22. [L) Como continuar depois da unificação](#l-fluxo-para-continuar-depois-da-unificação)
23. [Como testar os painéis após a unificação](#como-testar-os-painéis-após-a-unificação)
24. [Dependências externas](#dependências-externas)
25. [Próximos passos recomendados após a unificação](#próximos-passos-recomendados-após-a-unificação)
26. [Como o usuário pode validar o progresso atual](#como-o-usuário-pode-validar-o-progresso-atual)

## Mapeamento botão → painel

Lido em `LobbyPainelRouter.ROTAS_UNIFICACAO` no #57 `9b5370d`, e conferido nos nomes reais da base: `NavTab_*` em `ui/nav/top_bar.gd`, `Tab_*` em `ui/lobby/ar_tab_icon.gd`, `NavLutar` e `NavForjar` em `ui/nav/bottom_hud.gd`, `NavAbrirModos` em `ui/nav/nav_boot.gd`, `AbrirOficina` em `ui/forja/altar_panel.gd`, `OficinaBtn` em `ui/bag/bag_overlay_factory.gd`.

O roteador, nesta branch, só liga HERÓI e a Oficina. Os outros botões continuam no fluxo original do altar até a unificação. Nenhum desses destinos cria lobby novo.

| Botão que já existe no Lobby Altar | Hoje, no #57 corrigido | Na unificação |
|---|---|---|
| `NavTab_jogar`, `Tab_jogar`, `NavLutar`, `NavAbrirModos` | Modos já existentes (`ui/modos/`) | `modos_jogo_factory.gd` do #59, overlay |
| `NavTab_heroi`, `Tab_heroi` | Herói (`scenes/ui/Heroi.tscn`) | `HeroPanelFactory` do #64, overlay |
| `NavTab_itens`, `Tab_mochila` | Mochila já existente (`Bag.tscn`) | `mochila_factory.gd` do #58, overlay |
| `NavTab_loja`, `Tab_loja` | Loja original | `loja_factory.gd` do #60, overlay |
| `NavTab_forja`, `Tab_ferreiro`, `NavForjar` | Forja do Altar já existente (Ferreiro / Forja Normal) | `forja_factory.gd` do #62, overlay |
| `Tab_habilidades` | Habilidades já existentes | `habilidades_factory.gd` do #61, overlay |
| `AbrirOficina`, `OficinaBtn` | Oficina Pedras/Gemas/Materiais | Manter. A aba Oficina da Loja #60 emite `open_workshop_requested` e chama `open_oficina` |
| `Tab_forja_espiritual` | Aba Forja Espiritual do altar (mapa §3.8–§3.11) | Continua no altar. Não é o painel do #62 |

A barra superior não tem aba Habilidades. Habilidades abre pelo medalhão AR `Tab_habilidades`. A Forja Espiritual também não entra nas 7 rotas de `ROTAS_UNIFICACAO`.

## Checklist executável (topo)

Ordem de prioridade da consolidação. O item 1 vem antes de qualquer merge. Em nenhum passo se cria ou se substitui o Lobby Altar.

1. [ ] `git fetch --all --prune`. Anotar o SHA. Em 22:09 UTC: #57 `9b5370d`, #58 `85ef2c2`, #59 `8e079ff`, #60 `427eef2`, #61 `438bad8`, #62 `b2e67f2`, #64 `9ccbd80`, #65 `fb0ddf6`. O #64 continua empilhado no #57 antigo `6213aa0`.
2. [ ] Criar a branch de unificação a partir de `cursor/integracao-lobby-forja-economia-e6e7` @ `32fe830`. A cena do Lobby continua `scenes/lobby/Lobby.tscn`.
3. [ ] No mapa, manter os asteriscos e as cores já aplicadas. Não reescrever a descrição do jogo.
4. [ ] Decidir os PRs antigos ainda abertos antes de misturar regra: #17 (slot/ícone, conflito com a base) e #20 (gemas em graus 1–5, fora do mapa). Não fechar nada nesta preparação.
5. [ ] Merge do #57 corrigido (`9b5370d`). Conferir que o altar, os medalhões AR e o HUD continuam, e que LOJA abre a Loja original. Renomear o `OficinaPanel` novo se o nome ainda colidir com a Oficina antiga.
6. [ ] Um tema só: `themes/painel_overlay.tres` + `scripts/ui/PainelTema.gd`, alpha 0.70. Os temas próprios das outras frentes saem depois.
7. [ ] Rebase do #64 no #57 corrigido e merge. O #64 não entra antes do #57. O rebase mantém o roteador de `9b5370d`. Depois, o roteador troca `Heroi.tscn` por `HeroPanelFactory`. Fica um seletor: `HeroClassSelect`.
8. [ ] Merge da Loja (#60). `NavTab_loja` e `Tab_loja` abrem a Loja do #60 em overlay. A aba Oficina emite `open_workshop_requested` e chama `open_oficina`. A Loja original em texto só sai depois dessa troca.
9. [ ] Merge da Forja (#62). `NavTab_forja`, `Tab_ferreiro` e `NavForjar` passam a abrir o painel novo em overlay. Manter `scenes/forge/Forge.tscn` e `ui/forja/` até a troca. A aba `forja_espiritual` continua no altar. Ligar `action_requested` aos managers da seção G. Corrigir o parse de `class_name` antes de aceitar o validador.
10. [ ] Merge de Habilidades (#61), Mochila (#58) e Modos (#59), um de cada vez. Ligar `Tab_habilidades`, `NavTab_itens` / `Tab_mochila` e os botões de JOGAR aos overlays. Juntar `CHANGELOG_UI.md` sem apagar seção.
11. [ ] O #65 pode entrar a qualquer momento: só imagens, README e o script de captura. Não altera o Lobby.
12. [ ] Depois de cada merge: import headless, grep de UID e o checklist da seção F. Conferir que `scenes/lobby/Lobby.tscn` continua sendo a cena do altar.
13. [ ] Só então mover pastas para a estrutura da seção E, levando o `.uid` e corrigindo `ext_resource`.
14. [ ] As cores da seção B já estão no mapa real. Na unificação, só atualizar a cor se o estado mudar.

---

## Lista priorizada de PRs e branches

Estado dos PRs abertos em 22:01 UTC. Merge limpo não significa pronto para o Lobby.

| Ordem | PR | Branch | Por quê nesta posição |
|---|---|---|---|
| 0 | #16 | `cursor/integracao-lobby-forja-economia-e6e7` @ `32fe830` | É a base. Merge limpo contra `main`. A unificação parte daqui, não de `main`. |
| 1 | #63 | `cursor/ui-status-unificacao` | Só documentação e asteriscos do mapa. Não entra no merge do jogo. |
| 2 | #17 | `cursor/fix-mochila-icones-37cc` | Aberto e sujo (`mergeable: false`). Decidir antes de ligar a Mochila. Não mesclar no estado atual. |
| 3 | #20 | `cursor/sistema-gemas-v99-8544` | Agora merge limpo contra a base atual. Ainda traz graus 1–5, fora do mapa. Decidir a regra antes de ligar fusão e encaixe. Não entra na fila de UI. |
| 4 | #57 | `cursor/ui-paineis-funcionais` @ `9b5370d` | Primeiro merge de UI. Mantém o Lobby Altar. LOJA abre a Loja original. Oficina pelos botões já existentes. HERÓI abre overlay. Validador 52/0. |
| 5 | #64 | `cursor/ui-painel-heroi` @ `9ccbd80` | GitHub em 22:09 UTC: `mergeable: false`, `dirty`. Base ainda é o #57 antigo `6213aa0`. Rebase antes do merge, mantendo o roteador corrigido. Validador 39/0. |
| 6 | #60 | `cursor/ui-loja` @ `427eef2` | Merge limpo. Validador 48/0. Entra antes de trocar a Loja original. LOJA abre esta Loja em overlay; a aba Oficina chama `open_oficina`. |
| 7 | #62 | `cursor/ui-forja` @ `b2e67f2` | Merge limpo. Painel isolado da Forja Normal. A Forja antiga continua até a troca. A Forja Espiritual do altar não é este painel. O validador não repetiu 88/0 em árvore limpa. |
| 8 | #58 | `cursor/ui-mochila` @ `85ef2c2` | Merge limpo. Validador isolado 45/0. ITENS ainda abre `Bag.tscn`. |
| 9 | #61 | `cursor/ui-habilidades` @ `438bad8` | Merge limpo. Painel isolado. Validador 40 pass e 0 fail. Não liga o Lobby. |
| 10 | #59 | `cursor/ui-modos-jogo` @ `8e079ff` | Merge limpo. Validador isolado 44 OK e 0 fail. JOGAR ainda abre `ui/modos/`. |
| — | #65 | `cursor/ui-capturas` @ `fb0ddf6` | Só capturas. Merge limpo contra a base. Pode entrar fora da fila dos painéis. Não altera o Lobby. |

Ordem de merge final das 7 frentes, todas com PR: #57, rebase e merge do #64, #60, #62, #58, #61, #59. O #64 não entra antes do #57. O #65 não entra nessa fila. Depois de cada merge de painel: ligar o botão existente do altar ao overlay, sem criar lobby. HERÓI passa a abrir `HeroPanel` do #64, unificar o seletor de classe, tema em 0.70 e validar. As cores já estão no mapa.

---

## Tabela resumida de status

Estimativa. As horas somam as linhas da seção B. A Mochila nova do #58 entra como UI parcial: o validador isolado passou, e o Lobby ainda abre `Bag.tscn`.

| Sistema | Status | Esforço restante (estimativa) | Branch principal |
|---|---|---|---|
| Personagem (classes, habilidades, metamorfose, nível, trajes) | 🟡 | 21 h | base; `cursor/ui-painel-heroi`, `cursor/ui-habilidades` |
| Equipamento (slots, raridade, fórmula, sets) | 🟡 | 16 h | base; `cursor/ui-painel-heroi` |
| Forja e consumíveis | 🟡 | 96 h | base; `cursor/ui-forja`. Forja Normal é o +1 a +12. Forja Espiritual (§3.8–§3.11) é a aba `forja_espiritual` do altar |
| Combate (UPS, combos do mapa) | 🔴 | 32 h | base |
| Modos | 🟡 | 126 h | base; `cursor/ui-modos-jogo` |
| Loteria | 🟡 | 4 h | base; aba no `cursor/ui-loja` |
| Missões e crônicas | 🟡 | 18 h | base |
| Poder e Árvore | 🟡 | 8 h | base |
| Passe | 🔴 | 16 h | base |
| Drops | 🔴 | 16 h | base |
| Economia | 🟡 | 6 h | base |
| Lobby | 🟡 | 6 h | base; `cursor/ui-paineis-funcionais`. O altar permanece; os painéis entram como overlay |
| Oficina de compra | 🟡 | dentro de Economia e Lobby | `cursor/ui-paineis-funcionais` |
| Herói | 🟡 | dentro de Personagem e Equipamento | `cursor/ui-painel-heroi` |
| Mochila | 🟡 | quebra 16 h, à parte do compose | `cursor/ui-mochila` |
| Loja | 🟡 | dentro de Economia e Lobby | `cursor/ui-loja` |
| Habilidades | 🟡 | dentro de Personagem | `cursor/ui-habilidades` |

Soma das 41 linhas do mapa: **365 h**, estimativa.

---

## A) Status por branch

Fetch em 2027-01-01 22:09 UTC. As 7 branches de UI estão no remoto: #57 a #61, `cursor/ui-painel-heroi` (#64) e `cursor/ui-forja` (#62). O #57 está em `9b5370d`. O validador do #64 deu 39/0. A branch `cursor/ui-capturas` (#65) também está no remoto e não é frente de painel.

| # | Branch | Remoto | Último commit inspecionado | PR |
|---|---|---|---|---|
| 1 | `cursor/ui-paineis-funcionais` | sim | `9b5370d4e9625487e0ebfc973cf819ae16f21297` · 2027-01-01 22:00:06 +0000 · “Corrigir o Lobby Altar e o mapeamento dos botões” | [#57](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/57) aberto, base da integração, mergeable clean |
| 2 | `cursor/ui-painel-heroi` | sim | `9ccbd804db4151de717d66411a75f7394977018e` · 2027-01-01 21:45:39 +0000 · “Registrar o painel Herói no changelog de UI sem apagar a seção da Oficina” | [#64](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/64) aberto, **base `cursor/ui-paineis-funcionais`** |
| 3 | `cursor/ui-modos-jogo` | sim | `8e079ff63f1dee89b6e3445382b0a43e1ef8d1f4` · 2027-01-01 21:42:54 +0000 · “Adicionar estrutura base isolada do painel de Modos de Jogo” | [#59](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/59) |
| 4 | `cursor/ui-mochila` | sim | `85ef2c29e8e293109fcb0ea3ced73f8936e243c3` · 2027-01-01 21:42:37 +0000 · “Adicionar estrutura base isolada do painel da Mochila” | [#58](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/58) |
| 5 | `cursor/ui-forja` | sim | `b2e67f253bd0f8c47b80d02fe0ddfe5ef7e8710d` · 2027-01-01 21:44:38 +0000 · “Adicionar estrutura visual isolada do Painel Forja” | [#62](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/62) aberto, base da integração, mergeable clean |
| 6 | `cursor/ui-loja` | sim | `427eef2f9fa7f63b60edbfd2ae8dfc5eaa97075a` · 2027-01-01 21:43:36 +0000 · “Adicionar estrutura base do painel Loja/Mercado” | [#60](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/60) |
| 7 | `cursor/ui-habilidades` | sim | `438bad877f70e8e16bf7099ecac82bd0fea12299` · 2027-01-01 21:44:02 +0000 · “Adicionar estrutura base isolada do painel de Habilidades” | [#61](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/61) |

### 1. `cursor/ui-paineis-funcionais` — PR #57, correção publicada em `9b5370d`

Correção relida em 22:09 UTC. O head continua `9b5370d` (“Corrigir o Lobby Altar e o mapeamento dos botões”). A primeira entrega, `6213aa0`, desviou o Lobby Altar: religou LOJA à Oficina e reescreveu cliques da barra e dos medalhões. A correção desfaz isso. O Lobby continua `scenes/lobby/Lobby.tscn`. O diff de `Lobby.tscn` contra a base só acrescenta o nó `LobbyPainelRouter`. Não há lobby novo nem lobby paralelo. **LOJA** abre a Loja original. A Oficina abre por `AbrirOficina` e `OficinaBtn`. HERÓI abre o overlay do personagem, alpha 0.70, por cima do altar. O mapa das 7 frentes está em `LobbyPainelRouter.ROTAS_UNIFICACAO`. A revalidação anterior deu **52 pass, 0 fail**. O texto abaixo descreve a primeira entrega e fica como histórico; o estado atual é esta correção.

Releitura anterior, head `6213aa0`: Diff contra a base: 19 arquivos, +1463 / −1.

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

- Histórico da primeira entrega: LOJA abria a Oficina e o clique do altar foi reescrito. A correção `9b5370d` manteve o Lobby Altar e devolveu LOJA à Loja original. Na unificação, a aba Oficina do #60 chama `open_oficina`. Os outros painéis entram pelos botões da tabela de mapeamento, sempre como overlay.
- Tema compartilhado candidato: `themes/painel_overlay.tres` + `scripts/ui/PainelTema.gd`, alpha 0.70. O #64 do Herói já reutiliza esse par. A Forja e a Loja criaram temas próprios.
- `scenes/ui/validate_oficina_heroi.gd` e `scenes/ui/capture_oficina_heroi.gd` ficaram em `scenes/ui/`. Podem ir para uma pasta de ferramentas na unificação. O capture precisa de display.
- Pendências de economia, lidas no código e no `CHANGELOG_UI.md` do #57: Pedras +6 a +12 e gemas sem oferta no `EconomyManager` (`shop_id` vazio); venda de materiais sem API — o botão Vender só informa a pendência e não altera o save.

**Riscos de conflito:** ver seção própria. Os principais são `CHANGELOG_UI.md`, tema 0.30 vs 0.70, nome `OficinaPanel` duplicado, e o rebase do #64 devolver o roteador antigo, que religa LOJA à Oficina.

### 4. `cursor/ui-mochila` — PR #58, estrutura isolada, sem Lobby

Commit `85ef2c29e8e293109fcb0ea3ced73f8936e243c3`. Diff contra a base: 21 arquivos, +1949 / −0. Só arquivos novos: `CHANGELOG_UI.md`, `scenes/ui/mochila/`, `scripts/ui/mochila/`, `themes/mochila_theme.tres`.

**Implementado de fato (lido no diff e reexecutado):**

- Painel em `scenes/ui/mochila/MochilaPanel.tscn` e `scripts/ui/mochila/mochila_panel.gd`.
- Grade com `MochilaSlot`, filtros Todos / Equipamentos / Consumíveis / Materiais, detalhe do item.
- Botões Equipar, Desequipar e Quebrar só emitem sinal. Não chamam `ItemEquip` nem `InventorySys`.
- Mock local quando a lista vem vazia.
- Tema próprio `themes/mochila_theme.tres` com `bg_color` alpha **0.7**. `mochila_theme.gd` tem `PANEL_ALPHA := 0.70`.
- `MochilaFactory.open_overlay` / `close_overlay` prontos. O Lobby não chama a fábrica.
- Validates e capture em `scenes/ui/mochila/`: `validate_mochila_panel.gd`, `capture_mochila_panel.gd`.

**Não alterado nesta branch:** `ui/lobby/lobby_tabs.gd`, `scenes/ui/Bag.tscn`, `ui/bag/bag_overlay_factory.gd`, `scenes/lobby/`, systems, data, `project.godot`. O `git diff` desses caminhos saiu vazio.

**Cruzamento futuro, não conflito deste diff:** o changelog do #58 pede, depois, trocar na aba `mochila` de `lobby_tabs.gd` o factory `res://ui/bag/bag_overlay_factory.gd` por `res://scripts/ui/mochila/mochila_factory.gd`. Hoje `nav_boot.gd` manda o botão ITENS (`NavTab_itens`) para a aba `mochila`, e essa aba abre `Bag.tscn`. A substituição de `Bag.tscn` fica para a unificação. Enquanto isso, a Bag antiga continua sendo a tela jogável.

**Referências usadas pelo próprio changelog da branch:** `docs/referencias/p5_itens_meuset.png` e `docs/referencias/p6_itens_meuset_equipamentos.png`. O changelog registra que `docs/referencias/ui_prints/` não existe. Conferido de novo em 21:58 UTC: a pasta não existe na base, na branch da Mochila nem nesta branch. Os prints reais são `p1` a `p8` em `docs/referencias/`.

**Alpha:** o PR e o tema usam 0.70, que é o pedido de ~30% de transparência. A frase “o tema atual dos painéis usa 0.30” vale para a Bag antiga: `ui/theme/panel_theme.gd` tem `PANEL_ALPHA := 0.30`, e o binder aplica esse tema em `Bag` / `BagUI.gd`. Não vale para o painel novo da Mochila.

**Validação nesta máquina (worktree limpa do commit `85ef2c2`, Godot 4.8):**

```text
godot --headless --path . --check-only --script res://scripts/ui/mochila/mochila_panel.gd    # exit 0
godot --headless --path . --check-only --script res://scripts/ui/mochila/mochila_factory.gd  # exit 0
godot --headless --path . --check-only --script res://scripts/ui/mochila/mochila_theme.gd    # exit 0
godot --headless --path . -s res://scenes/ui/mochila/validate_mochila_panel.gd
MOCHILA_PANEL passed=45 failed=0
```

O validador não abre o Lobby e não clica em ITENS. O capture precisa de display e não foi reexecutado aqui.

**Placeholder:** mock, sinais de equipar/quebrar, sem ligação ao inventário. Quebrar continua sem API na base.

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

### 2, 3, 6 e 7. Outras branches já no remoto

Revisão de diff completa ainda não feita nesta rodada, exceto o ponto de conflito da Loja. O que a base já tinha continua válido até essa leitura.

| Branch | O que a base já tem | Nota desta verificação |
|---|---|---|
| `cursor/ui-painel-heroi` | `scenes/ui/CharacterEquipment.tscn` + `ui/character/character_equipment.gd`: classes lidas de `data/classes.json` (inclui `monk`), slots de `data/slots.json` (18), grava `save.classe`, mostra Poder e stats | Ver a seção própria do #64 abaixo. HERÓI do Lobby continua abrindo `CharacterEquipment`. |
| `cursor/ui-modos-jogo` | `ui/modos/modos_panel.gd` já abre pelo botão Modos / aba JOGAR. Campanha e Sobrevivência caem em `scenes/combat/Combat.tscn`. | Torre, Titã, Arena, Arena Espiritual, Ascensão e Mundo Aberto: `cena_do_modo` devolve vazio e o botão mostra **Em breve**. Não há cenas `scenes/torre`, `arena`, `titan`, `ascensao`, `mundo`. |
| `cursor/ui-mochila` | `ui/bag/bag_overlay_factory.gd` abre `scenes/ui/Bag.tscn`. `BagUI.gd` tem grade, filtros, equipar, vender, usar. | Ver a seção própria do #58 abaixo. O painel novo não substitui `Bag.tscn` nesta branch. PR #17 continua aberto e em conflito com a base. |
| `cursor/ui-forja` | Ver seção própria acima. A Forja antiga continua na base e na branch. | Painel novo é visual e isolado. |
| `cursor/ui-loja` | Aba `loja` de `lobby_tabs.gd` monta texto e abre `scenes/ui/Shop.tscn`. | PR #60: abas Mercado, Oficina, Loteria e Moedas. A aba Oficina só emite `open_workshop_requested`. Não liga o Lobby. O #57 corrigido deixa LOJA na Loja original. Na unificação, LOJA abre a Loja do #60 e a aba Oficina chama `open_oficina`. |
| `cursor/ui-habilidades` | `ui/skills/skills_panel.gd` lista 4 slots, níveis 0–3, seleção incluindo Monge em `skills_v99.gd`. `SkillSystem.upgrade` delega a `HabilidadesManager.upar`. | Ver a seção própria do #61 abaixo. O painel novo não substitui `ui/skills/`. |

### 3. `cursor/ui-modos-jogo` — PR #59, estrutura isolada, sem Lobby

Commit `8e079ff63f1dee89b6e3445382b0a43e1ef8d1f4`. Diff contra a base: 18 arquivos, +1036 / −0. Só arquivos novos: `CHANGELOG_UI.md`, `scenes/ui/modos/`, `scripts/ui/modos/`, `themes/modos_jogo_theme.tres`.

- Nomes no catálogo: Campanha, Sobrevivência, Arena, Torre do Abismo, Titã Imortal, Ascensão, Mundo Aberto.
- `ModosJogoFactory.open_overlay(host)` cria `CanvasLayer` 24. Sinais: `mode_selected(mode_id)` e `closed`.
- Cada botão mostra **Em breve**. Não chama `ModeManager.entrar`.
- Tema: `themes/modos_jogo_theme.tres` com alpha 0.7 e `PANEL_ALPHA := 0.70`.
- Validate e capture em `scenes/ui/modos/`.
- A pasta antiga `ui/modos/` (`modos_panel.gd`, `modos_factory.gd`, `modos_catalog.gd`) permanece. O diff não a altera. Não há conflito de caminho: o painel novo usa `scenes/ui/modos/` e `scripts/ui/modos/`. O conflito é de produto: `lobby_tabs.gd` e `nav_boot.gd` continuam abrindo `ui/modos/modos_factory.gd`.
- Reexecução em worktree limpa do commit `8e079ff`: parse exit 0; `validate_modos_jogo.gd` terminou com **44 OK e 0 fail**, inclusive alpha 0.70. O teste não abre o Lobby.

O painel antigo da base continua sendo o que JOGAR abre.

### 6. `cursor/ui-habilidades` — PR #61, estrutura isolada, sem Lobby

Commit `438bad877f70e8e16bf7099ecac82bd0fea12299`. Diff contra a base: 24 arquivos, +1434 / −0. Só arquivos novos: `CHANGELOG_UI.md`, `scenes/ui/habilidades/`, `scripts/ui/habilidades/`, `themes/habilidades_panel.tres`. Não altera Lobby, `ui/skills/`, systems, data nem `project.godot`.

- Seis classes no mock, inclusive Monge. O changelog descreve 4 slots ativos + 1 passiva; o mapa lista 3 ativas + 1 passiva.
- Seletor próprio: `scripts/ui/habilidades/habilidades_class_selector.gd` e `scenes/ui/habilidades/HabilidadesClassSelector.tscn`. O próprio script diz que pode ser unificado com o seletor do Herói (`scripts/ui/HeroClassSelect.gd` do #64). Na unificação fica um seletor só.
- Upar emite `skill_upgrade_requested` e não chama `HabilidadesManager.upar`.
- Tema `themes/habilidades_panel.tres` com alpha 0.7.
- Validate e capture em `scenes/ui/habilidades/`.
- Reexecução em worktree limpa do commit `438bad8`: parse do painel exit 0; `validate_habilidades_panel.gd` deu **40 pass, 0 fail**. O teste não abre o Lobby.

### 7. `cursor/ui-loja` — PR #60, estrutura isolada, sem Lobby

Commit `427eef2f9fa7f63b60edbfd2ae8dfc5eaa97075a`. Diff contra a base: 21 arquivos, +1658 / −0. Não altera Lobby, `scenes/ui/Shop.tscn`, systems, data nem `project.godot`.

- Abas Mercado, Oficina, Loteria e Moedas. A aba Oficina só emite `open_workshop_requested`.
- Comprar e Vender emitem sinal. Não chamam `EconomyManager`.
- Tema `themes/loja_mercado_theme.tres`, alpha 0.70.
- Validate em `scenes/ui/validate_loja_mercado.gd`. Capture em `scenes/ui/capture_loja_mercado.gd`. Preview em `scenes/ui/loja/LojaPreview.tscn`.
- Referências do PR: `p1`, `p2` e `p3`.
- Reexecução em worktree limpa: parse exit 0; validador **48 pass, 0 fail**. O teste não abre o Lobby.

**Resolução com o #57.** A primeira entrega do #57 fazia LOJA abrir a Oficina. A correção `9b5370d` desfez isso: LOJA abre a Loja original. Na unificação, LOJA abre a Loja do #60. A aba Oficina da Loja chama `open_oficina`. A Loja original em texto só sai depois dessa troca. `Shop.tscn` permanece até lá.

### 2. `cursor/ui-painel-heroi` — PR #64, último painel, base no #57

Head `9ccbd80`. Base do PR: `cursor/ui-paineis-funcionais`, não a base geral. O merge-base ainda é `6213aa0`, anterior à correção `9b5370d`. GitHub em 22:09 UTC: `mergeable: false`, `dirty`. **O #64 só entra depois do #57**, e só depois do rebase.

O #64 não editou `Lobby.tscn` nem `LobbyPainelRouter.gd` depois de `6213aa0`. O conflito de merge com o #57 corrigido, visto em `git merge-tree`, fica em `CHANGELOG_UI.md`. Mesmo assim o rebase precisa conservar o roteador de `9b5370d`. O arquivo que o #64 ainda carrega é o roteador antigo: `BOTOES_OFICINA` aponta para `NavTab_loja` e `Tab_loja`. Se esse arquivo voltar, LOJA deixa de abrir a Loja e o altar perde o mapeamento corrigido.

- Reutiliza `scripts/ui/PainelTema.gd` e `themes/painel_overlay.tres`, alpha 0.70. Não cria tema próprio.
- Painel novo: `scenes/ui/HeroPanel.tscn`, `scripts/ui/HeroPanel.gd`, `HeroPanelFactory.open_overlay`.
- Seletor: `HeroClassSelect`, 6 classes — Guerreiro, Troiano, Arqueiro, Taoísta, Ninja, Monge.
- Referência usada: `docs/referencias/p4_heroi_personagem.png`. `docs/referencias/ui_prints/05_heroi_personagem.png` não existe.
- Validador reexecutado: **39 pass, 0 fail**. O PR ainda diz que a Oficina deu 58/0; a correção do #57 mediu 52/0.
- O botão HERÓI continua abrindo `scenes/ui/Heroi.tscn` / `HeroiPanel.gd` do #57, que embrulha `CharacterEquipment`.

**Dois painéis Herói.** Depois do merge, coexistem `Heroi.tscn` + `HeroiPanel.gd` (#57) e `HeroPanel.tscn` + `HeroPanel.gd` (#64). Fica o do #64: tem ficha, 15 slots e as 6 classes. O do #57 sai da rota do botão. Troca no roteador, depois do rebase:

```gdscript
const HeroPanelFactory := preload("res://scripts/ui/HeroPanelFactory.gd")

func open_heroi() -> Control:
	_fechar_oficina()
	_ensure_layer()
	_heroi = HeroPanelFactory.open_overlay(_host)
	_aberto = "heroi"
	return _heroi
```

`Heroi.tscn` e `HeroiPanel.gd` deixam de ser abertos. `CharacterEquipment` pode continuar como tela antiga até a ficha do #64 receber os dados do save.

**Seletor.** Fica `HeroClassSelect` do #64. `HabilidadesClassSelector` do #61 cede a ele. Os dois já listam as 6 classes, inclusive Monge.

---

## Revisão de PRs

Revisão só documental. Nada foi comentado nem aprovado no GitHub.

PRs abertos em 2027-01-01 22:09 UTC (12):

| PR | Base | Head | Papel |
|---|---|---|---|
| [#57](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/57) | integração | `cursor/ui-paineis-funcionais` | Overlay de Oficina e Herói sobre o Lobby Altar. LOJA permanece na Loja original |
| [#58](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/58) | integração | `cursor/ui-mochila` | Mochila isolada; diff revisado nesta rodada |
| [#59](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/59) | integração | `cursor/ui-modos-jogo` | Modos isolados; diff revisado; validador 44 OK e 0 fail |
| [#60](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/60) | integração | `cursor/ui-loja` | Loja; aba Oficina é atalho |
| [#61](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/61) | integração | `cursor/ui-habilidades` | Habilidades isoladas; validador 40 pass e 0 fail |
| [#62](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/62) | integração | `cursor/ui-forja` | Forja visual isolada |
| [#63](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/63) | integração | `cursor/ui-status-unificacao` | este documento |
| [#64](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/64) | `cursor/ui-paineis-funcionais` | `cursor/ui-painel-heroi` | Herói empilhado no #57 antigo; validador 39 pass e 0 fail; rebase pendente |
| [#16](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/16) | `main` | integração | base da unificação |
| [#17](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/17) | integração (SHA antigo `d6567e3`) | `cursor/fix-mochila-icones-37cc` | conflito com a base atual |
| [#20](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/20) | integração (SHA antigo `d6567e3`) | `cursor/sistema-gemas-v99-8544` | lógica de gemas |
| [#65](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/65) | integração | `cursor/ui-capturas` | capturas do estado atual sobre o Lobby Altar; merge limpo |

### PR #57 — Painéis funcionais

**Pastas.** Os arquivos novos estão em `scripts/ui/`, `scenes/ui/`, `scenes/lobby/Lobby.tscn`, `themes/` e `CHANGELOG_UI.md`. Não toca `scripts/systems/`, `data/` nem `project.godot`. Isso bate com o recorte de UI.

**Scripts de validação e captura.** `scenes/ui/validate_oficina_heroi.gd` e `scenes/ui/capture_oficina_heroi.gd` ficaram em `scenes/ui/`. Não são cena jogável. Na unificação podem ir para uma pasta de ferramentas. O capture depende de display.

**Qualidade verificada.**

- Parse headless dos 4 scripts novos: exit 0.
- Validação da primeira entrega, head `6213aa0`: **57 pass, 1 fail**. O fail era o alpha do Herói (0.30). A correção `9b5370d` mediu **52 pass, 0 fail** nesta máquina.
- O validador corrigido carrega `Lobby.tscn`, confere `LobbyTabs` e a barra superior, emite o clique de HERÓI e de `AbrirOficina`, e confere que LOJA continua no fluxo da Loja. A medição anterior desta branch, 52/0, foi feita nesse head.
- `_process` do roteador religa os botões e troca a Oficina antiga pela nova quando o script é `oficina_panel.gd`. Isso compete com o fluxo original do altar e precisa continuar sem criar outra cena de lobby.
- `HeroiPanel._process` reaplica estilo todo frame para vencer o binder. Frágil.
- `Oficina.tscn` e `Heroi.tscn` são cascas: o layout inteiro nasce no script.

**Duplicações.**

- Nome de nó `OficinaPanel` já é o painel de operações em `ui/oficina/oficina_panel.gd` / `oficina_factory.gd` (`PANEL_NAME := "OficinaPanel"`). O painel novo de compra usa o mesmo nome. O roteador, ao abrir, dá `queue_free` em qualquer `OficinaPanel` que não seja o seu.
- Catálogo novo `scripts/ui/OficinaCatalogo.gd` duplica listas que já existem em `ui/oficina/oficina_catalog.gd` e `data/materials.json` / `data/gems.json`.
- Tema novo `themes/painel_overlay.tres` + `PainelTema.gd` duplica `ui/theme/panel_theme.gd` e `themes/main_theme.tres`. Alphas diferentes: 0.70 contra 0.30.
- Herói novo só reempacota `CharacterEquipment`, que a aba Herói de `lobby_tabs.gd` já abre.

**Comportamento de produto, estado atual `9b5370d`.** O Lobby Altar permanece. LOJA abre a Loja original. HERÓI abre o overlay do personagem. A Oficina abre por `AbrirOficina` e `OficinaBtn`. A primeira entrega fazia LOJA abrir a Oficina; isso ficou só como histórico. Na unificação, LOJA abre a Loja do #60 e a aba Oficina chama `open_oficina`. O roteador não cria lobby novo.

**Pendências de economia do #57.** Pedras +6 a +12 sem `shop_id`; gemas sem oferta de compra no `EconomyManager`; venda sem API.

**Fora do permitido:** não encontrado neste diff.

### PR #58 — Painel Mochila

**Pastas.** Só arquivos novos em `scenes/ui/mochila/`, `scripts/ui/mochila/`, `themes/mochila_theme.tres` e `CHANGELOG_UI.md`. Não altera Lobby, `Bag.tscn`, systems, data nem `project.godot`.

**Scripts de validação e captura.** Ficaram em `scenes/ui/mochila/`, o mesmo padrão das outras frentes. Podem ir para `tools/ui/` na unificação.

**Qualidade verificada.** Parse dos scripts: exit 0. Validador reexecutado: **45 pass, 0 fail**, inclusive “Fundo do painel com alpha ~0.70”. O teste não abre o Lobby.

**Tema.** Alpha 0.70 no `.tres` e no script. Duplica o tema candidato do #57. Na unificação, absorver em `themes/painel_overlay.tres`.

**Lobby.** O PR diz que a ligação fica para depois e cita `lobby_tabs.gd`. Esta branch não edita esse arquivo. O cruzamento aparece só quando ITENS passar a abrir o painel novo no lugar de `Bag.tscn`.

**Referências.** O changelog aponta `p5` e `p6` e registra a ausência de `docs/referencias/ui_prints/`. Isso confere com o repositório.

**Placeholder.** Mock e sinais. Quebrar não tem API. `Bag.tscn` continua na base.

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

Em 22:01 UTC o GitHub devolveu `mergeable: true` e `mergeable_state: clean` contra a base atual. O head continua `7446b9c`. Merge limpo não resolve a divergência de regra.

Divergência com o mapa, lida no corpo do PR: graus 1–5 e bônus diferentes da seção 3.3 (4 tipos × 3 graus, valores 5/10/15, 5/10/15, 2/4/6, 5/10/15). A base já tem `data/gems.json` com os 3 graus do mapa e `ForgeSys.fuse_gems` / `open_socket` (1º Pérola 100%, 2º Broca 50%). Unir o #20 sem reconciliar cria duas regras de gema. A Oficina do #57 funde pelo `ForgeSys`, não pelo `GemaManager`.

Teste em `tests/` — lugar certo. Sem UI.

---

## B) Status no mapa oficial

**Caminho real, confirmado em 21:46 UTC.** O mapa oficial é o documento escrito `Ultimo-Refugio_Mapa-Completo-Sistemas.md`: descrição do jogo, o que cada pedra, gema e material faz, e as regras. Na base e na branch `cursor/ui-forja` o arquivo está em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. `docs/mapa/` não existe na base nem na branch da Forja (GitHub 404 em `docs/mapa` na branch da Forja). A divergência fica registrada. As marcações com asterisco e as cores 🟢/🟡/🔴 já estão em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`.

A seção abaixo segue esse arquivo, na mesma ordem e com os mesmos títulos. As mesmas cores foram aplicadas no mapa, numa linha `Status:` abaixo de cada item, sem reescrever a descrição do jogo.

Contagem dos 41 itens das seções 1–12, pela cor do conjunto de cada item: **1 verde, 31 amarelos, 9 vermelhos**. O único verde de conjunto é o nível de conta (1.4). Várias lógicas internas estão verdes e o conjunto fica amarelo porque a UI ou a cena não fecha o item. Seções 13 e 14 ficam fora dessa conta. Destaques pedidos: Forja, Oficina, Herói, Mochila, Loja, Habilidades, Modos e Economia estão todos **amarelos** no conjunto UI+lógica, salvo a lógica de Economia e a de Loteria, marcadas à parte.

### 1. PERSONAGEM

#### 1.1 Classes (6) — 🟡

Lógica 🟡: `data/classes.json` tem as 6 classes e os multiplicadores do mapa, inclusive Monk. `HabilidadesManager.CLASSES` exclui Monk (“omitido por decisão do dono”). UI 🟡: `character_data.class_ids()` lê o JSON, então o Herói pode listar Monk se o JSON carregar; o fallback sem JSON são 5 classes. Origem: base `32fe830`, `data/classes.json`, `ui/character/character_data.gd`, `scripts/systems/HabilidadesManager.gd`. O PR #64, base no #57, mostra as 6 classes no seletor novo. O botão HERÓI ainda abre o painel do #57.

#### 1.2 Habilidades (HAB + TIPOS + PASSIVA) — 🟡

Lógica 🟡: `data/habilidades.json` e `HabilidadesManager` têm 4 slots, níveis 0–3 e pontos `nível+2−soma`, com teste `tests/test_habilidades_v99.gd`. Monk está no JSON (`classes_ativas`) e fora de `CLASSES` do manager. Na worktree limpa o manager não compilou. UI 🟡: `ui/skills/skills_panel.gd` mostra os 4 slots; `SkillSystem.upgrade` chama `HabilidadesManager.upar`. O PR #61 acrescenta um painel isolado; o validador deu 40 pass e 0 fail. O painel antigo `ui/skills/` continua no Lobby.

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

Nome real: **Forja Normal (+1 a +12)**, rótulo de `scripts/ui/ForgeUI.gd`. É o par da Forja Espiritual. Não existe tela chamada “Forja Anorma”. A captura `docs/referencias/capturas_estado_atual/forja_anorma.png` do #65 mostra o painel do #62 na seção Aprimorar (+), com o altar atrás. No Lobby, FORJA / `Tab_ferreiro` / `NavForjar` abrem hoje o altar do Ferreiro. Na unificação esses botões abrem o overlay do #62, sem trocar o lobby.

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

A Forja Espiritual do mapa (§3.8–§3.11, roda Compose / Evolução / Refino) corresponde à aba `forja_espiritual` do Lobby Altar, medalhão `Tab_forja_espiritual`. A captura `forja_espiritual.png` do #65 mostra essa aba em texto, com o altar atrás. O painel do #62 tem uma seção Refino, e não substitui essa aba. `ForgeUI.gd` também rotula “Forja Espiritual (+13 a +20)”.

#### 3.9 Evolução por Estrelas — 🔴

Nenhuma função de evoluir estrela encontrada. A ação `estrelas` da Oficina antiga tem API vazia. `ItemStats` só lê `star` se o campo existir. Origem: base.

Esta evolução faz parte da Forja Espiritual do mapa (§3.8–§3.11, roda Compose / Evolução / Refino). No Lobby, isso corresponde à aba `forja_espiritual`, não ao painel do #62.

#### 3.10 Evolução de Raridade — 🟡

Lógica 🟢: `evolve_rarity` com requisitos +9/+11/+12, XP e essência do mapa. UI 🟡: ação na Oficina antiga. Origem: base.

Também é Forja Espiritual. A tela atual é a aba `forja_espiritual` do Lobby Altar. O painel do #62 não cobre esta evolução.

#### 3.11 Compose Espiritual (+13 a +20) — 🟡

Lógica 🟢 para o compose: `compose_spiritual` e a tabela `COMPOSE_PONTOS` batem com o mapa. Quebra para pontos ou 3 fragmentos: 🔴, sem função. UI 🟡. Origem: base.

O compose +13 a +20 é a Forja Espiritual, par da Forja Normal (+1 a +12). `scripts/ui/ForgeUI.gd` rotula “Forja Espiritual (+13 a +20)”. A aba jogável no altar é `forja_espiritual`. O painel do #62 não substitui essa aba.

### 4. COMBATE EM RUN

#### 4.1 Melhorias de partida (UPS) — 🔴

`CombatRegrasV99.gd` diz que UPS e combos ficam para o próximo bloco. Não há as 14 melhorias do mapa. Origem: base.

#### 4.2 Combos — 🔴

`ComboSystem.gd` é multiplicador por acertos seguidos, não os 5 combos nomeados do mapa. Origem: base.

### 5. MODOS DE JOGO

Painel de Modos na base: 🟡. O PR #59 acrescenta um painel novo isolado, com os sete nomes e placeholder Em breve. JOGAR continua abrindo `ui/modos/`.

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

A base tem 15 abas em `lobby_tab_catalog.gd` e barra superior JOGAR / HERÓI / ITENS / LOJA / FORJA / JORNADA / PRÊMIOS (`ui/nav/top_bar.gd`). Isso não é o dock “Início · Torre · Set · Ferreiro · Mais” da seção 12; é a navegação posterior das referências. O único lobby jogável é `scenes/lobby/Lobby.tscn`. A correção do #57 mantém esse altar: LOJA abre a Loja original, HERÓI abre o overlay do personagem, e a Oficina abre por `AbrirOficina` e `OficinaBtn`. Ferreiro abre o altar da Forja Normal. Forja Espiritual continua a aba `forja_espiritual`. Os outros painéis novos ainda não estão ligados. O mapeamento completo está no topo deste arquivo. Origem: base + #57 `9b5370d`.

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

### Lacunas de cobertura do mapa

Os 41 itens das seções 1–12 têm status 🟢, 🟡 ou 🔴. A seção 13 tem status em cada linha. A seção 14 é histórico e não recebe cor de sistema.

O que o mapa não numera, e por isso não entra na conta dos 41:

- Mundo Aberto: aparece no print `p8` e no painel do #59. Sem subseção própria na seção 5. Status jogável 🔴, já anotado depois do item 5.8.
- Arena Espiritual: citada no item 5.6 e no print `p8`. Sem linha própria.
- Sobrevivência: o painel do #59 tem o cartão. No mapa, o acampamento de ondas está dentro do item 5.4.
- Consumíveis de combate: existem na base (`ConsumivelManager`), sem seção numerada no mapa.
- Prints ausentes: roda do Ferreiro, Habilidades e Bag. Não são itens do mapa; estão na seção C.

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
| Mochila | 🟡 Bag antiga no Lobby; painel novo do #58 isolado, 45/0, alpha 0.70 | 🟡 inventário; quebra ausente | 🟡 | base + #58 |
| Loja | 🟡 #57 corrigido deixa LOJA na Loja original; #60 tem Loja isolada com aba Oficina de atalho | 🟢 `buy_shop_item` | 🟡 | base + #57 + #60 |
| Habilidades | 🟡 painel antigo no Lobby; painel novo do #61 isolado, 40/0 | 🟡 manager; compile falhou na worktree limpa | 🟡 | base + #61 |
| Modos | 🟡 painel antigo no Lobby; painel novo do #59 isolado, 44 OK e 0 fail | 🟡 `ModeManager` + energia | 🟡 | base + #59 |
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

### Esforço restante e dependências

Tudo nesta tabela é **estimativa**. Base do cálculo, aplicada igual em todos os itens:

- 🟢 de conjunto: 1 h para religar e revalidar.
- 🟡 com API de sistema já lida: 4 h (3 h de UI + 1 h de ligação).
- 🟡 com API parcial ou duas APIs: 6 h.
- 🔴 sem API: 16 h (10 h de lógica + 6 h de UI).
- Cena de modo que não existe: +12 h além da linha do modo, porque o único combate visto é `scenes/combat/Combat.tscn`.

As horas não foram medidas em execução. Dependências são os arquivos e APIs já citados na seção B.

| Item do mapa | Cor | Horas restantes (estimativa) | Dependências |
|---|---|---|---|
| 1.1 Classes | 🟡 | 6 | `data/classes.json`; `HabilidadesManager.CLASSES` sem Monk; um seletor só (`HeroClassSelect` do #64 e `HabilidadesClassSelector` do #61) |
| 1.2 Habilidades | 🟡 | 6 | `data/habilidades.json`; `HabilidadesManager.upar`; `SkillSystem.upgrade`; painel #61 ainda mock |
| 1.3 Metamorfose | 🟡 | 4 | `MetamorfoseManager`; HUD de combate não reaberto nesta verificação |
| 1.4 Nível de conta | 🟢 | 1 | `AccountLevel.gd` |
| 1.5 Trajes | 🟡 | 4 | `TrajesManager`; `ui/trajes/trajes_panel.gd` |
| 2.1 Slots | 🟡 | 4 | `data/slots.json` (18); `EquipmentManager`; painel Herói #64 |
| 2.2 Raridades | 🟡 | 4 | legenda do Herói; `ItemData` |
| 2.3 Fórmula de stats | 🟡 | 4 | `ItemStats.gd` |
| 2.4 Set Bonus | 🟡 | 4 | `SetManager`; bônus de atributo não está no mapa |
| 3.1 Pedras +1..+12 | 🟡 | 6 | `ForgeSys.forge` / `fuse_stones`; painel #62 sem ligação; compra +6..+12 sem oferta |
| 3.2 Pedra Encaixada | 🟡 | 4 | `ForgeSys.polish_pd` |
| 3.3 Gemas | 🟡 | 6 | `ForgeSys.fuse_gems` / `open_socket` / `insert_gem`; Oficina #57 funde; Forja #62 encaixa; PR #20 é outra tabela |
| 3.4 Materiais | 🟡 | 6 | `EconomyManager.buy_shop_item`; venda sem API; `trocar_fragmentos` |
| 3.5 Fragmentos / grau | 🔴 | 16 | falta API de subir grau e unir fragmentos |
| 3.6 Bênção | 🟡 | 4 | `ForgeSys.bless_item`; `BencaoManager`; painel #62 |
| 3.7 Qualidade | 🟡 | 6 | `ForgeSys.upgrade_quality` e `QualidadeManager` |
| 3.8 Refino | 🟡 | 6 | `ForgeSys.forge_spiritual` e `RefinoManager` |
| 3.9 Estrelas | 🔴 | 16 | falta API de estrela |
| 3.10 Evolução de raridade | 🟡 | 4 | `ForgeSys.evolve_rarity` |
| 3.11 Compose e quebra | 🟡 | 6 no compose; quebra 🔴 à parte, 16 | `ForgeSys.compose_spiritual`; falta API de quebra |
| 4.1 UPS | 🔴 | 16 | `CombatRegrasV99` deixa UPS para outro bloco |
| 4.2 Combos do mapa | 🔴 | 16 | `ComboSystem` é outro combo |
| 5.1 Configs de combate | 🟡 | 6 | `data/combate.json`; `ModeManager`; `EnergiaCampanha` |
| 5.2 Bosses clássicos | 🟡 | 6 | `data/combate.json` e `data/bosses.json` divergem |
| 5.3 Torre | 🟡 | 18 | fórmula em `ModeManager`; falta cena (+12) |
| 5.4 Campanha / Acampamento | 🟡 | 6 | `GameFlow.start_stage` / `start_endless`; `Combat.tscn` |
| 5.5 Ascensão | 🔴 | 28 | falta cena (+12) e regras `ASC_*` não executadas |
| 5.6 Arena | 🔴 | 28 | falta cena (+12); limite de passe só lido |
| 5.7 Titã | 🔴 | 28 | falta cena (+12) |
| 5.8 Pulo | 🟡 | 6 | `EnergiaCampanha.custo_pulo`; painel de modos |
| 6 Loteria | 🟡 | 4 | `LoteriaManager.girar`; painel da base; aba do #60 ainda sem ligação |
| 7.1 Diárias | 🟡 | 6 | `MissoesManager`; `DailyMissions.claim_id`; UI ainda em TODO |
| 7.2 Escudos | 🟡 | 4 | `MissoesManager.listar_escudos` |
| 7.3 Crônicas | 🟡 | 4 | `data/missoes.json`; UI ainda em TODO |
| 7.4 Marcos | 🟡 | 4 | `DailyMissions.resgatar_marco`; ranking com botão desligado |
| 8.1 Poder | 🟡 | 4 | `PoderBatalha.calcular` |
| 8.2 Árvore | 🟡 | 4 | `ArvoreLinhagem.upar` |
| 9 Passe | 🔴 | 16 | falta compra; `RankingManager` só lê o nível |
| 10 Drops | 🔴 | 16 | `data/drops.json` e `LootSystem` não usam as chances do mapa |
| 11 Economia | 🟡 | 6 | `EconomyManager`; falta venda e ofertas +6..+12 |
| 12 Lobby | 🟡 | 6 | roteador #57; Loja #60; Forja #62; Herói #64 |

Soma das 41 linhas, **estimativa**: 365 h. A linha 3.11 já inclui 6 h de compose e 16 h de quebra. Itens 13 e 14 não entram.

---

## C) Inventário de referências para o pacote final

Reconferido em 22:12 UTC. Os prints `p1`–`p8` seguem na base, nas 7 branches de UI e nesta branch. O PR #65 (`cursor/ui-capturas` @ `fb0ddf6`) acrescenta `docs/referencias/capturas_estado_atual/`: seis PNG 1920×1080, o README dessa pasta e o script `scenes/ui/tools/capture_estado_atual.gd`. Esses arquivos ainda não estão na base nem nesta branch, e o commit não traz `.png.import`. As 9 refs anteriores têm os 8 prints `p1`–`p8` e os 8 `.png.import`. `docs/referencias/ui_prints/` **não existe** em nenhuma delas. Se essa pasta for criada depois, o lugar citado pelos changelogs é `docs/referencias/ui_prints/`, ao lado dos prints atuais. Não criar agora: os arquivos reais já estão em `docs/referencias/`. Os prints que existem são `docs/referencias/p1_loja_oficina_materiais.png` até `p8_jogar_modos.png`. A Mochila usou `p5_itens_meuset.png` e `p6_itens_meuset_equipamentos.png`, que estão no repositório. `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md` também não. O mapa está em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md` nas 8 refs. Os prints `p1`–`p8` estão nas 8 refs, em `docs/referencias/`. Não precisam ser adicionados de novo na unificação. O que falta está na lista de ausentes.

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
| `docs/referencias/capturas_estado_atual/lobby_altar.png` | Lobby Altar sozinho, medalhões AR e HUD. PR #65 | Lobby | presente só na branch `cursor/ui-capturas` |
| `docs/referencias/capturas_estado_atual/mochila_inventario.png` | Mochila do #58 sobre o altar, Luvas dos Imortais +20 | Mochila | presente só no #65 |
| `docs/referencias/capturas_estado_atual/heroi_stats.png` | Painel Herói do #64 sobre o altar | Herói | presente só no #65 |
| `docs/referencias/capturas_estado_atual/loja.png` | Loja do #60 sobre o altar, abas Mercado / Oficina / Loteria / Moedas | Loja | presente só no #65 |
| `docs/referencias/capturas_estado_atual/forja_espiritual.png` | Aba Forja Espiritual do altar, texto de Refino, Evolução e Compose | Forja Espiritual | presente só no #65. Não é o painel #62 |
| `docs/referencias/capturas_estado_atual/forja_anorma.png` | Nome do arquivo enganoso. A imagem mostra o painel #62, seção Aprimorar, Forja Normal +1 a +12 | Forja Normal | presente só no #65 |
| `docs/referencias/capturas_estado_atual/README.md` | Descreve cada captura, a origem e o par Forja Normal / Forja Espiritual | referências | presente só no #65 |
| `scenes/ui/tools/capture_estado_atual.gd` | Script que gerou as capturas. Precisa de display e das factories dos painéis | ferramentas | presente só no #65 |
| `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md` | Mapa oficial escrito: regras, pedras, gemas, materiais | todos | presente na base e nas 7 branches de UI |
| `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md` | caminho citado em pedido anterior | todos | **ausente** em todas as refs conferidas; não criar agora |
| `docs/referencias/ui_prints/` | pasta citada no pedido, no changelog da Mochila e no do Herói | prints | **ausente** em 22:01 UTC nas 9 refs. O lugar esperado, se um dia existir, é esse caminho. Os prints reais estão um nível acima, em `docs/referencias/p1`…`p8` |
| `docs/referencias/ui_prints/05_heroi_personagem.png` | citado no `CHANGELOG_UI.md` do Herói (#64) | Herói | **ausente**; o substituto presente é `docs/referencias/p4_heroi_personagem.png` |
| `data/classes.json` | 6 classes, multiplicadores, kit, passiva | Classes, Herói | presente na base. O texto de classes do mapa é a seção 1.1, não um arquivo separado |
| `assets/icons/classes/` e `ui/icons/classes/` | ícones e retratos das classes | Classes | presentes na base |
| `data/habilidades.json` | 4 slots, níveis, Monk em `classes_ativas` | Habilidades | presente |
| `data/modes.json` | campanha, torre, arena, sobrevivencia, chefes, ascensao, espiritual, tita, acampamento; energia 10 | Modos | presente na base. Não tem chave `mundo`. Mundo Aberto só aparece no print `p8` e no painel da base |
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

Os `.png.import` ao lado de cada print também estão no repositório, nas mesmas refs.

### Citados mas ausentes

- `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md`
- `docs/referencias/ui_prints/` e `docs/referencias/ui_prints/05_heroi_personagem.png`
- Print próprio da roda do Ferreiro (Aprimorar / Gemas / Bênção / Qualidade). Só existe `p7`, da Forja Espiritual.
- Print próprio de Habilidades.
- Print próprio da Bag, além de `p5` e `p6` (Meu Set).
- Lista de modos em documento separado. A lista jogável está em `data/modes.json`; Mundo Aberto não está nesse JSON.

Nada disso precisa ser inventado nesta preparação. Na unificação, só entra arquivo de referência se o dono mandar o print. O mapa continua no caminho `docs/`.

### Divergências de referência e de alpha

Pedido visual: cerca de 30% de transparência, isto é fundo com alpha **0.70**. Alpha 0.30 deixa o painel 70% transparente, o contrário do pedido.

Medido nos arquivos em 21:58 UTC:

| Recurso | Onde está | Alpha do fundo | Leitura |
|---|---|---|---|
| `ui/theme/panel_theme.gd` | base | `PANEL_ALPHA := 0.30` | tema antigo dos painéis da base |
| `ui/theme/panel_theme.tres` | base | `bg_color` alpha 0.3 | o mesmo tema antigo |
| `ui/theme/visual_theme_binder.gd` | base | reaplica 0.30 em Bag, Forja antiga, `CharacterEquipment` e overlays nomeados | venceu no Herói do #57 |
| `themes/main_theme.tres` | base | fundo 0.9 | tema global do projeto, não é o overlay |
| `themes/painel_overlay.tres` + `PainelTema.gd` | #57 | 0.7 / `PANEL_ALPHA := 0.70` | candidato a tema único |
| `HeroPanelCatalog.PANEL_ALPHA` | #64 | 0.70 | painel novo; o wrapper do #57 ainda cai em 0.30 por causa do binder |
| `themes/mochila_theme.tres` + `mochila_theme.gd` | #58 | 0.7 / 0.70 | painel novo; a Bag antiga continua em 0.30 |
| `themes/forja_panel_theme.tres` + `forja_theme.gd` | #62 | 0.7 / 0.70 | painel novo |
| `themes/loja_mercado_theme.tres` + `loja_theme.gd` | #60 | 0.7 / 0.70 | painel novo |
| `themes/habilidades_panel.tres` + `habilidades_theme.gd` | #61 | 0.7 / 0.70 | painel novo |
| `themes/modos_jogo_theme.tres` + `modos_jogo_theme.gd` | #59 | 0.7 / 0.70 | painel novo |

Divergências a registrar:

- `docs/referencias/ui_prints/` não existe. O caminho real dos prints é `docs/referencias/p1`…`p8`.
- `docs/mapa/Ultimo-Refugio_Mapa-Completo-Sistemas.md` não existe. O mapa está em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`.
- “O tema atual usa 0.30” descreve a base (`panel_theme.gd` e o binder). Os painéis novos das 7 frentes já gravam 0.70, cada um no seu arquivo.
- A Bag que o Lobby abre hoje ainda recebe 0.30 pelo binder. O painel novo da Mochila, aberto só no preview, mediu 0.70.
- O Herói do #57 mediu 0.30 na reexecução, porque o binder reaplica o tema antigo em `CharacterEquipment`.

---

## Riscos de conflito entre branches

1. **`CHANGELOG_UI.md`.** A base não tem o arquivo. #57, #60 e #62 criam o arquivo inteiro: conflito add/add. O #64 já acrescenta uma seção em cima do #57. Resolução: um arquivo com uma seção por frente.
2. **Tema / StyleBox.** Base: `ui/theme/panel_theme.gd` com alpha 0.30. Os painéis novos usam 0.70, cada um com tema próprio: #57 `painel_overlay.tres`, #58 `mochila_theme.tres`, #59 `modos_jogo_theme.tres`, #60 `loja_mercado_theme.tres`, #61 `habilidades_panel.tres`, #62 `forja_panel_theme.tres`. O candidato a tema único continua sendo o par do #57. O binder visual reaplica 0.30 na Bag antiga e no `CharacterEquipment`.
3. **Botões do Lobby Altar.** A correção do #57 (`9b5370d`) manteve o altar e devolveu LOJA à Loja original. O #60 não liga o Lobby e trata a aba Oficina como atalho `open_workshop_requested`. Na unificação, os botões da tabela de mapeamento abrem os overlays. LOJA abre a Loja do #60; a aba Oficina chama `open_oficina`. FORJA ainda abre o altar antigo; o painel do #62 não está ligado. A aba Forja Espiritual continua no altar.
4. **Nome `OficinaPanel`.** Base e #57 usam o mesmo nome para telas diferentes. O roteador do #57 apaga o outro. Resolução: nomes distintos (`OficinaCompraPanel` vs `OficinaOperacoesPanel`) antes do merge das outras frentes.
5. **Lobby paralelo.** A regra permanente proíbe criar ou substituir o lobby. O #57 corrigido só acrescenta `LobbyPainelRouter` em `scenes/lobby/Lobby.tscn`. O #64 não editou essa cena. As outras frentes de painel também não. Qualquer merge que troque a cena do hub, esconda os medalhões AR ou abra o painel como cena cheia sai do plano.
6. **Duas seleções de classe.** Herói (`character_equipment.gd`, JSON com Monk) e Habilidades (`skills_v99.gd` com Monk; manager sem Monk). Resolução: um componente, uma lista de classes.
7. **Gemas da Oficina vs Gemas da Forja.** #57 funde e mostra estoque. Forja encaixa e abre soquete. PR #20 traz `GemaManager` com graus 1–5. Resolução: uma API de fusão e uma de encaixe; não ativar as duas tabelas.
8. **`Lobby.tscn`.** Só o #57 adicionou o nó do roteador. Branches futuras que editem a mesma cena conflitam. Resolução: o roteador fica; as outras frentes só registram painéis nele. A cena do altar não é substituída.
9. **PR #17** já conflita com a base em `BagUI.gd` e `ForgePanel.gd`. O #58 não edita esses arquivos. O cruzamento do #58 com o Lobby é futuro: `lobby_tabs.gd` ainda aponta a aba `mochila` para `bag_overlay_factory.gd` e `Bag.tscn`.
10. **UID do Godot.** Ver o bloco de UID no plano. Na varredura de 21:49 UTC, nenhum `uid://` novo das 7 branches apontava para dois caminhos diferentes. O risco aparece ao mover arquivo, ao repetir `.uid` e ao cache `.godot/` versionado.

---

## Riscos restantes e mitigações

Probabilidade e impacto são leitura do estado atual, não medição de produção.

| Risco | Probabilidade | Impacto | Mitigação |
|---|---|---|---|
| `CHANGELOG_UI.md` nasce em várias branches | alta | médio | No primeiro merge, ficar com o arquivo do #57 e acrescentar uma seção por frente. Não aceitar o arquivo inteiro da branch seguinte. |
| #64 ficou no #57 antigo e ainda carrega o roteador que religa LOJA à Oficina | alta | alto | Rebase do #64 no `9b5370d`, conservando o roteador corrigido. Depois do #60, LOJA abre a Loja nova e a aba Oficina chama `open_oficina`. |
| Uma frente criar lobby novo ou trocar o altar | média | alto | Recusar o merge. O hub continua `scenes/lobby/Lobby.tscn`. Os painéis entram só como overlay nos botões existentes. |
| Binder repõe alpha 0.30 | alta | médio | Um tema só, `painel_overlay.tres` em 0.70. O binder deixa de repintar o painel aberto. Revalidar o Herói. |
| Nome `OficinaPanel` duplicado | alta | alto | Renomear o painel de compra do #57 antes dos outros merges. |
| #17 sujo em `BagUI.gd` e `ForgePanel.gd` | alta | médio | Não mesclar o #17. Rebase e nova decisão antes de trocar `Bag.tscn`. |
| #20 com graus de gema 1–5 | média | alto | Não mesclar o #20 na fila de UI. A base e o mapa ficam com 4 tipos × 3 graus até decisão explícita. |
| Validador da Forja falha em árvore limpa | média | médio | Import headless antes do validate. Não aceitar 88/0 sem repetir nesta máquina. |
| ITENS continua na Bag antiga | alta | médio | Manter `Bag.tscn` até o painel do #58 cobrir Usar e Vender. Só então trocar o factory em `lobby_tabs.gd`. |
| JOGAR continua no painel antigo | alta | médio | Manter `ui/modos/`. O painel do #59 só entra no Lobby quando `mode_selected` tiver destino. Não apagar a pasta antiga no merge. |
| UID quebra ao mover arquivo | média | alto | Mover o `.uid` com o script. Rodar o grep da seção D depois de cada mudança de pasta. |
| Outra branch editar o mapa | baixa, se a regra for seguida | alto | Só `cursor/ui-status-unificacao` acrescenta asterisco. As outras frentes não tocam `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. |
| Botão ligado sem API | alta | médio | Venda de material e quebra continuam sem chamada de save até existir API. O painel pode emitir o sinal. |

---

## D) Plano de consolidação

O mapa oficial é `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. `docs/mapa/` não existe. Esta branch marca o mapa com asteriscos e com a linha `Status:` de cada item. A descrição do jogo não foi reescrita.

Ordem segura, passo a passo:

1. **Congelar SHAs.** Fetch em 22:09 UTC. Anotar: #57 `9b5370d`, #64 `9ccbd80`, #60 `427eef2`, #62 `b2e67f2`, #58 `85ef2c2`, #61 `438bad8`, #59 `8e079ff`, #65 `fb0ddf6`.
2. **Lobby.** A cena continua `scenes/lobby/Lobby.tscn`. Não criar lobby novo e não substituir o altar. Cada painel abre como overlay alpha 0.70 pelos botões da tabela de mapeamento.
3. **Mapa.** As cores já estão aplicadas. Durante os merges, acrescentar asterisco quando uma frente publicar mudança nova e atualizar a linha `Status:` se o estado mudar. Não reescrever regras, pedras, gemas ou materiais.
4. **Tema.** Escolher um alpha. Até a decisão, não misturar 0.30 e 0.70 no mesmo painel. Corrigir o Herói para o alpha escolhido passar no validador. Ajustar o binder para não desfazer o tema do painel aberto.
5. **Merge #57.** Resolver `Lobby.tscn` mantendo o altar e o roteador de `9b5370d`. Conferir LOJA na Loja original, HERÓI em overlay e Oficina em `AbrirOficina` / `OficinaBtn`. Renomear o `OficinaPanel` novo. Não apagar `ui/oficina/` nem a aba loja em texto até existir rota de Mercado.
6. **`CHANGELOG_UI.md`.** Manter o arquivo do #57 e acrescentar seções. Não substituir o arquivo inteiro.
7. **Herói (`cursor/ui-painel-heroi`).** Rebase no #57 corrigido, conservando o roteador de `9b5370d`. Se a branch trouxer outra ficha, ficar com uma só. O botão HERÓI passa a abrir `HeroPanelFactory` em overlay. Uma seleção de classe.
8. **Habilidades.** Ligar `Tab_habilidades` ao overlay. Ligar o painel ao mesmo seletor de classe. Decidir Monk: dados e UI já mostram; `HabilidadesManager` recusa. Não criar segundo seletor.
9. **Mochila.** Ligar `NavTab_itens` e `Tab_mochila` ao overlay. Não mesclar o PR #17 sem resolver `BagUI.gd` / `ForgePanel.gd`. Quebrar continua pendência de sistema se a branch só fizer placeholder.
10. **Forja (#62).** Ligar `NavTab_forja`, `Tab_ferreiro` e `NavForjar` ao overlay da Forja Normal. Manter a Forja antiga até a troca. A aba `forja_espiritual` continua no altar e não vira o painel do #62. Ligar `action_requested` a ForgeSys, BencaoManager, QualidadeManager e RefinoManager. Unificar `themes/forja_panel_theme.tres` no tema compartilhado. Gemas desta Forja encaixam; gemas da Oficina compram ou fundem. Corrigir o parse de `class_name` em árvore limpa antes de aceitar o validador.
11. **Loja (#60).** A correção do #57 já devolveu LOJA à Loja original. Na unificação, `NavTab_loja` e `Tab_loja` abrem a Loja do #60 em overlay. A aba Oficina dispara `open_oficina`.
12. **Modos.** Ligar `NavTab_jogar`, `Tab_jogar`, `NavLutar` e `NavAbrirModos` ao overlay. Manter Em breve onde não há cena. Não inventar cena de Titã, Arena, Torre, Ascensão ou Mundo Aberto no merge de UI.
13. **Capturas (#65).** Pode mesclar fora da fila. Só acrescenta `docs/referencias/capturas_estado_atual/` e `scenes/ui/tools/capture_estado_atual.gd`.
14. **PRs laterais #17 e #20.** Fora da fila das 7 frentes. #17 só depois de rebase na base atual. #20 só depois de decidir se a regra de gema é a do mapa (3 graus) ou a do PR (5 graus).
15. **UID, em cada merge e depois de cada mudança de pasta.**
    - Risco: `uid://` dentro de `.tscn` / `.tres`; arquivo `.uid` ao lado de cada `.gd`; `ext_resource` com uid de outro arquivo; dois arquivos com o mesmo uid; cache `.godot/` velho escondendo `class_name` novo. A base versiona `.godot/` (há `.godot/editor/` e `.godot/.gdignore` no tree).
    - Varredura de 21:49 UTC: 0 colisões de caminho entre os uid novos das 7 branches. Os `.tscn` novos do #57, #62 e #64 lidos não trazem `uid=` no cabeçalho; o Godot atribui no import.
    - Resolver: não copiar `.uid` de um script para outro. Ao mover, levar o `.uid` junto e atualizar o `path=` do `ext_resource`. Se o uid quebrar, apagar o `.uid` do arquivo movido e rodar o import headless para o Godot gerar outro. Não commitar um `.godot/` gerado numa máquina e usado noutra sem reimportar.
    - Checagem:

```bash
python3 - <<'PY'
import pathlib, collections, re
uids=collections.defaultdict(list)
for p in pathlib.Path('.').rglob('*'):
    if '.godot' in p.parts or '.git' in p.parts:
        continue
    if p.suffix == '.uid':
        u=p.read_text().strip()
        if u:
            uids[u].append(str(p))
    elif p.suffix in {'.tscn', '.tres'}:
        text=p.read_text(errors='ignore')
        for u in re.findall(r'uid="(uid://[^"]+)"', text):
            uids[u].append(str(p))
for u, paths in sorted(uids.items()):
    if len(paths) > 1:
        print(u, paths)
PY
```

    Saída vazia = nenhum uid repetido. Qualquer linha é conflito e precisa ser resolvida antes do merge seguinte.
16. **Validação final.** Seguir a seção F. Conferir que o altar continua e que cada botão da tabela abre um overlay. Não mesclar `main` no meio desta fila. O PR #16 continua sendo a integração da base, separado da unificação dos painéis.

### Comandos git de ponta a ponta

```bash
git fetch --all --prune
git checkout -b cursor/unificacao-paineis origin/cursor/integracao-lobby-forja-economia-e6e7
git merge --no-ff origin/cursor/ui-paineis-funcionais
# resolver CHANGELOG_UI.md se preciso; validar seção F; commit
git merge --no-ff origin/cursor/ui-painel-heroi
# se CHANGELOG_UI.md conflitar, ficar com a correção do #57 e acrescentar a seção do Herói
git merge --no-ff origin/cursor/ui-loja
git merge --no-ff origin/cursor/ui-forja
git merge --no-ff origin/cursor/ui-mochila
git merge --no-ff origin/cursor/ui-habilidades
git merge --no-ff origin/cursor/ui-modos-jogo
```

Antes do merge do #64, se o conflito de `CHANGELOG_UI.md` aparecer:

```bash
git rebase --onto origin/cursor/ui-paineis-funcionais 6213aa0 origin/cursor/ui-painel-heroi
```

Esse rebase é na branch do Herói, não na unificação. Depois do rebase, o merge usa o head novo do #64.

Em cada merge: uma seção por frente em `CHANGELOG_UI.md`; import headless; validate do painel que entrou; grep de UID da seção D. Não mesclar #17 nem #20 nesta fila. Não mesclar `main`.

Depois dos merges: manter `scenes/lobby/Lobby.tscn`, ligar os botões existentes da tabela de mapeamento aos overlays, LOJA abre a Loja do #60, a aba Oficina chama `open_oficina`, unificar tema em 0.70, rodar os comandos de "Como testar os painéis após a unificação", e atualizar `Status:` no mapa só se o estado mudar. Não criar lobby novo.

---

## E) Estrutura de pastas proposta para o projeto unificado

Proposta. Nada foi movido nesta branch.

```text
scenes/lobby/Lobby.tscn
scenes/ui/oficina/          Oficina de compra (Pedras/Gemas/Materiais)
scenes/ui/loja/             Loja: Mercado, atalho Oficina, Loteria, Moedas
scenes/ui/heroi/            ficha, slots, seletor
scenes/ui/forja/            painel novo; scenes/forge/Forge.tscn fica até a troca
scenes/ui/mochila/
scenes/ui/habilidades/
scenes/ui/modos/
scripts/ui/<mesmo nome do painel>/
scripts/ui/shared/          tema, slot de item, seletor de classe, roteador do Lobby
themes/painel_overlay.tres  tema único, alpha 0.70
tools/ui/validate/          validates, fora de scenes/ui
tools/ui/capture/           captures, fora de scenes/ui
docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md
docs/referencias/           prints p1–p8
```

Componentes compartilhados: um slot de item (`scripts/ui/shared/item_slot.gd`), um seletor de classe (`scripts/ui/shared/class_select.gd`), um tema (`PainelTema` + `themes/painel_overlay.tres`), um roteador (`LobbyPainelRouter`).

O que mover de cada branch, depois do merge:

| Branch | Hoje | Destino proposto |
|---|---|---|
| #57 | `scenes/ui/Oficina.tscn`, `Heroi.tscn`, `scripts/ui/Oficina*.gd`, `HeroiPanel.gd`, `PainelTema.gd`, `LobbyPainelRouter.gd`, `themes/painel_overlay.tres` | Oficina em `scenes/ui/oficina/` e `scripts/ui/oficina/`. Tema e roteador em `scripts/ui/shared/`. `Heroi.tscn` sai se o painel do #64 assumir. Validates e capture para `tools/ui/` |
| #64 | `scenes/ui/hero/`, `scripts/ui/Hero*.gd`, `scenes/ui/HeroPanel.tscn` | `scenes/ui/heroi/` e `scripts/ui/heroi/`. `HeroClassSelect` vira o seletor compartilhado |
| #60 | `scenes/ui/loja/`, `scripts/ui/loja/`, `themes/loja_mercado_theme.tres` | manter a pasta; tema próprio sai e passa a usar `painel_overlay.tres`. Capture/validate para `tools/ui/` |
| #62 | `scenes/ui/forja/`, `scripts/ui/forja/`, `themes/forja_panel_theme.tres` | manter a pasta nova. Não apagar `ui/forja/` nem `scenes/forge/`. Tema próprio sai. `ForjaSlot` pode ficar se o slot compartilhado não cobrir insumo |
| #58 | `scenes/ui/mochila/`, `scripts/ui/mochila/`, `themes/mochila_theme.tres` | manter a pasta; `MochilaSlot` cede ao slot compartilhado; tema próprio sai |
| #61 | `scenes/ui/habilidades/`, `scripts/ui/habilidades/`, `themes/habilidades_panel.tres` | manter a pasta; `HabilidadesClassSelector` cede ao seletor compartilhado; tema próprio sai |
| #59 | `scenes/ui/modos/`, `scripts/ui/modos/`, `themes/modos_jogo_theme.tres` | manter a pasta; tema próprio sai. O painel antigo `ui/modos/` da base só sai depois da troca |

Cada movimento leva o `.uid` e corrige o `path=` das cenas. Validates que hoje estão em `scenes/ui/` na base (`validate_lobby_completo.gd` e os outros da lista da seção F) podem ficar onde estão até uma limpeza própria; os validates novos das 7 branches é que saem de `scenes/ui`.

---

## F) Checklist de validação pós-merge (Godot headless)

Rodar na branch de unificação, depois de cada merge. `godot` nesta máquina é 4.8.

```bash
godot --headless --path . --import
godot --headless --path . --check-only --quit
```

Parse dos scripts do painel que acabou de entrar, um comando por arquivo:

```bash
godot --headless --path . --check-only --script res://scripts/ui/LobbyPainelRouter.gd
godot --headless --path . --check-only --script res://scripts/ui/OficinaPanel.gd
godot --headless --path . --check-only --script res://scripts/ui/HeroiPanel.gd
godot --headless --path . --check-only --script res://scripts/ui/PainelTema.gd
godot --headless --path . --check-only --script res://scripts/ui/HeroPanel.gd
godot --headless --path . --check-only --script res://scripts/ui/loja/loja_mercado_panel.gd
godot --headless --path . --check-only --script res://scripts/ui/forja/forja_panel.gd
godot --headless --path . --check-only --script res://scripts/ui/forja/forja_slot.gd
godot --headless --path . --check-only --script res://scripts/ui/mochila/mochila_panel.gd
godot --headless --path . --check-only --script res://scripts/ui/habilidades/habilidades_panel.gd
godot --headless --path . --check-only --script res://scripts/ui/modos/modos_jogo_panel.gd
```

Validates que já existem. Os da base:

```bash
godot --headless --path . -s res://scenes/lobby/validate_lobby_tabs.gd
godot --headless --path . -s res://scenes/ui/validate_lobby_completo.gd
godot --headless --path . -s res://scenes/ui/validate_bag_forge_open.gd
godot --headless --path . -s res://scenes/ui/validate_skills_missions.gd
godot --headless --path . -s res://scenes/ui/validate_referencia_transparencia.gd
```

Os das frentes, no caminho atual (antes da mudança para `tools/ui/`):

```bash
godot --headless --path . -s res://scenes/ui/validate_oficina_heroi.gd
godot --headless --path . -s res://scenes/ui/validate_hero_panel.gd
godot --headless --path . -s res://scenes/ui/validate_loja_mercado.gd
godot --headless --path . -s res://scenes/ui/forja/validate_forja_panel.gd
godot --headless --path . -s res://scenes/ui/mochila/validate_mochila_panel.gd
godot --headless --path . -s res://scenes/ui/habilidades/validate_habilidades_panel.gd
godot --headless --path . -s res://scenes/ui/modos/validate_modos_jogo.gd
```

O validate do #57 corrigido já carrega o altar e emite cliques de HERÓI e de `AbrirOficina`. Na unificação, o aceite abaixo continua valendo para os outros botões.

Aceite no Lobby, depois da religação:

- A cena continua `scenes/lobby/Lobby.tscn`. O altar, os medalhões AR e o HUD permanecem visíveis atrás do overlay.
- JOGAR abre Modos.
- HERÓI abre o painel Herói, um só.
- ITENS abre a Mochila.
- LOJA abre a Loja, não a Oficina direto.
- A aba Oficina da Loja abre a Oficina.
- FORJA abre a Forja Normal. Enquanto a troca não acontecer, o altar antigo ainda pode ser o destino; registrar qual dos dois abriu.
- A aba Forja Espiritual continua no altar.
- Fechar e ESC fecham o painel e o Lobby Altar continua.
- Abrir de novo não duplica o painel.
- O fundo do painel fica no alpha único (0.70, se esse for o escolhido), inclusive no Herói.
- O log do import e dos validates não mostra `Failed loading resource`, `Unable to open file` nem `Parse Error` dos scripts novos. Avisos antigos de `QuantityPanel`, `MissoesManager` e `HabilidadesManager` já apareceram nas worktrees limpas; separar esses do que o merge novo introduzir.
- O grep de UID da seção D não imprime colisão.

---

## G) Pontos de integração com systems

Leitura do código das branches em 21:53 UTC. Nomes reais confirmados em `project.godot` e em `scripts/systems/`.

Autoloads usados pelos painéis: `EconomyManager` (`scripts/systems/EconomyManager.gd`), `ForgeSys` (`scripts/systems/ForgeManager.gd`; não existe autoload chamado `ForgeManager`), `InventorySys` (`scripts/inventory/InventoryManager.gd`), `EquipSys` (`scripts/systems/EquipmentManager.gd`), `ItemEquip` (`scripts/systems/ItemEquipper.gd`), `LoteriaManager`, `TrajesManager`, `MetamorfoseManager`, `ArvoreLinhagem`, `PoderBatalha`.

Sem autoload, obtidos por `obter()`: `HabilidadesManager`, `ModeManager`, `BencaoManager`, `QualidadeManager`, `RefinoManager`, `MissoesManager`, `EnergiaCampanha`. `EvolucaoManager` e `RankingManager` existem em `scripts/systems/` e também não são autoload.

Nenhuma das frentes novas, fora a Oficina do #57, chama esses managers. Elas emitem sinal ou leem mock. A ligação abaixo é o contrato da unificação.

### Oficina — `cursor/ui-paineis-funcionais`

Arquivo: `scripts/ui/OficinaPanel.gd`.

Sinais: `closed`.

Métodos: `setup_as_overlay(host)`, `mostrar_aba(aba)`, `aba_atual()`.

Já ligado no próprio painel:

| Ação interna | Manager | API |
|---|---|---|
| Comprar 1 / Comprar 10 | `EconomyManager` | `buy_shop_item(shop_id, qtd)` |
| Fundir pedra | `ForgeSys` | `fuse_stones(nivel, 1)` |
| Fundir gema | `ForgeSys` | `fuse_gems(gem_id, grau, 1)` |
| Saldo na tela | `EconomyManager` | `get_balance` / `get_all_balances` |

Falta API:

- Pedras +6 a +12 e todas as gemas têm `shop_id` vazio no catálogo da Oficina. `data/shop.json` só oferece `pedra` (+1), `broca`, `frag`, `perola`, poções. `data/economia.json` oferece `pedra` até `pedra_5`, materiais e `pacote_cristais`. Não há oferta de pedra +6..+12 nem de gema.
- `_vender_selecionado` escreve que a venda de materiais não tem API no `EconomyManager`. Confirmado: não há `sell` nem `vender` nesse manager. `ItemEquip.sell_from_inventory(inv_index)` vende item do inventário por índice, não material empilhado.

O roteador `LobbyPainelRouter.gd` expõe `open_oficina`, `open_heroi`, `close_panel`, `painel_aberto`. Ele ainda não abre Loja, Mochila, Forja, Habilidades nem Modos.

### Herói — `cursor/ui-painel-heroi` e o wrapper do #57

Wrapper do #57, `scripts/ui/HeroiPanel.gd`: sinal `closed`; métodos `setup_as_overlay`, `close_tab`. Sem sinal de classe ou de slot.

Painel novo, `scripts/ui/HeroPanel.gd`:

Sinais: `closed`, `section_changed`, `class_previewed`, `class_confirm_requested`, `slot_selected`, `pose_selected`, `stat_focused`, `equip_best_requested`, `unequip_all_requested`, `evolution_tree_requested`.

Métodos de entrada: `apply_combat_sheet(data)`, `apply_equipment(slots)`, `apply_class_state(class_id)`, `preview_class`, `select_section`, `select_slot`, `open`, `close`, `setup_as_overlay`. Leitura: `current_section`, `current_class`, `selected_slot`, `panel_alpha`.

`HeroClassSelect.gd` repete `class_previewed` e `class_confirm_requested`.

Quem alimenta e consome:

| Sinal ou método | Manager | API existente | Falta |
|---|---|---|---|
| `apply_combat_sheet` | `EquipSys.get_total_stats`, `PoderBatalha.poder_atual` / `calcular`, `HabilidadesManager.stats_com_equipamento` | sim, em partes | um dicionário único da ficha |
| `apply_equipment` | `EquipSys.equipped` | o dicionário existe no manager | o painel novo não lê o save sozinho |
| `class_confirm_requested` | `HabilidadesManager.set_classe`, save `classe` | `set_classe` existe | `HabilidadesManager.CLASSES` não inclui `monk`; o painel e os dados mostram Monk |
| `slot_selected` | `ItemEquip.unequip_to_inventory` / `equip_from_inventory` | sim, por índice de inventário | o sinal manda `slot_id`, não o índice |
| `equip_best_requested` | — | — | **falta API** de equipar o melhor conjunto |
| `unequip_all_requested` | `ItemEquip.unequip_to_inventory` por slot | dá para repetir slot a slot | **falta API** `unequip_all` |
| `evolution_tree_requested` | `ArvoreLinhagem.listar_nos` / `upar` | a árvore existe | o painel Herói não tem tela da árvore; o sinal só pede para abrir |
| `pose_selected`, `stat_focused` | visual / ficha | — | sem manager de pose |

`TrajesManager.equipar` e `MetamorfoseManager` não têm sinal neste painel. Ficam para a aba de traje, que o mapa ainda marca como falta na seção B.

### Loja — `cursor/ui-loja`

Arquivo: `scripts/ui/loja/loja_mercado_panel.gd`. Factory: `LojaFactory.instantiate_panel`, `open_overlay`, `close_overlay`.

Sinais: `closed`, `close_requested`, `tab_changed`, `open_workshop_requested`, `item_selected`, `buy_requested`, `sell_requested`, `lottery_box_selected`, `lottery_draw_requested`, `currency_pack_requested`, `currency_convert_requested`.

Métodos de entrada: `set_currencies`, `set_market_items`, `set_sell_items`, `select_tab`, `set_status`, `apply_placeholders`, `setup_as_overlay`, `close_panel`.

| Sinal | Manager | API | Falta |
|---|---|---|---|
| `set_currencies` | `EconomyManager.get_all_balances` | sim | a Loja ainda usa placeholder |
| `buy_requested` | `EconomyManager.buy_shop_item` | sim | catálogo real vem de `shop_catalog()`, não de `data/shop.json` sozinho |
| `sell_requested` | `ItemEquip.sell_from_inventory` | só por índice | **falta API** de venda por `item_id` no `EconomyManager` |
| `open_workshop_requested` | roteador do Lobby | o #57 tem `open_oficina` | a Loja não chama o roteador |
| `lottery_draw_requested` | `LoteriaManager.girar(caixa)` | sim; ids `comum`, `rara`, `epica`, `lendaria` batem com `CAIXAS` | a Loja não chama `girar` |
| `lottery_box_selected` | `LoteriaManager.preco` / `pode_girar` | sim | só placeholder |
| `currency_convert_requested` | `EconomyManager.convert(de, para, qtd)` | sim; os três ids do painel existem em `data/economia.json` | o sinal manda `conversion_id`; falta o adaptador que separa `de` e `para` |
| `currency_pack_requested` | `EconomyManager.buy_shop_item` | `pacote_cristais` existe na loja da economia | **falta oferta** de `pacote_ouro` e `pacote_jade`, que o catálogo visual da Loja lista |

`MissoesManager` não entra na Loja. A aba Oficina da Loja é atalho, não a compra de pedra.

### Forja — `cursor/ui-forja`

Arquivo: `scripts/ui/forja/forja_panel.gd`.

Sinais: `action_requested(section, action)`, `section_changed`, `closed`, `close_requested`, `opened`, `target_slot_pressed`, `input_slot_pressed`, `gem_chosen`, `refine_attr_chosen`.

Métodos de entrada: `open`, `close`, `fechar`, `set_section`, `set_target_item`, `clear_target_item`, `set_material_counts`, `set_input_slot`, `clear_input_slot`, `set_status`, `set_action_enabled`, `setup_as_overlay`. Leitura: `get_section`, `get_target_item`, `get_material_counts`, `get_selected_gem`, `get_selected_refine_attr`.

Ações emitidas e o manager que deve executar. Os métodos do `ForgeSys` recebem `item_index` do inventário. O painel entrega um dicionário. Falta o adaptador de índice.

| `section` / `action` | Manager | API |
|---|---|---|
| `aprimorar` / `aprimorar` | `ForgeSys` | `forge(item_index)` e `refine(item_index)` |
| `aprimorar` / `fundir_pedras` | `ForgeSys` | `fuse_stones` |
| `gemas` / `abrir_soquete` | `ForgeSys` | `open_socket` |
| `gemas` / `encaixar_gema` | `ForgeSys` | `insert_gem(item_index, gem_id)` |
| `gemas` / `remover_gema` | `ForgeSys` | `remove_gem` |
| `bencao` / `abencoar` | `BencaoManager.obter()` | `aplicar_no_inventario(item_index)`; `ForgeSys.bless_item` também existe |
| `qualidade` / `polir` | `QualidadeManager.obter()` | `aplicar_no_inventario`; `ForgeSys.upgrade_quality` e `polish_pd` também existem |
| `refino` / `refinar` | `RefinoManager.obter()` | `aplicar_no_inventario(item_index, atributo)`; `ForgeSys.forge_spiritual` também existe |

`set_material_counts` deve ler `ForgeSys.get_stone_count`, `get_material_count`, `get_gem_count` e `EconomyManager.get_balance` para ouro e jade.

Falta API: o painel não tem ação de evolução de raridade nem de compose +13. `ForgeSys.evolve_rarity` e `compose_spiritual` existem e ficam sem botão. `EvolucaoManager.aplicar_no_inventario` também existe e não tem painel nesta frente.

A Forja antiga (`scenes/forge/Forge.tscn`, `ui/forja/`) continua sendo quem chama o `ForgeSys` hoje.

### Mochila — `cursor/ui-mochila`

Arquivo: `scripts/ui/mochila/mochila_panel.gd`. Factory: `instantiate_panel`, `open_overlay(host, items)`, `close_overlay`.

Sinais: `closed`, `opened`, `item_selected`, `item_equip_requested`, `item_unequip_requested`, `item_break_requested`, `filter_changed`.

Métodos: `set_items`, `set_use_mock_if_empty`, `set_filter`, `select_item`, `open_panel`, `close_panel`, `setup_as_overlay`. Leitura: `get_items`, `get_selected_id`, `get_selected_item`, `get_filter`.

| Sinal ou método | Manager | API | Falta |
|---|---|---|---|
| `set_items` | `InventorySys.get_entries(categoria)` | sim | o retorno usa `kind` / `inv_index` / `item`; o painel espera dicionário plano com `uid`, `nome`, `categoria`. Falta o adaptador. Com lista vazia o painel cai no mock |
| `item_equip_requested` | `ItemEquip.equip_from_inventory` | sim, por índice | o sinal manda `id`, não `inv_index` |
| `item_unequip_requested` | `ItemEquip.unequip_to_inventory` | sim, por slot | o sinal manda `id` do item |
| `item_break_requested` | — | — | **falta API** de quebrar item na base atual. `ForgeSys` da base não tem `quebrar`. A branch fechada `cursor/compose-evolucao-v99-1e7c` tinha `_break_inventory_item`; esse PR #6 não foi mesclado |
| filtro `material` | `InventorySys` | gemas entram em `get_entries("material")` | o painel não tem filtro `gema` |

`ConsumivelManager.usar` existe para poção. A Mochila não emite uso de consumível.

### Habilidades — `cursor/ui-habilidades`

Arquivo: `scripts/ui/habilidades/habilidades_panel.gd`. Factory: `instantiate_panel`, `open_overlay`, `close_overlay`.

Sinais: `class_selected`, `skill_selected`, `skill_upgrade_requested(class_id, skill_id)`, `close_requested`. Não há sinal `closed`.

Métodos: `set_current_class`, `set_class_skills`, `set_skill_level`, `set_skill_points`, `open_panel`, `close_panel`, `setup_as_overlay`. Leitura: `current_class_id`, `selected_skill_id`, `displayed_skills`, `active_slot_count`, `has_passive_slot`, `panel_alpha`.

O painel começa em `habilidades_mock.gd` e não chama `HabilidadesManager`.

| Sinal ou método | Manager | API | Falta |
|---|---|---|---|
| `set_class_skills` / `set_skill_level` | `HabilidadesManager.obter().get_skills` / `get_nivel` | sim | o manager indexa por slot (`ofensiva`, `defensiva`, `mobilidade`, `passiva`); o painel emite `skill_id` |
| `set_skill_points` | `pontos_disponiveis` | sim | — |
| `skill_upgrade_requested` | `upar(slot, hero_class)` | sim | **falta** traduzir `skill_id` para slot antes de chamar `upar` |
| `class_selected` | `set_classe` | sim | Monk fora de `CLASSES` |
| metamorfose | `HabilidadesManager.ativar_metamorfose` e `MetamorfoseManager.ativar` | sim | o painel não tem botão nem sinal |

### Modos — `cursor/ui-modos-jogo`

Arquivo: `scripts/ui/modos/modos_jogo_panel.gd`. Factory: `instantiate_panel`, `find_panel`, `open_overlay`, `close_overlay`.

Sinais: `mode_selected(mode_id)`, `closed`.

Métodos: `get_mode_ids`, `get_mode_button`, `select_mode`, `close_panel`, `setup_as_overlay`.

O painel lista `campanha`, `sobrevivencia`, `arena`, `torre`, `titan`, `ascensao`, `mundo`. `data/modes.json` usa `tita` e não tem `mundo`; tem `chefes`, `espiritual` e `acampamento`, que o painel não lista.

| Sinal | Manager | API | Falta |
|---|---|---|---|
| `mode_selected` | `ModeManager.obter().entrar(modo_id, fase, pulo)` | sim | o painel mostra "Em breve" e não chama `entrar`. `EnergiaCampanha.gastar_entrada` é chamado por dentro de `entrar` |
| ids `titan` e `mundo` | `ModeManager` / `data/modes.json` | — | **falta** alinhar o id `titan` com `tita`, e **falta** modo `mundo` nos dados |
| progresso de fase | `ModeManager.progresso` | parcial, só campanha, torre e ascensão | o painel não mostra fase |

`RankingManager` e `MissoesManager` não têm painel nesta frente. Missões continuam na tela antiga do Lobby.

### Managers sem painel novo nesta fila

Estes existem e não têm frente de UI nova nas 7 branches: `MissoesManager` (`listar_diarias`, `resgatar`), `TrajesManager` (`listar_trajes`, `comprar`, `equipar`), `ArvoreLinhagem` (`listar_nos`, `upar`), `PoderBatalha` (`poder_atual`), `RankingManager`, `MetamorfoseManager`, `ConsumivelManager`, `EvolucaoManager`. A unificação dos 7 painéis não cobre essas telas.

---

## H) Performance e organização de UI

O que o código das branches faz hoje, e o que a unificação deve mudar depois que os painéis abrirem.

1. **Tema único.** Hoje há `themes/painel_overlay.tres` + `PainelTema.gd` (0.70), `ui/theme/panel_theme.gd` (0.30), `themes/forja_panel_theme.tres`, `themes/loja_mercado_theme.tres` e kits próprios em mochila, habilidades e modos. Um `Theme` compartilhado evita recarregar StyleBox em cada painel. A Loja ainda faz `load(THEME_PATH)` em tempo de execução.
2. **Componentes comuns.** Slot, card de item, barra de moedas, cabeçalho com Fechar e botão de ação estão reescritos em cada pasta (`MochilaSlot`, `ForjaSlot`, `LojaItemCard`, `HabilidadesSkillSlot`). Um slot e um card comuns reduzem cena e script duplicados.
3. **Pool de slots.** A Mochila, em `_rebuild_grid`, dá `queue_free` em todos os filhos e instancia `MochilaSlot` de novo, com mínimo de slots vazios do tema. A Loja recria cards em `_rebuild_market_grid`. A Oficina limpa e recria a grade a cada troca de aba. Com inventário grande, reusar o nó e só trocar o dado.
4. **`_process` desnecessário.** `HeroiPanel.gd` do #57 chama `_aplicar_tema()` todo frame para o binder não voltar o alpha a 0.30. `LobbyPainelRouter.gd` religa os botões por 24 frames. Os dois podem parar quando o tema e os botões já estiverem certos. Os painéis novos lidos (Herói, Loja, Forja, Mochila, Habilidades, Modos) não declaram `_process`.
5. **Carga sob demanda.** O roteador do #57 faz `preload` de `Oficina.tscn` e `Heroi.tscn` na entrada do Lobby. As outras frentes também fazem `preload` da cena do slot. Instanciar o painel no primeiro clique, e liberar ou esconder ao fechar, deixa o Lobby mais leve. `preload` do slot pequeno pode ficar; o painel inteiro não precisa nascer com o Lobby.
6. **Um roteador.** Cada factory (`open_overlay` / `close_overlay`) abre o próprio overlay. Na unificação, o Lobby chama um roteador só, que garante um painel aberto e o mesmo ESC.
7. **Mock só na cena de preview.** Mochila e Habilidades preenchem mock quando a lista vem vazia. No Lobby real, `set_use_mock_if_empty(false)` e dados do `InventorySys` / `HabilidadesManager`.
8. **Ferramentas fora de `scenes/ui/`.** Validates e captures das frentes estão em `scenes/ui/` e `scenes/ui/forja/`. A pasta `tools/ui/` da seção E tira esses scripts do caminho de cena do jogo.

---

## I) Branches e PRs antigos

Só inventário. Nada foi fechado, comentado ou apagado no GitHub. Conferido em 21:53 UTC: 11 PRs abertos e 73 branches remotas além de `main`.

### Ainda abertos, fora das 7 frentes e deste status

| PR | Branch | O que fazer na unificação |
|---|---|---|
| #16 | `cursor/integracao-lobby-forja-economia-e6e7` → `main` | É a base. Não mesclar `main` no meio da fila dos painéis. |
| #17 | `cursor/fix-mochila-icones-37cc` | Ainda aberto. Corrige slot Nil e ícones. Conflita com a base em `BagUI.gd` e `ForgePanel.gd`. Considerar depois de rebase, antes de ligar a Mochila nova. |
| #20 | `cursor/sistema-gemas-v99-8544` | Ainda aberto. Gemas em graus 1–5. O mapa usa outra regra de grau. Decidir a regra antes de ligar fusão e encaixe. Não misturar com o painel da Forja sem essa decisão. |
| #63 | `cursor/ui-status-unificacao` | Este documento. |
| #65 | `cursor/ui-capturas` | Capturas do altar e dos overlays. Não é frente de painel. Pode mesclar fora da fila. |

### Branch sem PR que ainda pode ter arquivo útil

`feature/visual-icones-faltantes` não tem PR. A base já tem `assets/icons/r/modo_torre.webp`. Ainda faltam na base `assets/icons/r/spirit_essence.webp`, `icons/modo_torre.png`, `icons/spirit_essence.png` e o validate `scenes/ui/validate_icones_faltantes.gd`. Vale olhar esses arquivos antes de tratar a branch como morta. A branch também mexe em `ui/oficina/oficina_panel.gd`.

### Parecem obsoletas

PRs fechados sem merge, cujo trabalho foi refeito depois na base de integração: #1 a #15, #19, #21, #23, #24, #26, #28 a #36, #39, #41 a #44. As branches continuam no remoto. Exemplos: `cursor/forja-v99-rewrite-ccfb`, `cursor/economia-moedas-v99-996a`, `cursor/lobby-abas-v99-1fdd`, `cursor/habilidades-v99-3c28`, `cursor/missoes-v99`, `cursor/loteria-v99-412c`, `cursor/set-bonus-v99`. A base já tem `ForgeSys`, `EconomyManager`, `HabilidadesManager`, `MissoesManager`, `LoteriaManager` e os painéis antigos do Lobby.

PRs já mesclados na base, branches que podem sair depois da unificação: #22, #25, #27, #37, #38, #45 a #56. Entre elas `cursor/visual-navegacao-hud-a388` e `cursor/visual-uid-icones-unicos-a388`.

Branches `feature/*` sem PR, com sistemas que a base já contém (`ArvoreLinhagem.gd`, `PoderBatalha.gd`, `TrajesManager.gd`, `LoteriaManager.gd`, `MissoesManager.gd`): `feature/arvore-linhagem-completa`, `feature/poder-batalha-completo`, `feature/trajes-sistema`, `feature/loteria-giro-real`, `feature/missoes-cronicas-completas`, `feature/sets-bonus-definidos`, `feature/habilidades-efeitos-nivel3`, `feature/persistencia-ranking-sets`, `feature/codigo-persistencia-completa`, `feature/codigo-testes-continuo`, `feature/codigo-testes-longa`, `feature/codigo-integracao-longa`, `feature/base-corrigida-integrada`, `feature/integracao-completa-supervisor`, `feature/integracao-silenciosa-supervisor`. O diff de três pontos contra a base ainda mostra commits próprios, porque o histórico não foi mesclado em linha reta. Não mesclar essas branches na unificação dos painéis.

`gerente/trabalho-conjunto` não tem commit à frente da base. `gerente/integracao-prioridade` é de 31/12 12:57 e ainda carrega `data/loja.json`, `data/loteria.json` e outros JSON que a base substituiu por `data/shop.json`, `data/lottery.json` e `data/economia.json`. `merge/forja-mochila` só acrescenta `MERGE_STATUS.md`.

`cursor/compose-evolucao-v99-1e7c` (PR #6, fechado) é a única branch antiga vista com rotina de quebra de item no `ForgeManager`. A base atual não tem essa API. Se a Mochila for ligar Quebrar, a API precisa ser escrita de novo na unificação; mesclar o PR #6 inteiro reabriria compose e traje antigos.

---

## J) Como ligar um botão do Lobby a um painel

A ligação usa o botão que já existe no Lobby Altar. O painel abre como overlay. A cena do lobby não muda. Dois padrões reais já estão no código. O #57 religa o botão no roteador. A Mochila deixa uma factory isolada, sem tocar o Lobby. A tabela botão → painel está no topo deste arquivo.

Hoje o botão ITENS é `NavTab_itens`. `ui/nav/nav_boot.gd` manda `"itens"` para a aba `"mochila"`. `ui/lobby/lobby_tabs.gd` abre essa aba com `res://ui/bag/bag_overlay_factory.gd`, que instancia `scenes/ui/Bag.tscn`.

### Padrão do #57 — roteador

O roteador vive em `scenes/lobby/Lobby.tscn`. Ele acha o botão pelo nome, desliga o handler antigo e abre um overlay só.

```gdscript
# scripts/ui/LobbyPainelRouter.gd  (trecho do #57, simplificado)
const MochilaFactory := preload("res://scripts/ui/mochila/mochila_factory.gd")

func _ligar_itens(lobby: Node) -> void:
	var btn := lobby.find_child("NavTab_itens", true, false) as Button
	if btn == null or btn.has_meta("painel_router_wired"):
		return
	for conn in btn.pressed.get_connections():
		var cb: Callable = conn.get("callable", Callable())
		if cb.is_valid():
			btn.pressed.disconnect(cb)
	btn.pressed.connect(_on_itens_pressed)
	btn.set_meta("painel_router_wired", true)

func _on_itens_pressed() -> void:
	if _aberto == "mochila":
		close_panel("mochila")
		return
	_fechar_lobby_tabs()
	_ensure_layer()
	_mochila = MochilaFactory.open_overlay(_host, _itens_do_inventario())
	if _mochila != null and _mochila.has_signal("closed"):
		if not _mochila.is_connected("closed", _on_mochila_closed):
			_mochila.connect("closed", _on_mochila_closed)
	_aberto = "mochila"

func _on_mochila_closed() -> void:
	close_panel("mochila")
```

`_itens_do_inventario()` ainda precisa do adaptador da seção G: `InventorySys.get_entries()` devolve `kind` / `inv_index` / `item`, e o painel espera dicionário plano.

### Padrão da factory isolada — Mochila

A factory não conhece o botão. Quem abre é o Lobby ou o roteador.

```gdscript
# scripts/ui/mochila/mochila_factory.gd  (API real do #58)
static func open_overlay(host: Node, items: Array = []) -> Control:
	var existing := host.find_child("MochilaPanel", true, false)
	if existing != null:
		return existing as Control
	var panel := instantiate_panel()
	host.add_child(panel)
	panel.setup_as_overlay(host)
	panel.set_use_mock_if_empty(items.is_empty())
	if not items.is_empty():
		panel.set_items(items)
	return panel
```

Na unificação, ITENS chama essa factory e deixa de chamar `bag_overlay_factory.gd`. `Bag.tscn` só sai depois que Equipar, Usar e Vender da Bag antiga tiverem destino no painel novo. O #58 não tem botão Usar nem Vender.

LOJA, no #57 corrigido e no desenho unificado, abre a Loja. A aba Oficina da Loja emite `open_workshop_requested` e o roteador chama `open_oficina`. A primeira entrega do #57 fazia LOJA abrir a Oficina; a correção `9b5370d` desfez isso.

---

## K) Recursos visuais prioritários que faltam

Base: os prints que existem, `docs/referencias/p1` a `p8`. Sem inventar print novo.

| Prioridade | Recurso | Onde a referência pede | O que o repo tem |
|---|---|---|---|
| 1 | Um tema de overlay com alpha 0.70 | todos os prints de painel | 0.30 na base; 0.70 espalhado em 7 temas novos |
| 2 | O binder parar de repor 0.30 | Herói (`p4`) e Bag (`p5`, `p6`) | `visual_theme_binder.gd` ainda pinta `CharacterEquipment` e `Bag` com 0.30 |
| 3 | Ícones de Fragmento Menor, Médio e Maior | `p1`, grade de Materiais | só `ui/icons/r/frag.webp`; não há arquivo `frag_menor` / `frag_medio` / `frag_maior` |
| 4 | Ícone de Essência no pacote `assets/icons/r` | `p1` | `ui/icons/r/essencia.webp` existe; `assets/icons/r/spirit_essence.webp` falta |
| 5 | Fonte compartilhada dos painéis | títulos dourados dos prints | Cinzel e Alegreya Sans só em `ui/forja/fontes/` |
| 6 | Layout Meu Set / Bag, Equipar os Melhores, Ferreiro, Quebrar na Bag | `p5`, `p6` | o #58 tem grade, detalhe, Equipar, Desequipar e Quebrar; não tem as abas Meu Set / Bag nem Equipar os Melhores |
| 7 | Sub-abas Personagem / Habilidades / Trajes e 6 classes | `p4` | classes e Monk existem nos dados; Trajes não está no painel novo |
| 8 | Ícones dos modos do `p8` | Campanha, Titã, Mundo, Ascensão, Sobrevivência, Arena | `ui/icons/r/modo_*.webp` já cobre esses ids, inclusive `modo_titan` e `modo_mundo` |
| 9 | Print da roda do Ferreiro e print de Habilidades | mapa seção 12; pedido da branch | ausentes em `docs/referencias/` |
| 10 | Moedas da barra: ouro, cristais, jade, PB | `p1`, `p4`, `p5` | `ouro.webp`, `cristais.webp`, `jade.webp`, `pb.webp` existem em `ui/icons/r/` |

Ordem prática: tema único e binder, depois ícones de fragmento que o `p1` mostra e o catálogo não tem, depois fonte comum, depois o layout da Mochila contra `p5`/`p6`.

---

## L) Fluxo para continuar depois da unificação

Para o dono do projeto, ou para outra IA, depois que os painéis estiverem numa branch só.

1. **Pastas.** Painel novo em `scenes/ui/<painel>/` e `scripts/ui/<painel>/`. Tema único em `themes/painel_overlay.tres`. Validate e capture em `tools/ui/`, quando essa pasta existir. Não misturar validate com cena jogável. Não editar `scripts/systems/`, `data/` nem `project.godot` numa tarefa só de UI, salvo API que a seção G marcou como falta.
2. **Mapa.** A descrição do jogo fica em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. Asteriscos e linhas `Status:` já estão nesse arquivo. Não reescrever regra de pedra, gema ou material.
3. **Referências.** Usar `docs/referencias/p1` a `p8`. Não procurar `docs/referencias/ui_prints/` nem `docs/mapa/`.
4. **Ligar painel.** Seguir a seção J. Um roteador, um painel aberto, ESC fecha. O painel emite sinal; o adaptador chama o manager.
5. **Validar.** Import headless, parse do script, validate do painel, depois o aceite do Lobby na seção F. Conferir alpha 0.70 no painel aberto, inclusive Herói e Mochila. Rodar o grep de UID da seção D depois de mover arquivo.
6. **Documentar.** Uma seção por frente em `CHANGELOG_UI.md`. Atualizar `STATUS_UNIFICACAO.md` com o que foi medido, e o `README_UNIFICACAO.md` se o caminho de abertura ou de ligação mudar.
7. **Não fazer.** Não mesclar `main` no meio da fila. Não reabrir branch antiga da seção I sem diff. Não tratar 45/0 da Mochila isolada como prova de que ITENS já abre o painel novo.

---

## Como testar os painéis após a unificação

Godot 4.8. Rodar na branch unificada, depois do import. Os caminhos são os atuais das branches; se a unificação mover os validates para `tools/ui/`, o comando acompanha o arquivo.

```bash
godot --headless --path . --import
godot --headless --path . --check-only --script res://scripts/ui/LobbyPainelRouter.gd
godot --headless --path . --check-only --script res://scripts/ui/OficinaPanel.gd
godot --headless --path . --check-only --script res://scripts/ui/HeroPanel.gd
godot --headless --path . --check-only --script res://scripts/ui/loja/loja_mercado_panel.gd
godot --headless --path . --check-only --script res://scripts/ui/forja/forja_panel.gd
godot --headless --path . --check-only --script res://scripts/ui/mochila/mochila_panel.gd
godot --headless --path . --check-only --script res://scripts/ui/habilidades/habilidades_panel.gd
godot --headless --path . --check-only --script res://scripts/ui/modos/modos_jogo_panel.gd
```

```bash
godot --headless --path . -s res://scenes/ui/validate_oficina_heroi.gd
godot --headless --path . -s res://scenes/ui/validate_hero_panel.gd
godot --headless --path . -s res://scenes/ui/validate_loja_mercado.gd
godot --headless --path . -s res://scenes/ui/forja/validate_forja_panel.gd
godot --headless --path . -s res://scenes/ui/mochila/validate_mochila_panel.gd
godot --headless --path . -s res://scenes/ui/habilidades/validate_habilidades_panel.gd
godot --headless --path . -s res://scenes/ui/modos/validate_modos_jogo.gd
```

Previews, com display:

```bash
godot --path . --scene res://scenes/ui/loja/LojaPreview.tscn
godot --path . --scene res://scenes/ui/mochila/MochilaPreview.tscn
godot --path . --scene res://scenes/ui/modos/ModosJogoPreview.tscn
godot --path . --scene res://scenes/ui/forja/ForjaPanelPreview.tscn
godot --path . --scene res://scenes/ui/habilidades/HabilidadesPreview.tscn
godot --path . --scene res://scenes/lobby/Lobby.tscn
```

Resultados já reexecutados nesta máquina: #57 corrigido 52/0, #58 45/0, #59 44 OK e 0 fail, #60 48/0, #61 40/0. O #62 não terminou em árvore limpa. O #64 deu 39 pass e 0 fail na branch atual, ainda baseada no #57 antigo.

No Lobby, depois da religação: a cena continua `scenes/lobby/Lobby.tscn`; LOJA abre a Loja; a aba Oficina abre a Oficina; HERÓI, ITENS, FORJA, JOGAR e Habilidades abrem um overlay cada; ESC fecha e o altar continua.

---

## Dependências externas

Conferido na base em 22:04 UTC, salvo quando a linha diz outra branch.

| Dependência | Caminho | Existe? |
|---|---|---|
| Prints de referência | `docs/referencias/p1` … `p8` | sim, na base e nas branches de UI |
| Capturas do estado atual | `docs/referencias/capturas_estado_atual/` | só no PR #65, branch `cursor/ui-capturas`. Ainda não estão na base nem nesta branch |
| Pasta `ui_prints` | `docs/referencias/ui_prints/` | não |
| Mapa | `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md` | sim. `docs/mapa/` não existe |
| Tema global | `themes/main_theme.tres` | sim, na base |
| Tema antigo 0.30 | `ui/theme/panel_theme.gd`, `ui/theme/panel_theme.tres` | sim, na base |
| Tema candidato 0.70 | `themes/painel_overlay.tres` | só no #57 |
| Temas próprios | `themes/loja_mercado_theme.tres`, `mochila_theme.tres`, `forja_panel_theme.tres`, `habilidades_panel.tres`, `modos_jogo_theme.tres` | cada um só na sua branch |
| Fontes | `ui/forja/fontes/Cinzel.ttf`, `AlegreyaSans-Regular.ttf`, `AlegreyaSans-Bold.ttf` | sim, na base |
| Ícones de modo | `ui/icons/r/modo_campanha.webp` e os outros `modo_*.webp`, inclusive titan e mundo | sim, na base |
| Ícones de material e moeda | `ui/icons/r/pedra1.webp`, `frag.webp`, `broca.webp`, `perola.webp`, `selo.webp`, `essencia.webp`, `ouro.webp`, `cristais.webp`, `jade.webp`, `pb.webp` | sim, na base |
| Fragmento menor, médio e maior | arquivo próprio | não. Só existe `frag.webp` |
| Essência em `assets/icons/r` | `assets/icons/r/spirit_essence.webp` | não. O arquivo da base é `ui/icons/r/essencia.webp` |
| Ícones de gema | `ui/icons/r/gema-dragao-0.webp` e os outros graus | sim, na base |

---

## Próximos passos recomendados após a unificação

Funcional primeiro. Visual depois.

1. Manter o Lobby Altar e ligar os botões existentes: LOJA abre a Loja do #60; a aba Oficina chama `open_oficina`; HERÓI, ITENS, FORJA, JOGAR e Habilidades passam às factories novas, um de cada vez, sempre como overlay.
2. Ligar os sinais aos managers da seção G. Compra, fusão, loteria e conversão já têm API. Venda de material e quebra esperam API nova.
3. Tirar o mock da Mochila e das Habilidades. Alimentar com `InventorySys` e `HabilidadesManager`.
4. Rebase e validação: import, parse, validates e o aceite do Lobby. O #62 só conta depois de repetir o validador.
5. Um tema só, alpha 0.70, e o binder deixa de repor 0.30.
6. Ícones reais no lugar dos glyphs da Loja, e os fragmentos menor, médio e maior se o print `p1` continuar sendo a referência.
7. Pool de slots e carga sob demanda, como na seção H.
8. Se o estado mudar, atualizar a linha `Status:` no mapa, sem reescrever a descrição do jogo.

---

## Como o usuário pode validar o progresso atual

Abrir estes PRs, nesta ordem de leitura:

1. [#63](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/63) — este status, o README e o mapa colorido.
2. [#57](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/57) — correção do Lobby Altar. Capturas: Lobby Altar, Loja original, Oficina Pedras/Gemas/Materiais, Herói, Lobby após fechar.
3. [#64](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/64) — painel Herói. Capturas: painel sobre o Lobby, prévia do Arqueiro, slot da arma. O PR está sujo contra o #57 novo.
4. [#60](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/60) — Loja. Capturas: Mercado, item selecionado, atalho Oficina, Loteria, Moedas.
5. [#62](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/62) — Forja. Capturas: Aprimorar, Gemas, Bênção, Qualidade, Refino.
6. [#58](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/58) — Mochila. Capturas no corpo do PR: grade, detalhe, item equipado, filtros, painel fechado.
7. [#61](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/61) — Habilidades. Capturas: Guerreiro, Ninja, passiva, painel fechado.
8. [#59](https://github.com/andrezinho6767-svg/ultimo-refugio/pull/59) — Modos. Capturas: painel, Arena em breve, overlay sobre o Lobby.

Comandos, cada um no checkout da branch do PR, depois de `godot --headless --path . --import`:

```bash
# #57
godot --headless --path . -s res://scenes/ui/validate_oficina_heroi.gd
# #64
godot --headless --path . -s res://scenes/ui/validate_hero_panel.gd
# #60
godot --headless --path . -s res://scenes/ui/validate_loja_mercado.gd
# #62
godot --headless --path . -s res://scenes/ui/forja/validate_forja_panel.gd
# #58
godot --headless --path . -s res://scenes/ui/mochila/validate_mochila_panel.gd
# #61
godot --headless --path . -s res://scenes/ui/habilidades/validate_habilidades_panel.gd
# #59
godot --headless --path . -s res://scenes/ui/modos/validate_modos_jogo.gd
```

O que já foi medido aqui: #57 52/0, #64 39/0, #60 48/0, #58 45/0, #61 40/0, #59 44 OK e 0 fail. O #62 não terminou em árvore limpa. Esses validates não abrem o Lobby, salvo o do #57, que confere o altar depois de fechar.

No jogo, abrir `scenes/lobby/Lobby.tscn` na branch do #57: o altar e os medalhões AR continuam; LOJA abre a Loja original; HERÓI abre o painel de personagem em overlay; a Oficina abre por `AbrirOficina` na Forja. Os outros painéis novos ainda não estão ligados ao Lobby. As capturas do #65 mostram o altar e os overlays de Mochila, Herói, Loja, Forja Espiritual e Forja Normal.
