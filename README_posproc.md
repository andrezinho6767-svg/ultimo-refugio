# Pós-processamento suave e ambiente vivo — Último Refúgio

Pacote visual complementar ao mapa com KayKit. Deixa o mapa mais suave e rico:
pós-processamento estilizado discreto, luz mais macia, partículas de ambiente,
sombras de nuvens, vento, fogueira tremulando e personagens em idle.

Tudo foi escrito para Godot 4.3. As prévias foram renderizadas no Compatibility
(OpenGL), porque a máquina de teste não tem Vulkan. O alvo é o Forward+.

## Arquivos

```
posproc/
  scenes/efeitos_suaves_mapa.tscn      nó pronto para instanciar
  scripts/efeitos_suaves_mapa.gd      liga tudo (adicione este nó à cena)
  scripts/pos_processamento_suave.gd  CanvasLayer + ColorRect com o shader de tela
  scripts/ambiente_vivo.gd            partículas, sombras de contato, nuvens, vento, idle
  shaders/pos_processamento_suave.gdshader
  shaders/particula_suave.gdshader    billboard macio (aditivo ou névoa)
  shaders/sombra_contato.gdshader     sombra falsa suave (blob)
kaykit/shaders/kaykit_terreno.gdshader   versão com sombras de nuvens (substitui a anterior)
kaykit/shaders/kaykit_caminho.gdshader   idem
kaykit/shaders/kaykit_grama.gdshader     idem
```

Os três shaders do KayKit são os mesmos de antes, só com o bloco de sombras de
nuvens acrescentado (desligado por padrão, `sombra_nuvens = 0`). Pode substituir
sem medo.

## Integração

1. Copie a pasta `posproc/` para a raiz do projeto (`res://posproc/`).
2. Substitua os três shaders em `res://kaykit/shaders/` pelos deste pacote.
3. Abra o projeto no Godot uma vez para registrar as classes novas
   (`EfeitosSuavesMapa`, `PosProcessamentoSuave`, `AmbienteVivo`).
4. Na cena do mapa (ou na cena principal), instancie
   `res://posproc/scenes/efeitos_suaves_mapa.tscn` como filho. Pronto: ele espera
   o mapa gerar e aplica tudo sozinho. Se o mapa não for encontrado
   automaticamente, preencha `caminho_mapa`.
5. Opcional, em Projeto > Configurações do Projeto:
   - `rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality` = Medium (3) ou High (4)
   - `rendering/lights_and_shadows/positional_shadow/soft_shadow_filter_quality` = Medium (3)
   O script também define esses valores em tempo de execução.

A HUD deve ficar num CanvasLayer com `layer` maior que 0, porque o
pós-processamento usa a camada 0 (export `camada`). Assim a HUD não recebe
vinheta nem desfoque.

## Pós-processamento

Presets: `suave` (padrão), `pintado` (suavização estilo pintura, Kuwahara leve,
e contorno um pouco mais presente) e `desligado`. A tecla F8 alterna os presets
(desligue com `atalho_teclado = false`).

```gdscript
var ef: EfeitosSuavesMapa = $EfeitosSuavesMapa
ef.pos.aplicar_preset(PosProcessamentoSuave.Preset.PINTADO)
ef.pos.definir_parametro("vinheta_forca", 0.15)
```

Efeitos, cada um com export de intensidade:

| Efeito | Padrão (suave) | Observação |
|---|---|---|
| Contorno suave | 0.32 | escuro, multiplicado sobre a cor, leitura suavizada para não marcar a grama |
| Pintura (Kuwahara leve) | 0 no suave, 0.45 no pintado | |
| Tilt-shift / maquete | 0.45 | só desfoca as bordas de cima e de baixo; desliga sozinho quando a câmera atual tem inclinação menor que 38° (terceira pessoa) |
| Vinheta suave | 0.22 | |
| Calor cromático | 0.22 | realces quentes, sombras levemente frias |
| Saturação / contraste / nitidez | 1.04 / 1.03 / 0.20 | compensam o desfoque para não ficar lavado |
| Granulado | 0 (desligado) | |

O contorno é por diferença de cor e luminância na tela, não por profundidade.
Motivo: no Compatibility do Godot 4.3, um material com `hint_depth_texture`
faz o `hint_screen_texture` devolver preto (testado), e o CompositorEffect só
existe no Forward+. O resultado é um contorno discreto, sem cara de desenho
animado.

## Luz mais suave

- Sol: `shadow_blur` 1.6, `light_angular_distance` 2.5 (sombras mais macias;
  no Forward+ isso alimenta o PCSS), 2 cascatas com divisão em 0.35 e distância
  máxima de 70 m, adequada à câmera isométrica (20 a 35 m).
- Contraluz quente (`PP_Preenchimento`): DirectionalLight3D sem sombra, energia
  0.22, vinda de trás, para separar as silhuetas.
- Glow em modo Softlight, intensidade 0.55, bloom 0.06, limiar 1.1.
- SSAO mais suave (intensidade 1.8, raio 1.6) e SSIL ligado (0.8). Só aparecem no Forward+.
- O shader dos modelos KayKit já usa luz wrap (0.45) e degraus suaves; não foi alterado.
- Sombras de contato falsas (blobs escuros suaves) sob props, pedras e
  personagens: opacidade 0.40 no Compatibility e 0.22 no Forward+, onde o SSAO
  já ajuda. Recalculadas a cada 2 s.

## Ambiente vivo

- Vaga-lumes verde-amarelados perto da borda da floresta (12 grupos).
- Poeira dourada flutuando nas poças de luz das tochas e da fogueira.
- Folhas caindo perto das árvores.
- Fogueira: brasas subindo e fumaça suave.
- Santuário: faíscas azul-petróleo.
- Névoa baixa em manchas rente ao chão, nas bordas.
- Sombras de nuvens lentas passando pelo chão, caminho e grama.
- Vento na folhagem KayKit (força 0.16; antes era 0.10).
- Luz da fogueira tremulando de leve (±10%). As tochas já tremulavam.
- Personagens com AnimationPlayer parado recebem "Idle" em loop. Os da
  demonstração já vinham animados pelo script de prévia.

Partículas: GPUParticles3D no Forward+/Mobile e CPUParticles3D no
Compatibility, onde GPUParticles3D não existe. Todas têm alcance de visão
(40 a 80 m). A quantidade segue o nó `Qualidade` (ConfiguracaoQualidade):
Alta 100%, Média 65%, Baixa 30%, e a névoa some na Baixa.

As partículas não usam depth fade. No lugar, somem quando chegam perto da
câmera e têm bordas macias.

## O que só aparece no Forward+

- SSAO e SSIL (contato e luz indireta suaves).
- Sombras PCSS mais macias pelo tamanho angular do sol.
- Névoa volumétrica, SDFGI e TAA, que já vinham nos presets.
- GPUParticles3D (no Compatibility o pacote usa CPUParticles3D, com o mesmo visual).

## Desempenho (1280x720, OpenGL/llvmpipe, só para comparação relativa)

| Vista | Antes | Depois |
|---|---|---|
| Isométrica principal | 343 draw calls | 476 draw calls |
| Close da fogueira | — | 420 draw calls |
| Terceira pessoa | 584 draw calls | 684 draw calls |

O aumento vem dos sistemas de partículas (um draw cada) e das sombras de
contato (1 draw). O pós-processamento é uma passada de tela cheia. No preset
`pintado` o Kuwahara faz cerca de 25 leituras por pixel, então use-o só em
qualidade Alta. O FPS do llvmpipe (2 a 3) não representa o PC do André.

## Prévias

- `previews/01_antes_isometrica_por_do_sol.png`
- `previews/02_depois_isometrica_suave.png`
- `previews/03_comparacao_antes_depois_isometrica.png`
- `previews/04_depois_closeup_fogueira.png`
- `previews/05_depois_terceira_pessoa.png`
- `previews/06_depois_isometrica_pintado.png`

Para gerar de novo: `godot --path demo_projeto -s preview_posproc.gd` (ajuste a constante SAIDA).
