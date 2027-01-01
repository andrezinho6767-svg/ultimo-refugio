# Capturas do estado atual da UI

Data: 2027-01-01  
Resolução: 1920×1080  
Cena base: `scenes/lobby/Lobby.tscn` (Lobby Altar original, PR #57 / `cursor/ui-paineis-funcionais`)

Os painéis novos foram abertos como overlay translúcido por cima do altar. Nenhum lobby novo foi criado.

| Arquivo | O que mostra | Origem |
|---|---|---|
| `lobby_altar.png` | Lobby Altar sozinho, com medalhões/botões flutuantes AR e HUD | Lobby original da base / PR #57 |
| `mochila_inventario.png` | Mochila aberta sobre o altar, grade com itens e **Luvas dos Imortais +20** selecionadas | PR #58 · `cursor/ui-mochila` · `mochila_factory.gd` |
| `heroi_stats.png` | Painel Herói na seção Personagem, com ficha de combate e stats | PR #64 · `cursor/ui-painel-heroi` · `HeroPanelFactory` |
| `forja_espiritual.png` | Aba **Forja Espiritual** do Lobby Altar (Refino, Evolução, Compose; mapa §3.8–§3.11) | Lobby original. Não é o painel #62 nem a Forja do Altar |
| `forja_anorma.png` | **Forja Normal** (+1 a +12): painel Forja do PR #62 na seção Aprimorar | PR #62 · `cursor/ui-forja` · `forja_factory.gd` |
| `loja.png` | Loja/Mercado aberta sobre o altar | PR #60 · `cursor/ui-loja` · `loja_factory.gd` |

## Forja Espiritual e “Forja Anorma”

No mapa, **Forja Espiritual** é a roda Compose · Evolução · Refino. A referência `docs/referencias/p7_forja_espiritual.png` mostra essa tela. No repositório ela corresponde à aba `forja_espiritual` do Lobby Altar. O painel novo do PR #62 cobre Aprimorar, Gemas, Bênção, Qualidade e Refino. A Forja do Altar existente é o Ferreiro (+1 a +12).

Não existe tela chamada “Forja Anorma”, “Forja Anormal” ou “Forja Anômala”. O nome real mais próximo é **Forja Normal** (`scripts/ui/ForgeUI.gd`: “Forja Normal (+1 a +12)”), o par da Forja Espiritual. A captura `forja_anorma.png` mostra essa forja no painel #62, seção Aprimorar.

## Outros lobbies

O único lobby/hub jogável é `scenes/lobby/Lobby.tscn`. `LobbyUI.tscn` e `LobbyTabs.tscn` são peças desse altar. `scenes/ui/MochilaForja.tscn` é cena de teste. `MainMenu.tscn` é o menu inicial.

## Como repetir

```bash
godot --path . --display-driver x11 --rendering-driver opengl3 \
  -s res://scenes/ui/tools/capture_estado_atual.gd \
  -- --out=docs/referencias/capturas_estado_atual
```

O script precisa das factories dos PRs #58, #60, #62 e #64 no checkout. Esta branch guarda só as imagens, este README e o script.
