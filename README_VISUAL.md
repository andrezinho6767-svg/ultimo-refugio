# Polimento Visual — Último Refúgio 3D (Godot 4.8 / Forward+) — v5

Pacote de ambiente, iluminação, shaders, materiais e integração visual para levar os assets **KayKit** (low-poly de cores chapadas com atlas compartilhado) ao estilo **painterly / World of Warcraft-like**, com temática **Cidadela Élfica, Outono e Fenda Dourada** no crepúsculo.

> **Nota sobre `PROMPT_AMBIENTE.md`:** o arquivo não veio no pacote enviado e não é citado literalmente nos READMEs do projeto. A direção usada é a informada pela coordenação: painterly/WoW, cidadela élfica, folhagem de outono e fenda dourada ao crepúsculo.

---

## v5 — grande pacote painterly, cenário completo e API de qualidade (leia primeiro)

**O que copiar:** `visual_polish_v5.zip` (e `visual_polish.zip`, idêntico) abre **direto na raiz do projeto (`res://`)**. Extraia na raiz e substitua os arquivos da v4:
- `shaders/` (5 shaders atualizados + 4 novos: `citadel_backdrop`, `rift_god_rays`, `contact_shadow`, `dusk_vignette`)
- `materials/` (materiais atualizados + 3 novos: `mat_citadel_backdrop`, `mat_rift_god_rays`, `mat_contact_shadow`)
- `environments/` (`env_dusk_rift.tres`, `env_lobby_citadel.tres`)
- `scripts/visual/` (todos atualizados + novo `VisualSceneryBuilder.gd`)
- `scenes/visual/` (`DuskRiftVFX.tscn`)

As pastas `patched_scenes/`, `optional_replacements/` e `screens/` são auxiliares e não alteram nada sozinhas.

**Ativação (inalterada):** mantenha na seção `[autoload]` do `project.godot`:
```
VisualAutoBoot="*res://scripts/visual/VisualAutoBoot.gd"
```
A API de spawn (`KayKitPainterlyApplier.apply_to_node`) continua 100% compatível.

**Nova API pública (opcional, v5):**
- `VisualAutoBoot.set_quality(0..3)` — troca a qualidade em tempo real (`0=LOW`, `1=MEDIUM`, `2=HIGH`, `3=ULTRA`; `-1` volta a seguir `Settings`). Controla sombras, SSAO, glow, névoa volumétrica, partículas, limites de MultiMesh, cenário de borda, raios de luz, lanternas, vinheta e contorno.
- `VisualAutoBoot.get_quality() -> int`, `VisualAutoBoot.get_preset() -> int` (`0=Combat`, `1=Lobby`, `-1=outra`), `VisualAutoBoot.get_active_bootstrap()`, `VisualAutoBoot.restyle_active_scene()`.
- Hooks visuais opt-in para gameplay em `KayKitPainterlyApplier`:
  - `KayKitPainterlyApplier.trigger_hit_flash(node, duration := 0.14, color := Color(1.0, 0.94, 0.78))`
  - `KayKitPainterlyApplier.set_dissolve(node, amount, edge_color := Color(1.0, 0.76, 0.28))`

**O que mudou na v5**
- **Shader KayKit (`kaykit_painterly.gdshader`):** variação de cor por objeto/mundo (hue/value jitter), AO combinado (altura + cavidade + contato com o chão), rim dourado natural, brilho suave em metais/dourados, caneluras opcionais para colunas e hooks opt-in de `hit_flash` e `dissolve`.
- **Folhagem (`autumn_foliage.gdshader`):** vento em 3 frequências (tronco, galho e tremulação de folhas) com fase por instância, variação por cacho, AO interno de copa (menos aspecto de bola lisa) e translucidez quente voltada para a Fenda Dourada.
- **Chão (`stylized_ground.gdshader`):** lajotas menores com juntas suaves de verdete e musgo nas frestas, transição orgânica caminho → grama e **fusão perfeita com o horizonte** (atenua a luz na distância e assume a cor exata do horizonte do céu, eliminando a linha dura).
- **Céu (`dusk_rift_sky.gdshader`):** Fenda Dourada mais definida (núcleo nítido + halos em camadas + energia animada), gradiente crepuscular contínuo casado com o chão e o backdrop.
- **Cenário do Lobby (`VisualSceneryBuilder.gd`):** piso de pedra marfim sem listras de sombra, balaustrada curva, pedestal em 3 camadas com filete dourado e anel rúnico, 5 colunas caneladas com arcos, 2 lanternas élficas com brilho suave, árvores de outono com troncos marrons ramificados e copas em 7 cachos, torres élficas distantes com janelas quentes e pontes com fade atmosférico, e herói provisório com ombreiras e capa.
- **Cenário do Combate (`VisualSceneryBuilder.gd`):** horizon skirt contínuo, linha de 48 árvores de outono distantes em **MultiMesh** (2 draw calls), 5 torres élficas recortadas sob a Fenda Dourada, rochas e pilares em ruína nas bordas em **MultiMesh** (sem sombras) e raios de luz suaves vindos da fenda.
- **Partículas (`DuskRiftVFX.gd`):** texturas procedurais suaves em formato de folha e brasa circular (sem quadrados brancos) + fallback automático para `CPUParticles3D` no renderizador Compatibility/OpenGL3.
- **Polish extra:** sombras de contato suaves sob personagens (`contact_shadow.gdshader`) e vinheta sutil de crepúsculo (`dusk_vignette.gdshader`, desligada em LOW).

---

## v4 — correção de cor e do Lobby (leia primeiro)

**O que copiar:** o `visual_polish_v4.zip` agora abre direto na raiz do projeto: ele contém `shaders/`, `materials/`, `environments/`, `scripts/visual/` e `scenes/visual/` (caminhos iguais aos de `res://`), além de `README_VISUAL.md`, `patched_scenes/`, `optional_replacements/` e `screens/`. Extraia na raiz do projeto e substitua os arquivos da v3. `patched_scenes/`, `optional_replacements/` e `screens/` são auxiliares e não alteram nada sozinhos.

**Ativação: igual à v3.** A linha `VisualAutoBoot="*res://scripts/visual/VisualAutoBoot.gd"` na seção `[autoload]` do `project.godot` continua valendo (ou as cenas de `patched_scenes/`). A API de spawn (`KayKitPainterlyApplier.apply_to_node`) não mudou.

**O que mudou na v4**
- **Cor geral:** o excesso de laranja foi removido. Ambiente e sombras agora são azul-violeta frios; o dourado quente fica só na luz principal, no rim e na fenda. Saturação do pós-processamento 1,10 → 0,96; névoa em tom frio lilás-acinzentado.
- **Céu:** gradiente contínuo azul profundo → violeta → rosa → âmbar suave, sem a faixa marrom/laranja de borda dura no horizonte. Fenda dourada mantida, com intensidade um pouco menor para não estourar o quadro.
- **Chão do Combate:** grama verde-oliva/sálvia com poucas manchas de folhas dourado/âmbar/ferrugem (cobertura 0,34 → 0,22, menos vermelho). Pedra do caminho menos clara, sem o centro estourado. Névoa de distância mistura o terreno distante com a cor do horizonte; um plano de terreno distante (sem colisão nem sombra) esconde a borda quadrada do mapa.
- **Lobby:** piso com a mesma pedra marfim e juntas de verdete do caminho do Combate; o piso não projeta sombra sobre si mesmo, o que elimina as listras de shadow acne. Luz principal com 4 splits de sombra e distância de 42 m. Colunas com base, fuste afilado, anel dourado e capitel. Árvores de outono ao fundo (shader de folhagem), sem sombras.
- **Consistência:** exposição por preset agora é aplicada (Lobby 0,96, mais calmo e claro; Combate 0,92, mais dramático). Mesma paleta, mesmo céu e mesmo ângulo de luz nas duas cenas.
- **VisualAutoBoot:** verificação de segurança por frame (barata) para troca de cena e bootstrap removido; reconhece variações de nome/arquivo (`combat*`, `lobby*`); não depende mais do nome do nó para detectar bootstrap existente, só do script.
- **VisualSceneBootstrap:** verifica a qualidade gráfica a cada 0,5 s e reaplica se mudar durante o jogo. Novas opções: `lobby_backdrop` e `combat_horizon_skirt`.

---

## v3 — ativação rápida (leia primeiro)

Objetivo da v3: chegar rápido a um visual aceitável e jogável no Combat e no Lobby.

**O que copiar:** copie o conteúdo de `visual_polish/` para a raiz do projeto (`res://`), substituindo os arquivos da v2: `shaders/`, `materials/`, `environments/`, `scripts/visual/`, `scenes/visual/`. As pastas `patched_scenes/`, `optional_replacements/` e `screens/` **não** precisam ser copiadas como estão (veja abaixo).

**Como ativar — escolha UMA opção:**

- **Opção A (recomendada, 1 linha, não mexe nas cenas):** em `project.godot`, dentro da seção `[autoload]`, acrescente:
  ```
  VisualAutoBoot="*res://scripts/visual/VisualAutoBoot.gd"
  ```
  (ou Project Settings > Globals > Autoload > caminho `res://scripts/visual/VisualAutoBoot.gd`, nome `VisualAutoBoot`).
  O `VisualAutoBoot` detecta quando a cena atual é o Combat ou o Lobby (pelo caminho ou pelo nome da raiz) e cria sozinho o nó `VisualBootstrap` com o preset certo (Combat = 0, Lobby = 1). Se a cena já tiver um bootstrap, nada é duplicado. Assim, mudanças futuras do Auxiliar em `Combat.tscn`/`Lobby.tscn` não são sobrescritas.
- **Opção B (sem mexer no project.godot):** copie `patched_scenes/scenes/combat/Combat.tscn` sobre `scenes/combat/Combat.tscn` e `patched_scenes/scenes/lobby/Lobby.tscn` sobre `scenes/lobby/Lobby.tscn`. Essas cenas foram feitas a partir da cópia de trabalho do Auxiliar (`/workspace/ultimo-refugio-3d/trabalho`, mais nova que a original) e já têm o nó `VisualBootstrap` (Lobby com `preset = 1`). Atenção: se o Auxiliar alterar essas cenas depois, refaça a inclusão do nó em vez de copiar por cima.
- Usar as duas opções juntas também funciona: o autoload percebe o bootstrap já presente na cena e não duplica.

**O que mudou na v3**
- Ativação automática via `scripts/visual/VisualAutoBoot.gd` (novo) ou cenas prontas em `patched_scenes/`.
- `kaykit_painterly.gdshader`: sombreamento suave (wrap lighting, sem faixas toon duras), variação de cor por posição no mundo, tom hemisférico céu/chão, AO falso por altura, suavização de quinas por fresnel, rim dourado mais suave (0,70). Pincelada e granulação bem reduzidas (0,035 / 0,012) para não parecer sujeira.
- `painterly_outline.gdshader` e applier: contorno um pouco mais forte, porém suave, **só em personagens** (player, inimigos, boss, herói); chão, props e MultiMesh ficam sem contorno. `outline_mode` = `characters` | `all` | `none`.
- `stylized_ground.gdshader`: domain warp, ruído em espaço de mundo, variação macro, bordas suaves de folhas e pedras, escurecimento suave perto do limite do mapa; folhas caídas menos vermelhas e com menor cobertura, para o chão não parecer lava.
- `autumn_foliage.gdshader`: lambert suave, pincelada reduzida, AO de copa leve.
- Ambiente: névoa comum leve (densidade 0,006 no Combat, 0,003 no Lobby), glow moderado, exposição e ambiente reduzidos para tirar o aspecto estourado; névoa volumétrica **desligada em LOW, MEDIUM e HIGH** (o jogo inicia em HIGH) e ligada só em ULTRA.
- Lobby: palco simples de cidadela (piso circular, pedestal, 5 colunas) e herói provisório estilizado quando o `Hero` não tem malha.
- Robustez/performance: superfície sem material recebe um material bege visível (nunca rosa/preto); fallback de ambiente e de chão se um recurso faltar; MultiMesh limitado (LOW 800, MEDIUM 1600, HIGH 2500, ULTRA 4000 instâncias visíveis), `visibility_range` em props pequenos/folhagem e sombra desligada em props pequenos. Qualidade padrão MEDIUM quando o Settings não informa `graphics_quality`.
- `shadow_bias` da luz principal 0,30 e `shadow_normal_bias` 1,6 para reduzir listras de shadow acne.
- `optional_replacements/scripts/systems/MapEnhancer.gd`: versão opcional que só carrega `kaykit/scripts/mapa_visual_kaykit.gd` e `posproc/scenes/efeitos_suaves_mapa.tscn` se existirem, eliminando os erros no início. É script de gameplay (autoload), então a troca fica a critério do coordenador/Auxiliar.
- API de spawn mantida: `KayKitPainterlyApplier.apply_to_node(node)` e `apply_to_node(node, options)` continuam iguais (PlayerController, Enemy, BossSpawner).

---

## 0. Changelog v2

**Direção de arte**
- **Fenda dourada:** a fenda do céu deixou de ser roxa/turquesa. Agora tem núcleo branco-quente HDR, halo dourado/âmbar e só uma borda violeta-pálida sutil como acento (`dusk_rift_sky.gdshader`, novos uniforms `rift_edge_accent_color` e `rift_edge_accent_strength`).
- **Céu crepuscular:** gradiente azul profundo no topo → violeta → rosa → âmbar no horizonte (novo `horizon_rose_color`). O mesmo shader serve Lobby e Combate.
- **Rim light dourado e legível:** em `kaykit_painterly.gdshader` o rim passou de lilás (força 0,42) para dourado quente (força 0,95), mais largo (`rim_power` 2,6), concentrado quando a luz vem de trás do personagem em relação à câmera (`rim_back_bias`), e não some totalmente na sombra. Novo `rim_shadow_color` âmbar para o lado de sombra.
- **Luz e sombra:** luz dourada quente e sombra azul-violeta, com sombras mais claras (`shadow_min_brightness` 0,34) para manter leitura. Rampa toon com transições suaves entre faixas e sombras levantadas.
- **Pincelada:** traços mais largos e horizontais + granulação fina de tela (`canvas_grain_strength`).
- **Outono consistente:** folhagem, tapete de folhas do chão e partículas usam a mesma paleta dourado / âmbar / carmesim / ferrugem (a folhagem ganhou `color_autumn_amber` e `color_autumn_rust`; `color_autumn_orange` foi substituído por `color_autumn_amber`).
- **Cidadela élfica no chão:** pedra marfim/arenito claro, juntas em verdete (verde-azulado), filetes dourados junto às juntas e anel dourado ornamental na praça central; grama outonal oliva/dourada.
- **Ambientes:** névoa quente âmbar (mesma cor nas duas cenas), névoa volumétrica com albedo dourado e emissão âmbar, glow mais contido (limiar 1,0, intensidade 0,55 no Combate e 0,45 no Lobby) para a fenda e o rim brilharem suavemente, ACES com `tonemap_white` 6.
- **Partículas:** brasas da fenda agora douradas/branco-quente; folhas com o ciclo dourado → âmbar → carmesim → ferrugem.

**Consistência Lobby × Combate**
- Novo `scripts/visual/VisualArtDirection.gd`: paleta compartilhada, direção única da fenda (`RIFT_DIRECTION`) e parâmetros por preset.
- A luz principal agora **vem da direção da fenda** nas duas cenas (antes cada cena tinha um ângulo diferente, e nenhum batia com a fenda). O preenchimento frio vem do lado oposto.
- Lobby = hora dourada calma na cidadela (um pouco mais claro, fenda com intensidade 2,2). Combate = crepúsculo mais dramático (fenda 3,4). O resto (paleta, céu, ângulos, névoa, pós) é igual.

**Scripts**
- `VisualSceneBootstrap.gd`: luz da fenda opcional (`GoldenRiftLight`, SpotLight dourado sem sombra), nós adicionados depois (inimigos, chefe, drops) são estilizados automaticamente via `node_added`, aplicação idempotente (um segundo bootstrap na mesma cena não duplica nada), presets de qualidade agora escalam densidade da névoa volumétrica, intensidade de SSAO e de glow, novo `quality_override`, `restyle_scene()` e `setup()`.
- `KayKitPainterlyApplier.gd`: idempotente (não reconverte material já convertido; se o gameplay trocar por um `StandardMaterial3D` novo, converte de novo), guarda o material original, suporta `MultiMeshInstance3D` e `ORMMaterial3D`, ignora partículas, UI, materiais transparentes/aditivos e nós com grupo ou meta `no_painterly`, funciona mesmo se chamado antes do nó entrar na árvore, e ganhou `restore_node()`.
- **Correção:** o `autumn_foliage.gdshader` da v1 usava `FRONT_FACING` dentro de `light()`, o que o Godot 4.5 rejeita ("Unknown identifier in expression: 'FRONT_FACING'"). Corrigido na v2.

**Compatibilidade:** a API usada pelo gameplay não mudou: `KayKitPainterlyApplier.apply_to_node(node)` e `apply_to_node(node, options)` com `tint_override`, `rim_color`, `rim_strength`, `enable_outline`, `force_foliage` etc. continuam iguais. Só foram adicionadas opções novas e opcionais.

---

## 1. Principais Ajustes Visuais Necessários (Priorizados)

### PRIORIDADE #1 — Atmosfera: `WorldEnvironment` + céu com fenda dourada + luz vinda da fenda
- Nem `scenes/combat/Combat.tscn` nem `scenes/lobby/Lobby.tscn` têm `WorldEnvironment`; há só um `DirectionalLight3D` branco (`Combat.tscn`, `Lobby.tscn`).
- Solução: adicionar o `VisualSceneBootstrap` nas duas cenas (seção 3). Ele cria o ambiente, o céu, a luz principal alinhada à fenda, o preenchimento e a luz da fenda.

### PRIORIDADE #2 — Trocar `StandardMaterial3D` chapados por shaders painterly + outono
- `scripts/systems/Ground.gd` cria um plano 50×50 com cor única; herói, inimigos, chefe, asas e pet usam `StandardMaterial3D` puro.
- Solução: `kaykit_painterly`, `autumn_foliage`, `stylized_ground` e outline, aplicados pelo bootstrap e pelas chamadas de spawn.

### Demais pontos
3. `MapEnhancer.gd` (autoload) tenta carregar `res://kaykit/scripts/mapa_visual_kaykit.gd` e `res://posproc/scenes/efeitos_suaves_mapa.tscn`, que não estão no projeto; o Godot registra esses erros ao iniciar. Não foi alterado (fora da pasta visual).
4. Qualidade gráfica: o `SettingsManager.gd` do projeto original não tem `graphics_quality`; a cópia de trabalho do Auxiliar já tem `var graphics_quality: int = 2`. O applier lê `Settings` ou `SettingsManager` e usa HIGH se não existir.
5. Lobby: `scenes/hero/Hero.tscn` / `Hero.gd` ainda é placeholder; quando o modelo do herói for instanciado, o bootstrap tardio ou uma chamada ao applier o estiliza.

---

## 2. Arquivos (`visual_polish/`)

| Arquivo | Função |
|---|---|
| `shaders/kaykit_painterly.gdshader` | Painterly/WoW para KayKit: atlas preservado, rampa toon, luz dourada/sombra azul-violeta, pincelada + granulação, rim dourado de contraluz. |
| `shaders/autumn_foliage.gdshader` | Folhagem de outono (dourado/âmbar/carmesim/ferrugem), vento, alpha scissor, translucidez e rim quente. |
| `shaders/stylized_ground.gdshader` | Terreno: grama outonal, folhas caídas, pedra marfim com verdete e filetes dourados, sombras de nuvens. |
| `shaders/dusk_rift_sky.gdshader` | Céu crepuscular com fenda dourada, nuvens pintadas e estrelas. |
| `shaders/painterly_outline.gdshader` | Outline suave marrom-quente (next_pass, inverted hull). |
| `materials/toon_ramp_painterly.tres` | Rampa de sombreamento. |
| `materials/mat_outline_soft.tres` | Material do outline. |
| `materials/mat_kaykit_painterly_base.tres` | Material base painterly (rampa + outline). |
| `materials/mat_autumn_foliage.tres` | Material de folhagem de outono. |
| `materials/mat_stylized_ground.tres` | Material do chão. |
| `materials/mat_dusk_rift_sky.tres` | Céu do Combate (fenda intensa). |
| `materials/mat_lobby_citadel_sky.tres` | Céu do Lobby (fenda suave). |
| `environments/env_dusk_rift.tres` | Environment do Combate. |
| `environments/env_lobby_citadel.tres` | Environment do Lobby (mesma base, mais claro). |
| `scripts/visual/VisualArtDirection.gd` | **Novo na v2.** Paleta, direção da fenda e parâmetros por preset compartilhados. |
| `scripts/visual/KayKitPainterlyApplier.gd` | Converte materiais para os shaders painterly/folhagem. |
| `scripts/visual/VisualSceneBootstrap.gd` | Nó drop-in para Combat e Lobby. |
| `scripts/visual/DuskRiftVFX.gd` | Folhas de outono e brasas douradas. |
| `scenes/visual/DuskRiftVFX.tscn` | Cena do VFX. |

---

## 3. Passo a Passo de Integração

> **v3:** os passos 2 e 3 abaixo (adicionar o nó manualmente) não são mais necessários se usar a Opção A ou B da seção "v3 — ativação rápida".

### Passo 1 — Copiar os arquivos
Se a v1 já foi copiada, substitua os arquivos pelos da v2 e acrescente `scripts/visual/VisualArtDirection.gd`. Caso contrário, copie o conteúdo de `visual_polish/` para a raiz do projeto (`res://`):
- `shaders/` → `res://shaders/`
- `materials/` → `res://materials/`
- `environments/` → `res://environments/`
- `scripts/visual/` → `res://scripts/visual/`
- `scenes/visual/` → `res://scenes/visual/`

Abra o projeto no Godot (Forward Plus) para registrar os `class_name` (`VisualArtDirection`, `KayKitPainterlyApplier`, `VisualSceneBootstrap`, `DuskRiftVFX`).

### Passo 2 — Combate (`scenes/combat/Combat.tscn`)
1. Adicione um `Node3D` filho da raiz `Combat`, nome `VisualBootstrap`, script `res://scripts/visual/VisualSceneBootstrap.gd`.
2. `Preset = COMBAT_DUSK_RIFT`.
3. Salve.

### Passo 3 — Lobby (`scenes/lobby/Lobby.tscn`)
1. Adicione um `Node3D` `VisualBootstrap` com o mesmo script.
2. `Preset = LOBBY_ELVEN_CITADEL`. `Stylize Ground` pode ficar ligado (não faz nada se não houver `Ground`).
3. Salve.

Opções novas do bootstrap: `Add Rift Light`, `Rift Light Distance`, `Stylize Late Nodes`, `Quality Override` (-1 = ler do Settings).

> Tonemap: os `.tres` usam ACES (`tonemap_mode = 3`). AgX pode ser testado no Inspector se desejado.

---

## 4. Contrato para o Auxiliar Comandos (Gameplay → Visual)

As chamadas continuam iguais às da v1:
1. `PlayerController.gd`: `KayKitPainterlyApplier.apply_to_node(self)`
2. `Hero.gd` (Lobby): `KayKitPainterlyApplier.apply_to_node(self)`
3. `Enemy.gd`: `KayKitPainterlyApplier.apply_to_node(self, {"tint_override": cor_do_tipo})`
4. `BossSpawner.gd`: `KayKitPainterlyApplier.apply_to_node(boss, {"rim_color": Color(0.95, 0.25, 0.35), "rim_strength": 0.75})`
5. Folhagem específica: `KayKitPainterlyApplier.apply_to_node(tree, {"force_foliage": true})`
6. Qualidade: `graphics_quality` no Settings e `bootstrap.apply_quality(graphics_quality)`. Para achar o bootstrap: `get_tree().get_first_node_in_group("visual_scene_bootstrap")`.

Observações v2:
- Com `Stylize Late Nodes` ligado, o bootstrap já estiliza inimigos/chefes criados depois. Se o gameplay também chamar o applier, não há dupla conversão.
- Se o gameplay trocar o material por um `StandardMaterial3D` novo (como `Enemy.apply_variety` faz antes de reaplicar o tint), o applier converte o novo material normalmente.
- Para impedir que algo seja estilizado, coloque o nó (ou um ancestral) no grupo `no_painterly`.
- Opções novas e opcionais: `include_transparent` (padrão false) e `force_reapply` (padrão false).

---

## 5. Qualidade e Performance

- `LOW (0)`: sem SSAO, névoa volumétrica, glow, outline e luz da fenda; névoa de profundidade um pouco mais densa; partículas a 25%.
- `MEDIUM (1)`: glow e névoa de profundidade, outline e luz da fenda; sem SSAO e sem volumétrica; partículas a 60%.
- `HIGH (2)` padrão: SSAO, volumétrica, glow, outline; partículas a 100%.
- `ULTRA (3)`: SSAO, volumétrica e glow um pouco mais intensos; partículas a 135%.
- Cache de materiais por material de origem + opções; outline adiciona um passe extra por malha (desligado em LOW).
- Só a luz principal projeta sombra; preenchimento e luz da fenda não.

---

## 6. Validação

- Godot **4.5 stable** headless (não havia 4.8 na máquina): importação de cópias temporárias do projeto com o pacote, checagem dos scripts e execução de Combat/Lobby com o bootstrap, incluindo inimigos criados depois, reaplicação, bootstrap duplicado, troca de qualidade e Lobby.
- Sem renderização: o resultado visual (cores, rim, bloom) precisa ser conferido no editor com Vulkan/Forward+.


---

## Novidades da v6 (Entrega Completa Painterly + Skins de Personagens)

A **v6** elimina o aspecto provisório (cápsula azul / esferas escuras) e corrige os pontos visuais da v5 **mantendo 100% de compatibilidade** com a ativação em 1 linha (`VisualAutoBoot`) e sem tocar em arquivos de gameplay ou colisões.

### O que mudou na v6
1. **Sistema `VisualCharacterSkins` + `VisualCharacterAnimator` (visual-only):**
   - Detecta automaticamente o Herói (`Player` no Combat e `Hero` no Lobby) e todos os inimigos/bosses (existentes ou spawnados em runtime).
   - **Oculta** o `MeshInstance3D` provisório (cápsula/esfera) sem deletá-lo e sem tocar em `CollisionShape3D` ou scripts de gameplay.
   - **Prioriza GLBs reais do KayKit** caso existam no projeto (mapeamento configurável em `VisualCharacterSkins.KAYKIT_GLB_MAP`) e usa **skins procedurais estilizadas** como fallback:
     - **5 classes de herói** (`warrior`, `trojan`, `archer`, `taoist`, `ninja`) com armadura, elmo/capuz/cabelo, ombreiras, capa, cinto, botas e arma da classe. No Lobby, acompanha automaticamente a troca de classe nos botões `<` / `>`.
     - **5 tipos de inimigos** (`Zumbi`, `Esqueleto`, `Goblin`, `Demônio`, `Cavaleiro Negro`) + **Boss** maior com coroa, escudo e olhos/visor emissivos, cores legíveis e rim light dourado.
   - **Animação procedural visual-only:** respiração em idle, balanço de membros/capa proporcional à velocidade do nó pai, *spawn dissolve* suave em inimigos e *hit flash* automático ao detectar queda de `health`.
2. **Grama nítida perto da câmera + tufos 3D (MultiMesh):**
   - `stylized_ground.gdshader` ganhou detalhe de perto (< 26 m) com pinceladas direcionais de folhas de grama e flores/folhas de outono caídas, eliminando o aspecto borrado no primeiro plano.
   - Novo `CombatGrassTuftsMultiMesh` (380 tufos orgânicos com 5 lâminas pontiagudas, balanço de vento, sem sombras, escalado por qualidade: oculto no LOW, 160 no MEDIUM, 380 no HIGH/ULTRA).
3. **Piso do Lobby refinado, pontes em arco e estandartes com vento:**
   - Juntas de pedra do Lobby muito mais finas e claras (`mortar_strength = 0.18`).
   - Pontes distantes entre as torres agora são **viadutos em arco élfico** em vez de vigas retas.
   - Novo shader `cloth_banner.gdshader` + `mat_cloth_banner.tres` para estandartes azuis e dourados ondulando ao vento nas colunas do Lobby.
4. **Horizonte e folhagem aprimorados:**
   - `autumn_foliage.gdshader` recebeu ruído 3D multi-frequência de folhas (quebrando o aspecto esférico) e vento em 3 frequências.
   - Cordilheira de montanhas crepusculares em camadas atrás das torres da cidadela no Combat (`DistantMountains`).

### Como copiar e ativar (igual à v5)
1. Extraia `visual_polish_v6.zip` (ou `visual_polish.zip`) **na raiz do projeto Godot** (copia `shaders/`, `materials/`, `scenes/`, `scripts/` e `README_VISUAL.md`).
2. Confirme a única linha em `project.godot` sob `[autoload]`:
   ```ini
   VisualAutoBoot="*res://scripts/visual/VisualAutoBoot.gd"
   ```

### Novas opções da v6 (opt-out e mapeamento KayKit GLB)
- **Desativar skins procedurais em runtime:**
  ```gdscript
  VisualAutoBoot.set_skins_enabled(false)
  ```
  Ou no Inspector do `VisualSceneBootstrap`: `enable_character_skins = false`.
  Em chamadas diretas: `KayKitPainterlyApplier.apply_to_node(node, {"enable_skins": false})`.
- **Qualidade em runtime:** `VisualAutoBoot.set_quality(0..3)` (`0=LOW`, `1=MEDIUM`, `2=HIGH`, `3=ULTRA`) — no `LOW` desliga contornos, god rays, pedras de borda e tufos de grama 3D.
- **Mapear arquivos `.glb` do KayKit quando forem adicionados ao projeto:**
  Edite o dicionário `KAYKIT_GLB_MAP` em `res://scripts/visual/VisualCharacterSkins.gd` (ex.: `"warrior": ["res://assets/kaykit/characters/Knight.glb"]`). Se o arquivo existir em `res://`, ele é carregado automaticamente com o shader painterly; se não existir, a skin procedural entra como fallback.


---

## Novidades da v7 (Entrega Máxima Absoluta — Skins Chunky WoW, UI Élfica e VFX de Combate)

A **v7** eleva o pacote visual ao máximo possível em uma única entrega, mantendo **100% de compatibilidade** com a ativação em 1 linha (`VisualAutoBoot`) e sem editar nenhum arquivo de gameplay, UI ou colisão original.

### O que mudou na v7
1. **Personagens Chunky Estilizados (WoW / KayKit) — `VisualCharacterSkins.gd` v7:**
   - Proporções estilizadas marcantes: cabeça e manoplas maiores, tronco em V (`CylinderMesh` afunilado — zero caixas retas), grandes ombreiras arredondadas, membros em cápsula, rostos expressivos com olhos/sobrancelhas.
   - **5 classes inconfundíveis** (`warrior`, `trojan`, `archer`, `taoist`, `ninja` conforme `data/classes.json`): elmo com chifres/pluma + escudo grande + lança (Warrior), elmo com crista + lâminas gêmeas (Trojan), capuz + arco recurvo + aljava (Archer), manto longo + cajado com orbe dourado (Taoist), máscara + cachecol carmesim + katanas (Ninja).
   - **5 inimigos + Boss com aura:** Zumbi corcunda, Esqueleto com **costelas 3D visíveis**, Goblin com **orelhas pontudas e nariz**, Demônio com **chifres, asas e cauda**, Cavaleiro Negro com **visor emissivo violeta**, e **Boss** maior com coroa dourada, visor incandescente e **anel de aura giratório** no chão.
2. **Animação Procedural Rica — `VisualCharacterAnimator.gd` v7:**
   - Respiração em idle, ciclo de caminhada com inclinação do tronco e balanço de braços/pernas/capa, **golpe de ataque** (`play_attack_swing()`), **recuo ao levar dano** + `hit_flash` dourado, **colapso de morte + dissolve**, e detecção automática de habilidades/dash/level-up sem editar scripts de gameplay.
3. **Tema de UI Élfico Painterly (visual-only, opt-out) — `VisualUITheme.gd` + `materials/theme_elven_dusk.tres`:**
   - Estiliza automaticamente o HUD do Combat, StatsPanel, SkillBar e LobbyUI em runtime: painéis índigo-escuro translúcidos com bordas douradas, fonte serifada com sombra, barra de Vida rubi/dourada, barra de XP âmbar/dourada, barra de Mana safira, botões com estados normal/hover/pressed e números de dano flutuantes estilizados.
4. **VFX Visuais de Combate (com API pública) — `VisualFX.gd`:**
   - Efeitos leves com teto por qualidade (`LOW=6`, `MEDIUM=14`, `HIGH=24`, `ULTRA=36`) e auto-limpeza sem vazamentos: `hit_spark`, `slash_arc`, `death_burst`, `spawn_portal`, `level_up`, `skill_cast`.
   - Disparados automaticamente pelo lado visual (spawn, dano, morte, skill/dash, level-up) e também acessíveis via API pública: `VisualFX.play("hit_spark", pos)` ou `VisualAutoBoot.play_fx("level_up", pos)`.
5. **Chão Ultra-Nítido, Poças Reflexivas e Correção do Ponto Escuro no Céu:**
   - `stylized_ground.gdshader` ganhou pinceladas de grama em 3 frequências + micro-pedrinhas perto da câmera (`< 14.5 m`), eliminando o borrado na borda inferior.
   - Novo shader `stylized_water_pool.gdshader` para poças d'água crepusculares com borda orgânica suave e reflexo dourado do céu no Combat.
   - Corrigido o ponto escuro/amarelo que flutuava no centro do céu do Combat (origem do `AutumnLeavesParticles` em `DuskRiftVFX.gd` reposicionada para `y = 9.5` com `preprocess = 2.5`, além de `clamp` HDR seguro em `dusk_rift_sky.gdshader`).

### Como copiar e ativar (inalterado)
1. Extraia `visual_polish_v7.zip` (ou `visual_polish.zip`) **na raiz do projeto Godot**.
2. Confirme em `project.godot` sob `[autoload]`:
   ```ini
   VisualAutoBoot="*res://scripts/visual/VisualAutoBoot.gd"
   ```

### Novas opções e APIs da v7
- **Desativar Tema de UI:** `VisualAutoBoot.set_ui_theme_enabled(false)` ou `VisualSceneBootstrap.enable_ui_theme = false`.
- **Desativar Skins de Personagens:** `VisualAutoBoot.set_skins_enabled(false)` ou `enable_character_skins = false`.
- **Disparar VFX manualmente do gameplay (opcional):**
  ```gdscript
  VisualAutoBoot.play_fx("hit_spark", enemy.global_position)
  VisualAutoBoot.play_fx("slash_arc", player.global_position, {"yaw": player.rotation.y})
  VisualAutoBoot.play_fx("level_up", player.global_position)
  ```
- **Qualidade em runtime:** `VisualAutoBoot.set_quality(0..3)` (ajusta shaders, contornos, tufos 3D, partículas e teto de VFX).

---

## Novidades da v8 (Assets Reais KayKit + Animações Esqueléticas Reais)

A **v8** substitui os personagens procedurais de primitivas (cápsulas/esferas) e a maior parte do cenário procedural pelos **modelos reais `.glb` / `.gltf`** do projeto (`res://assets/...`), mantendo 100% compatibilidade com a linha única de ativação, API pública e fallback seguro.

### 1. Caminhos de Assets Esperados no Projeto (não incluídos no ZIP)
O ZIP do pacote **não** inclui os ~24 MB de assets 3D (você já os possui em `res://assets/`). Caminhos referenciados pela v8:
- **Heróis (prioritários se descomprimidos de Draco):**
  - `res://assets/models/heroi_warrior.glb`
  - `res://assets/models/heroi_archer.glb`
  - `res://assets/models/heroi_trojan.glb`
  - `res://assets/models/heroi_taoist.glb`
  - `res://assets/models/heroi_ninja.glb`
  - *Nota técnica (Draco):* Os arquivos `heroi_*.glb` enviados atualmente usam a extensão `KHR_draco_mesh_compression`, que o Godot 4.5 nativo não importa sem plugin externo (`.import` marca `valid=false`). A v8 detecta isso automaticamente (sem gerar erros no console) e usa os modelos reais KayKit (`Knight.glb` / `Mage.glb`) com loadouts e cores customizadas por classe. Assim que os `heroi_*.glb` forem reexportados sem Draco (ex.: Blender → Export glTF sem compressão ou `gltf-transform copy --no-draco`), a v8 passa a carregá-los automaticamente como prioridade 1.
- **Personagens KayKit:**
  - `res://assets/kaykit/adventurers/Knight.glb` (+ `knight_texture.png`)
  - `res://assets/kaykit/adventurers/Mage.glb` (+ `mage_texture.png`)
  - `res://assets/kaykit/skeletons/Skeleton_Minion.glb` (+ `skeleton_texture.png`)
  - `res://assets/kaykit/skeletons/Skeleton_Warrior.glb` (+ `skeleton_texture.png`)
- **Cenário KayKit (Combate e Lobby):**
  - Floresta: `res://assets/kaykit/forest/Tree_1_A_Color1.gltf`, `Tree_2_B_Color1.gltf`, `Tree_3_A_Color1.gltf`, `Tree_4_A_Color1.gltf`, `Rock_1_A_Color1.gltf`, `Rock_2_A_Color1.gltf`, `Rock_3_A_Color1.gltf`
  - Medieval Hexagon: `res://assets/kaykit/medieval_hexagon/building_destroyed.gltf`, `tent.gltf`, `weaponrack.gltf`, `fence_stone_straight.gltf`, `mountain_B.gltf`, `barrel.gltf`, `crates.gltf`
  - Dungeon: `res://assets/kaykit/dungeon/candle_lit.glb`, `barrel_large.glb`, `box_large.glb`, `rubble_half.glb`

### 2. Tabela de Mapeamento (Classes / Inimigos → Modelo Real + Clipes de Animação)

| Entidade | Modelo Primário (se sem Draco) | Modelo Ativo v8 (KayKit Real) | Loadout / Visual | Clipes `AnimationPlayer` usados |
|---|---|---|---|---|
| **Guerreiro (`warrior`)** | `heroi_warrior.glb` | `Knight.glb` | Espada 1M + Escudo Badge, tint aço-prata | `Idle`, `Walking_A`, `Running_A`, `1H_Melee_Attack_Slice_Horizontal`, `Hit_A`, `Death_A` |
| **Arqueiro (`archer`)** | `heroi_archer.glb` | `Knight.glb` | Sem elmo/escudo, tint verde-floresta | `Idle`, `Walking_A`, `Running_A`, `1H_Melee_Attack_Chop`, `Hit_A`, `Death_A` |
| **Troiano (`trojan`)** | `heroi_trojan.glb` | `Knight.glb` | Espada 2M + Escudo Redondo, tint ouro-carmesim | `Idle`, `Walking_A`, `Running_A`, `2H_Melee_Attack_Spin`, `Hit_A`, `Death_A` |
| **Taoísta (`taoist`)** | `heroi_taoist.glb` | `Mage.glb` | Chapéu + Cajado + Grimório aberto, tint azul-dourado | `Idle`, `Walking_A`, `Running_A`, `Spellcast_Shoot`, `Hit_A`, `Death_A` |
| **Ninja (`ninja`)** | `heroi_ninja.glb` | `Knight.glb` | Sem elmo/escudo, espada rápida, tint índigo-sombrio | `Idle`, `Walking_A`, `Running_A`, `1H_Melee_Attack_Stab`, `Hit_A`, `Death_A` |
| **Zumbi (`zombie`)** | — | `Skeleton_Minion.glb` | Sem capacete, tint musgo-pálido | `Idle_Combat`, `Walking_D_Skeletons`, `Running_B`, `Unarmed_Melee_Attack_Punch_A`, `Hit_A`, `Death_A`, `Spawn_Ground_Skeletons` |
| **Esqueleto (`skeleton`)** | — | `Skeleton_Minion.glb` | Osso natural + olhos brilhantes | `Idle_Combat`, `Walking_D_Skeletons`, `Running_B`, `1H_Melee_Attack_Slice_Horizontal`, `Hit_A`, `Death_A`, `Spawn_Ground_Skeletons` |
| **Goblin (`goblin`)** | — | `Skeleton_Minion.glb` (escala 0.78×) | Tint verde-goblin | `Idle_Combat`, `Walking_D_Skeletons`, `Running_B`, `1H_Melee_Attack_Stab`, `Hit_A`, `Death_A`, `Spawn_Ground_Skeletons` |
| **Demônio (`demon`)** | — | `Mage.glb` | Sem chapéu, tint carmesim-sombrio + rim ígneo | `Idle`, `Walking_A`, `Running_A`, `Spellcast_Shoot`, `Hit_A`, `Death_A` |
| **Cavaleiro Negro (`black_knight`)** | — | `Knight.glb` (escala 1.12×) | Armadura completa escura, espada 2M + escudo torre, rim violeta | `Idle`, `Walking_A`, `Running_A`, `2H_Melee_Attack_Slice`, `Hit_A`, `Death_A` |
| **Boss (`is_boss = true`)** | — | `Skeleton_Warrior.glb` (escala 1.38×) | Elmo com chifres, armadura pesada + aura laranja-dourada no chão | `Idle_Combat`, `Walking_D_Skeletons`, `Running_B`, `2H_Melee_Attack_Spin`, `Hit_B`, `Death_B`, `Spawn_Ground_Skeletons` |

*Fallback procedural:* Mantido apenas caso os arquivos KayKit não existam no projeto (0 entidades usando fallback quando `res://assets/kaykit/` está presente).

### 3. O que mudou na v8
- **Shader Painterly em Texturas Atlas Reais:** `kaykit_painterly.gdshader` preserva a `albedo_texture` original dos modelos KayKit, aplicando contorno suave, AO de altura/contato, rim dourado do crepúsculo e o novo parâmetro `autumn_shift` que converte automaticamente a folhagem verde das árvores KayKit Forest em **ouro, âmbar e carmesim outonal** preservando os troncos marrons.
- **Animação Esquelética Real (`VisualCharacterAnimator.gd`):** detecta e dirige o `AnimationPlayer` real de cada GLB com crossfade suave, `LoopOnce` para ataques/hit/morte/spawn, e fallback procedural apenas se não houver clipes.
- **Correções da v7:**
  - Poças d'água agora usam `stylized_water_pool.gdshader` com reflexo índigo-dourado crepuscular e ondulações animadas (fim das manchas cinzas).
  - Juntas do piso do Lobby suavizadas (`mortar_strength = 0.11`).
  - Céu do Combate 100% limpo (partículas pré-processadas sem pontos escuros).
  - Cauda gigante do demônio eliminada (substituído por modelo real).
- **Ativação e API:** idênticas às versões anteriores (`VisualAutoBoot="*res://scripts/visual/VisualAutoBoot.gd"`).
