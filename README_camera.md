# Último Refúgio — Câmera alternável

Sistema de câmera para **Godot 4.3**, em GDScript com tipagem. Segue qualquer `Node3D`: `CharacterBody3D`, `RigidBody3D`, modelo visual ou marcador. Não precisa de autoload.

## Instalação

1. Copie a pasta `camera/` para a raiz do projeto, ficando `res://camera/`.
2. Abra a cena do mapa e instancie `res://camera/camera_alternavel.tscn` como irmão do jogador.
3. No Inspetor, arraste o jogador para **Alvo** ou informe o caminho em **Caminho Alvo** (`caminho_alvo`). Se os dois estiverem definidos, `alvo` tem prioridade.
4. Ajuste **Altura Alvo** (`altura_alvo`). O padrão é 1,55 m acima da origem do alvo, adequado a um personagem cuja origem fica nos pés. Se a origem estiver no centro do corpo, use uma altura menor.
5. Remova ou desative a `Camera3D` antiga do jogador. A nova cena cria sua própria `Camera3D`, compartilhada por todos os modos.
6. Configure a máscara de colisão em **Mascara Colisao** (`mascara_colisao`). O padrão é a camada 1.

Não copie o `project.godot` deste pacote sobre o do seu jogo: ele serve apenas para abrir a demonstração. A pasta `camera/demo/` pode ser apagada no projeto final.

Se nenhum alvo for informado, a câmera procura o primeiro `Node3D` do grupo `player` ou `jogador`. O nó da câmera usa `top_level`, portanto não acompanha a rotação nem a escala do pai.

Criação por código, quando o jogador surge depois:

```gdscript
var rig: CameraAlternavel = preload("res://camera/camera_alternavel.tscn").instantiate() as CameraAlternavel
add_child(rig)
rig.definir_alvo($Jogador)
```

Também é possível usar caminhos: `rig.caminho_alvo = NodePath("../Jogador")` ou `rig.definir_alvo(NodePath("../Jogador"))`.

## Modos e controles

| Controle | Ação |
| --- | --- |
| V / Select (Back, View) do controle | Alterna entre terceira pessoa, isométrica e livre |
| Botão direito do mouse + arrastar | Gira a câmera em terceira pessoa, visão próxima e livre |
| Analógico direito | Gira a câmera nos mesmos modos |
| Roda do mouse | Zoom; na câmera livre, altera a velocidade de voo |
| Gatilhos direito / esquerdo | Aproxima / afasta o zoom |
| O | Na isométrica, alterna entre perspectiva e ortográfica |
| Q / E | Na isométrica, gira 90° para a esquerda / direita, se `permitir_rotacao_isometrica` estiver ativo |
| WASD, Espaço, Ctrl, Shift | Na câmera livre: voar, subir, descer e acelerar |
| F12 | Salva captura em `user://capturas/` |
| Esc | Libera o mouse capturado |

- **Terceira pessoa:** `TERCEIRA_PESSOA` (0). Zoom de 2 a 14 m (`terceira_min`, `terceira_max`). `usar_ombro = true` ativa a visão sobre o ombro; `deslocamento_ombro` define o deslocamento horizontal e vertical (x negativo usa o ombro esquerdo).
- **Isométrica:** `ISOMETRICA` (1). Visão diagonal a 53°, em 45° na horizontal. Zoom de 10 a 34 m. `iso_ortografica` escolhe a projeção.
- **Livre:** `LIVRE` (2). Desativada por padrão. Marque `habilitar_modo_livre` para depuração e capturas. A câmera livre atravessa o cenário. Com `livre_capturar_mouse = true`, ela captura o mouse ao entrar, sem precisar segurar o botão direito.
- **Visão próxima:** vem ativada. Ao aproximar até o zoom mínimo da terceira pessoa, a câmera vai para os olhos do personagem e o modelo passa a projetar somente sombra. Role para trás para sair. Desative com `permitir_primeira_pessoa`; `ocultar_alvo_primeira_pessoa` controla a ocultação.

`suavidade_seguimento`, `suavidade_rotacao` e `suavidade_zoom` controlam a suavidade; valores maiores respondem mais rápido, e 0 remove a suavização. `duracao_transicao` define a transição entre modos (padrão 0,55 s). `reduzir_movimento` elimina tremores e torna as transições imediatas.

### Conflitos possíveis

O `SkillController` do pacote de sistemas usa **Q** e **E** como teclas alternativas de habilidades. Por isso, a rotação isométrica com Q/E vem **desativada na cena de integração** e ativada apenas na demonstração. Para usar as duas coisas, remapeie `camera_iso_esquerda` e `camera_iso_direita`, por exemplo para Z/X, e ative a opção.

Se o seu combate usa os gatilhos do controle, remova esses vínculos ou esvazie as ações `camera_zoom_controle_aproximar` e `camera_zoom_controle_afastar`. O botão direito e a roda também podem precisar de ajuste se o jogo usa movimento por clique.

## Movimento relativo à câmera

Use a mesma convenção de `Input.get_vector`: **x positivo = direita, y negativo = frente (W)**. O vetor retornado fica no plano XZ e tem comprimento máximo 1.

```gdscript
extends CharacterBody3D

@export var camera_rig: CameraAlternavel
var velocidade: float = 5.0

func _physics_process(delta: float) -> void:
	if camera_rig == null:
		return
	if camera_rig.esta_em_modo_livre():
		velocity.x = 0.0
		velocity.z = 0.0
	else:
		# Substitua pelos nomes das ações de movimento do seu jogo.
		var entrada: Vector2 = Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
		var direcao: Vector3 = camera_rig.obter_direcao_movimento(entrada)
		velocity.x = direcao.x * velocidade
		velocity.z = direcao.z * velocidade
	if not is_on_floor():
		velocity += get_gravity() * delta
	move_and_slide()
```

O jogador e o pacote são independentes. Se preferir localizar a câmera sem referência direta, use `get_tree().get_first_node_in_group("camera_alternavel")`.

- Na terceira pessoa e na isométrica, a direção usa a orientação de destino do modo atual.
- Na câmera livre, a função retorna `Vector3.ZERO` por padrão, para que WASD não mova o personagem junto. Com `bloquear_jogador_no_modo_livre = false`, retorna a direção horizontal da câmera livre.
- Para cliques no chão (estilo MU Online) ou habilidades direcionais, use `camera_rig.obter_camera().project_ray_origin(...)` e `project_ray_normal(...)`.
- Na visão próxima, gire também o modelo do personagem conforme a câmera, se desejar. A demonstração faz isso.

## API

| Membro | Uso |
| --- | --- |
| `definir_modo(modo, animar = true)` | Define `CameraAlternavel.Modo.TERCEIRA_PESSOA`, `ISOMETRICA` ou `LIVRE` |
| `proximo_modo()` | Avança para o próximo modo disponível |
| `modo_alterado(modo)` | Sinal emitido quando o modo muda |
| `obter_direcao_movimento(input_vec)` | Direção de movimento horizontal |
| `obter_camera()`, `obter_alvo()` | Retorna a `Camera3D` ou o alvo |
| `definir_alvo(novo)` | Troca o alvo; aceita `Node3D`, `NodePath`, String ou null |
| `sincronizar()` | Coloca a câmera imediatamente no alvo, útil após renascer |
| `alternar_projecao()`, `definir_projecao_ortografica(bool)` | Muda a projeção isométrica |
| `girar_isometrica(passos)` | Gira 90° por passo; serve também para botões de menu |
| `esta_em_primeira_pessoa()`, `esta_em_modo_livre()` | Consulta o estado |
| `primeira_pessoa_alterada(ativa)` | Sinal ao entrar ou sair da visão próxima |
| `tremer(intensidade, duracao)` | Tremor; intensidade de 0 a 1, duração em segundos |
| `controles_ativos` | Defina como `false` ao abrir forja, inventário ou menu; libera o mouse |
| `ignorar_colisao(corpo)`, `atualizar_colisao_alvo()` | Ignora corpos extras ou relê colisões do alvo |
| `salvar_configuracao()` | Salva as preferências imediatamente |

Exemplo para um menu:

```gdscript
botao_isometrica.pressed.connect(func() -> void:
	camera_rig.definir_modo(CameraAlternavel.Modo.ISOMETRICA)
)
```

Para cenas em que outra câmera assume a imagem, chame `outra_camera.make_current()`. Enquanto não estiver ativa, a câmera alternável ignora os controles. Para voltar, chame `camera_rig.obter_camera().make_current()`.

## Colisão

O `SpringArm3D` usa uma esfera e é complementado por uma consulta no mesmo quadro, inclusive para o deslocamento do ombro e durante transições. O alvo, seus filhos com colisão e o `CharacterBody3D`/`RigidBody3D` pai mais próximo são ignorados. A câmera recua imediatamente ao encontrar uma parede e volta suavemente quando o caminho fica livre.

A isométrica em perspectiva também usa colisão (`colisao_isometrica`). A ortográfica mantém a posição fixa, sem recuar diante de paredes. Na isométrica, objetos entre a câmera e o jogador não ficam transparentes; se precisar disso, trate a transparência nos materiais do mapa.

## Tremor e pacote de combate

Há uma única `Camera3D` para todos os modos. O movimento da câmera não altera `h_offset` nem `v_offset`.

- Se existir um nó `ImpactoCamera` (`visual/combate/impacto_camera.gd`) compatível, ele é detectado automaticamente. `CameraAlternavel.tremer()` encaminha o pedido para ele, e somente ele escreve os offsets.
- Sem o pacote de combate, a própria câmera aplica e restaura o tremor em `h_offset`/`v_offset`.
- Chamadas existentes de `impacto.tremer(...)`, `impacto.impacto(...)` e `impacto.hitstop(...)` continuam funcionando sem alterações.
- Opcionalmente, aponte `impacto_camera` para um nó específico. Use **um único** `ImpactoCamera` por câmera, pois dois nós de combate independentes ainda disputariam os mesmos offsets.
- Se o `ImpactoCamera` tiver uma câmera atribuída manualmente, ela deve ser `camera_rig/Camera3D`. Deixar a referência dele vazia também funciona, pois ele usa a câmera atual.

```gdscript
camera_rig.tremer(0.5, 0.25) # intensidade, duração em segundos
```

## Preferências salvas

O modo, o zoom de cada modo, a projeção isométrica, a rotação isométrica, a visão próxima e a velocidade da câmera livre ficam em `user://config_camera.cfg`. A troca de modo salva na hora; o zoom salva após 0,4 s sem novos ajustes e também ao sair da cena.

As preferências salvas têm prioridade sobre os valores iniciais do Inspetor. Para testar os valores do Inspetor, desmarque `persistir` ou apague esse arquivo. Se o modo salvo for livre e ele estiver desativado, a câmera volta ao último modo de jogo. Para desativar a câmera livre no jogo publicado, deixe `habilitar_modo_livre` desmarcado.

## Interface

O aviso mostra o nome do modo e desaparece sozinho. Ele reutiliza `res://ui/forja/tema_forja.tres` quando esse arquivo existe; caso contrário, usa um estilo escuro e dourado próprio. As fontes estão incluídas em `camera/fontes/`, com a licença OFL. Você pode atribuir outro tema em `tema_aviso`, desligar o aviso com `mostrar_aviso` ou omitir apenas o aviso inicial com `mostrar_aviso_inicial`. O aviso não bloqueia cliques.

## Entradas do projeto (opcional)

Não é necessário editar as configurações: `EntradasCamera.registrar()` cria as ações ausentes no `InputMap`. Se uma ação já existir, mesmo sem eventos, seus vínculos são preservados.

Para deixar tudo visível no editor, configure **Projeto > Configurações do Projeto > Mapa de Entrada** ou copie o conteúdo de `camera/entradas_project.godot.txt` para o `project.godot`. Se já houver uma seção `[input]`, mescle as entradas e não duplique o cabeçalho.

Exemplo:

```ini
[input]

trocar_camera={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":0,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":86,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":4,"pressure":0.0,"pressed":false,"script":null)
]
}
```

A lista completa das demais ações está em `camera/entradas_project.godot.txt`.

## Demonstração e testes

Abra este pacote no Godot e execute a cena principal, ou rode:

```bash
godot --path . res://camera/demo/demo_camera.tscn
```

Na demonstração, **H** alterna o ombro, **J** testa o tremor e **R** volta ao início.

## Câmera principal

A câmera **isométrica** (`ISOMETRICA`, vista de cima estilo MU) é o modo inicial padrão (`modo_inicial`). Terceira pessoa e livre continuam disponíveis pela tecla V. Se o jogador já tiver um modo salvo em `user://config_camera.cfg`, ele é respeitado; apague esse arquivo para testar o padrão.
