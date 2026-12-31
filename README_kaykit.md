# Último Refúgio — Modelos KayKit no mapa

Integração dos modelos **KayKit** (Kay Lousberg, licença **CC0** — livres para uso comercial) no pacote gráfico do mapa (`res_graficos/`).
Os modelos substituem as malhas procedurais de árvores, arbustos, pedras, penhascos, ruínas, pilares e tochas, mantendo o instancing (MultiMesh), os chunks com frustum culling e o LOD por distância (`visibility_range`).
Se os arquivos do KayKit não estiverem no projeto, tudo volta sozinho para as malhas procedurais.

## Pacotes incluídos

| Pasta | Pacote | Origem | Uso |
|---|---|---|---|
| `assets/kaykit/forest/` | Forest Nature Pack 1.0 FREE | https://kaylousberg.itch.io/kaykit-forest (download gratuito) | árvores, pinheiros, árvores secas, arbustos, rochas, grama |
| `assets/kaykit/dungeon/` | Dungeon Remastered 1.0 | https://github.com/KayKit-Game-Assets/KayKit-Dungeon-Remastered-1.0 | paredes/ruínas, pilares, tochas, barris, caixas, baú, estandartes |
| `assets/kaykit/medieval_hexagon/` | Medieval Hexagon Pack 1.0 | https://github.com/KayKit-Game-Assets/KayKit-Medieval-Hexagon-Pack-1.0 | props extras (escala pequena, de hexágono) |
| `assets/kaykit/adventurers/` | Adventurers Character Pack 1.0 | https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 | Knight e Mage (rig + 76 animações) |
| `assets/kaykit/skeletons/` | Skeletons Character Pack 1.0 | https://github.com/KayKit-Game-Assets/KayKit-Character-Pack-Skeletons-1.0 | Skeleton_Warrior e Skeleton_Minion (inimigos) |

Cada pasta tem o `LICENSE.txt` original (CC0). O crédito a Kay Lousberg é opcional.

Só foram copiados os modelos usados (mais algumas variações úteis). Os pacotes completos estão em `_downloads/` fora do zip.

## Arquivos

```
assets/kaykit/<pacote>/...                  modelos .gltf/.bin/.glb + texturas + LICENSE.txt
kaykit/scripts/catalogo_kaykit.gd            CatalogoKayKit (Resource): categoria -> modelos
kaykit/scripts/extrator_kaykit.gd            ExtratorKayKit: cena glTF -> ArrayMesh para MultiMesh
kaykit/scripts/materiais_kaykit.gd           MateriaisKayKit: tom escuro / shader estilizado
kaykit/scripts/dispersor_kaykit.gd           DispersorKayKit (drop-in do DispersorInstancias)
kaykit/scripts/mapa_visual_kaykit.gd         MapaVisualKayKit (drop-in do MapaVisual)
kaykit/scripts/composicao_kaykit.gd          ComposicaoKayKit: clareira composta para a câmera isométrica
kaykit/scripts/props_kaykit.gd               PropsKayKit: props avulsos, colisão, personagens/animações
kaykit/scripts/mapa_exemplo_kaykit.gd        cena de demonstração
kaykit/scenes/mapa_exemplo_kaykit.tscn
kaykit/shaders/kaykit_tingido.gdshader       shader estilizado para a paleta do KayKit
kaykit/shaders/kaykit_terreno.gdshader       terreno com terra batida, musgo e variação de cor
kaykit/shaders/kaykit_caminho.gdshader       caminho com luzes locais
kaykit/shaders/kaykit_grama.gdshader         grama com luzes locais
```

## Como integrar

1. Copie as pastas `assets/kaykit/` e `kaykit/` para a raiz do projeto (ao lado de `res_graficos/`). Abra o projeto no Godot para importar os modelos.
2. No nó do mapa que usa `res_graficos/scripts/mapa_visual.gd`, troque o script por `res://kaykit/scripts/mapa_visual_kaykit.gd`.
   Na cena de exemplo, `kaykit/scenes/mapa_exemplo_kaykit.tscn` já faz isso (F5 liga/desliga o KayKit para comparar).
3. Se o mapa cria o `MapaVisual` por código (`MapaVisual.new()`), troque por `MapaVisualKayKit.new()`.
4. Dispersores colocados manualmente: troque o script por `dispersor_kaykit.gd`. A categoria é deduzida do `tipo_malha`; ou preencha `categoria_kaykit`.

Nenhum arquivo do pacote `res_graficos` precisa ser editado.

### Opções do MapaVisualKayKit

| Propriedade | Padrão | Efeito |
|---|---|---|
| `usar_kaykit` | true | desliga tudo e volta ao procedural |
| `composicao_isometrica` | true | monta a clareira em conjuntos para a câmera isométrica; false volta à distribuição anterior |
| `catalogo_kaykit` | vazio = padrão | catálogo .tres personalizado |
| `kaykit_vegetacao` | true | arbustos, pedras pequenas, árvores, outono, coníferas |
| `kaykit_grama` | false | false mantém a grama densa procedural do pacote; true usa os tufos KayKit |
| `kaykit_arvores_secas` | true | espalha algumas árvores secas |
| `kaykit_estruturas` | true | ruínas, muros, pilares e escombros do Dungeon no lugar dos procedurais |
| `kaykit_pedras` | true | penhascos e pedras grandes com rochas do Forest |
| `kaykit_tochas` | true | modelo `torch_lit` mantendo a luz tremulante |
| `kaykit_props` | true | barris, caixas, baú e estandartes |

### Composição para a câmera isométrica

A composição padrão foi posicionada para o mapa de exemplo, com a câmera a 53° de inclinação e 45° na diagonal. Ela cria uma moldura de árvores e arbustos, grupos de rochas, ruínas em canto com pilares, escombros e estandarte, um acampamento com fogueira e um santuário com cristal azul-esverdeado. Flores e pedras pequenas ficam junto às bordas do caminho.
Também adiciona terra perto do caminho e das construções, manchas de musgo, e deixa a grama mais baixa e com tons variados. No entardecer, o sol fica mais alto para que as sombras não cubram a clareira, e a luz ambiente fica mais fria para destacar as tochas quentes.
Em outro mapa, ajuste as posições em `kaykit/scripts/composicao_kaykit.gd` ou desligue `composicao_isometrica`.

## Categorias do catálogo

`arvore_folhosa`, `arvore_pinheiro`, `arvore_outono`, `arvore_seca`, `arbusto`, `grama`, `rocha_pequena`, `rocha_grande`, `penhasco`, `ruina`, `muro`, `pilar`, `escombro`, `tocha`, `barril`, `caixa`, `bau`, `estandarte`, `tenda`, `lenha`, `casa_destruida`, `jogador`, `inimigo`.

O Forest FREE só tem a cor verde (as variações de cor são do pacote EXTRA pago). Por isso `arvore_outono` usa as árvores folhosas com as folhas convertidas para dourado/vermelho pelo shader, usando a cor por instância que o dispersor já gravava.

Para mudar modelos, crie um `CatalogoKayKit` no Inspector (ou duplique o padrão em código) e ajuste `itens`. Cada entrada tem `cena`, `escala`, `folhagem` e `outono`.

## Tom escuro

O André pediu um visual levemente dark. O catálogo aplica por padrão:
`tom_escuro = true`, `tom = (0.80, 0.80, 0.78)`, `saturacao = 0.82`, `brilho = 0.92`, `tom_folhagem = (0.60, 0.72, 0.56)` (verdes mais profundos).
`usar_shader_estilizado = true` usa `kaykit_tingido.gdshader`: mantém a textura pintada do KayKit, luz em degraus suaves, contraluz nas folhas, vento nas copas/arbustos e conversão para outono. Desligado, usa `StandardMaterial3D` com a textura original escurecida.

O shader também comprime os tons mais claros da armadura e da pedra clara, sem brilho especular, e reduz o bloom na composição isométrica, para que esses materiais mantenham a cor.

## Personagens

```gdscript
var cat := CatalogoKayKit.criar_padrao()
var cavaleiro := PropsKayKit.criar(cat, "jogador", 0, false)   # cena completa, com esqueleto
add_child(cavaleiro)
PropsKayKit.filtrar_acessorios(cavaleiro,
    ["1H_Sword", "Round_Shield", "Knight_Helmet", "Knight_Cape"],
    ["1H_Sword_Offhand", "Badge_Shield", "Rectangle_Shield", "Round_Shield", "Spike_Shield", "1H_Sword", "2H_Sword", "Knight_Helmet", "Knight_Cape"])
PropsKayKit.tocar_animacao(cavaleiro, "Idle")   # Walking_A, Running_A, 1H_Melee_Attack_Chop, Hit_A, Death_A...

var inimigo := PropsKayKit.criar(cat, "inimigo", 0, false)
add_child(inimigo)
PropsKayKit.tocar_animacao(inimigo, "Walking_A")
```

Os personagens vêm com todas as armas e escudos visíveis; `filtrar_acessorios` esconde os que não estiverem na lista de manter.

## Observações

- Prévia renderizada com o driver OpenGL (Compatibility), porque esta máquina não tem Vulkan. Nesse modo SSAO, SSIL, SDFGI e névoa volumétrica ficam desligados; no Forward+ do PC do André eles aparecem.
- Os modelos KayKit são low-poly estilizados com textura de paleta; dão silhuetas e detalhes bem melhores que as formas procedurais, mas não têm normal map.
- As árvores KayKit não usam o impostor/billboard procedural (a silhueta não bate); a malha 3D continua visível até `distancia_arvores_kaykit` (170 m).
- Desempenho medido no OpenGL, a 1280x720: 343 draw calls na prévia isométrica principal (01) e 396 na vista afastada (02). A composição usa duas cascatas de sombra e reúne a iluminação de cada conjunto em poucas luzes sem sombra.
- `medieval_hexagon` está em escala de hexágono (peças pequenas); o catálogo usa `tent` e `resource_lumber` no acampamento. `building_destroyed` está no catálogo, mas não é colocado automaticamente.
- As prévias `03` (terceira pessoa) e `04` (comparação procedural) foram mantidas da entrega anterior.
