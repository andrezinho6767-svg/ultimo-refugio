# Changelog de UI — Último Refúgio

Registro das frentes visuais. O changelog principal do projeto continua em `CHANGELOG.md`.

## Painel Loja/Mercado

Estrutura base isolada do painel da Loja. Não liga o Lobby, não altera `scripts/systems/`, `data/` nem `project.godot`. A cena antiga `scenes/ui/Shop.tscn` permanece como estava, para o fluxo atual do Lobby continuar abrindo a loja legada.

### O que entrou
- Painel overlay `scenes/ui/loja/LojaMercadoPanel.tscn` com abas **Mercado**, **Oficina**, **Loteria** e **Moedas**. A aba ativa fica destacada.
- Aba **Oficina** é só atalho: emite `open_workshop_requested`. Não importa nem edita arquivos da Oficina.
- Aba **Mercado**: grade de cards reutilizáveis (`LojaItemCard`) com nome, preço e ícone placeholder; botões **Comprar** e **Vender** emitem `buy_requested(item_id)` e `sell_requested(item_id)`.
- Aba **Loteria**: quatro caixas placeholder e botão **Sortear** (`lottery_draw_requested`).
- Aba **Moedas**: saldos, pacotes e conversões placeholder (`currency_pack_requested`, `currency_convert_requested`).
- Contadores de Ouro, Cristais, Jade e Pontos Espirituais via `set_currencies(dict)`.
- Fundo do painel com alpha **0.70** (~30% de transparência) em `themes/loja_mercado_theme.tres` e `scripts/ui/loja/loja_theme.gd`. Esse tema é próprio da Loja e deve ser unificado depois com o tema compartilhado dos outros painéis.
- Fechar pelo botão **Fechar** ou ESC (`close_requested`, `closed`).

### Arquivos
- `scenes/ui/loja/LojaMercadoPanel.tscn`
- `scenes/ui/loja/LojaItemCard.tscn`
- `scenes/ui/loja/LojaPreview.tscn`
- `scripts/ui/loja/loja_mercado_panel.gd`
- `scripts/ui/loja/loja_item_card.gd`
- `scripts/ui/loja/loja_catalog.gd`
- `scripts/ui/loja/loja_theme.gd`
- `scripts/ui/loja/loja_factory.gd`
- `scripts/ui/loja/loja_preview.gd`
- `themes/loja_mercado_theme.tres`
- `scenes/ui/validate_loja_mercado.gd`
- `scenes/ui/capture_loja_mercado.gd`

### Como testar
```
godot --headless --path . --script res://scenes/ui/validate_loja_mercado.gd
godot --path . --scene res://scenes/ui/loja/LojaPreview.tscn
```

### Como ligar ao Lobby (depois, em outra frente)
Não conectar neste PR. Quando a integração for feita:

1. Instanciar `res://scenes/ui/loja/LojaMercadoPanel.tscn` (ou `LojaFactory.open_overlay(host)`).
2. Chamar `setup_as_overlay(host)`.
3. Alimentar `set_currencies({...})`, `set_market_items([...])` e `set_sell_items([...])`.
4. Conectar:
   - `buy_requested(item_id)` / `sell_requested(item_id)` aos systems de economia/loja
   - `open_workshop_requested` para abrir o painel da Oficina
   - `lottery_draw_requested(box_id)` à Loteria
   - `currency_pack_requested(pack_id)` / `currency_convert_requested(conversion_id)` às moedas
   - `closed` para limpar o overlay
5. Trocar o atalho atual de `Shop.tscn` só nessa integração, sem misturar com as outras branches de painéis.

### Pendências
- Ligar systems (compra, venda, sorteio, pacotes, conversão).
- Ícones reais no lugar dos glyphs placeholder.
- Unificar o tema da Loja com o tema compartilhado quando as outras frentes fecharem.
- Substituir a loja legada `Shop.tscn` depois da ligação ao Lobby.
