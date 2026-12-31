# Changelog - Último Refúgio 3D

## Compose, evolução, quebra e trajes v99
- Compose continua o plus de +13 a +20 depois do refino +12. O refino +0..+12, a fusão de pedras e a mensagem de máximo +12 permanecem. Custos em `data/compose_evolucao.json`: Pérola do Dragão, Fragmento de Item Maior e ouro `(plus destino) * 60`. Chance padrão 1.0, no mesmo espírito determinístico do refino; se a chance for menor, o RNG semeável do ForgeSys vale e a falha consome materiais sem reduzir o plus.
- O plus do compose entra na fórmula `(base + 8% * base * plus + flat * plus) * mult_evo`. `SaveManager` continua limitando `forge` a 12; os campos `plus` e `compose` preservam +13..+20 e a normalização reconstrói o nível.
- Evolução de raridade: Divino (7, 2.30) → Celestial (8, 2.70) → Ancestral (9, 3.15) → Primordial (10, 3.65). O antigo nível 8 Transcendente vira Celestial e mantém 2.70. O alias `transcendente` e a flag `evoluido` migram saves antigos.
- A primeira evolução (Divino +12 → Celestial) continua custando 1 Essência Celestial, como o `EvolutionSystem` anterior. Ancestral e Primordial têm custos próprios na mesma tabela. Primordial exige +15.
- Quebra de item (`break_item`) usa o desmonte de fragmentos já existente, devolve gemas encaixadas e acrescenta materiais extras por raridade e plus. `dismantle_item` passa pelo mesmo caminho, então o rendimento de fragmentos do raro não muda.
- Trajes ficam numa camada própria (`traje` / `trajes`), fora dos 15 slots. O catálogo une `data/garments.json` e `data/garment_variants.json` em `data/trajes.json`. Bônus entram em `EquipSys.get_total_stats`. Classe incompatível não equipa; a condição `arma+9` da Fênix Dourada só ativa o bônus.
- Saves antigos sem compose, evolução nova ou traje recebem defaults. Teste headless em `tests/test_compose_evolucao_v99.gd`.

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
