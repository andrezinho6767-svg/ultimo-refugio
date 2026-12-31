# Changelog - Último Refúgio 3D

## Combate avançado v99
- Integra projéteis, fúria, esquiva passiva, crítico, roubo de vida, mana, penetração de armadura e redução de dano num pipeline único em `scripts/systems/CombatPipeline.gd`. A ordem está em `data/combate.json`: invulnerabilidade → esquiva → dano base → crítico → penetração → mitigação por armadura → redução % → escudo → vida → roubo de vida → fúria.
- Tabelas em `data/combate.json`, reaproveitando `critical.json`, `dodge.json`, `fury.json`, `fury_levels.json`, `mana.json`, `lifesteal.json`, `penetration.json`, `reduction.json`, `projectiles.json` e os críticos/mana já usados pelas 5 classes.
- `CombatSys` (nó no grupo `combat_sys`, sem autoload novo) expõe RNG semeável, pool de mana/fúria, projéteis com pooling/perfuração e os sinais `critico`, `esquiva`, `lifesteal`, `furia_cheia` e `sem_mana`.
- Ataque básico passa pelo `CombatSys` (projétil ou melee conforme a classe). Habilidades continuam no `SkillSystem`; `Enemy.take_damage` aplica a parte defensiva do pipeline sem rolar crítico de novo. Dano de contato usa `kind=tick` e pula esquiva/crítico.
- `EquipSys.get_character_stats` ganha o bloco `combate`. Gemas e atributos extras de item (`esquiva`, `roubo_vida`, `penetracao_*`, `reducao`, `mana`, `furia`) entram no coletor sem mudar a fórmula da forja.
- `ForgeManager`, `ItemStats` e a UI (`scenes/ui/`, `ui/`) não foram alterados. `SkillSystem` em `scripts/skills/` também ficou intacto: o `PlayerController` sincroniza mana e cobra fúria nas habilidades configuradas.
- Teste headless em `tests/test_combate_v99.gd`.

## Itens avançados v99
- Estende `ForgeSys` e `EquipSys` com Pedra Encaixada (`pd` 0–5, chance de falha e RNG semeável), Bênção com Selo Sagrado (0–4), polimento/qualidade com Jade + Fragmentos Espirituais, refino espiritual (atk/def/vida/vel até 20), fragmentos de item (Menor/Médio/Maior), grau do item (0–5) e fusão de 3 gemas iguais para o grau seguinte.
- Tabelas em `data/itens_avancados.json`. `data/blessing.json` passa a máximo 4; grau 2 das gemas reusa os bônus de `data/gem_variants.json`. Gemas grau 1 continuam nas chaves antigas (`dragao`, `fenix`, `tartaruga`, `furia`).
- A fórmula base `(base + 8% * base * plus + flat * plus) * mult_evo` permanece em `item.stats`. Os bônus avançados entram em `ForgeSys.effective_stats`, usado por `EquipSys.get_total_stats`.
- Saves antigos sem os campos novos recebem defaults; `SaveManager` em `scripts/core/` não foi alterado porque já preserva chaves extras do item e materiais numéricos.
- Teste headless em `tests/test_itens_avancados_v99.gd`.

## Equipamentos e personagem v99
- Integra o sistema de equipamentos e personagem ao mapa v99: 5 classes (`warrior`, `trojan`, `archer`, `taoist`, `ninja`), sem Monk. Saves com `monk`/`monge` migram para `warrior`.
- 15 slots: capacete, armadura, arma, secundaria, colar, anel, pulseira, botas, acessorio + extras asas, montaria, reliquia, mascote, cinto, luvas. Aliases antigos (`elmo`, `escudo`) continuam válidos.
- Raridades 0–8 com `mult_evo` em `data/items.json`: 1.00, 1.12, 1.25, 1.40, 1.55, 1.75, 2.00, 2.30, 2.70. Nomes legados (`comum`…`lendario`, `refinado`, `unico`, `divino`) mapeiam para esses níveis.
- Fórmula única de atributo: `(base + 8% * base * plus + flat * plus) * mult_evo`. `plus` é o refino da forja; `8%*plus` vale 8% do base por nível; `flat` vem do item ou do slot; `mult_evo` é o multiplicador da raridade/evolução.
- `ForgeSys` deixa o bônus provisório de +12% por nível e passa a recalcular stats com essa fórmula. Refino, soquetes, gemas e persistência da forja permanecem.
- `EquipSys` valida classe/slot, soma os 15 slots, persiste equipamento + classe + itens (raridade, plus, soquetes) pelo `SaveManager` e mantém a API antiga (`equip`, `unequip`, `get_total_stats`, `save`).
- Teste headless em `tests/test_equipamentos_v99.gd`.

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
