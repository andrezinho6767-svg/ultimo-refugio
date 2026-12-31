# Changelog - Último Refúgio 3D

## Integração Lobby + Forja v99 + Economia
- Une os PRs #5 (Lobby com 15 abas), #2 (Forja v99) e #11 (Economia/moedas) numa única linha, preservando o histórico com merge commits.
- O PR #5 parte da branch do PR #1 (Mochila/Forja); essa base entra junto para as telas `Bag.tscn` e `Forge.tscn` continuarem abrindo a partir do lobby.
- `SaveManager` mantém uma única rotina de migração/sanitização: pedras `pedra_1`..`pedra_12`, gemas, estado forjado dos itens, bloco `economia` e espelho dos campos legados (`ouro`, `cristais`, `jade`, `pb`, `esp`, `mat.*`).
- `ForgeSys` permanece na reescrita v99 do PR #2. Custos em moedas (ouro, fragmentos, essência etc.) passam por `EconomyManager.can_afford`/`spend_many` quando o autoload existe, com fallback no save legado. Pedras e gemas por nível continuam no inventário de materiais.
- Aliases de API (`preview_forge`, `can_forge`, `fusion_ratio`, `can_fuse`, `get_mat_count`, `gem_count`) mantêm o painel da forja e as abas do lobby funcionando com as regras v99.
- Autoloads `EconomyManager` e `InventorySys` convivem em `project.godot`; o diagnóstico espera 34 autoloads e 6 arquivos de dados.

## Forja v99
- Reescrita do `ForgeSys` (`scripts/systems/ForgeManager.gd`) segundo as regras v99: refino +0..+12 sem falha, fusão de pedras, soquetes e gemas.
- `data/materials.json` passa a ser a fonte das tabelas `PEDRA_CUSTO` e `PEDRA_FUSAO`, pedras +1..+12, gemas e materiais.
- `SaveManager` persiste pedras por nível, gemas e o estado forjado dos itens; saves antigos sem esses campos são migrados.
- Teste headless em `tests/test_forja_v99.gd`.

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
