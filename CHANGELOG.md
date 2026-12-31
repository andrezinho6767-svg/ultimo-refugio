# Changelog - Último Refúgio 3D

## Modos de jogo e fases (mapa v99)
- Catálogo completo em `data/modes.json`: Campanha, Torre, Arena, Sobrevivência/Infinito, Chefes, Ascensão, Espiritual, Titã, Acampamento e as variantes Campanha Difícil, Torre Infernal e Sobrevivência Extrema.
- Novo autoload `ModeManager` (`scripts/systems/ModeManager.gd`): seleção, início e fim de modo, progressão sequencial de fases, estrelas, escala do infinito, recordes e ranking local top 10.
- Persistência no `SaveManager` com chaves novas (`modos_progresso`, `modos_ranking`, `modos_recordes`); saves antigos continuam válidos e o ranking infinito legado alimenta a Sobrevivência.
- `GameFlow.current_mode` passa a existir para a tela de seleção de modos já presente no projeto.
- Testes em `tests/test_modos_v99.gd`.

## v0.9.0 (Beta)
- Sistema de forja completo (plus, soquete, gema, qualidade)
- 15 slots de equipamento
- Modos de jogo (Campanha, Torre, Arena, Sobrevivência, Chefes, etc.)
- Mapa Vulcão
- Pets, Trajes, Metamorfose
- Sistemas de progressão (XP, Level, Ranking)
- Materiais e consumíveis completos
- Painel de desenvolvedor
