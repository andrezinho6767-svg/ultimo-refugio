# Tutorial de entrada

Bloco 4D. Só UI e cenas. `scripts/systems/`, `data/` e `tests/` ficam intactos.

## O que o jogador vê

- Primeira abertura da Forja: três passos sobre pedra, ouro e Oficina.
- Primeira abertura da Loteria: caixas, cristais e confirmação do giro.
- Primeira abertura das Missões: diárias, história e resgate.

O contrato com o time de sistemas está em `ui/tutorial/contrato_tutorial.md`.

## Leitura defensiva

A UI procura os sinais `primeira_forja_concluida`, `primeira_loteria_concluida` e `primeira_missao_concluida`, as flags `tutorial_forja_visto`, `tutorial_loteria_visto` e `tutorial_missao_visto`, e os métodos `tutorial_visto` e `marcar_tutorial_visto`.

Se nada disso existir, o tutorial usa memória da sessão. Não escreve no save.

## Ganchos de sistema

1. Criar os sinais, as flags e os métodos do contrato.
2. Os IDs das missões diárias ainda não batem com o mapa.
3. O resgate de história, crônicas e marcos continua sem API.
