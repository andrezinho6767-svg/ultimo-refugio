extends PanelContainer
## Cartão de item e comparação com o que está equipado no mesmo slot.

const Tema := preload("res://scripts/ui/PainelTema.gd")
const Model := preload("res://scripts/ui/mochila/mochila_item_model.gd")

var _corpo: HBoxContainer


func _ready() -> void:
	name = "TooltipComparacao"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	z_index = 40
	Tema.apply_panel(self)
	_corpo = HBoxContainer.new()
	_corpo.add_theme_constant_override("separation", 12)
	add_child(_corpo)


static func diferencas(novo: Dictionary, equipado: Dictionary) -> Array[Dictionary]:
	var chaves: Dictionary = {}
	for fonte in [novo.get("stats", {}), equipado.get("stats", {})]:
		if fonte is Dictionary:
			for chave in (fonte as Dictionary).keys():
				chaves[str(chave)] = true
	var out: Array[Dictionary] = []
	var nomes := chaves.keys()
	nomes.sort()
	for chave in nomes:
		var atual := _valor(novo, str(chave))
		var antes := 0.0 if equipado.is_empty() else _valor(equipado, str(chave))
		var delta := atual - antes
		var sentido := "igual"
		if delta > 0.001:
			sentido = "melhor"
		elif delta < -0.001:
			sentido = "pior"
		out.append({
			"chave": str(chave),
			"rotulo": str(Model.STAT_LABELS.get(str(chave), str(chave).capitalize())),
			"novo": atual,
			"equipado": antes,
			"delta": delta,
			"sentido": sentido,
		})
	return out


static func bbcode(item: Dictionary, equipado: Dictionary) -> String:
	var linhas: PackedStringArray = ["[b]Comparação[/b]"]
	if equipado.is_empty():
		linhas.append("Slot vazio: os atributos entram como ganho.")
	else:
		linhas.append("Equipado: %s" % Model.display_name(equipado))
	var diffs := diferencas(item, equipado)
	for row in diffs:
		var sentido := str(row.get("sentido", "igual"))
		var delta := float(row.get("delta", 0))
		if sentido == "melhor":
			linhas.append("[color=#73e685]▲ +%s %s[/color]" % [_fmt(delta), str(row.get("rotulo", ""))])
		elif sentido == "pior":
			linhas.append("[color=#f26b66]▼ %s %s[/color]" % [_fmt(delta), str(row.get("rotulo", ""))])
		else:
			linhas.append("[color=#b3b3b3]%s igual[/color]" % str(row.get("rotulo", "")))
	linhas.append(resumo(diffs))
	return "\n".join(linhas)


static func resumo(diffs: Array) -> String:
	var melhor := 0
	var pior := 0
	var poder := 0.0
	for row in diffs:
		if not (row is Dictionary):
			continue
		poder += float((row as Dictionary).get("delta", 0))
		if str((row as Dictionary).get("sentido", "")) == "melhor":
			melhor += 1
		elif str((row as Dictionary).get("sentido", "")) == "pior":
			pior += 1
	if melhor == 0 and pior == 0:
		return "Sem mudança de atributos."
	return "Poder %+d · %d melhor · %d pior" % [int(round(poder)), melhor, pior]


static func equipado_no_slot(itens: Array, slot: String) -> Dictionary:
	if slot == "":
		return {}
	for item in itens:
		if item is Dictionary and bool((item as Dictionary).get("equipado", false)) and str((item as Dictionary).get("slot", "")) == slot:
			return item as Dictionary
	return {}


func mostrar(item: Dictionary, equipado: Dictionary, ancora: Vector2) -> void:
	if _corpo == null:
		_ready()
	for child in _corpo.get_children():
		_corpo.remove_child(child)
		child.queue_free()
	_corpo.add_child(_cartao(item, false))
	if Model.is_equipment(item):
		_corpo.add_child(_cartao(equipado, true))
		_corpo.add_child(_diffs(item, equipado))
	visible = true
	var minimo := _corpo.get_combined_minimum_size() + Vector2(24, 20)
	custom_minimum_size = minimo
	size = minimo
	var vp := get_viewport_rect().size if get_viewport() != null else Vector2(1920, 1080)
	var destino := ancora + Vector2(18, 18)
	destino.x = minf(destino.x, vp.x - size.x - 8.0)
	destino.y = minf(destino.y, vp.y - size.y - 8.0)
	global_position = destino


func esconder() -> void:
	visible = false


func _cartao(item: Dictionary, equipado: bool) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(180, 0)
	if equipado:
		var tag := Label.new()
		tag.text = "Equipado"
		Tema.style_label(tag, true)
		col.add_child(tag)
	if item.is_empty():
		var vazio := Label.new()
		vazio.text = "Slot vazio"
		Tema.style_label(vazio, false)
		col.add_child(vazio)
		return col
	var nome := Label.new()
	nome.text = Model.display_name(item)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Tema.style_label(nome, true)
	nome.add_theme_color_override("font_color", Model.rarity_color(item))
	col.add_child(nome)
	var meta := Label.new()
	var nivel := int(item.get("nivel", item.get("forge", 0)))
	meta.text = "%s · %s · Nv. %d" % [Model.rarity_label(item), Model.slot_label(item), nivel]
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Tema.style_label(meta, false)
	col.add_child(meta)
	for linha in Model.format_stats(item):
		var stat := Label.new()
		stat.text = linha
		Tema.style_label(stat, false)
		col.add_child(stat)
	return col


func _diffs(item: Dictionary, equipado: Dictionary) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.name = "TooltipDiffs"
	var diffs := diferencas(item, equipado)
	for row in diffs:
		var lbl := Label.new()
		var delta := float(row.get("delta", 0))
		var sentido := str(row.get("sentido", "igual"))
		if sentido == "melhor":
			lbl.text = "▲ +%s %s" % [_fmt(delta), str(row.get("rotulo", ""))]
			lbl.add_theme_color_override("font_color", Color(0.45, 0.90, 0.52))
		elif sentido == "pior":
			lbl.text = "▼ %s %s" % [_fmt(delta), str(row.get("rotulo", ""))]
			lbl.add_theme_color_override("font_color", Color(0.95, 0.42, 0.40))
		else:
			lbl.text = "%s igual" % str(row.get("rotulo", ""))
			lbl.add_theme_color_override("font_color", Color(0.70, 0.70, 0.70))
		col.add_child(lbl)
	var resumo_lbl := Label.new()
	resumo_lbl.name = "TooltipResumo"
	resumo_lbl.text = resumo(diffs)
	Tema.style_label(resumo_lbl, false)
	col.add_child(resumo_lbl)
	return col


static func _valor(item: Dictionary, chave: String) -> float:
	var stats: Variant = item.get("stats", {})
	if stats is Dictionary and (stats as Dictionary).has(chave):
		return float((stats as Dictionary)[chave])
	return 0.0


static func _fmt(n: float) -> String:
	if is_equal_approx(n, roundf(n)):
		return str(int(roundf(n)))
	return "%.1f" % n
