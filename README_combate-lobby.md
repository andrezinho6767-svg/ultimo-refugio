# Último Refúgio — Visual de combate e lobby

Pacote de acabamento visual para o combate em ondas e o lobby, no mesmo estilo da Forja
(tema `ui/forja/tema_forja.tres`, `EstiloForja`, `MolduraForja`, `RodapeForja`, fontes Cinzel e Alegreya Sans, copiados sem alteração).
Escrito em GDScript tipado para Godot 4.3. Segue o `CONTRATO_GAMEPLAY.md`.

**Não copie o `project.godot` deste pacote sobre o do jogo.** Ele só serve para rodar as demos.

## 1. Instalação

1. Copie para a raiz do projeto as pastas `visual/` e `ui/`. Se `ui/forja/` já existir (pacote da Forja), mantenha a que já está lá: os arquivos são os mesmos.
2. Não é preciso registrar autoload novo. O pacote usa o autoload **ObjectPool** do jogo quando ele existe.
3. Abra o projeto uma vez no editor para registrar as classes globais (`EfeitosInimigo`, `HudJogador` etc.).

Demos: `demo/demo_combate.tscn` e `demo/demo_lobby.tscn`. Na demo de combate: 1 dano, 2 crítico, 3 matar (dissolve), 4 próxima onda, 5 onda limpa, 6 combo +1, 7 impacto com tremor, 8 golpe com rastro, 9 vida baixa. Na demo do lobby: P alterna o pronto da Bia, F alterna fundo shader / diorama 3D.

## 2. Pool (ObjectPool)

`visual/combate/efeitos_pool.gd` (`EfeitosPool`) usa `/root/ObjectPool`:
- chama `acquire(scene, parent)` (nome real do autoload) ou `get(scene)`, se existir;
- devolve com `release(node)`.

Não há pool próprio e o `pool_objetos.gd` do pacote do mapa não é usado. Sem o autoload (demos), instancia e usa `queue_free()`.
As cenas de efeito voltam sozinhas ao pool ao terminar e implementam `_ao_sair_do_pool()` / `_ao_voltar_ao_pool()`.

```gdscript
EfeitosPool.faisca(self, posicao_do_impacto)          # cor opcional
var r := EfeitosPool.rastro(self, espada)             # depois: r.parar()
var f := EfeitosPool.obter(self, EfeitosPool.CENA_LOOT, self)
EfeitosPool.devolver(self, f)
```
Para pré-aquecer: `ObjectPool.prewarm(EfeitosPool.CENA_FAISCA, 16)`.

## 3. Combate

| Peça | Arquivos | API |
|---|---|---|
| Efeitos do inimigo | `visual/combate/efeitos_inimigo.tscn/.gd` | `piscar_dano(intensidade := 1.0)`, `morrer(duracao := -1.0)` (aguardável), `morrer_com_copia()`, `atualizar_tipo()`, `definir_contorno(tipo)`, `reiniciar()`. Sinais `flash_terminou`, `dissolve_terminou`. |
| Faísca de impacto | `visual/combate/faisca_impacto.tscn/.gd` | `disparar(cor)` |
| Rastro de golpe | `visual/combate/rastro_golpe.tscn/.gd` | `iniciar(seguir: Node3D)`, `parar()`; exporta `ponto_base`, `ponto_ponta` |
| Tremor + hitstop | `visual/combate/impacto_camera.tscn/.gd` | `tremer(intensidade)`, `hitstop(duracao, escala)`, `impacto(intensidade, com_hitstop)`; funciona com Camera3D e Camera2D |
| Números de dano | `visual/combate/estilo_numero_dano.gd` | `EstiloNumeroDano.observar(pai)`, `proximo_tipo(kind, is_crit)`, `estilizar(no, kind, is_crit)` |
| Aura elite/chefe | `visual/combate/aura_elite.tscn/.gd` | `configurar("elite"/"chefe")` |
| Feixe de loot | `visual/combate/feixe_loot.tscn/.gd` | `configurar(raridade)`, `configurar_item(item)`, `coletar()` |
| Shaders | `visual/combate/shaders/*.gdshader` | flash/rim, dissolve, contorno, faísca, rastro, aura, feixe, brilho no chão |

### EfeitosInimigo
Adicione `efeitos_inimigo.tscn` como **filho do inimigo**. Ele se conecta sozinho aos sinais `damaged(amount, is_crit)` e `died(enemy)` e lê `is_elite` / `is_boss`:
- normal: contorno escuro fino + rim discreto;
- elite: contorno e rim bronze/dourado + aura dourada (substitui o modulate dourado antigo);
- chefe: contorno vermelho + aura vermelha. A escala x1.5 do chefe não é alterada.

Flash: `material_overlay` com shader aditivo. Contorno: casco invertido no `next_pass` de uma cópia do material (materiais compartilhados não são alterados).

Morte (o `die()` do jogo chama `queue_free()`):
- **Opção A** — dissolver o próprio inimigo antes de liberar:
  ```gdscript
  func die() -> void:
      died.emit(self)
      var ef := get_node_or_null("EfeitosInimigo") as EfeitosInimigo
      if ef:
          ef.fantasma_ao_morrer = false
          await ef.morrer()
      queue_free()   # ou ObjectPool.release(self)
  ```
- **Opção B** — não mexer no `die()`: ao receber `died`, o EfeitosInimigo cria uma cópia visual das malhas na cena atual e dissolve a cópia (padrão `fantasma_ao_morrer = true`).

Se o inimigo volta do ObjectPool, chame `reiniciar()` (ou deixe o callback `_ao_sair_do_pool` do inimigo chamar).

### Números de dano
O `DamageNumber` do jogo **não é substituído** e a assinatura continua `spawn(parent, pos, amount, is_crit := false, kind := "normal")`.
Uma vez, no início do combate:
```gdscript
EstiloNumeroDano.observar(get_tree().current_scene)   # ou o pai usado no spawn
```
Os Label3D/Label novos recebem fonte Cinzel, contorno e cor por tipo (normal, critico, cura, jogador, veneno, e extras fogo e combo), com pop de escala e arco.
O tipo é lido dos metadados `kind` / `is_crit` se o DamageNumber os gravar. Se não gravar, chame `EstiloNumeroDano.proximo_tipo(kind, is_crit)` logo antes do `spawn`, ou o tipo é deduzido pela cor/texto.
Se o DamageNumber já anima posição, use `EstiloNumeroDano.animar_movimento = false` para evitar duas animações somadas.

## 4. HUD

| Peça | Arquivos | API |
|---|---|---|
| HUD do jogador | `ui/hud/hud_jogador.tscn/.gd` | `definir_vida(a, m)`, `definir_mana(a, m)`, `definir_xp(a, m, nivel)`, `definir_recarga(slot, restante, total)`, `definir_habilidade(slot, simbolo, tecla)` (símbolos ou ícones: espada, chama, escudo, cura, veneno, raio, arco), `add_buff(id, dados)`, `remove_buff(id)`, `vincular_skill_controller(sc)` |
| Slot de habilidade | `ui/hud/slot_habilidade.tscn/.gd` | `definir_icone`, `definir_simbolo`, `definir_tecla`, `definir_recarga(restante, total)`, `pronto()` |
| Skin da SkillBar existente | `ui/hud/skin_skill_bar.gd` | `SkinSkillBar.aplicar(barra)` |
| Shader de recarga radial | `ui/hud/shaders/recarga_radial.gdshader` | uniforme `progresso` (1 = acabou de usar, 0 = pronto), `brilho_pronto`, `circular` |
| Buffs | `ui/hud/linha_buffs.tscn/.gd` | `add_buff(id, dados)`, `remove_buff(id)`, `limpar()`, `vincular(buff_manager)`; sinal `buff_expirou(id)` |
| Banner de onda | `ui/hud/banner_onda.tscn/.gd` | `ao_wave_started(wave, is_boss)`, `ao_wave_cleared(wave)`, `mostrar_inicio`, `mostrar_limpa`, `mostrar_texto` |
| Contador de combo | `ui/hud/contador_combo.tscn/.gd` | `show_combo(n)`, `esconder()` |
| Vinheta de vida baixa | `ui/hud/vinheta_vida_baixa.tscn/.gd` | `definir_vida(a, m)`, `definir_fracao(f)` |
| Botão flutuante | `ui/hud/botao_flutuante.tscn/.gd` | Button comum, estilos BRONZE / FORJA / PERIGO |
| Estilos da UI existente | `ui/hud/estilos_ui_existente.gd` | `estilizar_combo_label`, `estilizar_xp_bar`, `estilizar_mission_list`, `estilizar_reward_popup`, `painel_missoes()` |

Ondas:
```gdscript
wave_manager.wave_started.connect(banner.ao_wave_started)   # (wave: int, is_boss: bool)
wave_manager.wave_cleared.connect(banner.ao_wave_cleared)   # (wave: int)
```
O banner também procura sozinho o autoload `/root/WaveManager`.

SkillBar: a lógica continua sendo do jogo. `SkinSkillBar.aplicar(barra)` troca os StyleBoxes dos 3 botões pela moldura dourada, esconde o overlay de cooldown desenhado em código e põe por cima um ColorRect com o shader radial, copiando a `fracao` do overlay original a cada quadro. Se preferir usar os slots do HUD, desligue `mostrar_slots` no HUD ou esconda a SkillBar.

Combo: chame `contador.show_combo(n)` quando o Combo mudar. Ele também tenta se conectar a sinais `combo_changed`/`combo_updated`/`changed` do autoload `Combo`, se existirem. Para o `combo_label.gd` existente: `EstilosUiExistente.estilizar_combo_label(label)`.

Buffs: `dados` aceita `nome`, `duracao` (sai sozinho ao terminar), `icone`, `simbolo`, `cor`, `pilhas`.

## 5. Lobby

| Peça | Arquivos | API |
|---|---|---|
| Tela de lobby | `visual/lobby/tela_lobby.tscn/.gd` | `definir_jogadores(lista)`, `definir_jogador(i, dados)`, `definir_pronto(i, pronto)`, `definir_pode_iniciar(v)`, `obter_espaco_missoes()`, `definir_status(texto)` |
| Fundo animado | `visual/lobby/fundo_lobby.tscn/.gd` + shader | `intensidade_brasa`, `densidade_fagulhas` |
| Diorama de fogueira | `visual/lobby/diorama_fogueira.tscn/.gd` | `definir_intensidade(v)` |

Sinais da tela: `iniciar_pressionado`, `loja_pressionado`, `forja_pressionado`, `bolsa_pressionado`, `pronto_alternado(pronto)`.
Cada jogador é um dicionário `{"nome", "classe", "pronto", "anfitriao"}`. O botão Iniciar fica desabilitado enquanto nem todos estiverem prontos ou se `pode_iniciar` for falso.
`obter_espaco_missoes()` devolve um VBoxContainer no painel da esquerda para colocar o `mission_list` existente.
Export `fundo`: SHADER (padrão), DIORAMA_3D (fogueira em SubViewport) ou NENHUM (usa o fundo da cena do lobby).

## 6. Observações

- Testado no Godot 4.3 com o renderizador GL Compatibility (OpenGL). SSAO não existe nesse renderizador; o pacote não depende dele.
- Os inimigos, o jogador e os números das demos são simulados; nada da lógica do jogo foi incluído.
- Contorno por `next_pass` funciona em malhas 3D. Inimigos 2D (Sprite2D) recebem só o flash se tiverem material, e o modulate dourado é limpo em elite/chefe.
- O dissolve troca o material por um shader próprio que copia cor e textura de materiais StandardMaterial3D/ORM. Materiais com shader próprio aparecem com a cor base padrão durante o dissolve.
