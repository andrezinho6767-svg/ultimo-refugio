# Navegação, HUD e modos de jogo

Painéis visuais do Lobby. `scripts/systems/`, `data/` e `tests/` não foram alterados.

## Lobby
- Barra superior: logo Último Refúgio, abas JOGAR, HERÓI, ITENS, LOJA, FORJA, JORNADA e PRÊMIOS, saldos e nível.
- HUD inferior: retrato, vida, mana, XP, Lutar, Forjar, Acampamento e 4 habilidades.
- Botão **Modos** no Lobby, a aba JOGAR e o botão Lutar abrem o painel de modos.
- Câmera orbital em `scenes/lobby/camera_orbital.gd`: arraste gira, roda ou pinça aproxima, com interpolação. A UI fica em CanvasLayer. O arraste só vale fora dos controles.

## JOGAR > Modos
Referência: `docs/referencias/p8_jogar_modos.png`.
O painel abre sobre o Lobby com fundo a 30%. O altar e o herói continuam visíveis.
Sub-abas: Modos | Torre do Abismo.
À esquerda: Campanha, Titã Imortal, linhas das arenas e a grade Mundo Aberto, Ascensão, Sobrevivência, Arena e Arena Espiritual.
À direita: Acampamento do Refúgio com prévia e o retrato do herói, mais os cenários. O cenário selecionado ganha borda dourada e a prévia troca.

## Cenas
- Campanha e Sobrevivência entram em `scenes/combat/Combat.tscn` (e StageSelect, se a Campanha resolver essa cena primeiro).
- Mundo Aberto, Titã, Ascensão, Arena, Arena Espiritual e Torre do Abismo não têm cena própria em `scenes/`. O botão mostra **Em breve**.

## Energia
A leitura pedida é o EconomyManager. Hoje ele registra ouro, cristais, jade, pontos espirituais, fragmentos, essência e PB. **Não há moeda `energia` nem `spend` de energia por modo.**
Por isso Explorar ⚡5 e Pular ⚡10 mostram o custo e **Em breve**, sem erro.
O HUD mostra `save_data.energia` só como leitura visual de fallback.

### API faltante
- `EconomyManager` registrar a moeda `energia`.
- `EconomyManager.spend("energia", custo, motivo)` para gasto por modo.
- Consulta de lutas do dia, liga e nível da Arena Individual e da Arena Espiritual.
- Cenas próprias de Torre, Titã, Arena, Arena Espiritual, Ascensão e Mundo Aberto.
