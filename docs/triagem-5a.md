# Triagem 5A — sistemas

Base: `cursor/integracao-lobby-forja-economia-e6e7`.
Mapa: `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md` (v99).

## Escolhas onde o mapa é ambíguo

- Semana das missões semanais: o mapa não define o início da semana. A escolha deste bloco é reset na segunda-feira 00:00, horário local. `MissoesManager.gd` ficou reservado ao PR de correções de boot; a troca de UTC para horário local entra depois desse merge, sem desfazer as correções de boot.
- Regeneração de energia: o mapa diz que energia vem do tempo e do passe, sem taxa. Usa `data/energy.json`: máximo 100 e 1 por minuto.
- Pool de mana do Monge: o mapa não define. Usa 100 / 5.5, o mesmo do Ninja (cadência 0.65).
- `HabilidadesManager.gd` também está reservado ao PR de boot. A ficha, o kit e as habilidades do Monge ficam em `data/classes.json`, `data/habilidades.json` e `ClasseMonge`.

## Ganchos da auditoria visual resolvidos neste bloco

1. IDs do mapa em `DailyMissions` e resgates de extras, escudos, Crônicas e Marcos.
4. Trocas 5 fragmentos → Pedra +1 e 40 fragmentos → Pérola.
7. Energia com regeneração e custo por modo, com devolução na vitória fora da arena.

Os ganchos 2, 3, 5, 6, 8, 9, 10, 11 e 12 ficam para o próximo PR.
