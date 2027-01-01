# Efeitos e shaders

Bloco 4C. Só visual. `scripts/systems/`, `data/` e `tests/` ficam intactos.

## Shaders

- `brilho_raridade`: borda pulsante do slot conforme a raridade.
- `brilho_grau`: cintilação da gema conforme o grau.
- `clarao_resultado`: clarão dourado no sucesso e vermelho na falha da forja e do refino.
- `abertura_caixa`: raios ao abrir a caixa da loteria.
- `jackpot_festa`: anéis e faíscas no jackpot.
- `subida_ranking`: varredura dourada ao abrir o ranking ou quando o poder sobe.

## Ganchos de sistema

1. A forja +1 a +12 do mapa não falha. O clarão de falha aparece quando a API devolve recusa, falta de material ou preview.
2. O jackpot real depende do sinal `jackpot` do `LoteriaManager`. A UI já escuta esse sinal e dispara o efeito.
3. A subida de posição no ranking remoto pede linhas em `data/ranking.json`. Sem outros heróis, o efeito marca a abertura do painel e o aumento de poder salvo.
