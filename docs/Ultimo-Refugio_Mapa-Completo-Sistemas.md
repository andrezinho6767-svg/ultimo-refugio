# ÚLTIMO REFÚGIO v99 — DOCUMENTAÇÃO COMPLETA DE SISTEMAS
## Engenharia reversa total · nível de detalhe de implementação

Tudo abaixo foi extraído literalmente dos arrays, funções e configs do código-fonte (index.html, forja80.js, ajustes.js, base.js, v47_sistemas.js).

---

# 1. PERSONAGEM

## 1.1 Classes (6)
Status: 🟡

*Painel Herói do PR #64 mostra as 6 classes, inclusive Monge, em seleção visual isolada. O botão HERÓI do Lobby ainda abre CharacterEquipment.
*Removidos scenes/ui/Heroi.tscn e scripts/ui/HeroiPanel.gd, sem referência (substituídos pelo HeroPanel do #64).
*Herói, Meu Set e Forja seguem as referências p4–p7 com alpha 0.70.

| ID | Nome | robe | trim | arma | projétil | dano | vida | vel | crit | alvos | def | alcance | cadência | tiros | ganho |
|----|------|------|------|------|----------|------|------|-----|------|-------|-----|---------|----------|-------|-------|
| warrior | Warrior | #8d2f2f | #e5b84b | Lança | onda | 1.125 | 1.35 | 0.8 | 0 | 0 | 1.4 | 320 | 1 | 1 | 1 |
| trojan | Trojan | #31507d | #c9d3e3 | Lâminas | corte | 1.5 | 1.1 | 1 | 0 | 0 | 1 | 250 | 1 | 1 | 1 |
| archer | Archer | #2f6b45 | #d8c48a | Arco | flecha | 0.5 | 1 | 1 | 0 | 3 | 1 | 520 | 1 | 3 | 1 |
| taoist | Taoist | #5a3f8c | #8fe0ff | Talismã | talisma | 0.5 | 0.8 | 1 | 0.1 | 3 | 1 | 480 | 1 | 1 | 1 |
| ninja | Ninja | #272b36 | #d9455f | Katana | shuriken | 1.2 | 0.95 | 1.25 | 0.05 | 0 | 1 | 230 | 0.65 | 1 | 1 |
| monk | Monk | #c9772b | #f6e2a6 | Bastão | chi | 1.2 | 1 | 1.1 | 0.05 | 0 | 1 | 230 | 0.65 | 1 | 1.25 |

**Kit inicial por classe (EXTRAKIT):**
- warrior → cinto
- trojan → secundaria
- archer → anel
- taoist → colar
- ninja → botas
- monk → pulseira

Ao escolher a classe, recebe: arma da classe +0, capacete +0, armadura +0, botas +0 e o item do EXTRAKIT +0.

## 1.2 Habilidades (HAB + TIPOS + PASSIVA)
Status: 🟡

*Painel de Habilidades do PR #61 mostra 6 classes, níveis 0–3 e botão Upar em placeholder. O changelog registra 4 slots ativos + 1 passiva; o mapa lista 3 ativas + 1 passiva. Não liga o Lobby nem o HabilidadesManager.
*Oficina, Modos e Habilidades mostram estado vazio.

**4 slots por classe** (nível 0–3 cada). Skill points = `nível_da_conta + 2 − soma_de_todos_os_níveis_de_skill`.

### Tipos de habilidade (compartilhados)
| Índice | Tipo | Energia | CD (s) | Efeito por nível (0/1/2) |
|--------|------|---------|--------|--------------------------|
| 0 | Ofensiva | 35 | 6 | Dano em área 3x / 4.5x / 6x · alcance 100 / 135 / 180 · nível 2 tem explosão elemental |
| 1 | Defensiva | 30 | 12 | Reduz 60% / 70% / 80% do dano por 3 / 4 / 5 s |
| 2 | Mobilidade | 20 | 4 | Avança 90 / 130 / 180 · nível 2 fica invulnerável 1 s |
| 3 | Passiva | 0 | 0 | (ver tabela por classe) |

`HAB_DANO = [3, 4.5, 6]` · `HAB_AREA = [100, 135, 180]`

### Nomes por classe
| Classe | Ofensiva | Defensiva | Mobilidade | Passiva |
|--------|----------|-----------|------------|---------|
| warrior | Golpe do Dragão | Muralha de Bronze | Investida | Vigor do General |
| trojan | Ciclone Duplo | Guarda Cruzada | Salto Feroz | Fúria Dupla |
| archer | Chuva de Flechas | Véu de Folhas | Recuo Ágil | Mira Serena |
| taoist | Tempestade de Selos | Escudo Arcano | Passo Etéreo | Fluxo Espiritual |
| ninja | Leque de Sombras | Cortina de Fumaça | Passo Fantasma | Lâmina Silenciosa |
| monk | Palma do Vazio | Sino Dourado | Salto da Garça | Corpo Iluminado |

### Passivas (valores nos níveis 1/2/3)
| Classe | Atributo | Nível 1 | Nível 2 | Nível 3 |
|--------|----------|---------|---------|---------|
| warrior | vida | +40 | +80 | +140 |
| trojan | ataque % | +6% | +12% | +20% |
| archer | crítico % | +6% | +12% | +20% |
| taoist | ataque % | +6% | +12% | +20% |
| ninja | velocidade | +10 | +20 | +35 |
| monk | defesa | +10 | +20 | +35 |

## 1.3 Metamorfose (4ª skill especial)
Status: 🟡

Enche com kills (barra de fúria). Ativa com 100 de fúria. Forma depende da **evolução da arma equipada da mesma classe**.

| evo da arma | Nome | Cor | Mult dano | Mult velocidade |
|-------------|------|-----|-----------|-----------------|
| 0 (sem evo) | Espírito do Tigre | #ffa53b | ×1.5 | ×1.15 |
| 1 | Dragão Celestial | #7ff3ff | ×2.0 | ×1.25 |
| 2 | Fênix Ancestral | #ffe066 | ×2.5 | ×1.35 |
| 3 | Divindade Primordial | #ff4df0 | ×3.2 | ×1.5 |

Ao ativar: cura 30% da vida máxima, dura 10 s.

## 1.4 Nível de conta
Status: 🟢

*Nível, vida, mana e XP foram para a ficha de combate do painel Herói.
*Contas mostra perfil, nível, XP, slots de save e versão; Apagar conta ainda não tem sistema e o painel informa.

```
nível = 1 + floor(√(xp / 40))
```
XP para ir do nível L para L+1 ≈ diferença de 40·L².

## 1.5 Trajes (5)
Status: 🟡

*Trajes, Loteria, Ranking e Missões abrem Trajes.tscn, Lottery.tscn, Ranking.tscn e Missions.tscn como overlay sobre o lobby.
*Ainda sem arte própria (variante da família): consumíveis, gemas de grau 3+, caixas Rara/Épica/Lendária e trajes de data/icones_itens.json.

| ID | Nome | Preço | Moeda | Condição do combo | Bônus do combo |
|----|------|-------|-------|-------------------|----------------|
| dragao | Traje do Dragão Escarlate | 150 | cristais | Warrior ou Trojan | +12% atk |
| jade | Manto de Jade Imperial | 150 | cristais | Monk ou Taoist | +120 vida |
| lua | Vestes da Sombra Lunar | 150 | cristais | Ninja ou Archer | +25 vel +10% crit |
| fenix | Armadura da Fênix Dourada | 300 | cristais | Arma equipada +9 ou mais | +15% atk +20 def |
| celeste | Traje do Vazio Celestial | 600 | cristais | ≥3 itens evoluídos equipados | +25% atk +200 vida |

---

# 2. EQUIPAMENTO

## 2.1 Slots
Status: 🟡

*Painel Herói do PR #64 desenha 15 slots visuais e as poses Auto, Parado, Andar, Atacar e Habilidade. Orbe, Tomo e Totem não entram nesse quadro.

### Principais
| Slot | Nome | Stats base |
|------|------|------------|
| capacete | Capacete | def 3, vida 6 |
| armadura | Armadura | def 5, vida 15 |
| arma | Arma principal | atk 3 |
| secundaria | Arma secundária | atk 2, def 1 |
| colar | Colar | atk 1, vida 8 |
| anel | Anel | atk 2 |
| pulseira | Pulseira | def 2, vida 5 |
| botas | Botas | vel 6, def 1 |
| acessorio | Acessório visual | {} |

### Extras (NOVOS) — aceitam evolução por estrelas
| Slot | Nome | Stats base |
|------|------|------------|
| asas | Asas | atk 3, vel 5 |
| montaria | Montaria | vel 10, vida 20 |
| reliquia | Relíquia | atk 4, def 2 |
| mascote | Mascote | atk 2, vida 15 |
| cinto | Cinto | def 3, vida 12 |
| luvas | Luvas | atk 3, def 1 |

### Exclusivos Arena Espiritual (exc=true)
| Slot | Nome | Stats base |
|------|------|------------|
| orbe | Orbe | atk 6, vida 20 |
| tomo | Tomo | atk 4, def 4 |
| totem | Totem | def 6, vida 30 |

## 2.2 Raridades
Status: 🟡

*Mochila tem tooltip com nome, raridade e atributos; Loja tem tooltip com preço, raridade e stats e pinta o ícone pela raridade; Oficina tem tooltip com nome e quantidade.

| r | Nome | Cor | MULT | PRECO | Moeda | NIVEL mín |
|---|------|-----|------|-------|-------|-----------|
| 0 | Comum | #b8bec9 | 1 | 80 | ouro | 1 |
| 1 | Refinado | #5cd67a | 1.6 | 220 | ouro | 1 |
| 2 | Único | #4da3ff | 2.3 | 500 | ouro | 3 |
| 3 | Elite | #b57bff | 3.1 | 1100 | ouro | 5 |
| 4 | Super | #ffb13b | 4 | 30 | cristais | 8 |
| 5 | Divino | #ff5d73 | 5 | 75 | cristais | 12 |
| 6 | Celestial | #7ff3ff | (evo) | — | — | — |
| 7 | Ancestral | #ffe066 | (evo) | — | — | — |
| 8 | Primordial | #ff4df0 | (evo) | — | — | — |

**Sufixos:** do Aprendiz · Polido(a) de Jade · da Lua · do Tigre · da Fênix · do Dragão Celestial

**ID:** `slot-(classe|x)-r`  
Ex.: `arma-warrior-5` = Lança do Dragão Celestial

## 2.3 Fórmula de stats do item
Status: 🟡

```js
flat = {atk:2, def:2, vida:6, vel:1}
mult_evo = [1, 1.35, 1.8, 2.5][evo]   // 0=Divino … 3=Primordial

para cada atributo k presente na base:
  s[k] = round( (base[k] + round(base[k]*0.08*plus) + flat[k]*plus) * mult_evo )

depois:
  s[k] *= (1 + PD_BONUS[pd])          // pedra encaixada
  s[k] += ref[k] * REFINOS[k].valor   // refinos
  se star>0 e k≠vel: s[k] *= (1 + 0.20*star)
```

Cada + = **+8% do base + flat fixo**.

## 2.4 Set Bonus
Status: 🟡

Conta quantos itens equipados têm `effR ≥ r` (effR = raridade + evo).  
Limiares: 3, 5 ou 8 itens. Escolhe a combinação (quantidade × raridade) de maior produto.

---

# 3. CONSUMÍVEIS E FORJA (detalhe máximo)

## 3.1 Pedras de Aprimoramento (+1 a +12)
Status: 🟡

*Oficina do PR #57 lista Pedras +1 a +12, compra pelo EconomyManager quando há shop_id e funde pelo ForgeSys. Pedras +6 a +12 ficam sem oferta.
*Painel Forja do PR #62 tem a seção Aprimorar (+) em placeholder, sem chamar ForgeSys e sem abrir pelo Lobby.
*A Forja Normal (+1 a +12) é o nome real dessa forja. Não existe tela chamada Forja Anorma. No Lobby Altar, FORJA abre hoje o Ferreiro. Na unificação o painel do #62 entra como overlay nesse botão, sem criar lobby novo.
*Mochila tem tooltip com nome, raridade e atributos; Loja tem tooltip com preço, raridade e stats e pinta o ícone pela raridade; Oficina tem tooltip com nome e quantidade.
*Oficina, Modos e Habilidades mostram estado vazio.

**Regra de ouro:** para ir de **+N → +(N+1)** gasta-se **Pedra +(N+1)**.

| De → Para | Qtd | Pedra | Ouro |
|-----------|-----|-------|------|
| +0 → +1 | **2** | +1 | 60 |
| +1 → +2 | 1 | +2 | 120 |
| +2 → +3 | 1 | +3 | 180 |
| +3 → +4 | 1 | +4 | 240 |
| +4 → +5 | 1 | +5 | 300 |
| +5 → +6 | 1 | +6 | 360 |
| +6 → +7 | 1 | +7 | 420 |
| +7 → +8 | 1 | +8 | 480 |
| +8 → +9 | 1 | +9 | 540 |
| +9 → +10 | 1 | +10 | 600 |
| +10 → +11 | 1 | +11 | 660 |
| +11 → +12 | 1 | +12 | 720 |

`PEDRA_CUSTO = [2,1,1,1,1,1,1,1,1,1,1,1]`  
Ouro = `(plus_atual+1)*60`  
**Sem chance de falha.**

### Fusão de pedras
| Qtd | De | Resulta |
|-----|----|---------|
| **10** | +1 | 1 × +2 |
| **3** | +2 | 1 × +3 |
| **3** | +3 | 1 × +4 |
| **3** | +4 | 1 × +5 |
| **3** | +5 | 1 × +6 |
| **3** | +6 | 1 × +7 |
| **3** | +7 | 1 × +8 |
| **3** | +8 | 1 × +9 |
| **3** | +9 | 1 × +10 |
| **3** | +10 | 1 × +11 |
| **3** | +11 | 1 × +12 |

`PEDRA_FUSAO = [10,3,3,3,3,3,3,3,3,3,3]`

Preços de compra (até +5): `PD_PRECO = [500, 2000, 6000, 18000, 50000]` ouro.

## 3.2 Pedra Encaixada (campo `pd` do item, 0–5)
Status: 🟡

Sistema **separado** do +. Multiplica todos os atributos.

| pd | Bônus total | Chance | Gasta |
|----|-------------|--------|-------|
| 0→1 | +5% | 90% | 1 Pedra +1 |
| 1→2 | +10% | 70% | 1 Pedra +2 |
| 2→3 | +18% | 50% | 1 Pedra +3 |
| 3→4 | +28% | 30% | 1 Pedra +4 |
| 4→5 | +40% | 15% | 1 Pedra +5 |

`PD_BONUS = [0, 0.05, 0.10, 0.18, 0.28, 0.40]`  
`PD_CHANCE = [0.9, 0.7, 0.5, 0.3, 0.15]`  
**Se falhar:** pedra perdida, item não sobe.

## 3.3 Gemas (4 tipos × 3 graus)
Status: 🟡

*Oficina do PR #57 lista as gemas e funde pelo ForgeSys. Não compra gema e não abre soquete.
*Painel Forja do PR #62 tem a seção Gemas para abrir soquete, encaixar e remover, só por sinal.
*Fragmentos Menor, Médio e Maior usam frit0, frit1 e frit2; consumíveis e gemas de grau 3+ usam ícones reais da mesma família, com tint e marca.
*A aba Oficina da Loja continua abrindo a Oficina; o Ferreiro ganhou o link Abrir Oficina na seção Gemas.
*Oficina, Mochila, Forja e Loja não têm item sem textura nem com o ícone genérico materiais.
*Ainda sem arte própria (variante da família): consumíveis, gemas de grau 3+, caixas Rara/Épica/Lendária e trajes de data/icones_itens.json.

| ID | Nome | Efeito | Normal | Refinada | Super |
|----|------|--------|--------|----------|-------|
| dragao | Gema do Dragão | atk físico % | 5 | 10 | 15 |
| fenix | Gema da Fênix | atk mágico % (Taoist) | 5 | 10 | 15 |
| tartaruga | Gema da Tartaruga | redução de dano % | 2 | 4 | 6 |
| furia | Gema da Fúria | chance de crítico % | 5 | 10 | 15 |

**Fusão:** 3 gemas iguais (mesmo tipo + grau) → 1 do grau seguinte.  
**Venda:** 80 / 260 / 800 ouro (grau 0/1/2).

### Sockets
- 1º socket: **1 Pérola do Dragão** (100% sucesso)
- 2º socket: **1 Broca Estelar** (50% chance; broca gasta mesmo se falhar)
- Máximo 2 sockets
- Remover gema devolve ela ao inventário

## 3.4 Materiais
Status: 🟡

*Oficina do PR #57 lista materiais e compra os que têm shop_id. Vender informa que não há API no EconomyManager.
*Mochila do PR #58 filtra Materiais, incluindo gemas, sobre mock local.
*Implementado catálogo único de ícones de materiais.
*Capturas da Mochila (Todos, Meu Set, Equipamentos, Consumíveis, Materiais e item selecionado) no estado atual.

| ID | Nome | Compra | Uso |
|----|------|--------|-----|
| perola | Pérola do Dragão | 900 ouro | Abre 1º socket |
| broca | Broca Estelar | 400 ouro | Tenta 2º socket (50%) |
| selo | Selo Sagrado | 500 ouro | Bênção |
| frag | Fragmento Espiritual | — | Refino, estrelas, polimento, trocas |
| essencia | Essência Celestial | — (drop raro chefes ≥3º) | Evolução de raridade |

**Trocas de Fragmento Espiritual:**
- 5 frag → 1 Pedra +1 (`FRAG_PEDRA=5`)
- 40 frag → 1 Pérola (`FRAG_PEROLA=40`)

## 3.5 Fragmentos de Item (frit)
Status: 🔴

*PR #66: Fragmento Menor, Médio e Maior usam os ícones frit0, frit1 e frit2.

| i | Nome | Unir 5→1 | 10 → Jade |
|---|------|----------|-----------|
| 0 | Fragmento Menor | → Médio | 2 Jade |
| 1 | Fragmento Médio | → Maior | 4 Jade |
| 2 | Fragmento Maior | — | 6 Jade |

`FRAG_ITEM_JADE = 2` (× (i+1))

### Grau do item (via fragmentos de item)
`GR = [1, 1.15, 1.35, 1.6]`

| Transição | Custo | Mult atributos |
|-----------|-------|----------------|
| Grau 0→1 | 10 Fragmentos Menores | ×1.15 |
| Grau 1→2 | 20 Fragmentos Médios | ×1.35 |
| Grau 2→3 | 35 Fragmentos Maiores | ×1.60 |

## 3.6 Bênção
Status: 🟡

*Painel Forja do PR #62 tem a seção Bênção com o botão Abençoar em placeholder.

`BENCAO = [0, 1, 3, 5, 7]` (% redução de dano recebido)

| Nível | Redução | Custo |
|-------|---------|-------|
| 0→1 | −1% | 1 Selo + 200 ouro |
| 1→2 | −3% | 2 Selos + 400 ouro |
| 2→3 | −5% | 3 Selos + 600 ouro |
| 3→4 | −7% | 4 Selos + 800 ouro |

Máximo nível 4. Redução total (bênção + tartaruga) limitada a 60%.

## 3.7 Polimento / Qualidade
Status: 🟡

*Painel Forja do PR #62 tem a seção Qualidade/Polimento com o botão Polir em placeholder.

`QUALIDADE_BONUS = 0.05` (+5% vida e dano por nível)  
`QUALIDADE_MAX = 5` (configurável até 99)

Custo do nível N+1:
- Jade = `5 × (N+1)`
- Fragmentos Espirituais = `20 × (N+1)`

## 3.8 Refino (Forja Espiritual)
Status: 🟡

*Painel Forja do PR #62 tem a seção Refino com escolha de atributo em placeholder.
*A Forja Espiritual das seções 3.8 a 3.11 corresponde à aba forja_espiritual do Lobby Altar. O painel do PR #62 não substitui essa aba.
*PR #66: o medalhão Tab_forja_espiritual abre o painel Forja na seção Refino, como overlay. Compose e Evolução ainda não estão nesse painel.
*PR #66, head 46cdb30: Forja Espiritual abre a roda Compose, Evolução e Refino. Compose e Evolução são estrutura visual e emitem sinais placeholder.
*A Forja Espiritual abre a roda Compose, Evolução e Refino; Compose chama ForgeSys.compose_spiritual, Evolução de raridade chama ForgeSys.evolve_rarity, e Evoluir estrela fica desabilitado por falta de sistema.

| ID | Nome | Atributo | + por nível |
|----|------|----------|-------------|
| atk | Lâmina Afiada | ataque | +3 |
| def | Couraça | defesa | +3 |
| vida | Vitalidade | vida | +15 |
| vel | Leveza | velocidade | +2 |

Máximo 20 por atributo.  
Custo do nível q+1: fragmentos = `1 + floor(q/4)` · ouro = `100*(q+1)`

## 3.9 Evolução por Estrelas (só slots NOVOS)
Status: 🔴

*A evolução por estrelas faz parte da Forja Espiritual. No Lobby Altar isso corresponde à aba forja_espiritual, não ao painel do PR #62.
*PR #66: Evoluir estrela fica desabilitado por falta de sistema.

Até 10 estrelas. Cada estrela = **+20%** atributos (exceto vel em algumas builds).  
Custo da estrela e+1: fragmentos = `3 + e*3` · ouro = `300*(e+1)`

## 3.10 Evolução de Raridade (só itens Divinos r=5)
Status: 🟡

*A evolução de raridade faz parte da Forja Espiritual. A tela atual é a aba forja_espiritual do Lobby Altar. O painel do PR #62 não cobre esta evolução.
*PR #66: Evolução de raridade chama ForgeSys.evolve_rarity.

| De → Para | Exige + | XP do item | Essência | Mult |
|-----------|---------|------------|----------|------|
| Divino → Celestial | +9 | 1.000 | 3 | ×1.35 |
| Celestial → Ancestral | +11 | 4.000 | 8 | ×1.8 |
| Ancestral → Primordial | +12 | 12.000 | 20 | ×2.5 |

`EVO = [null, {plus:9,xp:1000,ess:3,m:1.35}, {plus:11,xp:4000,ess:8,m:1.8}, {plus:12,xp:12000,ess:20,m:2.5}]`

## 3.11 Compose Espiritual (+13 a +20)
Status: 🟡

*O compose +13 a +20 é a Forja Espiritual, par da Forja Normal (+1 a +12). A aba jogável no altar é forja_espiritual. O painel do PR #62 não substitui essa aba.
*PR #66: Compose chama ForgeSys.compose_spiritual.

Depois do +12 só sobe com **Pontos Espirituais**.

| De → Para | Pontos |
|-----------|--------|
| +12 → +13 | 826.686.000 |
| +13 → +14 | 1.157.360.400 |
| +14 → +15 | 1.620.304.560 |
| +15 → +16 | 2.268.426.384 |
| +16 → +17 | 3.175.796.938 |
| +17 → +18 | 4.446.115.713 |
| +18 → +19 | 6.224.561.998 |
| +19 → +20 | 8.714.386.797 |

### Pontos ao quebrar item (QUEBRA_PONTOS)

*Mochila do PR #58 emite item_break_requested. A quebra não altera o inventário.
| + | Pontos | + | Pontos |
|---|--------|---|--------|
| 0 | 333 | 10 | 65.610.000 |
| 1 | 1.000 | 11 | 196.830.000 |
| 2 | 10.000 | 12 | 590.490.000 |
| 3 | 30.000 | 13 | 826.686.000 |
| 4 | 90.000 | 14 | 1.157.360.400 |
| 5 | 270.000 | 15 | 1.620.304.560 |
| 6 | 810.000 | 16 | 2.268.426.384 |
| 7 | 2.430.000 | 17 | 3.175.796.938 |
| 8 | 7.290.000 | 18 | 4.446.115.713 |
| 9 | 21.870.000 | 19 | 6.224.561.998 |

Alternativa: quebrar → **3 Fragmentos de Item** do nível da raridade.

---

# 4. COMBATE EM RUN (UPS e COMBOS)

## 4.1 Melhorias de partida (UPS)
Status: 🔴

| ID | Nome | Ícone | Efeito | Nível máx | Função |
|----|------|-------|--------|-----------|--------|
| dano | Força do Dragão | 🐉 | +6 dano | 8 | g.dmg+=6 |
| cadencia | Mãos Ligeiras | ⚡ | ataca mais rápido | 6 | g.rate*=0.85 |
| multi | Golpe Múltiplo | 🔱 | +1 disparo | 4 | g.shots++ |
| perfura | Perfuração | 🗡️ | atravessa +1 | 4 | g.pierce++ |
| critico | Olho do Falcão | 🎯 | +15% crit | 5 | g.crit+=0.15 |
| roubo | Presa do Tigre | 🩸 | rouba vida | 5 | g.steal+=1.5 |
| explode | Selo de Fogo | 🔥 | inimigos explodem | 4 | g.boom+=14 |
| orbita | Lâminas Espirituais | 🌀 | +1 lâmina orbital | 5 | g.orb++ |
| gelo | Sopro de Gelo | ❄️ | deixa lento | 3 | g.ice+=0.2 |
| vel | Passo do Vento | 🍃 | +18 velocidade | 5 | g.v+=18 |
| vida | Corpo de Jade | 💚 | +25 vida + cura total | 8 | max+=25, hp=max |
| defesa | Pele de Ferro | 🛡️ | +8 defesa | 6 | g.def+=8 |
| ima | Ímã Espiritual | 🧲 | coleta mais longe | 3 | g.magnet+=45 |
| regen | Meditação | 🧘 | regenera vida | 4 | g.regen+=1.2 |

## 4.2 Combos (ativam sozinhos)
Status: 🔴

| Nome | Requer | Efeito |
|------|--------|--------|
| Tempestade de Aço | multi + perfura | +2 disparos |
| Fúria do Dragão | dano + critico | crítico causa 3× |
| Dança das Lâminas | orbita + vel | +2 lâminas |
| Inferno Congelado | gelo + explode | boom+=30, boomR=90 |
| Imortal do Tigre | roubo + vida | steal ×2 |

---

# 5. MODOS DE JOGO (fórmulas)

*Painel de Modos do PR #59 lista Campanha, Sobrevivência, Arena, Torre do Abismo, Titã Imortal, Ascensão e Mundo Aberto, com alpha 0.70. Cada botão emite mode_selected e mostra Em breve. Não liga JOGAR. O Lobby continua abrindo o painel antigo em ui/modos/.
*Oficina, Modos e Habilidades mostram estado vazio.

## 5.1 Configs globais de combate
Status: 🟡

```
CHEFE_A_CADA_FASES = 5
CHEFE_VIDA_MULT = 30          (sobrevivência/ascensão)
BONUS_FRAQUEZA = 1.75         (classe fraqueza vs chefe)
IMUNIDADE_CRITICO_BASE = 0.3
IMUNIDADE_CRITICO_POR_NIVEL = 0.01
IMUNIDADE_CRITICO_MAX = 0.8
ENERGIA_BASE = 10             (custo de uma luta)
CUSTO_ARENA = 10
VITORIA_NAO_GASTA_ENERGIA = true  (fora da arena)
PULO_CONSUMO = 0.5            (pulo gasta metade)
```

## 5.2 Bosses clássicos (6)
Status: 🟡

| # | Nome | hp | cor | r | v | tiros | ouro | cristais | dano | especial |
|---|------|----|-----|---|---|-------|------|----------|------|----------|
| 0 | Ogro de Pedra | 900 | #8a8f9c | 34 | 45 | 8 | 200 | 5 | 10 | — |
| 1 | Serpente de Jade | 2000 | #2f9e6b | 38 | 60 | 12 | 450 | 12 | 13 | — |
| 2 | Imperador Demônio | 4200 | #a32642 | 46 | 55 | 18 | 1000 | 30 | 17 | — |
| 3 | Rainha Aranha | 1500 | #6b2fa0 | 36 | 50 | 6 | 320 | 8 | 9 | invoca |
| 4 | Lorde do Gelo | 2800 | #5cc8f0 | 40 | 42 | 4 | 650 | 18 | 11 | espiral |
| 5 | Fênix Negra | 3400 | #ff6a3d | 38 | 48 | 10 | 800 | 22 | 13 | investida |

**Fraqueza de classe por chefe:** `FRAQUEZA = [trojan, archer, taoist, ninja, warrior, monk]` (ciclo)

Vida real do chefe clássico: `(hp + CHEFE_VIDA_BASE) * CHEFE_VIDA_MULT` (com CHEFE_VIDA_BASE=6000 em alguns contextos de torre).

## 5.3 Torre do Abismo (300 andares)
Status: 🟡

*Cartão Torre do Abismo no painel novo do PR #59, placeholder Em breve.

```
TORRE_ANDARES = 300
TORRE_VIDA_BASE = 8000
TORRE_VIDA_MULT = 3.5
TORRE_VIDA_CRESC = 1.072
TORRE_VIDA_CRESC_APOS_100 = 1.02
PODER_ANDAR_BASE = 250
PODER_ANDAR_POR_NIVEL = 100
PODER_MINIMO_PULO = 0.5
```

HP do chefe do andar n:
```
hp = round(
  TORRE_VIDA_BASE
  + 900 * TORRE_VIDA_MULT
    * pow(TORRE_VIDA_CRESC, min(n,100)-1)
    * pow(TORRE_VIDA_CRESC_APOS_100, max(0,n-100))
    * (n%10 ? 1 : 1.6)
)
```
Dano: `round(8 + min(n,100)*0.6 + max(0,n-100)*0.15)`  
Tiros: `min(20, 6 + floor(n/8))`

**Patentes (a cada 10 andares):**  
Recruta · Guarda · Cavaleiro · Capitão · General · Campeão · Mestre · Grão-Mestre · Lenda · Imortal · Soberano do Refúgio

## 5.4 Campanha / Acampamento (300 fases)
Status: 🟡

*Cartões Campanha e Sobrevivência no painel novo do PR #59, placeholder Em breve.
*Criado o medalhão AR Acampamento no lado direito do Lobby Altar. Ele abre os modos.
*Não há tela de Acampamento; o medalhão abre Modos (modo de ondas, §5.4).
*O medalhão Acampamento saiu porque abria o mesmo painel de Modos que Jogar. Jogar continua abrindo os modos.

```
CAMPANHA_FASES = 300
CAMPANHA_VIDA_CRESC = 1.022
CAMPANHA_OURO = 40
```

**Acampamento (base.js):**
- ondasBase=5, ondasPorNivel=1
- mobsPorOndaBase=20, mobsPorOndaExtra=2
- intervaloOndaSeg=4, spawnDelaySeg=0.5, maxSimultaneos=15
- vidaMult=1.15, danoMult=1.1, ouroMult=1.2, xpMult=1.2
- chefeACadaOndas=3, chefeVidaMult=4, recompensaBase=120

Ondas custom exemplo (nível 1):
| Onda | qtdMobs | multVida | multDano | chefe |
|------|---------|----------|----------|-------|
| 1 | 20 | 1 | 1 | sim |
| 2 | 22 | 1.15 | 1.1 | sim |
| 3 | 24 | 1.3225 | 1.21 | BOSS_001 |
| 4 | 26 | 1.520875 | 1.331 | sim |
| 5 | 28 | 1.749006 | 1.4641 | sim |

## 5.5 Ascensão
Status: 🔴

*Cartão Ascensão no painel novo do PR #59, placeholder Em breve.

```
ASC_CAVERNAS = 10
ASC_TEMPO_SEG = 360
ASC_ESPERA = 10 · ASC_MAX_ESPERA = 35
ASC_ESCUDO = 10 · ASC_ESCUDO_REDUCAO_PCT = 80
ASC_MOBS_POR_HORDA = 6 · ASC_MOB_VIDA_MULT = 3
ASC_MAX_MOBS = 36
ASC_DIST_APARECE = 800 · ASC_DIST_SOME = 1200
ASC_ACAMPAMENTO_VOLTA_SEG = 30
ASC_OURO_BASE = 1000 · ASC_OURO_POR_NIVEL = 200
ASC_CRISTAIS_BASE = 20 · ASC_CRISTAIS_POR_NIVEL = 1
ASC_XP_BASE = 200 · ASC_XP_POR_NIVEL = 20
```

## 5.6 Arena
Status: 🔴

*Cartão Arena no painel novo do PR #59, placeholder Em breve.

```
ARENA_RIVAIS = 4
ARENA_DANO_POR_NIVEL_PCT = 1
ARENA_NIVEL_MAX = 999
ARENA_VIDA_POR_NIVEL = 0.04
ARENA_OURO_POR_NIVEL = 20
ARENA_LIMITE_PASSE = [5, 10, 15, 20]   // sem / básico / prata / máximo
PB_ARENA = 5
```
Prêmio clássico: 350 ouro + 8 cristais.  
Arena Espiritual: rivais 3× mais fortes, dropa Orbe/Tomo/Totem.

## 5.7 Super Chefe / Titã
Status: 🔴

*Cartão Titã Imortal no painel novo do PR #59, placeholder Em breve. O id do painel é titan; data/modes.json usa tita.

```
SUPER_TENTATIVAS = 5
SUPER_SEGUNDOS = 120
SUPER_OURO_POR_DANO = 0.3
SUPER_PB_A_CADA_DANO = 300
```
Titã Imortal: não perde vida/não morre; dano acumulado = prêmio. Meteoro e Ira dos Céus usam ataque do herói (não % da vida dele).

## 5.8 Pulo de batalha
Status: 🟡

`PULAR_PERCENTUAL_PASSE = [0.5, 0.6, 0.75, 1.0]`  
(sem passe / básico / prata / máximo)

---

# 6. LOTERIA
Status: 🟡

*Loja do PR #60 tem a aba Loteria com as 4 caixas e o botão Sortear em placeholder. Não chama LoteriaManager e não liga o Lobby.
*Trajes, Loteria, Ranking e Missões abrem Trajes.tscn, Lottery.tscn, Ranking.tscn e Missions.tscn como overlay sobre o lobby.
*PR #66: o medalhão Loteria cobre o antigo atalho PRÊMIOS da barra superior.

4 caixas:

| Caixa | Preço (cristais) | Faixa de raridade |
|-------|------------------|-------------------|
| Comum | 50 | a…b (baixo) |
| Rara | 120 | |
| Épica | 250 | |
| Lendária | 500 | topo |

`LOTERIA_CHANCE_TOPO_PCT = 10` (chance de puxar a raridade do topo da faixa)  
`LOTERIA_PREMIO_MAXIMO_PCT = 1` (jackpot: preco×20 cristais + preco×500 ouro)

### Distribuição de + do item sorteado

**Comum:**
| + | % |
|---|---|
| +1 | 51 |
| +2 | 30.6 |
| +3 | 18.4 |

**Rara:**
| + | % |
|---|---|
| +3 | 57.1 |
| +4 | 28.6 |
| +5 | 14.3 |

**Épica:**
| + | % |
|---|---|
| +5 | 61.6 |
| +6 | 24.6 |
| +7 | 9.9 |
| +8 | 3.9 |

**Lendária:**
| + | % |
|---|---|
| +8 | 65.3 |
| +9 | 22.9 |
| +10 | 8 |
| +11 | 2.8 |
| +12 | 1 |

Se não houver item na faixa:  
`LOTERIA_SEM_ITEM_PEDRAS = [3,2,2,2]` · `LOTERIA_SEM_ITEM_MATERIAIS = [1,2,4,8]`  
(materiais: broca / selo / selo / perola)

Itens da loteria vão para `save.lot` (estoque separado da bag do personagem).

---

# 7. MISSÕES E CRÔNICAS

## 7.1 Missões diárias (MIS)
Status: 🟡

*PR #66: o medalhão Missões cobre o antigo atalho JORNADA da barra superior.
*Trajes, Loteria, Ranking e Missões abrem Trajes.tscn, Lottery.tscn, Ranking.tscn e Missions.tscn como overlay sobre o lobby.
*Diário abre Daily.tscn sobre o lobby, sem trocar de cena.

| ID | Texto | Meta | Prêmio |
|----|-------|------|--------|
| kills | Derrotar 100 inimigos | 100 | 150 ouro |
| fase | Chegar à fase 3 | 3 | 100 ouro |
| terr | Conquistar 3 territórios | 3 | 120 ouro |
| ads | Assistir 1 anúncio simulado | 1 | 60 ouro |
| boss | Vencer 1 chefe | 1 | 10 cristais |
| arena | Vencer a arena | 1 | 10 cristais |

**Extras (permanentes):**
| ID | Meta | Prêmio |
|----|------|--------|
| kills500 | 500 kills | 500 ouro |
| boss3 | 3 chefes | 30 cristais |
| terr10 | 10 territórios | 400 ouro |
| fase8 | fase 8 | 15 cristais |
| vende | vender 3 itens/gemas | 200 ouro |

## 7.2 Missões por nível (Escudos / ESC)
Status: 🟡

| ID | Nome | Base | Meta no nível n | Prêmio |
|----|------|------|-----------------|--------|
| kills | Caçador | 100 | base×n×(n+1)/2 | ESC_OURO×n ouro + ESC_CRISTAIS×n cristais |
| boss | Matador de Chefes | 2 | idem | idem |
| arena | Campeão da Arena | 1 | idem | idem |
| terr | Conquistador | 5 | idem | idem |
| forja | Mestre da Forja | 3 | idem | idem |
| vende | Mercador | 3 | idem | idem |

`ESC_OURO=150` · `ESC_CRISTAIS=5`

## 7.3 Crônicas (capítulo único, sequencial)

*Moedas, Crônicas e Contas abrem o painel de informação do altar com o mesmo fechamento.
*Crônicas lista o capítulo sequencial com progresso, estado e prêmio.
Status: 🟡

| # | Título | Nível req | Tipo | Meta | Prêmio |
|---|--------|-----------|------|------|--------|
| 1 | O Chamado das Cidades Gêmeas | 1 | kills | 50 | 4 pedra, 1 pérola |
| 2 | A Primeira Forja | 1 | forja | 1 | 5 pedra, 1 gema dragão-0 |
| 3 | O Ogro das Montanhas | 2 | boss | 1 | 1 pérola, 2 selos |
| 4 | O Torneio do Pátio | 3 | arena | 1 | 1 gema fúria-0, 8 pedra |
| 5 | A Praga dos Campos | 4 | kills | 600 | 2 brocas, 1 gema fênix-0 |
| 6 | Os Selos Rompidos | 6 | boss | 4 | 1 gema tartaruga-1, 3 selos |
| 7 | O Caminho do Mestre | 8 | forja | 15 | 4 pérolas, 1 gema dragão-1 |
| 8 | O Portal do Submundo | 10 | boss | 10 | 1 gema dragão-2, 5 selos, 50 cristais |
| 9 | Lenda do Último Refúgio | 14 | kills | 5000 | 2 gema tartaruga-2, 40 pedra, 100 cristais |

## 7.4 Marcos (PB)
Status: 🟡

| Nome | Metas | Prêmio por marco |
|------|-------|------------------|
| Vitórias | 1,5,10,25,50,100,200,350,500,750,1000 | 10×(i+1) PB |
| Níveis da árvore | 1,5,10,20,35,50,70,90 | idem |
| Qualidade de itens | 1,3,5,10,15,25 | idem |
| Nível do herói | 5,10,15,20,30,40,50 | idem |

---

# 8. PODER DE BATALHA E ÁRVORE

## 8.1 Fórmula de Poder (poderHeroi)
Status: 🟡

```
pesos:
  PB_PESO_MAIS = 65        // média de (plus/20)^1.5 nos slots
  PB_PESO_QUALIDADE = 10   // média de raridade efetiva normalizada
  PB_PESO_GRAU_GEMA = 7    // média de grau/pd/sockets/bless/ref/polimento/star/evo
  PB_PESO_NIVEL = 6        // nível conta normalizado até PB_NIVEL_MAX=100
  PB_PESO_ARVORE = 4       // soma níveis árvore / PB_ARVORE_MAX=90
  PB_PESO_BONUS = 8        // bônus de atributos vs PB_BONUS_REFERENCIA=2000

poder = round( 1 + 49_999_999 * soma(peso_i * valor_i) / soma(pesos) )
```
Teto configurável (v99: 50.000.000).

PB ganho:
- Vitória normal: `PB_VITORIA = 2`
- Arena: `PB_ARENA = 5`
- Chefe: curva entre `PB_CHEFE_MIN=100` e `PB_CHEFE_MAX=2000` conforme poder

Caixa de Batalha: 10 PB por 20 cristais, limite 3/dia.

## 8.2 Árvore da Linhagem (NOS)
Status: 🟡

| ID | Nome | Pai | Nível máx | Ganho/nível | Atributo |
|----|------|-----|-----------|-------------|----------|
| raiz | 🌳 Sobrevivente | — | 10 | +2% | hp |
| forca | ⚔️ Força | raiz | 10 | +3% | dmg |
| vigor | 🛡️ Vigor | raiz | 10 | +4% | hp |
| agil | 💨 Agilidade | raiz | 10 | +2% | v |
| olho | 🎯 Precisão | forca | 10 | +1% | crit |
| furia | 🔥 Fúria | forca | 10 | +5% | critx |
| cura | 💚 Cura | vigor | 5 | +0.4 | regen |
| pele | 🪨 Fortaleza | vigor | 10 | +3% | hp |
| passo | 👣 Passo leve | agil | 5 | +2% | v |
| mira | 🏹 Golpe certo | agil | 10 | +2% | dmg |

Custo para subir o nível L→L+1 de um nó: `PB_CUSTO_BASE * (L+1)` (PB_CUSTO_BASE=5 no config principal; pode ser 0 no balanço).  
Precisa ter o nó pai em nível ≥1.

---

# 9. PASSE DE BATALHA
Status: 🔴

| Nível | Nome | Preço | Limite arena/dia | % pulo | PB diário | Recuperação calendário |
|-------|------|-------|------------------|--------|-----------|------------------------|
| 0 | Gratuito | 0 | 5 | 50% | 0 | 2 |
| 1 | Básico | 100 jade | 10 | 60% | 5 | 4 |
| 2 | Pago / Prata | 500 | 15 | 75% | 8 | 7 |
| 3 | Super / Máximo | 1200 | 20 | 100% | 10 | 12 |

`PASSE_BASICO_JADE = 100`  
Calendário: `CAL_OURO_POR_DIA=200` · `CAL_CRISTAIS_A_CADA_5=10`

---

# 10. DROPS EM BATALHA
Status: 🔴

```
DROP_ATIVO = true
DROP_PEDRA_CHANCE = 0.01
DROP_PEDRA_MAX = 12
DROP_PEDRA_RARIDADE = 0.4
DROP_FRAG_CHANCE = 0.05
DROP_MATERIAL_CHANCE = 0.008
DROP_OURO_INICIAL = 1
DROP_OURO_FINAL = 20
```

Fragmentos espirituais ao fim: `floor(kills/25) + (vitória ? boss? 5+boss : 8 : 0)`

---

# 11. ECONOMIA RESUMIDA
Status: 🟡

*Anel de Ferro, Colar de Prata, Botas de Couro, Lâmina do Crepúsculo e Couraça de Aço usam arte de slot; o pacote de cristais usa o ícone de cristais.
*Moedas, Crônicas e Contas abrem o painel de informação do altar com o mesmo fechamento.
*Moedas lê o saldo no EconomyManager e mostra, por moeda, de onde vem e onde é gasta; sem histórico no save, mostra a área de movimentos vazia.
*Mochila tem tooltip com nome, raridade e atributos; Loja tem tooltip com preço, raridade e stats e pinta o ícone pela raridade; Oficina tem tooltip com nome e quantidade.

*Oficina do PR #57 compra pelo EconomyManager quando o item tem shop_id.
*Loja do PR #60 mostra saldos placeholder e emite compra, venda, pacote e conversão. Não chama EconomyManager.

| Recurso | Ganha | Gasta |
|---------|-------|-------|
| Ouro | batalhas, venda, missões, calendário | aprimorar, bênção, refino, loja, trajes |
| Cristais | chefes, arena, missões, pacotes, loteria jackpot | itens raros, trajes, caixas, loteria |
| Jade | fragmentos, passe | polimento |
| PB | vitórias, arena, chefes, caixas, marcos | árvore |
| Pontos Espirituais | quebrar itens | Compose +13–20 |
| Energia | tempo / passe | entrar em modos (vitória devolve fora da arena) |
| Frag Espiritual | fim de luta, drops | refino, estrelas, polimento, trocas |
| Essência | chefes ≥3º raro | evolução de raridade |

Start: 300 ouro, 20 cristais.

---

# 12. LOBBY / NAVEGAÇÃO
Status: 🟡

*PR #57, head 9b5370d: correção publicada. O Lobby continua sendo o altar existente, sem lobby novo. LOJA volta a abrir a Loja original. HERÓI abre o painel de personagem em overlay. A Oficina abre pelos botões AbrirOficina e OficinaBtn.
*Implementado abertura dos painéis Oficina e Herói como overlay sobre o Lobby Altar existente, com 30% de transparência.
*Regra permanente da unificação: nunca criar ou substituir o lobby. Forja, Oficina, Herói, Mochila, Modos, Loja e Habilidades ligam-se aos botões existentes do Lobby Altar como overlay.
*PR #57: a validação da correção deu 52 pass e 0 fail. Fundo da Oficina em alpha 0.70.
*PR #65 guarda capturas do altar e dos overlays em docs/referencias/capturas_estado_atual/. Essas imagens ainda não estão na branch de status.
*Painel Herói do PR #64 usa alpha 0.70, reutiliza PainelTema e painel_overlay.tres, e ainda não está ligado ao botão HERÓI. O botão continua abrindo o painel do #57. A referência usada é p4_heroi_personagem.png.
*Mochila do PR #58 cria grade, filtros e ações Equipar, Desequipar e Quebrar em placeholder, alpha 0.70. ITENS continua abrindo Bag.tscn.
*Loja do PR #60 cria as abas Mercado, Oficina, Loteria e Moedas, alpha 0.70. A aba Oficina só emite open_workshop_requested. Não liga o Lobby.
*Painéis dos PRs #58, #59, #60, #61, #62 e #64 não ligam o Lobby. Essa linha descreve as branches isoladas. No PR #66 esses painéis já abrem pelos medalhões.
*Implementado ícones nos medalhões laterais do Lobby Altar e abertura dos painéis como overlay com 30% de transparência.
*PR #66 integra os painéis dos PRs #57, #58, #59, #60, #61, #62 e #64 sobre o Lobby Altar original. Tab_jogar abre Modos, Tab_heroi abre Herói, Tab_loja abre Loja, Tab_mochila abre a Bag, Tab_habilidades abre Habilidades, Tab_ferreiro abre Aprimorar e Tab_forja_espiritual abre Refino.
*Pendências do PR #66: Compose e Evolução na Forja Espiritual, ícones de fragmentos, consumíveis e gemas de grau 3 ou mais em fallback, e rótulo Habilidades cortado pela barra inferior.
*Removida a barra superior de navegação do Lobby Altar (JOGAR, HERÓI, ITENS, LOJA, FORJA, JORNADA, PRÊMIOS e o submenu Modos); navegação só pelos medalhões AR.
*Removida a barra inferior do lobby (retrato, nível, vida/mana/XP, Lutar/Forjar/Acampamento, slots 1–4); o bottom_hud.gd foi apagado.
*Medalhão Set adaptado para abrir Meu Set; Missões cobre Jornada e Loteria cobre Prêmios.
*Criado o medalhão AR Acampamento (lado direito); cada lado com 8 medalhões.
*Medalhões cerca de 20% maiores e interativos (hover, foco, pulso no clique, flutuação) via scripts/ui/MedalhaAR.gd.
*PR #66, head 46cdb30: o rótulo Habilidades cabe na tela depois da remoção da barra inferior. Consumíveis e gemas de grau 3 ou mais usam variante da família, sem arte própria.
*A faixa duplicada do santuário saiu e o topo do Lobby Altar mostra só Último Refúgio.
*O chip Fase 1 saiu do HUD; a escolha de fase fica em Jogar.
*O chip Diário saiu do HUD e virou o medalhão AR Diário.
*Os rótulos dos medalhões usam fonte 16 e contorno 3 em MedalhaAR; o UiScale deixou de aumentar alguns rótulos.
*Não há tela de Acampamento; o medalhão abre Modos (modo de ondas, §5.4).
*A Forja Espiritual abre a roda Compose, Evolução e Refino; Compose chama ForgeSys.compose_spiritual, Evolução de raridade chama ForgeSys.evolve_rarity, e Evoluir estrela fica desabilitado por falta de sistema.
*Fragmentos Menor, Médio e Maior usam frit0, frit1 e frit2; consumíveis e gemas de grau 3+ usam ícones reais da mesma família, com tint e marca.
*Herói, Meu Set e Forja seguem as referências p4–p7 com alpha 0.70.
*O PR #65 de capturas entrou no branch do #66. O #65 não precisa mais de merge separado.
*PR #66, head 5953ffb: o lado direito passou a ter 9 medalhões, porque Diário entrou nessa coluna. O lado esquerdo continua com 8.
*Medalhões 8/8: a esquerda tem Jogar, Herói, Habilidades, Trajes, Set, Mochila, Ferreiro e Forja Espiritual; a direita tem Loja, Moedas, Loteria, Diário, Missões, Crônicas, Ranking e Contas.
*O medalhão Acampamento saiu porque abria o mesmo painel de Modos que Jogar.
*Os medalhões cabem em 1024x576, 1280x720 e 1920x1080.
*Ícones únicos: Mochila usa r/gemas, Missões o pergaminho r/selo e Diário a lanterna r/bencao; a auditoria não achou repetição.
*Todos os overlays derivam de PainelTema/painel_overlay.tres com alpha 0.70; os temas de Mochila, Forja, Loja, Modos e Habilidades derivam do tema base.
*Um overlay por vez, foco no fechar, ESC e clique fora fecham.
*Removidos scenes/ui/Heroi.tscn e scripts/ui/HeroiPanel.gd, sem referência (substituídos pelo HeroPanel do #64).
*CHANGELOG_UI.md registra o #66.
*Trajes, Loteria, Ranking e Missões abrem Trajes.tscn, Lottery.tscn, Ranking.tscn e Missions.tscn como overlay sobre o lobby.
*Diário abre Daily.tscn sobre o lobby, sem trocar de cena.
*Moedas, Crônicas e Contas abrem o painel de informação do altar com o mesmo fechamento.
*Esses painéis usam PainelTema, alpha 0.70, Fechar, ESC, clique fora, foco ao abrir e um overlay por vez.
*A aba Oficina da Loja continua abrindo a Oficina; o Ferreiro ganhou o link Abrir Oficina na seção Gemas.
*Anel de Ferro, Colar de Prata, Botas de Couro, Lâmina do Crepúsculo e Couraça de Aço usam arte de slot; o pacote de cristais usa o ícone de cristais.
*Oficina, Mochila, Forja e Loja não têm item sem textura nem com o ícone genérico materiais.
*Ainda sem arte própria (variante da família): consumíveis, gemas de grau 3+, caixas Rara/Épica/Lendária e trajes de data/icones_itens.json.
*O validador do lobby abre e fecha os 16 medalhões em sequência (438 checks).
*Moedas lê o saldo no EconomyManager e mostra, por moeda, de onde vem e onde é gasta; sem histórico no save, mostra a área de movimentos vazia.
*Crônicas lista o capítulo sequencial com progresso, estado e prêmio.
*Contas mostra perfil, nível, XP, slots de save e versão; Apagar conta ainda não tem sistema e o painel informa.
*Setas e D-pad percorrem os medalhões e os itens do painel aberto; confirmar abre e voltar fecha.
*Mochila tem tooltip com nome, raridade e atributos; Loja tem tooltip com preço, raridade e stats e pinta o ícone pela raridade; Oficina tem tooltip com nome e quantidade.
*Oficina, Modos e Habilidades mostram estado vazio.
*Capturas da Mochila (Todos, Meu Set, Equipamentos, Consumíveis, Materiais e item selecionado) no estado atual.
*O validador do lobby passou a 452 checks, com Moedas, Crônicas, Contas, setas e o tooltip da Mochila.

**Dock principal:** Início · Torre · Set · Ferreiro · Mais  
**Abas no Mais:** Herói · Loja · Loteria · Mochila · Moedas · Habilidades · Trajes · Forja Espiritual · Crônicas · Missões · Ranking · Contas · Dev

**Ferreiro (roda):** Aprimorar · Gemas · Bênção · Qualidade · Reforço  
**Forja Espiritual (roda):** Compose · Evolução · Refino  
**Oficina:** Pedras · Gemas · Materiais · Desmontar (via Mochila)

---

# 13. CHECKLIST DE PORTAÇÃO 1:1

### Forja / consumíveis
- [ ] Pedra +N só sobe +(N−1)→+N; +0→+1 gasta **2** Pedra +1
Status: 🟢
- [ ] Fusão 10×+1=1×+2; depois 3× sempre
Status: 🟢
- [ ] Pedra Encaixada pd 0–5 com chance de falha
Status: 🟢
- [ ] 3 gemas iguais → 1 grau superior
Status: 🟢
- [ ] 1º socket Pérola 100% · 2º Broca 50%
Status: 🟢
- [ ] Bênção 0–4 com selos crescentes
Status: 🟢
- [ ] Polimento +5% vida/dano por nível (Jade+Frag)
Status: 🟡
- [ ] Grau via Fragmentos Menor/Médio/Maior
Status: 🔴
- [ ] Refino 4 attrs até 20
Status: 🟡
- [ ] Estrelas +20% (slots NOVOS)
Status: 🔴
- [ ] Evolução Divino→Celestial→Ancestral→Primordial
Status: 🟢
- [ ] Compose +13–20 com tabela de pontos
Status: 🟢
- [ ] Quebra → pontos ou 3 fragmentos
Status: 🔴

### Classes / combate
- [ ] 6 classes com todos os multiplicadores e alcance
Status: 🟡
- [ ] 4 skills + passiva com valores exatos
Status: 🟡
- [ ] 4 formas de metamorfose
Status: 🟢
- [ ] 14 UPS + 5 combos
Status: 🔴
- [ ] Fraqueza de classe vs chefes (×1.75)
Status: 🟡

### Progressão
- [ ] Torre 300 com fórmula de HP
Status: 🟡
- [ ] Campanha 300 + acampamento com mults
Status: 🟡
- [ ] Ascensão com todos os ASC_*
Status: 🔴
- [ ] Arena limites por passe
Status: 🟡
- [ ] Loteria 4 caixas + tabelas de +
Status: 🟢
- [ ] Missões diárias + ESC + 9 Crônicas + Marcos
Status: 🟡
- [ ] Árvore 10 nós com custos e ganhos
Status: 🟢
- [ ] Fórmula de Poder completa
Status: 🟢
- [ ] Passe 4 níveis
Status: 🔴
- [ ] Drops e energia
Status: 🔴

---

*Documento gerado por engenharia reversa completa do pacote Ultimo-Refugio-v99.zip.*  
*Todos os números, arrays e fórmulas são literais do código.*

---

# 14. HISTÓRICO COMPLETO DE VERSÕES (do ZIP)

O pacote **não tem só duas versões**. Os changelogs presentes no ZIP são estes (ordem cronológica aproximada):

| Versão | Foco principal |
|--------|----------------|
| v41 | Modernização visual, terreno, efeitos, UI |
| v43 | Visual MMORPG: 6 classes pintadas, monstros, 7 cenários, HUD |
| v45 | Novo lobby (padrão telas de referência), forja no balcão |
| v46 | Seletor de classe, compra por quantidade, ficha de combate |
| v47 | Dev DB, pular batalha, mapas aleatórios, Elo, Liga 1–99, árvore |
| v48 | Tema visual Dark Fantasy / Forja Ancestral no lobby |
| v49 | Batalha em 3D (Three.js), câmeras, equipamentos no modelo |
| v50 | Sombras, rotação de câmera |
| v51 | Correr (Shift), portais/pagodes/lanternas |
| v52 | Visual sombrio (névoa, vinheta, paleta) |
| v53 | Campanha com ondas (não termina na hora), balanço |
| v80 | Ferreiro/Forja em roda, Oficina unificada, ícones por item |
| v81 | Modo Dev na luta (dano, imortal, pular fase, CSV) |
| v82 | Segurar botão → painel de quantidade |
| v83 | Oficina na Loja, Bag, lista única de prêmios, hordas |
| v84 | PULO_LIVRE em todos os modos, editor de chefes |
| v85 | Pulo liga/desliga por modo, editor de missões |
| v86 | Torre do Abismo, painel de valores, modelos 3D tardios |
| v87 | Painel novo, valores em base.js, chefe 30× |
| v91 | Dev Mode na barra de moedas, “?” na Oficina, 180 ícones |
| v98 | Titã Imortal, PB máx 50M, alcances de classe, círculo de alcance |
| v99 | Contas locais, Ranking de Poder, apagar conta |

---

## Detalhe por versão (texto dos changelogs)

### v41 — Modernização
- Imagem mais nítida (até 2×)
- Novo terreno (caminhos, grama, flores, ruínas, água, rochas) com mesmas colisões
- Árvores, pedras, tendas e baús; transparentes sobre o herói
- Painel de XP dos itens em linha
- Anel sob o herói, clarão ao levar dano, efeito no Golpe do Dragão
- Botões/cartões com bordas douradas
- Botão 🎫 saiu de cima de “Jogar”
- Cache: `refugio-v41` no sw.js

### v43 — Visual de MMORPG
- 6 classes com arte pintada + animações (parado, andar, atacar, habilidade, dano, morte)
- Monstros (lobo, criatura blindada, jiangshi) e chefes com visual próprio
- 7 cenários: floresta, vilarejo, ruínas, templo, montanhas, campo de batalha, região do chefe
- Efeitos por classe (ofensiva, escudo, projéteis, investida, metamorfose)
- Inventário/loja com personagem no centro, casas de equipamento, grade, detalhes
- Ferreiro com estágios de evolução; habilidades com ícones
- HUD: retrato, vida, energia, XP, minimapa redondo, habilidades com ícones
- **Dano, preços, balanceamento e save NÃO mudaram**
- Arquivos novos: `assets.js`, `arte.js`, `ui.js`

### v45 — Novo lobby
- Topo: logotipo, abas, moedas, nível; 3 painéis (itens, cena, detalhes); barra do herói
- Todas as telas do lobby no mesmo padrão (incluindo criação de herói)
- Ferreiro com balcão ao centro, estágios da arma, materiais, “Melhorar Equipamento”
- Forja Espiritual em constelação de síntese; habilidades em constelação
- Ícones recortados das imagens de referência
- Correções: cartas de poder ilegíveis; botão Prêmios reabria Jornada
- Arquivos novos: `assets2.js`, `shell.js`

### v46 — Classe e quantidade
- Seletor das 6 classes no topo da aba Herói + mudar nome
- Ao voltar para classe já usada, arma dela reequipada sozinha
- Compra por quantidade sem teto de 100; “Máximo”; atalhos 1/10/100/1000; campo livre; “Parar”
- Aba Herói: animação automática + botões; ficha de combate (PB, HP, def, atk, crit, vel, DPS, bônus)
- HP/atributos do lobby = valores reais de luta
- Moedas > 100 mil abreviadas
- Arquivo novo: `heroi.js`

### v47 — Sistemas grandes
- Menu Config (som, escala UI, auto-pular, Dev DB, exportar/resetar save)
- **Dev DB**: totalMobs, mobsPorVez, vida/dano inimigo, XP, teto PB 1.000.000, nível máx 299, fragmentos, Elo, pesos loteria, alcance/AoE por classe
- Pular Batalha em TODOS os modos + mapa aleatório
- Fragmentos por pontos: `1000 × 3^(N-1)` por nível de compose
- Elo de Conjunto: upar tudo junto dá bônus; um item muito acima dos outros sofre nerf
- Loteria com pesos balanceados
- Qualidade por Ligas Metálicas Nv. 1–99 (10 ligas: Sobrevivente/Ferro → Liga Suprema)
- Árvore de Linhagem expandida (×3 por nível, bloqueio por %)
- Tooltip global (PB, atributos, Liga, Compose, Elo)
- Arquivo novo: `v47_sistemas.js`

### v48 — Tema visual lobby
- Dark Fantasy / Forja Ancestral em todo o lobby
- Paleta azul-ardósia + âmbar de forja; bordas ouro envelhecido; tipografia Cinzel/Georgia
- Nav metálica; cards, wallet, botões, select, tabelas, canvas e overlay estilizados
- **Lógica do jogo intacta**

### v49 — Batalha 3D
- Batalha em 3D low poly (Three.js): 6 classes, monstros, 6 chefes, 7 cenários, efeitos
- Câmeras: Inclinada, Alta, Isométrica, Ação; zoom roda/dois dedos
- Equipamentos visíveis no herói 3D
- Clique no chão para andar; arrastar = joystick; WASD/setas
- Tela cheia na batalha; herói 3D na aba Herói e no set
- Botão “3D / 2D” volta ao visual anterior
- **Dano, preços, balanceamento e save iguais**
- Arquivos novos: `tres.js`, `modelos3d.js`, `mundo3d.js`

### v50
- Sombras reais (baixa / média / alta)
- Rotação de câmera: Z/X, botão do meio, torção dois dedos
- Cache offline atualizado

### v51
- Correr: Shift ou botão; +35% velocidade; gasta 20 energia/s
- Portais, pagodes e lanternas orientais nos mapas

### v52
- Visual sombrio: paleta, luz, névoa, vinheta, trilhas, capim, copas, barras de vida/nome

### v53
- Campanha sem chefe não termina na hora → tem ondas
- Teste do painel vale para mobs por onda e ondas do acampamento
- config.js antigo não sobrescreve balanco.js (vida não multiplicada 2×)

### v80 — Forja em roda
- Ferreiro e Forja Espiritual no modelo laboratório (item no centro, opções em roda)
- Oficina: pedras, gemas, materiais e desmontar num só lugar
- Imagem própria por item; pedras +1..+12 numeradas; gemas I/II/III
- Ícones em `icones/reserva/`
- Removidas duplicatas (barra flutuante, Liga 1–99 na UI, materiais na Loja, listas repetidas, bônus diário duplicado)
- “Subir qualidade” explica bloqueio; reset do save apaga a chave correta

### v81
- Modo desenvolvedor na luta: painel de dano, multiplicadores, imortal, vencer/perder/pular, ir a qualquer fase, tabela da campanha, relatório CSV

### v82
- Segurar (ou clique direito) em compra/forja abre painel de quantidade (máximo, custo, evolução)

### v83
- Oficina passou para a Loja; Forja fica Ferreiro + Forja Espiritual
- Segurar no item (Oficina/Bag) abre quantidade; Fundir/Unir no botão
- Mochila = Bag (único lugar para quebrar/vender); repetidos vão para Bag
- Fim de luta/pulo: lista única do que foi ganho; “Pedras de forja” e “Pedra +1” unificadas
- Passe sem níveis por pontos
- Melhorias na luta: antes/depois de cada atributo, sem escolha automática
- Hordas: intervalo entre ondas, limite de vivos, nascimento sem empilhar

### v84
- PULAR liberado em todos os modos (`PULO_LIVRE`)
- Painel: editor dos chefes; removidos campos sem efeito/repetidos

### v85
- Pulo liga/desliga por modo
- Painel: editor de missões

### v86
- Vitória sobre chefe corrigida; vida/dano inimigos em 100%
- **Torre do Abismo**
- Dev e pacotes grátis desligados por padrão
- Painel com valores do jogo; modelos 3D carregam depois

### v87
- Painel novo
- Valores atuais fixados em `base.js`; `balanco.js` zerado
- Chefe de fase de volta a 30×

### v91
- Aba Dev e “Dev DB” das Configurações saíram → ícone do **Modo Desenvolvedor** na barra de moedas
- Janela Dev: moedas, pontos, itens, trajes, materiais, pedras, gemas, níveis, balanceamento, testes
- Oficina: cada pedra/gema/material tem “?” explicando para que serve
- Ícones novos em Missões, Crônicas, Jornada, Mundo Aberto
- 180 ícones em `icones/banco/` (índice `_indice.png`)
- Esconder Dev dos jogadores: `DEV_LIBERADO:false` em index.html

### v98
- **Titã Imortal** não perde vida nem morre (travava o jogo); dano continua somando para o prêmio
- Contra o Titã: meteoro e Ira dos Céus usam **ataque do herói**, não % da vida dele
- Poder de Batalha máximo: **50.000.000**
- Poder dos andares da Torre **×5**
- Alcances: Guerreiro 320, Trojan 250, Ninja 230, Monk 230 (ajustável no painel)
- Círculo tracejado mostra o alcance (2D e 3D)

### v99 (versão do ZIP analisado)
- Tela de **registro e login** (salvo só neste aparelho); um progresso por conta
- **Ranking de Poder** (herói, classe, nível, BP, Torre, set equipado)
- Apagar progresso ou excluir conta (pede a senha)
- Botão 🏆 no lobby

---

## Observação importante para recriação

O jogo **acumulou** sistemas ao longo das versões. A v99 contém, em código, a união do que foi introduzido em v41–v99 (com algumas features de UI antigas removidas ou movidas, ex.: Liga 1–99 saiu da UI na v80 mas a qualidade/polimento permanece; Elo e Dev DB da v47 ainda influenciam via `v47_sistemas.js`).

Para recriar “tudo que tem aqui”:
1. Use o **mapa de sistemas** (seções 1–13) como especificação da lógica da v99.
2. Use este **histórico** para saber de onde veio cada peça e o que era visual vs. regra.
3. Features só de UI/arte (cenários v43, tema v48, 3D v49+) podem ser trocadas livremente no visual novo; as **regras** (forja, pedras, modes, PB, etc.) devem permanecer.
