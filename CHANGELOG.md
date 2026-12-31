# Changelog - Último Refúgio 3D

## Economia e moedas v99
- Novo `EconomyManager` (autoload) como fonte única de saldo: Ouro, Cristais, Jade, Pontos Espirituais, Fragmentos (Espiritual/Menor/Médio/Maior), Essência Celestial e Pontos de Batalha.
- Tabelas em `data/economia.json`: limites, flag premium, conversões (incluindo 3→1 dos fragmentos de item) e catálogo da loja com estoque diário/semanal.
- Add/spend atômico, custos multi-moeda, conversões com limite diário, histórico de transações e sinais (`saldo_mudou`, `compra_feita`, `falta_saldo`, `conversao_feita`).
- Persistência no `SaveManager`: bloco `economia`, espelho dos campos legados (`ouro`, `cristais`, `jade`, `pb`, `esp`, `mat.*`) e migração de saves antigos sem perda de ouro.
- API antiga de ouro continua válida: `save_data.ouro`, `SaveManager.get_ouro/add_ouro/spend_ouro` e `CurrencyManager` delegam ao `EconomyManager`.
- Testes em `tests/test_economia_v99.gd`.

## v0.9.0 (Beta)
- Sistema de forja completo (plus, soquete, gema, qualidade)
- 15 slots de equipamento
- Modos de jogo (Campanha, Torre, Arena, Sobrevivência, Chefes, etc.)
- Mapa Vulcão
- Pets, Trajes, Metamorfose
- Sistemas de progressão (XP, Level, Ranking)
- Materiais e consumíveis completos
- Painel de desenvolvedor
