# Forja de Último Refúgio — integração no Godot 4

Painel pronto para integrar ao Godot **4.2 ou 4.3+**, escrito em GDScript tipado. O item fica no centro da tela, com um botão para cada upgrade distribuído em círculo ao redor dele. À esquerda aparecem os atributos do item e os recursos do jogador; à direita, os detalhes do upgrade selecionado e o botão **Forjar**.

Não é necessário criar autoloads nem alterar Difficulty, Loot, Combo ou BuffManager. Toda a interface funciona sem imagens externas; as fontes incluídas usam a licença SIL Open Font License.

## 1. Instalar

1. Copie a pasta `ui/forja/` para a raiz do seu projeto, ficando em `res://ui/forja/`.
2. Abra o projeto no Godot para importar as fontes e registrar as classes.
3. Se quiser, apague `res://ui/forja/demo/`: essa pasta contém somente a demonstração.

**Não copie o `project.godot` deste pacote sobre o do seu jogo.** Ele serve apenas para executar a demonstração.

Para ver a demonstração, abra a pasta extraída como um projeto separado e execute a cena principal. Nela, os botões no canto superior direito alternam a prévia 3D, mudam a quantidade de upgrades, simulam uma falha ou reiniciam os dados.

## 2. Adicionar o painel à cena

Instancie `res://ui/forja/painel_forja.tscn` dentro de um `CanvasLayer` ou diretamente na sua interface. A raiz deve ocupar a tela inteira. No Inspetor, ative **Ocultar Ao Iniciar** se o painel ficar na cena antes de ser aberto.

O conteúdo visual é montado em tempo de execução a partir dos dados. Por isso, no editor, a cena mostra somente a raiz antes de executar.

## 3. Conectar à lógica existente

Crie um adaptador no seu jogo para converter os dados atuais em dicionários ou recursos `UpgradeForja`. O exemplo abaixo não depende de APIs específicas: substitua os comentários pelas chamadas da sua lógica.

```gdscript
extends Node

const CENA_FORJA := preload("res://ui/forja/painel_forja.tscn")

var painel: PainelForja

func _ready() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 10
	add_child(camada)

	painel = CENA_FORJA.instantiate() as PainelForja
	painel.ocultar_ao_iniciar = true
	camada.add_child(painel)

	painel.upgrade_selecionado.connect(_ao_selecionar)
	painel.upgrade_confirmado.connect(_ao_confirmar)
	painel.fechado.connect(_ao_fechar)


func abrir_forja(item_atual: Dictionary, upgrades_atuais: Array) -> void:
	painel.abrir(item_atual, upgrades_atuais)
	# Desative aqui o controle do personagem, se necessário.


func _ao_selecionar(id: String) -> void:
	pass # Opcional: reagir à seleção.


func _ao_confirmar(id: String) -> void:
	# 1. Valide novamente o upgrade, os recursos e o bloqueio na lógica do jogo.
	# 2. Aplique (ou não) o resultado e desconte os recursos.
	# 3. Salve usando o sistema de save existente.
	# 4. Devolva os dados novos para o painel.
	#
	# Exemplo de retorno quando a lógica recusa a operação:
	painel.atualizar_estado({
		"resultado": {
			"sucesso": false,
			"mensagem": "Conecte esta função à lógica de forja."
		}
	})


func _ao_fechar() -> void:
	pass # Reative o controle do personagem, se necessário.
```

Exemplo de atualização após uma operação bem-sucedida:

```gdscript
painel.atualizar_estado({
	"item": {
		"nome": "Lâmina das Cinzas",
		"raridade": "Épico",
		"stats": {"Dano": 98, "Crítico": 10},
		"sufixos": {"Crítico": "%"}
	},
	"upgrade": {
		"id": "fio",
		"nivel": 3,
		"custo": {"Ouro": 180, "Ferro Negro": 4},
		"deltas_stats": {"Dano": 14, "Crítico": 2}
	},
	"recursos": {"Ouro": 520, "Ferro Negro": 9},
	"resultado": {"sucesso": true, "mensagem": "Fio Afiado aprimorado!"}
})
```

O painel **não altera inventário, não desconta recursos e não grava saves**. Ele guarda cópias dos dados recebidos. Depois que o jogador confirma, o botão Forjar fica bloqueado para evitar pedidos duplicados, até a lógica responder com `"resultado"`, chamar `mostrar_resultado()` ou enviar `"liberar": true`. A resposta pode ser imediata ou assíncrona. Se a lógica não devolver nada, o painel continuará aguardando; o jogador ainda poderá fechar o painel.

## 4. Dados aceitos

### Item

`painel.abrir(item_data, upgrades)` recebe um `Dictionary`:

| Chave | Tipo | Descrição |
|---|---|---|
| `nome` | String | Nome do item. |
| `tipo` | String | Tipo exibido, por exemplo "Espada longa". |
| `descricao` | String | Texto descritivo. |
| `raridade` | String | Comum, Incomum, Raro, Épico, Lendário ou Mítico. Também aceita equivalentes em inglês. |
| `cor_raridade` | Color ou String HTML | Cor personalizada; substitui a cor padrão da raridade. |
| `icone` | Texture2D | Ícone do item. |
| `simbolo` | String | Ícone procedural usado sem textura. |
| `nivel` | int | Mostra um selo +N abaixo do item central. |
| `stats` | Dictionary | Atributos atuais, por exemplo `{"Dano": 86}`. |
| `sufixos` | Dictionary | Sufixos por atributo, por exemplo `{"Crítico": "%"}`. |
| `recursos` | Dictionary | Saldo do jogador. Os nomes devem ser iguais aos usados em `custo`. |
| `chance_sucesso` | int/float | Opcional, informativo, de 0 a 100. |
| `modelo_3d` | PackedScene ou Node3D | Opcional, ativa a prévia 3D. |

Um atributo também pode ser informado como `{"valor": 8, "sufixo": "%"}`.

Se nenhum saldo for informado, o painel não calcula falta de recursos automaticamente. Nesse caso, a lógica pode marcar cada upgrade com `sem_recursos`.

### Upgrades

Você pode criar recursos no editor: **Sistema de arquivos → Criar novo → Recurso → UpgradeForja**. Também pode enviar dicionários. Os dois formatos podem ser misturados no mesmo Array.

| Campo | Descrição |
|---|---|
| `id` | String única e obrigatória. IDs duplicados são ignorados. |
| `nome` | Nome curto exibido no botão. |
| `icone` | Texture2D opcional. |
| `simbolo` | `espada`, `escudo`, `chama`, `cristal`, `coracao`, `raio`, `gota`, `olho`, `estrela`, `asa`, `martelo` ou `moeda`. |
| `nivel` | Nível atual. |
| `nivel_max` | Nível máximo. Padrão: 5. |
| `custo` | Dictionary, por exemplo `{"Ouro": 120, "Ferro Negro": 3}`. Um número em um dicionário de entrada é interpretado como Ouro. |
| `descricao` | Descrição completa. |
| `deltas_stats` | Mudanças do próximo nível, por exemplo `{"Dano": 12, "Crítico": 2}`. Também aceita os aliases `stat_deltas` e `deltas` nos dicionários. |
| `bloqueado` | Bloqueia o upgrade. |
| `motivo_bloqueio` | Explicação exibida ao selecionar o upgrade bloqueado. |
| `sem_recursos` | Força o estado de recursos insuficientes. |

Exemplo com dicionários:

```gdscript
painel.abrir(
	{
		"nome": "Elmo do Guardião",
		"raridade": "Raro",
		"simbolo": "escudo",
		"stats": {"Defesa": 40},
		"recursos": {"Ouro": 300}
	},
	[
		{
			"id": "defesa",
			"nome": "Reforço",
			"simbolo": "escudo",
			"nivel": 1,
			"nivel_max": 5,
			"custo": {"Ouro": 100},
			"descricao": "Reforça as placas do elmo.",
			"deltas_stats": {"Defesa": 8}
		},
		{
			"id": "vitalidade",
			"nome": "Vitalidade",
			"simbolo": "coracao",
			"nivel": 0,
			"nivel_max": 5,
			"custo": 450,
			"descricao": "Concede vitalidade adicional.",
			"deltas_stats": {"Vitalidade": 25}
		}
	]
)
```

A quantidade de botões é sempre a quantidade de upgrades válidos recebidos. A disposição recomendada é de **4 a 8 upgrades**. Acima de 6, os botões diminuem para caber; quantidades muito altas deixam o texto pequeno e podem causar sobreposição. Não há paginação.

Upgrades bloqueados, sem recursos ou maximizados continuam selecionáveis para mostrar seus detalhes, mas não permitem confirmar.

## 5. API

### Sinais

- `upgrade_selecionado(id: String)`: emitido ao abrir, ao mudar a seleção e ao navegar pelo círculo.
- `upgrade_confirmado(id: String)`: emitido somente ao acionar **Forjar** com um upgrade disponível.
- `fechado()`: emitido ao fechar. O painel fica oculto e pode ser reaberto; não é destruído automaticamente.

### Métodos

- `abrir(item_data: Dictionary, upgrades: Array) -> void`
- `atualizar_estado(estado: Dictionary) -> void`: atualização parcial. A seleção é preservada quando o ID continua existindo.
  - `"item"`: substitui o dicionário completo do item. O saldo não muda por este campo; use `"recursos"`.
  - `"upgrades"`: substitui a lista completa.
  - `"upgrade"`: `UpgradeForja` completo ou dicionário parcial contendo `"id"`. Se o ID não existir, adiciona um novo upgrade.
  - `"recursos"`: substitui o saldo.
  - `"resultado"`: `{"sucesso": bool, "mensagem": String}`; libera a confirmação e reproduz a animação.
  - `"liberar"`: se `true`, libera a confirmação sem animação.
- `mostrar_resultado(sucesso: bool, mensagem: String = "") -> void`
- `selecionar(id: String) -> void`
- `obter_upgrade_selecionado() -> String`
- `esta_aguardando_resultado() -> bool`
- `fechar() -> void`
- `definir_preview_3d(modelo: Variant) -> void`
- `obter_viewport_preview() -> SubViewport`
- `obter_container_radial() -> ContainerRadialForja`

## 6. Prévia 3D

Envie uma PackedScene com raiz Node3D no campo `modelo_3d` do item ou chame:

```gdscript
painel.definir_preview_3d(preload("res://modelos/espada.tscn"))
# Voltar ao ícone 2D:
painel.definir_preview_3d(null)
```

A prévia usa um SubViewport com mundo próprio, centraliza e enquadra o modelo automaticamente e o gira lentamente. Desative a rotação com **Girar Preview 3d**.

Se você passar um **Node3D**, o painel assume esse nó: ele será retirado do pai anterior e liberado quando o modelo for trocado. Prefira uma cópia ou uma PackedScene, em vez do objeto original usado no mundo do jogo.

Ao substituir o item por `atualizar_estado({"item": ...})`, inclua novamente `modelo_3d` para manter a prévia. Se preferir a chamada manual, faça-a depois de enviar o item atualizado e repita-a após cada substituição do item.

## 7. Personalização

Selecione a raiz `PainelForja` e ajuste no Inspetor:

- **Raio**, **Angulo Inicial** e **Tamanho Botao**.
- **Ajustar Raio Automaticamente**: quando ativado, aproveita a área central. Desative para usar o raio configurado como limite, em pixels lógicos na base 1280×720.
- **Proporcao Horizontal**: `1.0` cria um círculo perfeito; valores maiores criam uma elipse.
- **Velocidade Runas**: velocidade de rotação do anel.
- **Reduzir Movimento**: desativado por padrão. Defina `painel.reduzir_movimento = true` para desativar a flutuação dos botões, a rotação das runas e da prévia 3D, as brasas e o tremor de feedback.

A flutuação altera somente o conteúdo visual de cada botão; a posição do controle no layout permanece fixa.

O grupo **Arte pintada (opcional)** contém:

- `textura_fundo_painel`
- `textura_fundo_lateral`
- `textura_anel_runas` — use PNG transparente.
- `textura_moldura_central` — use imagem quadrada; o preenchimento procedural é substituído pela arte.
- `textura_botao_upgrade`
- `textura_botao_forjar`
- `textura_icone_item_padrao`

As cores gerais dos botões comuns, do botão Forjar e das barras de rolagem estão em `tema_forja.tres`. As cores dos estados dos upgrades ficam em `botao_upgrade_forja.gd`.

## 8. Resolução e controles

A raiz usa âncoras de tela inteira. A interface é dimensionada proporcionalmente a partir de 1280×720 e ocupa também telas mais largas, mantendo o item centralizado. As colunas laterais têm rolagem quando o conteúdo não cabe.

| Ação | Teclado | Controle (padrão Xbox) |
|---|---|---|
| Próximo upgrade | → ou ↓, E | Direcional →/↓, analógico, RB |
| Upgrade anterior | ← ou ↑, Q | Direcional ←/↑, analógico, LB |
| Selecionar | Clique, ou navegação | A |
| Ir para Forjar | F | X |
| Confirmar Forjar | Enter / Espaço com Forjar em foco | A com Forjar em foco |
| Percorrer todos os controles | Tab / Shift+Tab | — |
| Fechar | Esc | B |

O painel usa `process_mode = Always`, portanto funciona com o jogo pausado. Ele não pausa o jogo sozinho. Desative os controles de gameplay enquanto o painel estiver aberto e restaure-os no sinal `fechado`. Ao fechar, o foco volta ao controle anterior, se houver.

## 9. Arquivos

- `ui/forja/painel_forja.tscn` e `painel_forja.gd`: painel principal e API.
- `ui/forja/botao_upgrade_forja.tscn` e `botao_upgrade_forja.gd`: botão individual de upgrade.
- `ui/forja/container_radial_forja.gd`: disposição radial e conectores.
- `ui/forja/upgrade_forja.gd`: recurso de dados.
- `ui/forja/icone_forja.gd`, `moldura_forja.gd`, `estilo_forja.gd`: desenhos e estilos proceduais.
- `ui/forja/shaders/`: fundo, anel de runas e moldura central.
- `ui/forja/rodape_forja.gd`: faixa ornamental do rodapé, com brasão, runas e instruções.
- `ui/forja/tema_forja.tres`: tema da interface.
- `ui/forja/fontes/`: fontes Cinzel e Alegreya Sans, com licença.
- `ui/forja/demo/`: demonstração independente.
- `preview.png`: captura da demonstração.

## Validação

Executado e renderizado no **Godot 4.3 stable**. Os testes verificaram flutuação dos botões, redução de movimento, seleção, bloqueios, confirmação duplicada, atualização de dados, navegação por teclado e controle, fechamento, prévia 3D e disposição com diferentes quantidades de upgrades em 1280×720, 1920×1080 e outras proporções. Não foi testado no Godot 4.2 nem dentro do projeto original do jogo.
