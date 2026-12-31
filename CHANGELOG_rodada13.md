# Changelog — Rodada 13 (Estabilização & Robustez da Beta)
Data: 31/12/2026 (início 00:18 BRT). Base: Rodada 12 Beta.

## 1. Blindagem do Início de Combate & Carregamento Sem Cache `.godot/`
- **Eliminação de 100% das referências globais a `class_name` em 14 scripts críticos** (`SkillSystem.gd`, `BossSpawner.gd`, `CombatDirector.gd`, `DamageNumber.gd`, `Enemy.gd`, `FeedbackService.gd`, `Hero.gd`, `PlayerController.gd`, `SkillBar.gd`, `SettingsUI.gd`, `DuskRiftVFX.gd`, `VisualCharacterSkins.gd`, `VisualSceneBootstrap.gd`, `VisualSceneryBuilder.gd`): todas migradas para `const _Alias := preload("res://...")`.
  - **Causa raiz corrigida**: antes, abrir ou iniciar combate sem `.godot/global_script_class_cache.cfg` atualizado disparava **139 Parse Errors** (`Identifier "VisualBridge"/"KayKitPainterlyApplier"/"ProceduralCharacters" not declared`), quebrando o início do combate. Agora o projeto roda com **0 erros** mesmo sem pasta `.godot/` ou com cache obsoleto da Rodada 11.

## 2. Fallbacks Defensivos de Modelos 3D e Assets Opcionais
- **`VisualCharacterSkins.can_load_glb()`**: nova validação em 4 etapas (existência do `.glb`, existência do `.import`, ausência de `valid=false` e verificação real do `.scn` em `.godot/imported/`) com cache de falhas `_failed_glb_cache`.
  - **Causa raiz corrigida**: eliminados **142 erros C++** (`Cannot open file 'res://.godot/imported/Knight.glb-...scn'`) quando um GLB KayKit estava ausente ou não importado.
- **`VisualSceneryBuilder._load_kaykit_prop()`**: passou a usar `_Skins.can_load_glb(path)`, ativando fallback procedural silencioso para árvores/pedras/props.
- **`PlayerController.load_model()` e `create_fallback_visual()`**:
  - **Causa raiz corrigida**: `load(path).instantiate()` quebrava com `null instance` se existisse `heroi_<classe>.glb` Draco/corrompido, e `CollisionShape3D` era pulado quando um modelo GLB carregava. Agora usa `can_load_glb()`, valida `res is PackedScene`, garante `CollisionShape3D` sempre e possui fallback emergencial `CapsuleMesh`.
- **`Enemy.create_visual()`**: adicionado fallback emergencial `CapsuleMesh` caso `build_enemy()` retorne `null`.

## 3. Fluxo, Transições Seguras, Save e Áudio
- **`GameFlow.go_to_scene(path, show_loading)`**:
  - Trava contra clique duplo (`_scene_switching` → `ERR_BUSY`).
  - Sempre garante `tree.paused = false` na troca de cena (evita soft-lock de Lobby pausado).
  - Valida `ResourceLoader.exists(path)` com fallback seguro para o Menu.
  - Overlay não bloqueante **"Carregando Combate..."** com `ResourceLoader.load_threaded_request` ao entrar em `Combat.tscn` em modo renderizado (instantâneo em headless).
- **`MainMenu.gd`, `LobbyUI.gd`, `StageSelect.gd`**: usam `GameFlow.go_to_scene()`; `MainMenu` foca o primeiro botão e inicializa `start_stage` ao clicar direto em Combate.
- **`SaveManager._sanitize()`**: sanitiza `eq` (remove entradas não-Dictionary), normaliza nomes de classe em português/maiúsculas (`Guerreiro`→`warrior`, `Troiano`→`trojan`, `Arqueiro`→`archer`, `Taoísta`→`taoist`) e valida `talentos`/`up`.
- **`GameData.load_json()`**: proteção contra arquivo `null` e JSON cujo root não seja `Dictionary`.
- **`AudioManager.gd`**: detecta driver `Dummy` (sem dispositivo de áudio) e evita chamadas de playback sem afetar contadores ou causar erros.

## 4. Autodiagnóstico Integrado (`DiagnosticService.gd`)
- Novo serviço `scripts/core/DiagnosticService.gd` executado automaticamente na inicialização (`SaveManager`) e ao entrar em combate (`CombatDirector`), gravando `user://diagnostico.txt` com: Godot/OS/Display/Áudio, 32/32 autoloads, 13/13 cenas críticas, 5/5 dados JSON, status dos 4 modelos 3D KayKit v8, integridade do save, detecção de legados e telemetria do último combate.
- Novo botão **"Diagnóstico"** e modal rolável em **Configurações** (`SettingsUI.gd`) com `Atualizar & Salvar` e fechamento seguro via `ESC` sem sair da tela de Configurações.

## 5. Validação e Testes
- Nova suíte `tests/test_rodada13.gd` (**24 PASS, 0 FAIL**), elevando o total para **10 suítes / 428 PASS / 0 FAIL**.
- Nova captura `15_diagnostico.png` em `tests/capture_rodada13.gd` (15 telas em 720p e 1080p, `float_zero=0 clipped_btn=0`).
