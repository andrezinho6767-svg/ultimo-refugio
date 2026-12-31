# Managers de item v99

O arquivo `Ultimo-Refugio_Mapa-Completo-Sistemas.md` não estava neste ambiente
(`/workspace/artifacts`, `/opt/cursor/artifacts`, uploads, branches do repositório).
Os valores abaixo estão marcados com a origem usada.

Nenhum destes managers é autoload. `project.godot` não foi alterado.
Uso:

```
var bencao = load("res://scripts/systems/BencaoManager.gd").obter()
```

`obter()` devolve `/root/<Nome>` se um dia o autoload for registrado; senão cria
uma instância sob demanda.

Registro futuro sugerido (não feito aqui):

```
BencaoManager="*res://scripts/systems/BencaoManager.gd"
QualidadeManager="*res://scripts/systems/QualidadeManager.gd"
RefinoManager="*res://scripts/systems/RefinoManager.gd"
EvolucaoManager="*res://scripts/systems/EvolucaoManager.gd"
SetManager="*res://scripts/systems/SetManager.gd"
```

Pagamento atômico: `ItemUpgradePay` usa `EconomyManager.can_afford` / `spend_many`
para ouro, jade, frag, essência e frag_maior. Selo e pérola saem de `save.mat`.

## Bênção

Campo do item: `bencao` (0..4).

| Passo | Selos | Ouro | Redução acumulada | Origem |
| --- | --- | --- | --- | --- |
| 0→1 | 1 | 200 | 2% | custos PR #4; 2% de `data/blessing.json` |
| 1→2 | 1 | 400 | 4% | PR #4 / blessing.json |
| 2→3 | 2 | 600 | 6% | PR #4 / blessing.json |
| 3→4 | 2 | 800 | 8% | PR #4 / blessing.json |

O PR #4 aplicava +2% def e vida. Aqui a bênção reduz dano, como pedido.
Teto do personagem: 40% (escolhido). Chance 1.0 (escolhido), RNG semeável.

API: `aplicar`, `aplicar_no_inventario`, `bonus_item`, `bonus_personagem`,
`aplicar_reducao`, `preview`, `set_rng_seed`.

## Qualidade

Campo: `qualidade_nivel`, `qualidade_nome`, `qualidade` (int, compatível com ForgeSys).

| Nível | Nome | Origem |
| --- | --- | --- |
| 0 | Bronze | escolhido |
| 1 | Prata | escolhido |
| 2 | Ouro | escolhido |
| 3 | Platina | escolhido |
| 4 | Diamante | escolhido |
| 5 | Supremo | pedido do dono; máximo 5 em `data/materials.json` |

Custos (PR #4 polimento): frag 2/4/6/8/10, jade 5/8/12/16/20, ouro 50/100/150/200/250.
Bônus: +3% em todos os stats por nível (PR #4). `ForgeSys.upgrade_quality` continua
cobrando só 2 Fragmentos; este manager é o caminho Jade + Fragmentos.

## Refino espiritual

Campo: `espiritual.{atk,def,vida,vel}` e espelho `esp_atk` etc.

Máximo 20. +1 flat por nível. Custo: 1 essência e ouro `50 + 30 * nível_atual` (PR #4
e `data/materials.json`). `ForgeSys.forge_spiritual` ainda para em 10.

## Evolução

Cadeia Divino (7) → Celestial (8) → Ancestral (9) → Primordial (10). Valores do PR #6.
Nível 8 Transcendente vira Celestial e conserva mult 2.70.
Fórmula de leitura: `(base + 8%*base*plus + flat*plus) * mult_evo` (PR #3).

`SaveManager` ainda prende `forge` em 12. O passo Primordial pede +15; o manager lê
`forge`, `plus` e `compose`.

## Sets

Limiares 3/5/8 (pedido desta mensagem). Bônus de 3 peças do `data/sets.json` original.
Bônus de 5/8 e lista de 8 peças da Fênix/Tartaruga: escolhidos.
Seis peças do Dragão vêm de `data/items_generated.json`.
Bônus por raridade: multiplica o limiar pelo `mult_evo` da peça mais fraca (escolhido).
