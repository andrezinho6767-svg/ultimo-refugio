extends HBoxContainer
const _NumFmt := preload("res://scripts/core/NumberFormat.gd")
# SkillBar — mostra as 3 habilidades da classe atual e liga a barra ao SkillSystem.
# Cada slot: tecla (2/3/4), nome, custo de mana, recarga restante (número + varredura)
# e estado: pronta, em recarga, sem mana (tom azulado), bloqueada por nível (cadeado).
# Feedback: clarão ao usar, clarão vermelho + tremor + motivo quando falha.
# Clique no slot usa a habilidade (mesmo caminho das teclas: PlayerController.use_class_skill).

const SLOT_KEYS := ["2", "3", "4"]
const SLOT_SIZE := Vector2(150, 64)

var _slots: Array[Button] = []
var _built_class: String = ""
var _flash: Dictionary = {}   # index -> tempo restante do aviso de falha
var _use_flash: Dictionary = {} # index -> tempo restante do clarão de uso
var _shake: Dictionary = {}
var _base_pos: Dictionary = {}
var _connected_sys: Node = null


func _ready() -> void:
	add_to_group("skill_bar")
	alignment = BoxContainer.ALIGNMENT_CENTER
	var sys := _sys()
	if sys:
		_connected_sys = sys
		if sys.has_signal("skills_changed"):
			sys.skills_changed.connect(_on_skills_changed)
		if sys.has_signal("skill_failed"):
			sys.skill_failed.connect(_on_skill_failed)
		if sys.has_signal("skill_cast"):
			sys.skill_cast.connect(_on_skill_cast)
	_rebuild()


func _exit_tree() -> void:
	# Evita receber sinais do autoload depois de sair da cena.
	if _connected_sys != null and is_instance_valid(_connected_sys):
		if _connected_sys.has_signal("skills_changed") and _connected_sys.skills_changed.is_connected(_on_skills_changed):
			_connected_sys.skills_changed.disconnect(_on_skills_changed)
		if _connected_sys.has_signal("skill_failed") and _connected_sys.skill_failed.is_connected(_on_skill_failed):
			_connected_sys.skill_failed.disconnect(_on_skill_failed)
		if _connected_sys.has_signal("skill_cast") and _connected_sys.skill_cast.is_connected(_on_skill_cast):
			_connected_sys.skill_cast.disconnect(_on_skill_cast)
	_connected_sys = null


func _process(delta: float) -> void:
	var sys := _sys()
	if sys == null:
		return
	var hero_class: String = sys.get_current_class()
	if hero_class != _built_class:
		_rebuild()
	var skills: Array = sys.get_skills(hero_class)
	for i in _slots.size():
		if i >= skills.size():
			continue
		var b := _slots[i]
		if not is_instance_valid(b):
			continue
		var skill: Dictionary = skills[i]
		var cd: float = sys.get_cooldown(hero_class, i)
		var cost := float(skill.get("mana", 0))
		var no_mana: bool = sys.mana < cost
		var locked: bool = sys.has_method("is_unlocked") and not sys.is_unlocked(i, hero_class)
		var line2 := ""
		var line3 := "%d mana" % int(cost)
		if locked:
			line2 = "Nv. %d" % int(sys.unlock_level(i)) if sys.has_method("unlock_level") else "bloqueada"
			b.modulate = Color(0.45, 0.45, 0.5)
		elif _flash.get(i, 0.0) > 0.0:
			_flash[i] = _flash[i] - delta
			line2 = str(_flash.get("motivo_%d" % i, ""))
			b.modulate = Color(1.0, 0.45, 0.45)
		elif cd > 0.0:
			line2 = _NumFmt.fmt_cooldown(cd)
			b.modulate = Color(0.65, 0.65, 0.65)
		elif no_mana:
			line2 = "sem mana"
			b.modulate = Color(0.55, 0.65, 1.0)
		else:
			line2 = "pronta"
			b.modulate = Color.WHITE
		if _use_flash.get(i, 0.0) > 0.0:
			_use_flash[i] = _use_flash[i] - delta
			b.modulate = Color(1.6, 1.5, 0.9)
		b.text = "[%s] %s\n%s · %s" % [SLOT_KEYS[i], skill.get("nome", "?"), line2, line3]
		var overlay := b.get_node_or_null("Cooldown") as ColorRect
		if overlay:
			var ratio: float = sys.get_cooldown_ratio(hero_class, i)
			overlay.visible = ratio > 0.0 and not locked
			overlay.anchor_top = 1.0 - ratio
			overlay.offset_top = 0.0
		var lock := b.get_node_or_null("Lock") as ColorRect
		if lock:
			lock.visible = locked
		# tremor
		if _shake.get(i, 0.0) > 0.0:
			_shake[i] = _shake[i] - delta
			if not _base_pos.has(i):
				_base_pos[i] = b.position
			b.position.x = b.position.x + sin(_shake[i] * 60.0) * 3.0
			if _shake[i] <= 0.0:
				pass


func _rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_slots.clear()
	_base_pos.clear()
	var sys := _sys()
	if sys == null:
		return
	_built_class = sys.get_current_class()
	var skills: Array = sys.get_skills(_built_class)
	for i in skills.size():
		var b := Button.new()
		b.name = "Slot%d" % (i + 1)
		b.custom_minimum_size = SLOT_SIZE
		b.focus_mode = Control.FOCUS_NONE
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.clip_contents = true
		b.add_theme_font_size_override("font_size", 13)
		var overlay := ColorRect.new()
		overlay.name = "Cooldown"
		overlay.color = Color(0, 0, 0, 0.55)
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		overlay.visible = false
		b.add_child(overlay)
		var lock := ColorRect.new()
		lock.name = "Lock"
		lock.color = Color(0.05, 0.05, 0.08, 0.45)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock.set_anchors_preset(Control.PRESET_FULL_RECT)
		lock.visible = false
		b.add_child(lock)
		b.pressed.connect(_on_slot_pressed.bind(i))
		add_child(b)
		_slots.append(b)


func _on_slot_pressed(index: int) -> void:
	if not is_inside_tree():
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var p = players[0]
	if p.has_method("use_class_skill"):
		p.use_class_skill(index)
	elif _sys():
		_sys().use_skill(index, p)


func _on_skills_changed(_hero_class: String) -> void:
	if not is_inside_tree():
		return
	_rebuild()


func _on_skill_cast(_hero_class: String, index: int, _skill: Dictionary) -> void:
	if not is_inside_tree():
		return
	if index < 0 or index >= _slots.size():
		return
	_use_flash[index] = 0.18


func _on_skill_failed(index: int, reason: String) -> void:
	if not is_inside_tree():
		return
	if index < 0 or index >= _slots.size():
		return
	var msg := ""
	match reason:
		"recarga":
			msg = "em recarga"
		"mana":
			msg = "sem mana"
		"sem_alvo":
			msg = "sem alvo"
		"bloqueada":
			var sys := _sys()
			msg = "bloqueada"
			if sys and sys.has_method("unlock_level"):
				msg = "nível %d" % int(sys.unlock_level(index))
		_:
			msg = "indisponível"
	_flash[index] = 0.8
	_flash["motivo_%d" % index] = msg
	_shake[index] = 0.35


func _sys() -> Node:
	# Ao trocar de cena a barra antiga já saiu da árvore, mas ainda pode receber
	# sinais do SkillSystem (autoload); get_node("/root/...") falharia.
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/SkillSystem")
