# Changelog de UI — Último Refúgio

Registro das frentes visuais. Não substitui o `CHANGELOG.md` principal.

## Painel Mochila

Estrutura base isolada do painel de Mochila / Inventário (Bag). Não altera o Lobby, o overlay antigo `Bag.tscn` nem a lógica de `scripts/systems/`.

### O que entrou
- Cena `scenes/ui/mochila/MochilaPanel.tscn` com grade de slots, filtros e área de detalhe.
- Slot reutilizável `scenes/ui/mochila/MochilaSlot.tscn` com estado vazio, ocupado e selecionado.
- Filtros **Todos**, **Equipamentos**, **Consumíveis** e **Materiais** (gemas entram em Materiais).
- Detalhe do item selecionado com botões placeholder **Equipar**, **Desequipar** e **Quebrar**.
- Fundo do painel com ~30% de transparência (`alpha 0.70`) em tema próprio.
- Preview isolado em `scenes/ui/mochila/MochilaPreview.tscn`.
- Slots e detalhe usam ícones já existentes em `assets/icons` / `ui/icons` via `IconCatalog`, com glifo de fallback.

### Tema próprio (unificar depois)
- `scripts/ui/mochila/mochila_theme.gd` e `themes/mochila_theme.tres`.
- Não usa `ui/theme/panel_theme.gd` nem `themes/main_theme.tres`, para não conflitar com a frente de painéis funcionais.
- Quando o tema compartilhado fechar o valor comum de transparência, unificar este recurso com ele.

### API para systems / Lobby (ainda não ligada)
Métodos:
- `set_items(items: Array)` — popula a grade com dicionários no formato do inventário (`uid`, `nome`, `categoria`, `slot`, `raridade`, `forge`, `quantidade`, `stats`, `equipado`).
- `select_item(id)`, `set_filter(filter_id)`, `open_panel()`, `close_panel()`.
- `get_selected_id()`, `get_selected_item()`, `get_items()`, `get_filter()`.

Sinais:
- `item_selected(id)`
- `item_equip_requested(id)`
- `item_unequip_requested(id)`
- `item_break_requested(id)`
- `filter_changed(filter_id)`
- `opened` / `closed`

Factory (pronta, sem chamada no Lobby):
- `MochilaFactory.instantiate_panel()`
- `MochilaFactory.open_overlay(host, items = [])`
- `MochilaFactory.close_overlay(host)`

### Como testar
```
godot --headless --path . --script res://scenes/ui/mochila/validate_mochila_panel.gd
godot --path . --scene res://scenes/ui/mochila/MochilaPreview.tscn
```

### Como ligar ao Lobby depois
1. Na aba `mochila` de `ui/lobby/lobby_tabs.gd`, trocar o factory antigo por `res://scripts/ui/mochila/mochila_factory.gd`.
2. Em `open_overlay`, chamar `set_items()` com a lista unificada do inventário (itens + materiais + gemas).
3. Conectar `item_equip_requested` / `item_unequip_requested` / `item_break_requested` aos systems (`ItemEquip`, `EquipSys`, quebra).
4. Conectar `closed` a `close_tab` do Lobby.
5. Unificar o tema de transparência com o recurso compartilhado.

Esta branch **não** faz esses passos, para não cruzar com as frentes de Lobby, Herói e Modos.

### Referências
- `docs/referencias/p5_itens_meuset.png` (aba Bag: grade à esquerda, detalhes à direita).
- `docs/referencias/p6_itens_meuset_equipamentos.png`.
- A pasta `docs/referencias/ui_prints/` não existe nesta base.

### Pendências
- Ligação real com inventário, equipamento e quebra.
- Ícones específicos por uid (hoje o slot resolve pelo slot/raridade/material do catálogo).
- Unificação do tema com os outros painéis.
- Substituição do overlay antigo da aba Mochila.
