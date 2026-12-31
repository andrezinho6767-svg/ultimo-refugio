# Último Refúgio — Pacote gráfico e de performance do mapa inicial

Pacote para **Godot 4.2+/4.3**, renderer **Forward+**, GDScript. Direção de arte: fantasia estilizada de MMO (referência World of Warcraft / cena isométrica estilo MU), com paleta **levemente escura e melancólica**: verdes e marrons profundos, céu em roxos crepusculares e azuis-petróleo, contraste e AO fortes, névoa baixa e densa ao longe, e **luzes práticas quentes + brilho mágico** como pontos de luz.

> O projeto do jogo não estava nesta máquina, então tudo foi gerado como arquivos prontos para copiar. Os scripts foram validados com Godot 4.3 headless (parse e execução da cena de exemplo). As imagens em `previews/` foram renderizadas com o renderer **Compatibility (OpenGL)**, porque esta máquina não tem driver Vulkan; SSAO, SSIL, SDFGI, névoa volumétrica e SSS **não aparecem** nessas imagens e só aparecem no Forward+.

---

## 1. Instalação

1. Extraia o zip e copie a pasta `res_graficos/` para a raiz do projeto (fica `res://res_graficos/...`). Os scripts usam esse caminho para carregar shaders; se renomear a pasta, ajuste os `load("res://res_graficos/...")`.
2. Abra o projeto no Godot e espere a importação terminar.
3. Confirme em **Projeto > Configurações do Projeto > Rendering > Renderer** que o método é **Forward Plus**.

## 2. Aplicar no mapa (caminho rápido: nó MapaVisual)

1. Abra a cena do mapa inicial.
2. Adicione um nó **Node3D**, renomeie para `MapaVisual` e anexe `res://res_graficos/scripts/mapa_visual.gd`.
3. No Inspector, escolha o **Preset** (padrão: `POR_DO_SOL`, que é o preset sombrio padrão) e marque **Gerar Agora**.
4. O nó cria, com prefixo `MV_`: ambiente, sol, terreno com colisão, caminho de paralelepípedos, ruínas de pedra arredondadas (arcos, muros quebrados, colunas e escombros), pedras e penhascos arredondados, tochas, auras mágicas, vegetação instanciada em chunks e oclusores.
5. Se o mapa já tiver chão próprio, desmarque **Criar Terreno**; os dispersores passam a usar raycast na física (o chão precisa de colisão).
6. Esconda ou remova os cubos provisórios que foram substituídos.
7. Salve a cena. Os nós gerados ficam salvos junto com ela (o script define o `owner` no editor).

### Sobre o MapaVisual.gd enviado antes
Este `mapa_visual.gd` substitui/estende o script rápido anterior (Environment + sol + MultiMesh em chunks com `visibility_range`). Não tive acesso ao conteúdo daquele arquivo, então os nomes de exports podem não coincidir exatamente. Se ele já estiver na cena, troque o script pelo deste pacote e reconfigure os valores no Inspector. O nome do nó `MapaVisual` foi mantido.

## 3. Aplicar peça por peça (caminho manual)

| Objetivo | Nó / script | Observação |
|---|---|---|
| Terreno suave com ruído | Node3D + `gerador_terreno.gd` | Marque **Gerar Agora**. Colisão HeightMapShape3D. |
| Material do terreno | `FabricaMateriais.criar_material_terreno()` | Já atribuído se usar o MapaVisual. |
| Pedras orgânicas | MeshInstance3D + `gerador_rocha.gd` | Substitui cubos. |
| Árvores | MeshInstance3D + `gerador_arvore.gd` | Copa larga ou conífera. |
| Estruturas arredondadas | MeshInstance3D + `estrutura_arredondada.gd` | UV em faixa de trim sheet. |
| Caminho | MeshInstance3D + `caminho_paralelepipedo.gd` | Defina `pontos` e `terreno`. |
| Vegetação instanciada | Node3D + `dispersor_instancias.gd` | Aponte `terreno` para o GeradorTerreno. |
| Ambiente | WorldEnvironment + `construtor_ambiente.gd` | Presets no Inspector. |
| Sol | DirectionalLight3D + `sol_suave.gd` | Sombras suaves, 4 cascatas. |
| Tocha | Node3D + `luz_pratica_tremulacao.gd` | Tremulação + distance fade. |
| Aura mágica | Node3D + `aura_magica.gd` | GPUParticles3D + orbe + luz. |
| Qualidade | `configuracao_qualidade.gd` | Autoload opcional `Qualidade`. |
| Pools | `pools_jogo.gd` | Autoload `Pools`. |

## 4. Árvore de cena sugerida

```
MapaInicial (Node3D)
├── MapaVisual (Node3D)                  [mapa_visual.gd]
│   ├── MV_Ambiente (WorldEnvironment)   [construtor_ambiente.gd]
│   ├── MV_Sol (DirectionalLight3D)      [sol_suave.gd]
│   ├── MV_Terreno (Node3D)              [gerador_terreno.gd]
│   │   ├── MalhaTerreno (MeshInstance3D)
│   │   └── ColisaoTerreno (StaticBody3D)
│   ├── MV_Caminho (MeshInstance3D)      [caminho_paralelepipedo.gd]
│   ├── MV_Estruturas (Node3D)
│   │   ├── Estrutura_0..7 (MeshInstance3D)
│   │   └── MV_Oclusores (Node) → Oclusor_n (OccluderInstance3D)
│   ├── MV_Pedra_n / MV_Penhasco_n
│   ├── MV_Tocha_n (Node3D) → Luz, Chama, Suporte
│   ├── MV_Aura_n (Node3D) → Particulas, Orbe, LuzMagica
│   ├── MV_Grama / MV_Flores / MV_Arbustos / MV_PedrasPequenas
│   └── MV_Arvores / MV_ArvoresOutono / MV_Coniferas → Chunk_x_z (+ Chunk_x_z_Impostor)
├── Qualidade (Node)                     [configuracao_qualidade.gd]
└── (seus nós de gameplay: jogador, spawners de ondas, forja...)
```

## 5. Configurações do projeto

Copie o conteúdo de `project_godot_snippet.cfg` para o `project.godot` (ou ajuste os mesmos campos pela interface). Principais pontos:

- `rendering/renderer/rendering_method="forward_plus"`
- sombras suaves: `directional_shadow/soft_shadow_filter_quality=3` e `positional_shadow/soft_shadow_filter_quality=3` (3 = média; 4 = alta)
- `rendering/occlusion_culling/use_occlusion_culling=true`
- `rendering/mesh_lod/lod_change/threshold_pixels=1.0`

Autoloads sugeridos:
- `Pools` → `res://res_graficos/scripts/pools_jogo.gd`
- `Qualidade` → `res://res_graficos/scripts/configuracao_qualidade.gd`

## 6. Presets de ambiente

| Preset | Descrição |
|---|---|
| `POR_DO_SOL` (padrão) | Entardecer sombrio: céu roxo crepuscular, horizonte laranja queimado, sol baixo e quente, névoa densa ao longe. |
| `DIA` | Dia nublado/melancólico, azul-petróleo profundo, luz difusa fria. Não é ensolarado. |
| `MAGICO` | Noite azul/roxa, bloom mais forte, névoa mais densa; auras e tochas viram os destaques. |

Trocar em tempo de execução:
```gdscript
$MapaVisual.preset = ConstrutorAmbiente.Preset.MAGICO
$MapaVisual.gerar() # regenera o mapa visual; ou só reconstrua o ambiente:
```
Para trocar só o ambiente sem regenerar o mapa, pegue `MV_Ambiente`, defina `preset` e ele reconstrói sozinho.

HDRI opcional: baixe um HDRI CC0 do Poly Haven (ex.: "Kloofendal 48d Partly Cloudy", https://polyhaven.com/hdris — escolha um de céu nublado ou crepúsculo para manter o clima sombrio), importe e arraste para `hdri` do ConstrutorAmbiente. Sem HDRI, é usado o céu estilizado ceu_estilizado.gdshader (gradiente, brilho no horizonte, disco solar, nuvens pintadas e estrelas no preset mágico). Os arquivos em res_graficos/environment/ são os três presets já salvos como Environment.

## 7. O que foi implementado

- **Ruído procedural**: FastNoiseLite no terreno, NoiseTexture2D para variação, detalhe, normal maps (`as_normal_map`, bump strength) e roughness maps.
- **Terreno**: ArrayMesh suave com normais, tangentes, UV e UV2, LOD automático, colisão HeightMapShape3D, clareira central e bordas elevadas.
- **Modelos orgânicos**: pedras (esfera deslocada), penhascos grandes arredondados, árvores de copa larga e pinheiros em camadas arredondadas, arbustos, tufos de grama, flores, caixas de bordas arredondadas.
- **Estilo pintado**: shaders de terreno, grama, folhagem e rocha com luz suave em degraus (toon/wrap), paleta sombria.
- **Grama**: gradiente base→ponta, variação de cor por tufo, vento; flores com cores variadas por instância.
- **Outono**: parte das árvores usa cores dourado/laranja/vermelho pela cor da instância.
- **Caminho de paralelepípedos**: Voronoi procedural com juntas, variação por pedra e relevo.
- **Iluminação**: sol com PSSM 4 cascatas, sombras suaves (tamanho angular + blur), tochas tremulantes com distance fade, auras mágicas.
- **Environment**: tonemap ACES, glow/bloom, SSAO/SSIL, SDFGI opcional, névoa volumétrica e névoa de distância, ajustes de cor, LUT opcional.
- **Instancing**: MultiMesh em chunks com AABB próprio (frustum culling), filtros de densidade, altura, inclinação, exclusão e agrupamento por ruído.
- **LOD / HLOD**: LOD automático de malha; `visibility_range` para sumir grama longe e trocar árvores por impostor billboard.
- **Oclusão**: gerador de OccluderInstance3D em caixa para estruturas grandes.
- **Batching**: materiais compartilhados, MultiMesh, script de mesclagem de malhas estáticas por material.
- **Pools**: pool genérico com preaquecimento, aquisição e liberação; pools prontos para inimigos e números de dano Label3D.
- **Qualidade**: presets Baixa/Média/Alta.

## 8. Object pooling — como ligar ao código existente

O pacote não assume a API dos seus spawners. Padrão de adaptação:

```gdscript
# No início (ex.: _ready do mapa ou da onda):
Pools.registrar_inimigo("goblin", preload("res://inimigos/goblin.tscn"), 24)

# Onde hoje está:
#   var inimigo = cena_goblin.instantiate()
#   add_child(inimigo)
#   inimigo.global_position = ponto
# Troque por:
var inimigo := Pools.obter_inimigo("goblin", self, ponto)

# Onde hoje está, quando o inimigo morre:
#   inimigo.queue_free()
# Troque por:
Pools.devolver_inimigo("goblin", inimigo)
```

Se o inimigo guarda estado (vida, alvo), implemente nele:
```gdscript
func _ao_sair_do_pool() -> void:
    vida = vida_maxima
    # reinicie timers, animações, colisões
func _ao_voltar_ao_pool() -> void:
    pass
```

Números de dano:
```gdscript
Pools.mostrar_dano(get_tree().current_scene, posicao_do_alvo + Vector3.UP * 1.8, dano, foi_critico)
```
Se o seu `DamageNumber` já existe, registre a cena dele em um `PoolObjetos` próprio, ou chame `Pools.mostrar_dano` no lugar onde o número é criado. Se o DamageNumber for um Label (Control 2D), use `PoolObjetos` com essa cena: o pool também esconde CanvasItem.

Ao voltar ao lobby: `Pools.liberar_todos_inimigos()`.

## 9. Performance — notas

- **Frustum culling**: cada chunk de MultiMesh tem `custom_aabb`; chunks fora da câmera não são desenhados. Chunks menores = culling melhor, mais draw calls. 16–32 m é um bom meio-termo.
- **Occlusion culling**: ative a configuração do projeto e use `gerador_oclusores.gd` ou, no editor, um OccluderInstance3D e o botão **Bake Occluders**. Só compensa com estruturas grandes bloqueando a visão.
- **Draw calls**: compartilhe materiais (trim sheet), use MultiMesh e `mesclador_malhas_estaticas.gd` para decoração estática. Marque o grupo `nao_mesclar` no que não deve entrar.
- **LOD**: malhas geradas já recebem LOD automático. Para modelos importados, mantenha **Meshes > Generate LODs** ligado na importação. `visibility_range` faz o HLOD das árvores.
- **Impostores**: árvores além de `distancia_impostor` viram billboard. A textura padrão é uma silhueta procedural; para melhor resultado, renderize a árvore e use a imagem com alpha.
- **Sombras**: poucas luzes posicionais com sombra (as tochas distantes usam distance fade). Sombras de grama ficam desligadas por padrão.
- **Quantização / compressão**: `comprimir_atributos` no terreno usa `Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES`. Em modelos importados, use compressão de textura VRAM Compressed e mantenha malhas com LOD. Evite compressão de atributos em trim sheets com faixas estreitas.
- **Tree shaking**: o Godot remove recursos não usados na exportação conforme o preset. Em **Exportar > Recursos**, escolha o modo de exportação (todos, selecionados, ou todos exceto selecionados) e filtros de inclusão/exclusão. Use **feature tags** (ex.: `mobile`) para valores específicos por plataforma. Não há tree shaking de código GDScript; o ganho vem de não exportar assets órfãos.

## 10. Light baking

Recomendação para este mapa: **SDFGI** no preset Alto (dinâmico, sem UV2, bom para hora do dia variável) e **SSAO** sempre ligado a partir do Médio. Use **LightmapGI** só se o mapa for estático e você quiser o melhor custo/benefício em máquinas fracas.

Passos LightmapGI:
1. Malhas precisam de UV2. O terreno pode gerar UV2 marcando `gerar_uv2_lightmap`. Modelos importados: **Light Baking = Static Lightmaps** na importação.
2. Marque geometria estática com `gi_mode = Static`.
3. Luzes que devem ser assadas: `light_bake_mode = Static`.
4. Adicione um nó **LightmapGI**, ajuste qualidade e texels, e clique em **Bake Lightmaps**.
5. Alternativa para área limitada: **VoxelGI** (bake manual, área fixa).

## 11. O que ajustar

- Terreno: `resolucao`, `altura_maxima`, `raio_clareira`, `semente`.
- Vegetação: `densidade_por_m2`, `inclinacao_maxima_graus`, `raio_exclusao`, `tamanho_chunk`, distâncias.
- Paleta: cores dos shaders (`cor_grama`, `cor_folha`, `cor_rocha`...).
- Ambiente: exposição, contraste, densidade da névoa, glow.
- Tochas: energia, alcance, tremulação, sombra.

## 12. Limitações e passos manuais

- Baixar HDRI é manual (opcional).
- LightmapGI e Bake Occluders são ações do editor.
- A LUT gerada por código ficou **desligada por padrão**: no teste ela zerou o canal verde. Use uma LUT feita em editor de imagem, ou apenas brilho/contraste/saturação.
- As imagens de preview foram feitas no renderer Compatibility; confira o resultado final no Forward+.
- Trim sheet placeholder é procedural; substitua por arte final quando houver.

## 13. Previews

Renderizados em 1280x720 no renderer Compatibility (OpenGL), a partir de res_graficos/scenes/mapa_exemplo.tscn. O boneco é só um placeholder estilizado de escala de jogador, criado no script de captura; ele não faz parte do pacote.

- previews/01_padrao_por_do_sol_terceira_pessoa.png — preset padrão (entardecer sombrio), câmera de terceira pessoa.
- previews/02_dia_nublado_terceira_pessoa.png — preset dia nublado, terceira pessoa.
- previews/03_padrao_vista_ampla.png — preset padrão, vista ampla mais alta.
- previews/04_magico_terceira_pessoa.png — preset mágico, terceira pessoa.
