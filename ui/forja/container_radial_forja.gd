extends Container
class_name ContainerRadialForja
## Distribui todos os filhos Control visíveis em ângulos iguais.
## 0° = direita; ângulos positivos seguem o sentido horário na tela.

signal layout_alterado

@export_group("Disposição radial")
@export_range(40.0, 800.0, 1.0, "or_greater") var raio: float = 220.0:
	set(v):
		raio = v
		queue_sort()
## Ângulo do primeiro botão, em graus. -90° coloca o primeiro no topo.
@export_range(-360.0, 360.0, 1.0) var angulo_inicial: float = -90.0:
	set(v):
		angulo_inicial = v
		queue_sort()
## Reduz o raio e os botões quando necessário para caber no contêiner.
@export var ajustar_automaticamente: bool = true:
	set(v):
		ajustar_automaticamente = v
		queue_sort()
## Na resolução de 1080p o painel inteiro já é ampliado.
## Se ativado, o raio usa todo o espaço disponível, ignorando o limite de "raio".
@export var expandir_para_ocupar_area: bool = true:
	set(v):
		expandir_para_ocupar_area = v
		queue_sort()
@export var tamanho_botao: Vector2 = Vector2(154, 88):
	set(v):
		tamanho_botao = v
		queue_sort()
## 1.0 = círculo perfeito. Valores maiores alongam apenas o eixo horizontal.
@export_range(1.0, 1.6, 0.01) var proporcao_horizontal: float = 1.0:
	set(v):
		proporcao_horizontal = v
		queue_sort()

var raio_central: float = 140.0
var raio_atual: float = 220.0
var _tempo: float = 0.0
var reduzir_movimento: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_sort)


func botoes() -> Array[Control]:
	var lista: Array[Control] = []
	for filho in get_children():
		if filho is Control and (filho as Control).visible and not filho.is_queued_for_deletion():
			lista.append(filho as Control)
	return lista


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_organizar()


func _process(delta: float) -> void:
	if is_visible_in_tree() and not reduzir_movimento:
		_tempo += delta
		queue_redraw()


func _organizar() -> void:
	if not is_inside_tree() or size.x <= 1.0 or size.y <= 1.0:
		return
	var lista: Array[Control] = botoes()
	var n: int = lista.size()
	var centro: Vector2 = size * 0.5
	var tam: Vector2 = tamanho_botao

	if n > 6:
		var reducao: float = clampf(1.0 - float(n - 6) * 0.065, 0.52, 1.0)
		tam *= reducao

	var limite_y: float = (size.y - tam.y) * 0.5 - 13.0
	var limite_x: float = ((size.x - tam.x) * 0.5 - 10.0) / maxf(proporcao_horizontal, 0.01)
	var limite: float = maxf(20.0, minf(limite_x, limite_y))
	var r: float = raio
	if ajustar_automaticamente:
		r = limite if expandir_para_ocupar_area else minf(raio, limite)
		r = minf(r, 290.0 * maxf(1.0, size.y / 600.0)) if expandir_para_ocupar_area else r

	raio_atual = r
	var menor_distancia: float = INF
	for i in n:
		var ang: float = deg_to_rad(angulo_inicial) + TAU * float(i) / float(n)
		var dir := Vector2(cos(ang), sin(ang))
		var deslocamento := Vector2(dir.x * r * proporcao_horizontal, dir.y * r)
		fit_child_in_rect(lista[i], Rect2(centro + deslocamento - tam * 0.5, tam))

		# Distância do centro até a borda do retângulo, seguindo o conector.
		var t: float = INF
		if absf(deslocamento.x) > 0.001:
			t = minf(t, (tam.x * 0.5) / absf(deslocamento.x))
		if absf(deslocamento.y) > 0.001:
			t = minf(t, (tam.y * 0.5) / absf(deslocamento.y))
		menor_distancia = minf(menor_distancia, deslocamento.length() * (1.0 - t))

	if n == 0:
		raio_central = minf(size.x, size.y) * 0.25
	else:
		raio_central = clampf(menor_distancia - 36.0, 55.0, minf(size.x, size.y) * 0.30)
	queue_redraw()
	layout_alterado.emit()


func _intersecao(direcao: Vector2, tam: Vector2) -> float:
	var tx: float = INF if absf(direcao.x) < 0.0001 else tam.x * 0.5 / absf(direcao.x)
	var ty: float = INF if absf(direcao.y) < 0.0001 else tam.y * 0.5 / absf(direcao.y)
	return minf(tx, ty)


func _draw() -> void:
	var centro: Vector2 = size * 0.5
	# Órbita discreta.
	var orbita := PackedVector2Array()
	for i in 129:
		var a: float = TAU * float(i) / 128.0
		orbita.append(centro + Vector2(cos(a) * raio_atual * proporcao_horizontal, sin(a) * raio_atual))
	draw_polyline(orbita, Color(0.43, 0.30, 0.19, 0.22), 1.0, true)

	var lista: Array[Control] = botoes()
	for controle in lista:
		var alvo: Vector2 = controle.position + controle.size * 0.5
		if controle is BotaoUpgradeForja:
			alvo.y += (controle as BotaoUpgradeForja).deslocamento_visual
		var delta: Vector2 = alvo - centro
		var distancia: float = delta.length()
		if distancia < 1.0:
			continue
		var dir: Vector2 = delta / distancia
		var inicio: Vector2 = centro + dir * raio_central * 0.65
		var fim: Vector2 = alvo - dir * _intersecao(dir, controle.size)
		var c := Color(0.30, 0.28, 0.28)
		var ativo: bool = false
		var destaque: bool = false
		if controle is BotaoUpgradeForja:
			var b := controle as BotaoUpgradeForja
			c = b.cor_estado()
			ativo = b.estado == BotaoUpgradeForja.Estado.DISPONIVEL or b.estado == BotaoUpgradeForja.Estado.MAXIMIZADO
			destaque = b.selecionado or b.has_focus()

		draw_line(inicio, fim, Color(0.025, 0.02, 0.02, 0.9), 8.0, true)
		if ativo:
			var pulso: float = 0.5 + 0.5 * sin(_tempo * 2.2 + float(controle.get_index()))
			draw_line(inicio, fim, Color(c.r, c.g, c.b, 0.10 + 0.08 * pulso + (0.12 if destaque else 0.0)), 12.0 if destaque else 8.0, true)
			draw_line(inicio, fim, Color(c.r, c.g, c.b, 0.95 if destaque else 0.70), 3.0 if destaque else 2.0, true)
			for j in 2:
				var fase: float = fposmod(_tempo * (0.65 if destaque else 0.38) + float(j) * 0.5 + float(controle.get_index()) * 0.17, 1.0)
				var p: Vector2 = inicio.lerp(fim, fase)
				draw_circle(p, 2.6 if destaque else 1.8, Color(1.0, 0.83, 0.52, sin(fase * PI) * 0.9))
		else:
			draw_dashed_line(inicio, fim, Color(0.36, 0.33, 0.34, 0.85), 1.5, 6.0, true)

		var normal := Vector2(-dir.y, dir.x)
		var meio: Vector2 = inicio.lerp(fim, 0.52)
		var s: float = 5.0 if destaque else 3.8
		var losango := PackedVector2Array([meio + dir * s, meio + normal * s, meio - dir * s, meio - normal * s, meio + dir * s])
		draw_colored_polygon(PackedVector2Array([losango[0], losango[1], losango[2], losango[3]]), c if ativo else Color(0.18, 0.16, 0.17))
		draw_polyline(losango, c if ativo else Color(0.43, 0.39, 0.38), 1.0, true)
