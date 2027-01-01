# Changelog UI — painéis Oficina e Herói

Branch: `cursor/ui-paineis-funcionais`  
Base: `cursor/integracao-lobby-forja-economia-e6e7`

Este arquivo registra só o trabalho de UI desta branch. O `CHANGELOG.md` principal não foi alterado.

## Correção do Lobby Altar

A primeira entrega redirecionou o botão **LOJA** para a Oficina e reescreveu cliques da barra/medalhões. Isso desviava o Lobby Altar existente.

O Lobby principal continua sendo `scenes/lobby/Lobby.tscn`: altar 3D, herói, medalhões AR de `LobbyTabs` e HUD já presentes na base. Não há lobby novo nem lobby paralelo. O `LobbyPainelRouter` só abre overlays por cima desse altar.

- **LOJA** voltou a abrir a Loja original (`LobbyTabs.open_tab("loja")`).
- **HERÓI** abre o painel Herói como overlay; Voltar/ESC devolvem o altar.
- A Oficina abre pelos botões já existentes **AbrirOficina** (Forja) e **OficinaBtn** (Mochila), não pelo botão LOJA.
- O altar, os medalhões AR e o HUD permanecem visíveis atrás do painel translúcido.

## Mapeamento botão → painel

| Botão existente | Painel nesta branch | Unificação |
|---|---|---|
| `NavTab_heroi`, `Tab_heroi` | Herói (`scenes/ui/Heroi.tscn`) | Trocar para `HeroPanelFactory` do PR #64 |
| `AbrirOficina`, `OficinaBtn` | Oficina Pedras/Gemas/Materiais | Manter; a Loja do PR #60 deve emitir `open_workshop_requested` e chamar `open_oficina` |
| `NavTab_loja`, `Tab_loja` | Loja original da base | `scripts/ui/loja/loja_factory.gd` do PR #60 |
| `NavTab_forja`, `Tab_ferreiro`, `NavForjar` | Forja do Altar já existente | `scripts/ui/forja/forja_factory.gd` do PR #62 |
| `NavTab_itens`, `Tab_mochila` | Mochila já existente | `scripts/ui/mochila/mochila_factory.gd` do PR #58 |
| `NavTab_jogar`, `Tab_jogar`, `NavLutar` | Modos já existentes | `scripts/ui/modos/modos_jogo_factory.gd` do PR #59 |
| `Tab_habilidades` | Habilidades já existentes | `scripts/ui/habilidades/habilidades_factory.gd` do PR #61 |

As factories dos PRs #58–#62 e #64 **não** foram copiadas para esta branch. O mapa fica em `LobbyPainelRouter.ROTAS_UNIFICACAO`.

## O que foi feito

- Painel Oficina com abas Pedras, Gemas e Materiais, troca de conteúdo e aba ativa visível.
- Painel Herói reusando `CharacterEquipment`, com Voltar/ESC e sem duplicata.
- Fundo alpha **0.7** (~30% transparente) em `themes/painel_overlay.tres`.
- Compra via `EconomyManager.buy_shop_item` quando o item existe no catálogo. Fusão chama `ForgeSys` quando o método existe.

## Arquivos tocados

- `scenes/lobby/Lobby.tscn` — nó invisível `LobbyPainelRouter` sobre o altar existente
- `scenes/ui/Oficina.tscn`, `scenes/ui/Heroi.tscn`
- `scenes/ui/validate_oficina_heroi.gd`, `scenes/ui/capture_oficina_heroi.gd`
- `scripts/ui/LobbyPainelRouter.gd`, `OficinaPanel.gd`, `OficinaCatalogo.gd`, `HeroiPanel.gd`, `PainelTema.gd`
- `themes/painel_overlay.tres`
- `CHANGELOG_UI.md`

Não foram alterados `scripts/systems/`, `data/` nem `project.godot`.

## Como testar

1. Rodar `scenes/lobby/Lobby.tscn`. O altar, os medalhões AR e o HUD devem aparecer como na base.
2. **LOJA** abre a Loja original, não a Oficina.
3. **FORJA** / Ferreiro abre a Forja; **Oficina v99** abre a Oficina nova com as três abas.
4. **HERÓI** abre o painel de personagem sobre o altar.
5. **Voltar** / **ESC** fecham o overlay e devolvem o altar.

```bash
godot --headless --path . --check-only --script res://scripts/ui/OficinaPanel.gd
godot --headless --path . --check-only --script res://scripts/ui/HeroiPanel.gd
godot --headless --path . --check-only --script res://scripts/ui/LobbyPainelRouter.gd
godot --headless --path . -s res://scenes/ui/validate_oficina_heroi.gd
godot --path . -s res://scenes/ui/capture_oficina_heroi.gd
```

Resultado desta correção: parse OK nos scripts novos; `validate_oficina_heroi.gd` → 52 pass, 0 fail.

## O que falta

- Ligar as factories dos PRs #58, #59, #60, #61, #62 e #64 no roteador, sem mudar o visual do altar.
- A Loja do PR #60 deve abrir a Oficina pela aba Oficina (`open_workshop_requested`).
- Pedras +6 a +12 e gemas sem oferta no `EconomyManager`.
- Venda de materiais sem API.
- Ícones de fragmentos de item podem cair no fallback do catálogo.

## Efeito no PR #64

O #64 usa esta branch como base. Depois desta correção, **HERÓI** continua abrindo `Heroi.tscn`. O #64 pode trocar essa rota para `HeroPanelFactory` sem recriar o Lobby. `CHANGELOG_UI.md` segue sendo o arquivo compartilhado que pode conflitar.

## Blockers

Nenhum blocker impede abrir a Oficina pelos botões existentes, abrir o Herói e fechar de volta ao altar.
