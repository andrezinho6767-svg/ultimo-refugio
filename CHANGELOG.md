# Changelog - Último Refúgio 3D

## Forja v99
- Reescrita do `ForgeSys` (`scripts/systems/ForgeManager.gd`) segundo as regras v99: refino +0..+12 sem falha, fusão de pedras, soquetes e gemas.
- `data/materials.json` passa a ser a fonte das tabelas `PEDRA_CUSTO` e `PEDRA_FUSAO`, pedras +1..+12, gemas e materiais.
- `SaveManager` persiste pedras por nível, gemas e o estado forjado dos itens; saves antigos sem esses campos são migrados.
- Teste headless em `tests/test_forja_v99.gd`.

## v0.9.0 (Beta)
- Sistema de forja completo (plus, soquete, gema, qualidade)
- 15 slots de equipamento
- Modos de jogo (Campanha, Torre, Arena, Sobrevivência, Chefes, etc.)
- Mapa Vulcão
- Pets, Trajes, Metamorfose
- Sistemas de progressão (XP, Level, Ranking)
- Materiais e consumíveis completos
- Painel de desenvolvedor
