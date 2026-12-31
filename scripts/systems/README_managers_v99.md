# Managers de item v99

Fonte: `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`.

Sem autoload. `BencaoManager.obter()` e equivalentes criam a instância se o nó não existir.

## 3.6 Bênção
`BENCAO = [0, 1, 3, 5, 7]`. Custos: 1/2/3/4 Selos e 200/400/600/800 ouro. Teto bênção + tartaruga: 60%.

## 3.7 Polimento
`QUALIDADE_BONUS = 0.05` em vida e dano. `QUALIDADE_MAX = 5`. Jade `5×(N+1)`, Fragmentos `20×(N+1)`. A seção 3.7 não nomeia os níveis; Bronze…Supremo é rótulo de exibição pedido pelo dono.

## 3.8 Refino
atk +3, def +3, vida +15, vel +2. Máximo 20. Fragmentos `1+floor(q/4)`, ouro `100×(q+1)`.

## 3.10 Evolução
Só r=5. +9/1000 XP/3 essências; +11/4000/8; +12/12000/20. `mult_evo = [1, 1.35, 1.8, 2.5]`.

## 2.2 / 2.3
Raridades Comum…Primordial e fórmula com flat, PD_BONUS, REFINOS e star. Estrelas (3.9) só entram na leitura da fórmula.

## 2.4 Sets
`effR = raridade + evo`. Limiares 3/5/8. Vence o maior produto quantidade × raridade. O mapa não define o bônus de atributo dessa combinação.
