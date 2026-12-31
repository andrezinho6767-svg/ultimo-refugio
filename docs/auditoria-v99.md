# Auditoria dos PRs de sistemas contra o mapa v99

Fonte: `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md` (mapa v99).
Base desta auditoria: `cursor/integracao-lobby-forja-economia-e6e7`.
Data: 2026-12-31.

## Regras desta rodada

- Área de correção: `scripts/systems/`, `data/*.json`, `tests/`.
- Arquivos de UI (`scenes/ui/`, `ui/`, `scenes/lobby/`, `.tscn` de interface) ficam de fora.
- `SaveManager.gd`, `ForgeManager.gd`, `project.godot` e `CHANGELOG.md` não são alterados. O que depender deles fica listado como junção posterior.
- Classes mantidas: `warrior`, `trojan`, `archer`, `taoist`, `ninja`. O mapa 1.1 lista `monk`; a classe **não** entra no jogo. Onde o mapa cita Monk (traje Jade, fraqueza de chefe, EXTRAKIT pulseira), a regra é documentada e adaptada às 5 classes.
- Quando o mapa não define um valor, o valor atual permanece e a linha marca `escolhido/sem seção`.
- Referência de alinhamento: PR #22 (`cursor/bencao-qualidade-refino-evolucao-sets-b5a3`) já aplicou 2.2, 2.3, 2.4 e 3.6–3.10.

Legenda da coluna Ação:

- `manter` — valor atual igual ao mapa.
- `corrigir` — valor do mapa entra no PR de correção empilhado.
- `documentar` — divergência em arquivo proibido ou fora da área; fica para junção posterior.
- `escolhido/sem seção` — o mapa não define o valor; permanece o atual.

## Conflitos com PRs abertos

PRs de UI (#5, #8, #10, #12, #13, #15, #21, #23) não tocam `scripts/systems/`, `data/*.json` nem `tests/`.
PRs de sistemas com arquivos próprios, sem sobreposição com as correções desta rodada: #17 (ícones), #22 (bênção/qualidade/refino/evolução/sets), #24 (habilidades), #25 (ranking).
O PR #16 é a própria base de integração e já contém Forja (#2) e Economia (#11). As correções empilhadas partem da branch de cada PR original, então o diff de cada PR de correção mostra só o ajuste daquela área.

---

## PR #2 — Forja (`cursor/forja-v99-rewrite-ccfb`) — seção 3.1

| Item | Valor atual | Valor do mapa | Seção | Ação |
|------|-------------|---------------|-------|------|
| `PEDRA_CUSTO` | `[2,1,1,1,1,1,1,1,1,1,1,1]` | `[2,1,1,1,1,1,1,1,1,1,1,1]` | 3.1 | manter |
| +0→+1 | 2 Pedras +1 e 60 ouro | 2 Pedras +1 e 60 ouro | 3.1 | manter |
| Ouro do refino | `(plus+1)*60` (60…720) | `(plus_atual+1)*60` | 3.1 | manter |
| Chance de falha do + | 0 (sempre sucesso) | Sem chance de falha | 3.1 | manter |
| `PEDRA_FUSAO` | `[10,3,3,3,3,3,3,3,3,3,3]` | `[10,3,3,3,3,3,3,3,3,3,3]` | 3.1 | manter |
| `PD_PRECO` (+1…+5) | ausente; loja da Economia vende Pedra +1 a 80 | `[500, 2000, 6000, 18000, 50000]` ouro | 3.1 | corrigir em `data/materials.json` |
| Gemas em `materials.json` | bônus 0.08 / 0.10 / 0.06 / 0.05, sem graus | 4 tipos × 3 graus; ver PR #20 | 3.3 | documentar — fora do recorte 3.1 deste PR; correção no PR #20 |
| Soquete | 1 Broca por soquete, máx. 2 | 1º Pérola 100%; 2º Broca 50% | 3.3 | documentar — `ForgeManager.gd` é arquivo proibido |
| Qualidade / espiritual em `materials.json` | frag 2; ouro 50+30×nível; bônus +12% | polimento 3.7 e refino 3.8 | 3.7 / 3.8 | documentar — `ForgeManager.gd` lê essas chaves; correção de regra nos PRs #4 e #22 |

Junção posterior: `ForgeManager.open_socket` ainda abre os dois soquetes com Broca. A regra 3.3 fica no `GemaManager` do PR #20.

---

## PR #11 — Economia (`cursor/economia-moedas-v99-996a`) — seção 11

| Item | Valor atual | Valor do mapa | Seção | Ação |
|------|-------------|---------------|-------|------|
| Ouro inicial | 300 | 300 | 11 | manter |
| Cristais iniciais | 20 | 20 | 11 | manter |
| Jade inicial | 50 | mapa não define saldo inicial de Jade | 11 | escolhido/sem seção |
| Fragmento Espiritual inicial | 10 | mapa não define | 11 | escolhido/sem seção |
| Moedas listadas | ouro, cristais, jade, PB, pontos espirituais, frag, essência | ouro, cristais, jade, PB, pontos espirituais, energia, frag, essência | 11 | corrigir — incluir `energia` no catálogo, sem inventar saldo inicial além do que o mapa não define (inicial 0, escolhido/sem seção para o número de partida da barra) |
| Energia de luta | ausente no catálogo | `ENERGIA_BASE = 10` | 5.1 / 11 | corrigir — registrar custo 10 como referência da seção 5.1 |
| Pedra +1 na loja | 80 ouro | 500 ouro (`PD_PRECO[0]`) | 3.1 | corrigir |
| Pedra +2…+5 na loja | ausentes | 2000 / 6000 / 18000 / 50000 | 3.1 | corrigir |
| Pérola | 420 ouro | 900 ouro | 3.4 | corrigir |
| Broca | 400 ouro | 400 ouro | 3.4 | manter |
| Selo | 15 jade | 500 ouro | 3.4 | corrigir |
| Fragmento / Essência na loja | 180 ouro / 40 jade | Fragmento sem preço de compra; Essência só drop | 3.4 | documentar — mapa diz que não se compram; a loja atual permanece até o dono decidir retirar |
| Conversão frag menor→médio | 3→1 | 5→1 | 3.5 | corrigir |
| Conversão frag médio→maior | 3→1 | 5→1 | 3.5 | corrigir |
| 5 frag espiritual → 1 Pedra +1 | ausente | `FRAG_PEDRA=5` | 3.4 | corrigir |
| 40 frag espiritual → 1 Pérola | ausente | `FRAG_PEROLA=40` | 3.4 | corrigir |
| Jade→ouro, cristais→ouro, PB→ouro | taxas escolhidas | mapa não define essas conversões | 11 | escolhido/sem seção |
| Preço de poção 35 / 30 | valores da loja antiga | mapa não tabela poção | 11 | escolhido/sem seção |
| Preço de raridade de equipamento | loja usa itens avulsos | Comum 80 ouro … Divino 75 cristais | 2.2 | corrigir — publicar a tabela 2.2 em `economia.json` para a loja e o PR #19 lerem |
| Trajes | ausentes na loja | 150 / 150 / 150 / 300 / 600 cristais | 1.5 | corrigir — catálogo de preço; Monk não entra no combo Jade |
| Loteria | ausente | 50 / 120 / 250 / 500 cristais | 6 | corrigir — preços das 4 caixas |
| Venda de gema | ausente | 80 / 260 / 800 ouro | 3.3 | corrigir |

---

## PR #19 — Quantidade (`cursor/quantidade-hold-v99-0705`) — seção 11 e preços

| Item | Valor atual | Valor do mapa | Seção | Ação |
|------|-------------|---------------|-------|------|
| Atalhos | 1, 10, 50, metade, máximo | 1, 10, 100, 1000, Máximo (v46, citado no histórico do mapa) | histórico v46 / 11 | corrigir — 50 sai; entram 100 e 1000. Metade permanece como atalho já existente, escolhido/sem seção |
| Hold | curva escolhida | mapa não define a curva de hold | 11 | escolhido/sem seção |
| Teto 999999 | escolhido | v46: compra por quantidade sem teto de 100 | histórico v46 | manter o teto alto; o “sem teto de 100” já está atendido |
| Máximo da poção | 300/35 = 8 | preço da poção sem seção | 11 | escolhido/sem seção — o cálculo segue o preço vigente da Economia |
| Conversão de fragmentos no teste | 3→1 | 5→1 | 3.5 | corrigir o teste e o máximo quando a Economia desta branch ainda estiver em 3→1: o manager lê a taxa da Economia; o teste deve aceitar a taxa publicada |
| Fusão de gemas | razão 3 | 3 gemas iguais | 3.3 | manter |
| Fusão de pedras | lê `ForgeSys` | 10 depois 3 | 3.1 | manter |
| Preço Pedra +1 usado no máximo | 80 (Economia da base) | 500 | 3.1 | documentar — o preço mora em `data/economia.json` do PR #11; este PR só consome a API |

---

## PR #20 — Gemas (`cursor/sistema-gemas-v99-8544`) — seção 3.3

| Item | Valor atual | Valor do mapa | Seção | Ação |
|------|-------------|---------------|-------|------|
| Tipos | dragao, fenix, tartaruga, furia | os mesmos 4 | 3.3 | manter |
| Graus | 1…5 | Normal, Refinada, Super (3 graus) | 3.3 | corrigir |
| Dragão | 8/12/16/20/24% atk | 5 / 10 / 15 % atk físico | 3.3 | corrigir |
| Fênix | 10/15/20/25/30% atk | 5 / 10 / 15 % atk mágico (Taoist) | 3.3 | corrigir |
| Tartaruga | 6/10/14/18/22% | 2 / 4 / 6 % redução de dano | 3.3 | corrigir |
| Fúria | 5/8/11/14/17% crit | 5 / 10 / 15 % crítico | 3.3 | corrigir |
| Fusão | 3 iguais, grau máx. 5 | 3 iguais (tipo+grau) → grau seguinte | 3.3 | corrigir — grau máximo passa a Super |
| Venda | ausente | 80 / 260 / 800 | 3.3 | corrigir |
| 1º soquete | 1 Broca, 100% | 1 Pérola, 100% | 3.3 | corrigir no `GemaManager` |
| 2º soquete | 1 Broca, 100% | 1 Broca, 50%; broca gasta mesmo se falhar | 3.3 | corrigir no `GemaManager` |
| Máximo de soquetes | 2 | 2 | 3.3 | manter |
| Remoção | devolve a gema | devolve a gema | 3.3 | manter |
| Bônus de combate extra (penetração, mana) | valores escolhidos | mapa não define | 3.3 | escolhido/sem seção |
| Chaves legadas `dragao` / `dragao_maior` | grau 1 e 2 | Normal e Refinada | 3.3 | corrigir — aliases de save antigo apontam para grau 0 e 1 |

Junção posterior: `ForgeManager.open_socket` continua gastando Broca nos dois soquetes. Quem abrir soquete pela API do `GemaManager` passa a seguir 3.3.

---

## PR #3 — Equipamentos (`cursor/equipamentos-personagem-v99-d30d`) — 1.1, 2.1, 2.2, 2.3

| Item | Valor atual | Valor do mapa | Seção | Ação |
|------|-------------|---------------|-------|------|
| Classes jogáveis | 5, sem Monk | mapa lista 6 com Monk | 1.1 | manter 5 classes — regra permanente do dono |
| Warrior dano/vida/vel/crit/alcance | 1.125 / 1.35 / 0.8 / 0 / 105 | 1.125 / 1.35 / 0.8 / 0 / 320; def 1.4; cadência 1; tiros 1 | 1.1 | corrigir alcance e campos ausentes |
| Trojan | 1.2 / 1.1 / 1.0 / 0.05 / 110; alvos 1 | 1.5 / 1.1 / 1 / 0 / 250; alvos 0; def 1 | 1.1 | corrigir |
| Archer | 1.0 / 0.95 / 1.1 / 0.08 / 270; alvos 2 | 0.5 / 1 / 1 / 0 / 520; alvos 3; tiros 3 | 1.1 | corrigir |
| Taoist | 1.05 / 1.0 / 0.95 / 0.03 / 135 | 0.5 / 0.8 / 1 / 0.1 / 480; alvos 3 | 1.1 | corrigir |
| Ninja | 1.15 / 0.9 / 1.25 / 0.1 / 100 | 1.2 / 0.95 / 1.25 / 0.05 / 230; cadência 0.65 | 1.1 | corrigir |
| Passivas | warrior vida 30/60/100; trojan 8/15/25; etc. | warrior 40/80/140; trojan 6/12/20; archer 6/12/20; taoist 6/12/20; ninja vel 10/20/35 | 1.2 | corrigir — 1.2 faz parte da ficha de classe usada por este PR |
| EXTRAKIT | kit inicial antigo (botas/anel/colar) | warrior cinto; trojan secundaria; archer anel; taoist colar; ninja botas | 1.1 | corrigir |
| Slots e stats base | 15 slots com bases do mapa; faltam orbe/tomo/totem | bases 2.1 + exclusivos Arena | 2.1 | corrigir — acrescentar orbe, tomo, totem |
| Flat por slot | flat 1 ou 2 por slot | `flat = {atk:2, def:2, vida:6, vel:1}` | 2.3 | corrigir |
| Raridades | Incomum 1.12, Raro 1.25, Épico 1.75, Lendário 2.0, Divino 2.3, Transcendente 2.7 | Comum 1, Refinado 1.6, Único 2.3, Elite 3.1, Super 4, Divino 5; r6–8 só por evolução | 2.2 | corrigir |
| `mult_evo` | multiplicador da raridade de compra | `[1, 1.35, 1.8, 2.5]` só na evolução | 2.3 | corrigir |
| Fórmula | `(base + 8%*base*plus + flat*plus) * mult`, sem `round` interno | `round((base + round(base*0.08*plus) + flat*plus) * mult_evo)` | 2.3 | corrigir |
| Preço e nível mínimo | ausentes na tabela de raridade | 80/220/500/1100 ouro e 30/75 cristais; níveis 1/1/3/5/8/12 | 2.2 | corrigir |

---

## PR #4 — Itens avançados (`cursor/itens-avancados-v99-3a89`) — 3.2–3.8

Alinhar com o PR #22, que já gravou 3.6–3.8.

| Item | Valor atual | Valor do mapa | Seção | Ação |
|------|-------------|---------------|-------|------|
| PD bônus | +4% linear por nível | `PD_BONUS = [0, 0.05, 0.10, 0.18, 0.28, 0.40]` | 3.2 | corrigir |
| PD chance | 90/75/60/45/30 | 90/70/50/30/15 | 3.2 | corrigir |
| PD custo | 1..5 pedras encaixadas + ouro 80..400 | 1 Pedra +1 … 1 Pedra +5; sem ouro | 3.2 | corrigir |
| PD falha | consome recurso, item não sobe | pedra perdida, item não sobe | 3.2 | manter |
| Bênção redução | +2% def/vida por nível | `BENCAO = [0,1,3,5,7]` redução de dano | 3.6 | corrigir |
| Bênção custo | selos 1/1/2/2 e ouro 200/400/600/800 | selos 1/2/3/4 e ouro 200/400/600/800 | 3.6 | corrigir |
| Teto bênção+tartaruga | ausente | 60% | 3.6 | corrigir |
| Polimento bônus | +3% em todos os stats | +5% vida e dano | 3.7 | corrigir |
| Polimento custo | frag 2/4/6/8/10, jade 5/8/12/16/20, ouro 50..250 | jade `5×(N+1)`, frag `20×(N+1)`, sem ouro | 3.7 | corrigir |
| Refino ganho | +1 flat em qualquer um dos 4 attrs | atk +3, def +3, vida +15, vel +2 | 3.8 | corrigir |
| Refino custo | 1 essência e ouro `50+30×nível` | frag `1+floor(q/4)`, ouro `100×(q+1)` | 3.8 | corrigir |
| Refino máximo | 20 | 20 | 3.8 | manter |
| Fragmentos unir | 3→1 | 5→1 | 3.5 | corrigir |
| Jade por fragmento | ausente | 2 / 4 / 6 | 3.5 | corrigir |
| Grau do item | 0..5, +5% por nível, custos mistos | `GR = [1, 1.15, 1.35, 1.6]`; 10 menores / 20 médios / 35 maiores | 3.5 | corrigir |
| Gemas no JSON | graus 1..5 | 4×3 | 3.3 | corrigir o catálogo deste PR; a API completa fica no PR #20 |

---

## PR #6 — Compose (`cursor/compose-evolucao-v99-1e7c`) — 3.10, 3.11, QUEBRA_PONTOS, 1.5

| Item | Valor atual | Valor do mapa | Seção | Ação |
|------|-------------|---------------|-------|------|
| Compose +13…+20 | pérola + frag maior + ouro | pontos espirituais da tabela 3.11 | 3.11 | corrigir |
| +12→+13 | 1 pérola, 1 frag, 840 ouro | 826.686.000 pontos | 3.11 | corrigir |
| +19→+20 | 5 pérolas, 5 frag, 1260 ouro | 8.714.386.797 pontos | 3.11 | corrigir |
| Chance do compose | 1.0 | mapa não descreve falha | 3.11 | escolhido/sem seção — permanece determinístico |
| Divino | r=7, mult 2.3 | r=5, mult de compra 5; evolução começa no Divino | 2.2 / 3.10 | corrigir |
| Celestial | r=8, mult 2.70, +12, 1 essência | r=6, +9, 1000 XP, 3 essências, ×1.35 | 3.10 | corrigir |
| Ancestral | r=9, +12, 2 essências, frag, pérola, ouro | r=7, +11, 4000 XP, 8 essências, ×1.8 | 3.10 | corrigir |
| Primordial | r=10, +15, 3 essências | r=8, +12, 12000 XP, 20 essências, ×2.5 | 3.10 | corrigir |
| Quebra | fragmentos do PR #4 + extras | `QUEBRA_PONTOS` ou 3 fragmentos de item | 3.11 | corrigir |
| Traje Dragão | combo warrior/trojan, +12% atk, sem preço | 150 cristais, mesmo combo | 1.5 | corrigir preço |
| Traje Jade | só Taoist, +120 vida | 150 cristais; Monk ou Taoist; +120 vida | 1.5 | corrigir preço; Monk fora do combo porque a classe não existe |
| Traje Lua | ninja/archer, +25 vel +10% crit | 150 cristais | 1.5 | corrigir preço |
| Traje Fênix | arma +9, +15% atk +20 def | 300 cristais | 1.5 | corrigir preço |
| Traje Celeste | ausente | 600 cristais; ≥3 itens evoluídos; +25% atk +200 vida | 1.5 | corrigir |
| Trajes extras (manto, dourada, vestes) | presentes | mapa 1.5 lista 5 trajes | 1.5 | escolhido/sem seção — permanecem no catálogo, sem preço do mapa |

---

## PR #7 — Combate (`cursor/combate-avancado-v99-a382`) — seções 4 e 5.1

| Item | Valor atual | Valor do mapa | Seção | Ação |
|------|-------------|---------------|-------|------|
| 14 UPS | ausentes | tabela 4.1 com nível máx. e efeito | 4.1 | corrigir — catálogo e aplicação em `data/combate.json` + sistema |
| 5 combos de UPS | ausentes | Tempestade de Aço, Fúria do Dragão, Dança das Lâminas, Inferno Congelado, Imortal do Tigre | 4.2 | corrigir |
| Combo de acertos (`ComboSystem`) | janela 2 s, mult 1.1/1.25/1.5 | mapa 4.2 fala dos combos de UPS | 4.2 | escolhido/sem seção — o multiplicador de acertos permanece |
| `CHEFE_A_CADA_FASES` | ausente neste PR | 5 | 5.1 | corrigir |
| `CHEFE_VIDA_MULT` | ausente | 30 | 5.1 | corrigir |
| `BONUS_FRAQUEZA` | ausente | 1.75 | 5.1 | corrigir |
| Imunidade a crítico | ausente | 0.3 + 0.01/nível, máx. 0.8 | 5.1 | corrigir |
| `ENERGIA_BASE` / `CUSTO_ARENA` | ausentes | 10 / 10 | 5.1 | corrigir |
| Vitória não gasta energia | ausente | true fora da arena | 5.1 | corrigir |
| `PULO_CONSUMO` | ausente | 0.5 | 5.1 | corrigir |
| Crítico por classe | warrior 0, trojan 0.05, archer 0.08, taoist 0.03, ninja 0.10 | warrior 0, trojan 0, archer 0, taoist 0.1, ninja 0.05 | 1.1 | corrigir |
| Pipeline, mana, esquiva, penetração | valores escolhidos / JSON antigos | mapa não detalha essas fórmulas | 4 / 5.1 | escolhido/sem seção |
| Fúria máx. 100 | 100 | metamorfose ativa com 100 | 1.3 | manter o teto; formas de metamorfose ficam no PR #24 |

---

## PR #9 — Modos (`cursor/modos-fases-v99-586a`) — seção 5

| Item | Valor atual | Valor do mapa | Seção | Ação |
|------|-------------|---------------|-------|------|
| Campanha fases | 300 | 300 | 5.4 | manter |
| Campanha crescimento de vida | 1.08 por fase | `CAMPANHA_VIDA_CRESC = 1.022` | 5.4 | corrigir |
| Campanha ouro | 50 na vitória | `CAMPANHA_OURO = 40` | 5.4 | corrigir |
| Energia da campanha | 5 | `ENERGIA_BASE = 10` | 5.1 | corrigir |
| Torre andares | 300 | 300 | 5.3 | manter |
| HP da torre | `hp_mult` 1.05 × 1.12^n | fórmula `TORRE_VIDA_*` | 5.3 | corrigir |
| Dano e tiros da torre | multiplicadores genéricos | `round(8+min(n,100)*0.6+max(0,n-100)*0.15)`; tiros `min(20, 6+floor(n/8))` | 5.3 | corrigir |
| Chefes clássicos | HP 500…900 e ordem diferente | tabela 5.2 (Ogro 900 … Fênix 3400) | 5.2 | corrigir |
| Fraqueza | ausente | ciclo com Monk na 6ª posição | 5.2 | corrigir — ciclo das 5 classes; Monk documentado e fora |
| Ascensão | 50 andares, energia 7 | `ASC_CAVERNAS=10` e constantes `ASC_*` | 5.5 | corrigir |
| Arena | energia 3, 10 ligas, prêmio 40 ouro + 10 PB | rivais 4, custo 10, prêmio 350 ouro + 8 cristais, `PB_ARENA=5` | 5.6 / 8.1 | corrigir |
| Super Chefe / Titã | energia 15, 3 fases | 5 tentativas, 120 s, ouro 0.3 por dano | 5.7 | corrigir |
| Pulo | ausente | `[0.5, 0.6, 0.75, 1.0]` | 5.8 | corrigir |
| Acampamento | energia 4 | ondas e mults da seção 5.4 | 5.4 | corrigir |
| Modos extras (espiritual, difícil, infernal, extrema) | presentes | mapa não lista esses ids | 5 | escolhido/sem seção |
| Estrelas 1/2/3 | regra escolhida | mapa não define estrelas | 5 | escolhido/sem seção |
| Energia máxima 100 | 100 | mapa não define o teto | 5.1 | escolhido/sem seção |

Junção posterior: `project.godot` registra o autoload `ModeManager`; este PR de correção não altera `project.godot`.

---

## PR #14 — Consumíveis (`cursor/consumiveis-v99-afd2`) — seções 10 e 11

O mapa v99 não traz catálogo de poções, buffs nem antídotos. Os efeitos, cooldowns e limites atuais ficam como `escolhido/sem seção`.

| Item | Valor atual | Valor do mapa | Seção | Ação |
|------|-------------|---------------|-------|------|
| Poção de vida / mana e demais consumíveis | catálogo amplo com preços próprios | sem tabela de consumível | 10 / 11 | escolhido/sem seção |
| Preço da poção de vida | 35 ouro | sem seção | 11 | escolhido/sem seção |
| Drops de pedra, frag, material, ouro | não estão neste PR | `DROP_*` da seção 10 | 10 | corrigir — publicar as constantes 10 no JSON de consumíveis/drops para o combate ler |
| Fragmentos ao fim da luta | ausente | `floor(kills/25) + (vitória ? boss? 5+boss : 8 : 0)` | 10 | corrigir |
| Energia | não gasta | seção 11 lista Energia como recurso | 11 | documentar — gasto de energia fica no ModeManager (PR #9) |

---

## Ordem dos PRs de correção

1. #2, #11, #19, #20
2. #3, depois #4, depois #6 e #7
3. #9 e #14

Cada correção sai em branch nova a partir da branch do PR original, com base igual à branch desse PR.
