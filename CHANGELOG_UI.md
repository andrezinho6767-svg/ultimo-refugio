# Changelog UI — Último Refúgio

Registro só de interface. O CHANGELOG principal do projeto permanece em `CHANGELOG.md`.

## Painel Forja

Estrutura base visual do painel de Forja, isolada para ligação posterior. Não abre pelo Lobby nesta entrega.

### O que entrou
- Cena `res://scenes/ui/forja/ForjaPanel.tscn` com cinco seções: **Aprimorar (+)**, **Gemas**, **Bênção**, **Qualidade/Polimento** e **Refino**.
- Navegação por abas, teclas 1–5 e setas. A aba ativa fica com borda dourada.
- Layout comum: slot do item alvo, slots de insumo da seção, botões de ação placeholder e contadores de materiais.
- Fundo do casco com alpha **0.70** (~30% de transparência). Tema próprio em `res://themes/forja_panel_theme.tres`. Unificar depois com o tema compartilhado dos outros painéis, se a diretriz visual pedir o mesmo valor.
- Fechar pelo botão **Fechar** ou Esc. O painel oculta e emite `closed`; não troca de cena.
- Placeholders de item e materiais para a cena abrir sozinha. `set_target_item` e `set_material_counts` substituem esses valores.

### Arquivos
- `scenes/ui/forja/ForjaPanel.tscn`
- `scenes/ui/forja/ForjaSlot.tscn`
- `scenes/ui/forja/ForjaPanelPreview.tscn`
- `scenes/ui/forja/forja_preview.gd`
- `scenes/ui/forja/validate_forja_panel.gd`
- `scenes/ui/forja/capture_forja_panel.gd`
- `scripts/ui/forja/forja_panel.gd`
- `scripts/ui/forja/forja_slot.gd`
- `scripts/ui/forja/forja_theme.gd`
- `scripts/ui/forja/forja_icons.gd`
- `scripts/ui/forja/forja_catalog.gd`
- `scripts/ui/forja/forja_factory.gd`
- `themes/forja_panel_theme.tres`

A Forja antiga (`scenes/forge/Forge.tscn`, `ui/forja/`, Altar) permanece intacta. A seção **Gemas** desta Forja encaixa gema no item; a aba Gemas da Oficina continua sendo compra/fusão e não foi reaproveitada.

### API para systems
Sinais:
- `action_requested(section: String, action: String)`
- `section_changed(section: String)`
- `opened()`
- `close_requested()`
- `closed()`
- `target_slot_pressed()`
- `input_slot_pressed(slot_id: String)`
- `gem_chosen(gem_id: String, grade: int)`
- `refine_attr_chosen(attr_id: String)`

Métodos:
- `open(section: String = "")`
- `close()` / `fechar()`
- `setup_as_overlay(host: Node)`
- `set_section(section: String)` / `get_section()`
- `set_target_item(item: Dictionary)` / `clear_target_item()` / `get_target_item()`
- `set_material_counts(counts: Dictionary)` / `get_material_counts()`
- `set_input_slot(slot_id: String, data: Dictionary)` / `clear_input_slot(slot_id: String)`
- `set_status(text: String, ok: bool = true)`
- `set_action_enabled(section: String, action: String, enabled: bool)`
- `get_selected_gem()` / `get_selected_refine_attr()`

Ações emitidas:
- `aprimorar`: `aprimorar`, `fundir_pedras`, `escolher_item`
- `gemas`: `abrir_soquete`, `encaixar_gema`, `remover_gema`, `escolher_item`
- `bencao`: `abencoar`, `escolher_item`
- `qualidade`: `polir`, `escolher_item`
- `refino`: `refinar`, `escolher_item`

Chaves úteis de `set_target_item`: `nome`, `forge` ou `plus`, `raridade`, `qualidade`, `bencao`, `sockets`, `gems`, `espiritual` (`atk`/`def`/`vida`/`vel`), `glyph`, `icone`.

Chaves úteis de `set_material_counts`: `ouro`, `jade`, `frag`, `selo`, `perola`, `broca`, `essencia`, `pedra_1`…`pedra_12`, `dragao`/`fenix`/`tartaruga`/`furia` e `*_g0`…`*_g2`.

### Como ligar ao Lobby depois
Não há ligação nesta branch. O painel deve ir para um `CanvasLayer` acima do HUD do Lobby. Quando o Lobby puder abrir o painel:

```gdscript
const ForjaFactory := preload("res://scripts/ui/forja/forja_factory.gd")

func abrir_forja(host: Node) -> void:
	var camada := host.get_node_or_null("ForjaLayer") as CanvasLayer
	if camada == null:
		camada = CanvasLayer.new()
		camada.name = "ForjaLayer"
		camada.layer = 30
		host.add_child(camada)
	var painel := ForjaFactory.open_overlay(camada, "aprimorar")
	if painel == null:
		return
	painel.action_requested.connect(_on_forja_acao)
	painel.closed.connect(_on_forja_fechada)
	painel.set_target_item(item_atual)
	painel.set_material_counts(saldos)

func _on_forja_acao(section: String, action: String) -> void:
	# Systems validam custo, aplicam o resultado e devolvem o estado.
	pass

func _on_forja_fechada() -> void:
	pass
```

`ForjaFactory.close_overlay(host)` fecha o painel já aberto.

### Como testar
```
godot --headless --path . --script res://scenes/ui/forja/validate_forja_panel.gd
godot --path . --scene res://scenes/ui/forja/ForjaPanelPreview.tscn
godot --path . --script res://scenes/ui/forja/capture_forja_panel.gd -- /opt/cursor/artifacts
```

### Referências
- `docs/referencias/p7_forja_espiritual.png` (abas, item, ações)
- `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md` §3.3 a §3.8 e §12 (Ferreiro)
- Ícones já existentes em `ui/icons/r/`

### Pendências
- Ligar ao Lobby e aos botões Forjar / aba FORJA.
- Ligar `action_requested` a ForgeSys, BencaoManager, QualidadeManager e RefinoManager.
- Unificar o tema com os outros painéis.
- Trocar placeholders por inventário real.
