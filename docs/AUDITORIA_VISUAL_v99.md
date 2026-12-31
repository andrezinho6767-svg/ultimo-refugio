# Auditoria visual v99

Fonte: `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`.
A UI lê os sistemas e não altera `scripts/systems/`, `data/` nem `tests/`.

Status:
- **completo**: a tela já mostrava os campos do mapa antes deste bloco
- **implementado agora**: a tela ou o campo entrou neste bloco
- **depende de sistema**: a tela existe, mas a ação real ainda não tem API

## Tabela

| Sistema | Tela / cena | Campos do mapa | Status | Observações |
|---|---|---|---|---|
| Personagem / 6 classes | `CharacterEquipment`, aba Herói | classes, multiplicadores, alcance, kit | completo | Monge entrou no catálogo de nomes do Lobby |
| Habilidades | `SkillsPanel` | 4 slots, energia, CD, passiva, níveis 0–3 | completo | Melhoria continua em preview se a API de upgrade faltar |
| Metamorfose | `BarraFuria`, aura 3D | fúria 100, 4 formas, cura 30%, 10 s | completo | Forma depende da evolução da arma |
| Nível de conta | aba Herói, HUD | nível, XP | completo | Fórmula `1+floor(√(xp/40))` não é recalculada pela UI |
| Trajes | `TrajesPanel` | 5 trajes, preço, combo | completo | Compra/equipar usam `TrajesManager` quando existe |
| Transmog | `TransmogPanel` | classe e estilo salvos | completo | Persistência via `TransmogManager` e `TransmogBridge` |
| Equipamento / slots | Herói, Mochila | 8 principais, 6 extras, orbe/tomo/totem | completo | Slots de arena aparecem no painel do herói |
| Raridades | Herói, tooltip | 9 raridades e cores | completo | A legenda antiga do herói ainda usa nomes do protótipo; a Oficina e a Loteria usam o mapa |
| Sets | Herói | limiares 3/5/8 e raridade efetiva | completo | Bônus de set já aparece no painel do herói |
| Forja +1 a +12 | `ForgeAltarPanel`, Oficina | pedra +N, ouro, 2 pedras no +0→+1, sem falha | implementado agora | Altar continua; a Oficina mostra a tabela inteira e chama `forge` |
| Fusão de pedras | Oficina, cena Forge | 10×+1, depois 3× | implementado agora | `fuse_stones` |
| Pedra Encaixada | Oficina | pd 0–5, chance, falha | implementado agora | `polish_pd` |
| Gemas e sockets | Oficina, faixa da Mochila | 4×3 graus, fusão 3→1, pérola, broca | implementado agora | `fuse_gems`, `open_socket`, `insert_gem` existem; a Oficina funde Dragão grau I como ação padrão |
| Materiais e trocas | Oficina, aba Moedas | pérola, broca, selo, frag, essência, trocas 5 e 40 | implementado agora | Troca 5 frag→pedra e 40 frag→pérola ainda sem API |
| Fragmentos de item / grau | Oficina | menor/médio/maior, grau 0–3 | implementado agora | Tela pronta; subir grau depende de sistema |
| Bênção | Oficina | níveis 0–4, selos, ouro, teto 60% | implementado agora | `bless_item` |
| Qualidade | Oficina | +5%, máximo 5, jade e fragmentos | implementado agora | `upgrade_quality` |
| Refino espiritual | aba Forja Espiritual, Oficina | 4 atributos, máximo 20, custos | implementado agora | A aba antiga falava em essência e máximo +10; o texto agora segue o mapa. `forge_spiritual` |
| Estrelas | Oficina | slots novos, +20%, até 10 | implementado agora | Tela pronta; depende de sistema |
| Evolução de raridade | Oficina | Divino→Celestial→Ancestral→Primordial | implementado agora | `evolve_rarity` |
| Compose +13–20 | Oficina | tabela de pontos | implementado agora | `compose_spiritual` |
| Quebra | Oficina, Mochila | pontos ou 3 fragmentos | implementado agora | Venda da Mochila permanece; quebra sem API |
| UPS e combos | aba Jogar | 14 UPS, 5 combos | implementado agora | Lista do mapa; a escolha durante a luta continua no combate |
| Modos | aba Jogar, ModeSelect | Torre, Campanha, Ascensão, Arena, Titã, pulo | implementado agora | Textos do mapa na aba; a entrada real usa as cenas já existentes |
| Loteria | `LotteryPanel` | 4 caixas, preços, tabelas de +, jackpot, `save.lot` | completo | Giro real via `LoteriaManager` |
| Missões diárias | `MissionsPanel` | 6 diárias e 5 extras | completo | IDs do mapa ainda não batem com `DailyMissions` |
| Missões ESC | `MissionsPanel` | 6 missões por nível | completo | Resgate sem API |
| Crônicas | `MissionsPanel`, aba Crônicas | 9 capítulos, nível, meta, prêmio | implementado agora | A aba Crônicas agora lista os 9 títulos do mapa |
| Marcos PB | Ranking, Missões | 4 famílias e prêmio 10×(i+1) | completo | Resgate desligado |
| Poder de Batalha | Ranking, Herói | pesos, teto 50.000.000, ganhos | completo | Fórmula completa não é reescrita na UI |
| Árvore da Linhagem | `LinhagemPanel` | 10 nós, pai, custo, ganho | completo | `ArvoreLinhagem.upar` |
| Passe | aba Jogar | 4 níveis, preços, limites | implementado agora | Compra do passe depende de sistema |
| Drops | combate | chances de pedra, frag, material | depende de sistema | Sem painel próprio; o drop acontece na luta |
| Economia | aba Moedas | ouro, cristais, jade, PB, energia, pontos, frag, essência | implementado agora | Saldos e tabela ganha/gasta |
| Mochila | `BagOverlay` | grade, filtros, vender, usar, gemas por grau | implementado agora | Botão Oficina v99 acrescentado; nada foi removido |
| Lobby / 15 abas | `LobbyTabs` | as 15 abas do mapa | completo | Ferreiro e Forja Espiritual abrem a Oficina |
| Ranking | `RankingPanel` | herói, classe, nível, BP, Torre, set | completo | |
| Contas | aba Contas | save, carregar, salvar | completo | Feedback visual já existia |
| Combate HUD | `Combat.tscn` | vida, mana, fúria, ícones | completo | Números de dano no bloco 3 |

## Ícones faltantes

Atualizado no bloco 6A.

| Ícone | Arquivo | Onde aparece | Status |
|---|---|---|---|
| Torre | `ui/icons/r/modo_torre.webp` e `assets/icons/r/modo_torre.webp` | Aba Jogar e seleção de modos | implementado agora |
| Ascensão | `modo_ascensao.webp` | Aba Jogar e seleção de modos | implementado agora |
| Arena | `modo_arena.webp` | Aba Jogar e seleção de modos | implementado agora |
| Titã | `modo_titan.webp` | Aba Jogar e seleção de modos | implementado agora |
| Bênção | `bencao.webp` | Lista da Oficina | implementado agora |
| Qualidade | `qualidade.webp` | Lista da Oficina | implementado agora |
| Compose | `compose.webp` | Lista da Oficina | implementado agora |
| Estrelas | `estrelas.webp` | Lista da Oficina | implementado agora |
| Espada de ferro | `sword_iron.webp` e `icons/sword_iron.png` | Barra visual de combate, slot 1 | implementado agora |
| Escudo élfico | `shield_elven.webp` e `icons/shield_elven.png` | Barra visual de combate, slot 2 | implementado agora |
| Armadura de paladino | `armor_paladin.webp` e `icons/armor_paladin.png` | Barra visual de combate, slot 3 | implementado agora |
| Essência espiritual | `spirit_essence.webp` e `icons/spirit_essence.png` | Barra visual de combate, slot 4 | implementado agora |
| Poção de vida | `potion_hp.webp`, `pocao_vida.webp` e `icons/potion_hp.png` | Barra visual de combate, tecla Q | implementado agora |
| Poção de mana | `potion_mp.webp`, `pocao_mana.webp` e `icons/potion_mp.png` | Barra visual de combate, tecla E | implementado agora |

## Ganchos de sistema para o RefugioCodigo

1. `DailyMissions` / `MissoesManager`: aceitar os IDs do mapa (`kills`, `fase`, `terr`, `ads`, `boss`, `arena`) e expor resgate das extras, ESC, Crônicas e Marcos.
2. Grau do item: método para subir grau com Fragmentos Menor/Médio/Maior e para unir 5 fragmentos.
3. Estrelas: método para evoluir slots novos até 10.
4. Trocas: 5 fragmentos → Pedra +1 e 40 fragmentos → Pérola.
5. Quebra: render pontos espirituais ou 3 fragmentos, separado da venda.
6. Passe de batalha: comprar Básico/Prata/Máximo e expor nível, limite de arena e percentual de pulo.
7. Energia: regeneração e custo de entrada por modo, com devolução na vitória fora da arena.
8. UPS e combos: a luta precisa expor a escolha das 14 melhorias e o estado dos 5 combos para a UI de combate.
9. Drops: evento de drop com tipo e quantidade para um toast de batalha.
10. `WaveManager.spawn_enemy`: o pai do inimigo precisa existir antes do `add_child` (`WaveManager.gd:213`).
11. SkillBar de combate: o mapa pede 4 slots; a barra de sistema ainda monta 3.
12. Raridades do protótipo no painel do Herói (`incomum`, `mitico`) divergem dos nomes do mapa; a troca visual pode esperar o `ItemData` usar os nomes v99.
