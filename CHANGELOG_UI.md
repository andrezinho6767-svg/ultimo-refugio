<<<<<<< HEAD
# Changelog UI — painéis Oficina e Herói

Branch: `cursor/ui-paineis-funcionais`  
Base: `cursor/integracao-lobby-forja-economia-e6e7`

Este arquivo registra só o trabalho de UI desta branch. O `CHANGELOG.md` principal não foi alterado.

## O que foi feito

- Os botões **LOJA** e **HERÓI** do Lobby (barra superior e medalhões `Tab_loja` / `Tab_heroi`) passam a abrir os painéis certos.
- **LOJA** abre a Oficina com as abas **Pedras**, **Gemas** e **Materiais**.
- **HERÓI** abre o painel Herói, reusando `CharacterEquipment`.
- Cada painel tem **Voltar**, fecha com **ESC** e o mesmo botão do Lobby fecha o painel aberto.
- Abrir de novo o mesmo painel reaproveita a instância; abrir o outro fecha o anterior. Não ficam painéis duplicados.
- A navegação interna da Oficina troca o conteúdo da grade, marca a aba ativa e atualiza o rótulo `OficinaAbaAtiva`.
- Fundo dos painéis com alpha **0.7** (~30% transparente), centralizado em `themes/painel_overlay.tres`. O painel Herói reaplica esse fundo porque o binder visual antigo insiste em 0.30 no `CharacterEquipment`.
- Compra na Oficina usa `EconomyManager.buy_shop_item` quando o item existe no catálogo. Fusão de pedras/gemas chama `ForgeSys` quando o método existe.

## Arquivos tocados

- `scenes/lobby/Lobby.tscn` — nó `LobbyPainelRouter`
- `scenes/ui/Oficina.tscn` — cena do painel Oficina
- `scenes/ui/Heroi.tscn` — cena do painel Herói
- `scenes/ui/validate_oficina_heroi.gd` — validação headless
- `scenes/ui/capture_oficina_heroi.gd` — captura dos painéis
- `scripts/ui/LobbyPainelRouter.gd` — ligação dos botões, abrir/fechar, sem duplicata
- `scripts/ui/OficinaPanel.gd` — layout, abas e ações da Oficina
- `scripts/ui/OficinaCatalogo.gd` — catálogo visual de Pedras, Gemas e Materiais
- `scripts/ui/HeroiPanel.gd` — overlay do Herói com tema 0.7
- `scripts/ui/PainelTema.gd` — leitura do Theme/StyleBox compartilhado
- `themes/painel_overlay.tres` — StyleBoxFlat com alpha 0.7
- `CHANGELOG_UI.md` — este registro

Não foram alterados `scripts/systems/`, `data/` nem `project.godot`.

## Como testar

1. Abrir o projeto no Godot 4.8 e rodar `scenes/lobby/Lobby.tscn` (ou o fluxo normal até o Lobby).
2. Clicar em **LOJA**: deve abrir a Oficina na aba Pedras, com o altar ainda visível atrás do painel translúcido.
3. Clicar em **Gemas** e **Materiais**: a grade e o rótulo da aba ativa devem mudar; a aba selecionada fica destacada.
4. Clicar em **Voltar** ou **ESC**: a Oficina fecha e o Lobby permanece.
5. Clicar em **HERÓI**: abre o painel de personagem. **Voltar** / **ESC** fecham.
6. Clicar de novo no mesmo botão com o painel aberto: o painel fecha, sem segunda cópia.
7. Validação headless:

```bash
godot --headless --path . --check-only --script res://scripts/ui/OficinaPanel.gd
godot --headless --path . --check-only --script res://scripts/ui/HeroiPanel.gd
godot --headless --path . --check-only --script res://scripts/ui/LobbyPainelRouter.gd
godot --headless --path . -s res://scenes/ui/validate_oficina_heroi.gd
```

Resultado desta branch: scripts novos com parse OK; `validate_oficina_heroi.gd` → 58 pass, 0 fail. O `--check-only --quit` do projeto ainda lista erros antigos fora desta tarefa (`QuantityPanel`, `MissoesManager`, `HabilidadesManager`).

8. Captura (precisa de display):

```bash
godot --path . -s res://scenes/ui/capture_oficina_heroi.gd
```

## O que falta

- A Loja antiga em texto (`LobbyTabs` aba `loja`) deixa de abrir pelo botão **LOJA**, que agora entra na Oficina. Mercado, Loteria e Moedas continuam nas rotas já existentes do Lobby.
- Pedras +6 a +12 não estão no catálogo da loja (`EconomyManager`); o botão Comprar fica desligado nesses itens.
- Gemas não têm oferta de compra no `EconomyManager`; a aba mostra quantidade e fusão.
- Venda de materiais/pedras/gemas não tem API em `EconomyManager`. O botão Vender informa essa pendência e não altera o save.
- Sub-abas visuais da referência (`Mercado | Oficina | Loteria | Moedas`) não foram recriadas; a Oficina abre direto nas três abas pedidas.
- Ícones de `frag_menor`, `frag_medio` e `frag_maior` podem cair no fallback do `IconCatalog` se a arte não existir.
- Não há autoload novo: o roteador vive na cena do Lobby, sem mudança em `project.godot`.

## Blockers

Nenhum blocker impede abrir, trocar abas e fechar os painéis. As pendências acima são de sistema/economia, fora das pastas permitidas nesta tarefa.
=======
# Changelog de UI — Último Refúgio

Registro das mudanças visuais. O changelog principal do projeto permanece em `CHANGELOG.md`.

## Painel Herói

- Nova cena isolada `scenes/ui/HeroPanel.tscn` com subcenas em `scenes/ui/hero/` para a ficha de combate, a seleção de classe e o quadro de equipamentos.
- Layout alinhado à referência `docs/referencias/p4_heroi_personagem.png` (o arquivo `docs/referencias/ui_prints/05_heroi_personagem.png` ainda não está nesta base): ficha à esquerda, classes e slots no centro, ações à direita.
- Ficha de combate com Poder de Batalha e grupos Sobrevivência, Ofensivo, Mobilidade e Progresso, todos com valores placeholder.
- Quinze slots visuais (capacete, armadura, cinto, luvas, botas, arma, secundária, colar, anel, pulseira, asas, montaria, relíquia, mascote, acessório) e poses Auto / Parado / Andar / Atacar / Habilidade.
- Seleção de classe com seis cartões (Guerreiro, Troiano, Arqueiro, Taoísta, Ninja, Monge), navegação anterior/próxima e prévia do retrato.
- Sub-abas Personagem, Habilidades e Trajes. Habilidades e Trajes mostram só a estrutura visual.
- Fundo do painel com cerca de 30% de transparência (alpha 0.70). Reutiliza o tema compartilhado quando existir (`PainelTema` / `themes/painel_overlay.tres` na branch da Oficina; senão `PanelTheme`). Botão Fechar e ESC ocultam o painel.
- Sem lógica de systems: valores placeholder, e os botões só emitem sinais.
- Pontos de ligação para systems: `apply_combat_sheet`, `apply_equipment`, `apply_class_state`, `select_section`, `select_slot`, `preview_class`, `open`, `close`; sinais `closed`, `section_changed`, `class_previewed`, `class_confirm_requested`, `slot_selected`, `pose_selected`, `stat_focused`, `equip_best_requested`, `unequip_all_requested`, `evolution_tree_requested`.
- `scripts/ui/HeroPanelFactory.gd` abre e fecha o overlay. O Lobby ainda não instancia este painel, para não colidir com o trabalho das abas e da Oficina.
- Validação em `scenes/ui/validate_hero_panel.gd` e captura em `scenes/ui/capture_hero_panel.gd`.
>>>>>>> 05e59fc (Preparar o painel Herói com ficha, slots e seleção de classe)
