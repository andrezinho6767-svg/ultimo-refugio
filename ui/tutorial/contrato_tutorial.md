# Contrato do tutorial

A interface lê estes nomes. O time de sistemas ainda vai criá-los. Enquanto não existirem, a UI usa só a sessão e não escreve no save.

## Sinais

A UI liga o sinal com `has_signal` em `SaveManager`, `ForgeSys`, `LoteriaManager`, `DailyMissions` e `SistemasIntegracao`.

| Sinal | Quando disparar |
|---|---|
| `primeira_forja_concluida` | Depois da primeira forja bem-sucedida da conta |
| `primeira_loteria_concluida` | Depois do primeiro giro bem-sucedido da conta |
| `primeira_missao_concluida` | Depois do primeiro resgate de missão da conta |

## Flags

A UI lê a propriedade do nó, ou `save_data.get(nome, false)` se a chave já existir no save. Valor verdadeiro esconde o tutorial.

| Flag | Significado |
|---|---|
| `tutorial_forja_visto` | O jogador já viu ou pulou o tutorial da forja |
| `tutorial_loteria_visto` | O jogador já viu ou pulou o tutorial da loteria |
| `tutorial_missao_visto` | O jogador já viu ou pulou o tutorial da missão |

## Métodos

| Método | Uso |
|---|---|
| `tutorial_visto(chave: String) -> bool` | `chave` é `forja`, `loteria` ou `missao` |
| `marcar_tutorial_visto(chave: String)` | A UI chama só se o método existir, ao pular ou terminar |

Sem esses métodos, a UI não grava o save. O estado vale só enquanto a sessão estiver aberta.

## O que a UI não faz

- Não cria as flags no save.
- Não edita `scripts/systems/`, `data/` nem `tests/`.
- Não inventa progresso de missão.
