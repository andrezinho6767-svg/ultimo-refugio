# Relatório de Estabilidade & Matriz de Robustez — Beta (Rodada 13)
Data: 31/12/2026 · Início: 00:18 BRT · Conclusão: ~01:28 BRT (validação completa).
Engine: Godot 4.8-stable (Linux x86_64, headless e OpenGL3 / Mesa llvmpipe).

---

## 1. As 3 Causas Raiz Encontradas Antes das Correções
Na auditoria baseline da Rodada 12, identificamos **3 causas raiz reais** capazes de quebrar ou spamar erros ao iniciar o combate em máquinas diferentes:

1. **139 `Parse Error` ao rodar sem cache `.godot/` atualizado (`global_script_class_cache.cfg`)**
   - **Sintoma antes**: `SCRIPT ERROR: Parse Error: Identifier "VisualBridge" / "KayKitPainterlyApplier" / "ProceduralCharacters" not declared in the current scope` em `FeedbackService.gd`, `BossSpawner.gd`, `SkillSystem.gd`, `PlayerController.gd`, `Enemy.gd` e outros 9 scripts — quebrando completamente o início do combate quando o projeto era aberto/rodado sem reimport prévio ou com cache `.godot/` antigo.
   - **Correção**: 100% das referências globais a `class_name` em todos os **14 scripts** migradas para `const _Alias := preload("res://...")` (0 referências globais restantes + teste de regressão em `test_rodada13.gd`).

2. **Crash `null instance` em `PlayerController.load_model()` com `heroi_*.glb` Draco/corrompido**
   - **Sintoma antes**: `SCRIPT ERROR: Attempt to call function 'instantiate' in base 'null instance'` ao existir `res://assets/models/heroi_<classe>.glb` em formato Draco ou corrompido (com `valid=false` no `.import`), além de pular a criação do `CollisionShape3D` caso um GLB carregasse.
   - **Correção**: validação prévia via `VisualCharacterSkins.can_load_glb()`, checagem `res is PackedScene`, `CollisionShape3D` sempre garantido e fallback emergencial `CapsuleMesh` em `PlayerController.gd` e `Enemy.gd`.

3. **142 erros C++ em `VisualCharacterSkins._try_load_glb()` / `VisualSceneryBuilder._load_kaykit_prop()` com GLBs KayKit ausentes ou não importados**
   - **Sintoma antes**: `ERROR: Cannot open file 'res://.godot/imported/Knight.glb-...scn'` repetido em cada spawn porque `ResourceLoader.exists()` retorna `true` enquanto existir o arquivo `.glb.import`.
   - **Correção**: `can_load_glb()` valida existência do `.glb`, do `.import`, ausência de `valid=false` e existência real do `.scn` em `.godot/imported/`, com cache `_failed_glb_cache` e fallback procedural silencioso.

---

## 2. Matriz de Robustez de Carregamento (Cenários a–h — Pós-Correção)
Cada cenário foi montado em pasta temporária isolada e executado em **headless** e **renderizado** cobrindo: `MainMenu → Lobby → Combate (todas as 5 classes, Fases 1–4 + Infinito) → Vitória & Derrota → Lobby → Forja → Bolsa → Equipamentos` (**19 verificações por execução**):

| Cenário | Antes (Baseline R12) | Depois (R13) — Headless | Depois (R13) — Renderizado | Erros/Avisos |
|---|---|---|---|---:|
| **(a)** Extração limpa do ZIP completo (`--verbose`) | 19/19 PASS | **19/19 PASS** | **19/19 PASS** | **0** |
| **(a2)** Extração limpa **sem `.godot/` / sem `--import`** | **139 Parse Errors (quebrava combate)** | **19/19 PASS** | **19/19 PASS** | **0** |
| **(b)** R11 + deltas **sem apagar** arquivos legados | 19/19 PASS | **19/19 PASS** | **19/19 PASS** | **0** |
| **(c)** R11 + delta parcial + R13 por cima | 19/19 PASS | **19/19 PASS** | headless OK | **0** |
| **(d)** ZIP completo sobre `projeto_limpo` (legados mantidos) | 19/19 PASS | **19/19 PASS** | **19/19 PASS** | **0** |
| **(e)** Cache `.godot/` antigo da R11 mantido sem `--import` | Risco de cache desatualizado | **19/19 PASS** | **19/19 PASS** | **0** |
| **(f1)** Primeiro acesso sem save | 19/19 PASS | **19/19 PASS** | headless OK | **0** |
| **(f2)** Save antigo v0 + classe em PT-BR (`"Troiano"`) | Normalização parcial | **19/19 PASS** | headless OK | **0** |
| **(f3)** Save JSON corrompido (`"{not valid json"`) | Recuperação OK | **19/19 PASS** | headless OK | **0** |
| **(f4)** Save com tipos errados (`eq`/`inv`/`talentos` inválidos) | Risco em `eq`/`talentos` | **19/19 PASS** | headless OK | **0** |
| **(f5)** Save v4 da Rodada 12 | 19/19 PASS | **19/19 PASS** | headless OK | **0** |
| **(g)** `heroi_warrior.glb` Draco + KayKit ausentes + `--audio-driver Dummy` | **142 erros C++ + crash `null instance`** | **19/19 PASS** | **19/19 PASS** | **0** |
| **(h)** Varredura `--verbose` (erros, Parse Error, null, UID, class_name) | — | **0 erros críticos** | **0 erros críticos** | **0** |

**`TOTAL_MATRIX_ERRORS = 0`** em todos os 12 cenários!

---

## 3. Suítes Automatizadas (10 suítes — 429 PASS, 0 FAIL)
Executadas no projeto de trabalho, em **extração limpa em pasta nova** (`ultimo_refugio_rodada13.zip`) e em **Rodada 12 + delta R13**:

| Suíte | PASS | FAIL |
|---|---:|---:|
| `test_jogavel.gd` | 34 | 0 |
| `test_completo.gd` | 107 | 0 |
| `test_maximo.gd` | 63 | 0 |
| `test_absoluto.gd` | 43 | 0 |
| `test_rodada9.gd` | 21 | 0 |
| `test_fluxo_bolsa.gd` | 16 | 0 |
| `test_rodada10.gd` | 30 | 0 |
| `test_rodada11.gd` | 26 | 0 |
| `test_rodada12.gd` | 64 | 0 |
| `test_rodada13.gd` | 25 | 0 |
| **TOTAL** | **429** | **0** |

---

## 4. Bot de Playtest Estendido & Soak Renderizado de 17 Minutos
- **Bot de playtest estendido (`tests/test_playtest_bot.gd`)**: **13 PASS, 0 FAIL**, 0 `SCRIPT ERROR`.
  - Fase 1 até **vitória completa** (`boss_seen: true`, `died: false`, `result: "vitoria"`), 5 classes testadas, Fases 1–4 + Infinito, Loja/Bolsa/Forja/Equipar, **4 poções usadas** (1 vida `Q` + 3 mana `E`), **20 habilidades**, **35 abates**, **104 esquivas**, **10/10 sub-telas via ESC**, **0 soft-locks / 0 stuck / 0 OOB**.
- **Soak renderizado longo (`tests/test_soak_render.gd -- --secs=960 --switches=24`)**:
  - **Resultado**: **`SOAK_OK`** — **1.020,4 s (17 min)**, **1.170 frames**, **21 trocas de cena**, **0 órfãos** (`base_orphans=0, final_orphans=0, max=0`), nós `321 → 309` (`delta=-12`), memória estabilizada em **101,6 MB** (+0,8 MB após aquecimento; `mem_delta=19,33 MB` total), 0 erros.
- **Capturas 720p & 1080p (`tests/capture_rodada13.gd`)**: **15 telas por resolução** (incluindo `15_diagnostico.png`), auditoria `AUDIT_R13: float_zero=0 clipped_btn=0` em ambas.
