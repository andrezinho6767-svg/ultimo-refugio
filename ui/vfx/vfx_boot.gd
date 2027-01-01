extends Node
## Aplica brilho de raridade e grau e observa resultados visuais.
## Não altera sistemas, save, data nem tests.

const Efeitos := preload("res://ui/vfx/vfx_efeitos.gd")

var _accum: float = 0.0
var _ultimo_status: Dictionary = {}
var _ranking_visto: int = -1
var _jackpot_visto: String = ""


func _ready() -> void:
	name = "VfxBoot"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)


func _process(delta: float) -> void:
	_accum += delta
	if _accum < 0.08:
		return
	_accum = 0.0
	var tree := get_tree()
	if tree == null:
		return
	_pintar_raridade(tree.root)
	_pintar_grau(tree.root)
	_observar_resultado(tree.root, "AltarStatus")
	_observar_resultado(tree.root, "OficinaStatus")
	_observar_loteria(tree.root)
	_observar_ranking(tree.root)


func _pintar_raridade(root: Node) -> void:
	_varrer_slots(root)


func _varrer_slots(node: Node) -> void:
	if node is ItemSlotButton:
		_aplicar_slot(node as ItemSlotButton)
	for child in node.get_children():
		_varrer_slots(child)


func _aplicar_slot(slot: ItemSlotButton) -> void:
	var item: ItemData = slot.item_data
	var brilho := slot.get_node_or_null("BrilhoRaridade") as ColorRect
	if item == null:
		if brilho != null:
			brilho.visible = false
		return
	if brilho == null:
		brilho = ColorRect.new()
		brilho.name = "BrilhoRaridade"
		brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
		brilho.set_anchors_preset(Control.PRESET_FULL_RECT)
		brilho.color = Color(1, 1, 1, 1)
		slot.add_child(brilho)
	brilho.visible = true
	var cor := item.rarity_color()
	if brilho.material == null:
		brilho.material = Efeitos.material_raridade(cor)
	else:
		(brilho.material as ShaderMaterial).set_shader_parameter("cor", cor)


func _pintar_grau(root: Node) -> void:
	var strip := root.find_child("GemGradeStrip", true, false)
	if strip == null:
		return
	for child in strip.get_children():
		if not (child is Button):
			continue
		var btn := child as Button
		var grau := 0
		var nome := str(btn.name)
		if nome.ends_with("g2") or nome.ends_with("3") or nome.contains("III"):
			grau = 2
		elif nome.ends_with("g1") or nome.ends_with("2") or nome.contains("II"):
			grau = 1
		var brilho := btn.get_node_or_null("BrilhoGrau") as ColorRect
		if brilho == null:
			brilho = ColorRect.new()
			brilho.name = "BrilhoGrau"
			brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
			brilho.set_anchors_preset(Control.PRESET_FULL_RECT)
			brilho.color = Color(1, 1, 1, 1)
			btn.add_child(brilho)
			brilho.material = Efeitos.material_grau(grau)


func _observar_resultado(root: Node, nome: String) -> void:
	var label := root.find_child(nome, true, false) as Label
	if label == null:
		return
	var texto := label.text
	if str(_ultimo_status.get(nome, "")) == texto:
		return
	_ultimo_status[nome] = texto
	if texto == "" or texto.begins_with("Forja do Altar") or texto.begins_with("Mapa v99"):
		return
	var baixo := texto.to_lower()
	var falhou := baixo.contains("falh") or baixo.contains("insuf") or baixo.contains("sem ") or baixo.contains("preview") or baixo.contains("indispon")
	var host := label.get_parent()
	Efeitos.clarao(host if host != null else label, not falhou)


func _observar_loteria(root: Node) -> void:
	var banner := root.find_child("LotteryBanner", true, false) as Label
	var prize := root.find_child("PrizeName", true, false) as Label
	var host := root.find_child("LotteryPanel", true, false)
	if host == null:
		return
	if prize != null and prize.text != "" and prize.text != "Nenhum giro nesta sessão":
		var chave := prize.text
		if chave != _jackpot_visto:
			_jackpot_visto = chave
			Efeitos.abrir_caixa(host)
			if prize.text.to_lower().contains("jackpot") or (banner != null and banner.text.to_lower().contains("jackpot")):
				Efeitos.jackpot(host)


func _observar_ranking(root: Node) -> void:
	var panel := root.find_child("RankingPanel", true, false)
	if panel == null:
		return
	var sd_pb := 0
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null and sm.get("save_data") is Dictionary:
		sd_pb = int((sm.save_data as Dictionary).get("pb", 0))
	if _ranking_visto < 0:
		_ranking_visto = sd_pb
		Efeitos.subir_ranking(panel)
		return
	if sd_pb > _ranking_visto:
		_ranking_visto = sd_pb
		Efeitos.subir_ranking(panel)
