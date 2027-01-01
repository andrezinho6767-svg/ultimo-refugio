# Changelog de UI — Último Refúgio

Registro das frentes de interface. Não substitui o `CHANGELOG.md` principal.

## Painel Habilidades

Estrutura base isolada do painel de Habilidades. Não liga o Lobby, não altera systems e não mexe nos outros painéis.

- Cenas novas em `scenes/ui/habilidades/`: painel, seletor de classe, slot e preview.
- Scripts novos em `scripts/ui/habilidades/`: mock local, tema próprio, seletor, slot, painel e factory de overlay.
- Tema próprio em `themes/habilidades_panel.tres` com fundo alpha 0.70 (~30% de transparência). Unificar depois com o tema compartilhado dos outros painéis.
- Seleção de classe própria (Guerreiro, Troiano, Arqueiro, Taoísta, Ninja, Monge). Trocar a classe atualiza os slots. Unificar depois com o seletor do painel Herói.
- Por classe: 4 slots ativos + 1 passiva visualmente distinta (borda violeta).
- Cada habilidade mostra nível 0–3 (texto + 3 marcas) e botão **Upar** placeholder. O botão emite sinal e fica desabilitado no nível 3. Sem lógica de systems.
- Área de detalhe com nome, tipo, nível e descrição. Dados mock locais; nomes das classes e das skills vêm do mapa v99 / `data/habilidades.json`. O 4º slot ativo é placeholder, porque o mapa atual lista 3 ativas + 1 passiva.
- Fechar pelo botão **Fechar** ou ESC. Emite `close_requested`.
- API para systems: `set_class_skills(class_id, skills)`, `set_skill_level(class_id, skill_id, level)`, `set_current_class(class_id)`, `set_skill_points(points)`, sinais `class_selected`, `skill_selected`, `skill_upgrade_requested`, `close_requested`.

### Como abrir o preview

```
godot --path . res://scenes/ui/habilidades/HabilidadesPreview.tscn
```

### Como ligar no Lobby (ainda não aplicado)

```
const Factory := preload("res://scripts/ui/habilidades/habilidades_factory.gd")
var panel := Factory.open_overlay(host)
panel.set_current_class(classe_atual)
panel.set_class_skills(classe_atual, skills_da_classe)
panel.class_selected.connect(_on_habilidade_classe)
panel.skill_upgrade_requested.connect(_on_habilidade_upar)
panel.close_requested.connect(_on_habilidade_fechar)
```

Cada item de `skills` aceita `id`, `nome`, `descricao`, `slot`, `tipo` (`ativa`/`passiva`) e `nivel` (0–3).
