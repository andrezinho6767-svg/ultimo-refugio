# Auditoria dos PRs de sistemas contra o mapa v99

Fonte: `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md` (mapa v99).
Base desta auditoria: `cursor/integracao-lobby-forja-economia-e6e7` (head `69d252f` ou mais novo).
Atualizado em: 2026-12-31, depois da absorção em `feature/codigo-absorcao-final`.

## Regras desta rodada

- Área de código: `scripts/` (exceto UI/visual), `data/`, `tests/`. Autoload só quando indispensável.
- `scenes/` e `ui/` ficam de fora.
- Classes mantidas: `warrior`, `trojan`, `archer`, `taoist`, `ninja`. Monk do mapa 1.1 permanece documentado e fora do jogo.
- Quando o mapa não define um valor, a linha marca `escolhido/sem seção`.

Legenda da coluna Ação:

- `manter` — valor atual igual ao mapa.
- `corrigido` — o código desta branch já aplica o valor do mapa.
- `documentar` — divergência fora da área desta absorção.
- `escolhido/sem seção` — o mapa não define o valor.

## Estado atual do código (pós-absorção)

| Área | Valor no código | Valor do mapa | Seção | Ação |
|------|-----------------|---------------|-------|------|
| `PEDRA_CUSTO` | `[2,1,1,1,1,1,1,1,1,1,1,1]` | igual | 3.1 | manter |
| Ouro do refino | `(plus+1)*60` | igual | 3.1 | manter |
| `PEDRA_FUSAO` | `[10,3,3,3,3,3,3,3,3,3,3]` | igual | 3.1 | manter |
| `PD_PRECO` | `[500, 2000, 6000, 18000, 50000]` em `data/materials.json` e `ForjaPrecosV99` | igual | 3.1 | corrigido |
| Loja Pedra +1…+5 | 500 / 2000 / 6000 / 18000 / 50000 | igual | 3.1 | corrigido |
| Pérola / Broca / Selo | 900 / 400 / 500 ouro | igual | 3.4 | corrigido |
| `precos_mapa` | publicado em `data/economia.json` | tabelas 2.2, 1.5, 6, 3.3 | várias | corrigido |
| Fragmentos de item | 5→1 | 5→1 | 3.5 | corrigido |
| Gemas por grau | 5/10/15, 5/10/15, 2/4/6, 5/10/15 | igual | 3.3 | corrigido |
| Atalhos de quantidade | 1 / 10 / 100 / 1000 / metade / máximo | 1/10/100/1000 (v46) | histórico v46 | corrigido |
| Hold-to-buy | curva escolhida em `data/quantidade.json` | mapa não define a curva | 11 | escolhido/sem seção |
| Habilidades | 4 slots, níveis 0–3, SP = nível+2−soma | igual | 1.2 | corrigido |
| Metamorfose | 100 fúria, 10 s, cura 30%, 4 formas | igual | 1.3 | manter; `HabilidadesManager` liga ao `MetamorfoseManager` |
| Missões diárias / extras / escudos / crônicas / marcos | valores da seção 7 | igual | 7.1–7.4 | manter |
| Missões semanais | pool escolhido, 3 sorteadas, baú com 8 pontos | seção 7 não define semana | 7 | escolhido/sem seção |
| Set bonus 2.4 | `SetManager` + `SetBonusDefinido`; `SetBonusManager` é API fina | limiares 3/5/8, maior produto | 2.4 | manter |
| Bônus de atributo de set | tabelas escolhidas | mapa não tabela atributo | 2.4 | escolhido/sem seção |
| Soquete 1º Pérola / 2º Broca 50% | `ForgeManager.open_socket` ainda usa Broca nos dois | 3.3 | 3.3 | documentar — regra 3.3 de soquete não foi reescrita nesta absorção |
| `FRAG_PEDRA=5` / `FRAG_PEROLA=40` | conversões ainda ausentes no catálogo de moedas | 3.4 | 3.4 | documentar — pedra/pérola não entraram como moeda para não zerar o inventário no `reset_economy` |
| Energia no catálogo da Economia | saldo `save.energia` existe; catálogo de moedas da base não lista `energia` | seção 11 | 11 | documentar |
| Classes / modos / consumíveis | fora do recorte desta absorção | 1.1 / 5 / 10 | várias | documentar |

## PRs absorvidos

| PR | Conteúdo único trazido |
|----|------------------------|
| #24 | `HabilidadesManager`, `data/habilidades.json`, testes de 4 slots / SP / metamorfose |
| #29 | este documento, atualizado para o código atual |
| #30 | `PD_PRECO` e `ForjaPrecosV99`, ligados ao `ForgeManager` sem reverter a forja da base |
| #32 | `precos_mapa` e preços de loja/conversão alinhados ao mapa |
| #19 + #33 | `QuantidadeManager` com hold e atalhos 1/10/100/1000 |
| #34 | semanais no `MissoesManager` da base, persistidas em `save.missoes_v99` |
| #36 | `SetBonusManager` reconciliado com `SetManager` / `SetBonusDefinido` |

## O que permanece fora

- UI e cenas.
- Regras de modo (PR #9), equipamentos (PR #3) e consumíveis (PR #14).
- Troca de soquete 3.3 no `ForgeManager` (Pérola/Broca).
