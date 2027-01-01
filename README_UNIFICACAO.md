# Unificação — Último Refúgio

Guia curto da consolidação dos painéis. O detalhe, o status por sistema e o checklist estão em `STATUS_UNIFICACAO.md`.

Esta preparação não altera código do jogo. O mapa oficial continua em `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. A pasta `docs/mapa/` não existe.

## Organização

A base atual é `cursor/integracao-lobby-forja-economia-e6e7`. Os painéis novos estão em branches separadas:

| Frente | Branch | Onde está o painel |
|---|---|---|
| Oficina e roteador do Lobby | `cursor/ui-paineis-funcionais` | `scenes/ui/Oficina.tscn`, `scripts/ui/LobbyPainelRouter.gd` |
| Herói | `cursor/ui-painel-heroi` | `scenes/ui/hero/`, `scripts/ui/HeroPanel.gd` |
| Loja | `cursor/ui-loja` | `scenes/ui/loja/`, `scripts/ui/loja/` |
| Forja | `cursor/ui-forja` | `scenes/ui/forja/`, `scripts/ui/forja/` |
| Mochila | `cursor/ui-mochila` | `scenes/ui/mochila/`, `scripts/ui/mochila/` |
| Habilidades | `cursor/ui-habilidades` | `scenes/ui/habilidades/`, `scripts/ui/habilidades/` |
| Modos | `cursor/ui-modos-jogo` | `scenes/ui/modos/`, `scripts/ui/modos/` |

A Forja antiga segue em `scenes/forge/Forge.tscn` e `ui/forja/`. Os managers ficam em `scripts/systems/`. O autoload da forja chama-se `ForgeSys`.

A estrutura de pastas proposta para depois do merge está na seção E do status.

## Abrir e testar

1. Godot 4.8, renderer Forward+.
2. Importar a pasta do projeto.
3. A cena principal é `scenes/MainMenu.tscn`. O Lobby é `scenes/lobby/Lobby.tscn`.

Parse de um script:

```bash
godot --headless --path . --check-only --script scripts/ui/LobbyPainelRouter.gd
```

Validação da Oficina e do Herói, depois do merge do #57:

```bash
godot --headless --path . -s res://scenes/ui/validate_oficina_heroi.gd
```

Os outros validates estão listados na seção F do status. No Lobby, JOGAR, HERÓI, ITENS, LOJA e FORJA precisam abrir um painel cada, e ESC precisa fechar.

## Ligar um painel novo ao Lobby

1. O painel expõe `setup_as_overlay(host)` e um sinal de fechar (`closed` ou `close_requested`).
2. O Lobby instancia o painel só no clique, dentro de um `CanvasLayer`, e guarda a instância para não duplicar.
3. O botão do Lobby chama o roteador. Hoje o roteador do #57 só abre Oficina e Herói (`open_oficina`, `open_heroi`).
4. LOJA abre a Loja. A aba Oficina da Loja emite `open_workshop_requested` e o roteador abre a Oficina.
5. O painel não grava o save. Ele emite o pedido (`buy_requested`, `action_requested`, `item_equip_requested`, `skill_upgrade_requested`, `mode_selected`) e o adaptador chama o manager. A tabela está na seção G do status.
6. Fechar e ESC escondem o painel e deixam o altar visível.

## Tema, referências e mapa

- Tema candidato a único: `themes/painel_overlay.tres` e `scripts/ui/PainelTema.gd`, alpha 0.70. O tema antigo `ui/theme/panel_theme.gd` usa 0.30.
- Prints de referência: `docs/referencias/` (`p1` a `p8`). O inventário completo está na seção C do status.
- Mapa do jogo: `docs/Ultimo-Refugio_Mapa-Completo-Sistemas.md`. As cores de feito e falta só entram nesse arquivo no fim da unificação, sem reescrever as regras.

## Próximos passos

A ordem está no checklist do topo de `STATUS_UNIFICACAO.md`. Em resumo: congelar os SHAs, decidir os PRs #17 e #20, mesclar o #57 e corrigir o alpha do Herói, unificar o tema, mesclar Herói, Loja, Forja e os outros painéis, ligar cada sinal ao manager, validar o Lobby e só então aplicar o status no mapa.
