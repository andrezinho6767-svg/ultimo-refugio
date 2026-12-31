extends Control
## Contas: perfil, save local, slots visuais e opções básicas.

signal closed

const Chrome := preload("res://ui/lobby/ar_panel_chrome.gd")
const Catalog := preload("res://ui/lobby/lobby_tab_catalog.gd")

var _profile: RichTextLabel
var _save_info: RichTextLabel
var _slots: HBoxContainer
var _status: Label
var _master: HSlider
var _sfx: HSlider
var _music: HSlider
var _full: CheckButton


func _ready() -> void:
	name = "LobbyAccountsPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	refresh()


func _unhandled_input(event: InputEvent) -> void:
	Chrome.handle_escape(self, event)


func refresh() -> void:
	var sd := Chrome.save_data(self)
	var cfg: Variant = Catalog.load_json("res://data/save_config.json")
	var ver: Variant = Catalog.load_json("res://data/version.json")
	var cloud: Variant = Catalog.load_json("res://data/cloud.json")
	var lines: PackedStringArray = []
	lines.append("[b]%s[/b]" % str(sd.get("nome", "Herói")))
	lines.append("Classe: %s    Nível: %s" % [Catalog.class_name_pt(sd), str(sd.get("nivel", 1))])
	lines.append("XP: %s    PB: %s    Energia: %s" % [
		Catalog.fmt_int(int(sd.get("xp", 0))),
		Catalog.fmt_int(int(sd.get("pb", 0))),
		str(sd.get("energia", 0)),
	])
	lines.append("Ouro %s  ·  Jade %s  ·  Cristais %s" % [
		Catalog.fmt_int(int(sd.get("ouro", 0))),
		Catalog.fmt_int(int(sd.get("jade", 0))),
		Catalog.fmt_int(int(sd.get("cristais", 0))),
	])
	_profile.text = "\n".join(lines)

	var sm := get_node_or_null("/root/SaveManager")
	var save_lines: PackedStringArray = []
	save_lines.append("[b]Save local[/b]")
	save_lines.append("Arquivo: user://refugio_save.json")
	save_lines.append("Versão do save: %s" % str(sd.get("versao", "-")))
	if sm != null:
		save_lines.append("Carregado do disco: %s" % str(sm.get("loaded_from_disk")))
		save_lines.append("Backup recuperado: %s" % str(sm.get("recovered_from_backup")))
	save_lines.append("Existe no disco: %s" % str(FileAccess.file_exists("user://refugio_save.json")))
	if cfg is Dictionary:
		save_lines.append("Slots configurados: %s    Auto-save: %s    Intervalo: %ss" % [
			str(cfg.get("slots", 1)), str(cfg.get("auto_save", true)), str(cfg.get("intervalo", 60))
		])
	if ver is Dictionary:
		save_lines.append("Build: %s.%s.%s %s" % [str(ver.get("major", 0)), str(ver.get("minor", 0)), str(ver.get("patch", 0)), str(ver.get("build", ""))])
	if cloud is Dictionary:
		save_lines.append("Nuvem: %s (%s)" % [str(cloud.get("habilitado", false)), str(cloud.get("provedor", "nenhum"))])
	save_lines.append("")
	save_lines.append("[color=#f0c86a]TODO: SaveManager usa um único arquivo. Troca de slot exige API SaveManager.load_slot(n).[/color]")
	_save_info.text = "\n".join(save_lines)
	_fill_slots(cfg)
	_sync_options()


func _build() -> void:
	var shell := PanelContainer.new()
	shell.name = "AccountsShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.add_theme_stylebox_override("panel", Chrome.panel_box())
	add_child(shell)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	shell.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	head.add_child(Chrome.make_icon("☺", Color(0.76, 0.86, 0.96), Color(0.98, 0.84, 0.42)))
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	titles.add_child(Chrome.label("Contas", 22, Chrome.GOLD))
	titles.add_child(Chrome.label("Perfil local, slots e opções.", 13, Chrome.MUTED))
	var back := Chrome.make_button("Voltar")
	back.name = "PanelBack"
	back.pressed.connect(_on_back)
	head.add_child(back)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root.add_child(body)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	left.add_child(Chrome.label("Perfil", 16, Chrome.GOLD))
	_profile = Chrome.rich()
	_profile.name = "AccountProfile"
	_profile.custom_minimum_size = Vector2(0, 110)
	left.add_child(_profile)
	left.add_child(Chrome.label("Slots de save", 16, Chrome.GOLD))
	_slots = HBoxContainer.new()
	_slots.name = "SaveSlots"
	_slots.add_theme_constant_override("separation", 8)
	left.add_child(_slots)
	_save_info = Chrome.rich()
	_save_info.name = "SaveInfo"
	left.add_child(_save_info)

	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(280, 0)
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	right.add_child(Chrome.label("Opções básicas", 16, Chrome.GOLD))
	_master = _slider_row(right, "Volume geral")
	_sfx = _slider_row(right, "Efeitos")
	_music = _slider_row(right, "Música")
	_full = CheckButton.new()
	_full.name = "OptFullscreen"
	_full.text = "Tela cheia"
	_full.add_theme_color_override("font_color", Chrome.TEXT)
	right.add_child(_full)
	var apply := Chrome.make_button("Aplicar opções")
	apply.name = "ApplyOptions"
	apply.pressed.connect(_apply_options)
	right.add_child(apply)
	var save_btn := Chrome.make_button("Salvar agora")
	save_btn.name = "SaveNow"
	save_btn.pressed.connect(_save_now)
	right.add_child(save_btn)
	_status = Chrome.label("", 13, Chrome.OK)
	_status.name = "AccountStatus"
	right.add_child(_status)
	right.add_child(Chrome.label("As opções usam o autoload Settings. Slots extras permanecem só visuais.", 12, Chrome.MUTED))


func _slider_row(parent: Control, caption: String) -> HSlider:
	parent.add_child(Chrome.label(caption, 12, Chrome.MUTED))
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.01
	s.custom_minimum_size = Vector2(0, 18)
	parent.add_child(s)
	return s


func _fill_slots(cfg: Variant) -> void:
	Chrome.clear_children(_slots)
	var n := 3
	if cfg is Dictionary:
		n = maxi(1, int(cfg.get("slots", 3)))
	var sm := get_node_or_null("/root/SaveManager")
	var can_switch := sm != null and sm.has_method("load_slot")
	for i in n:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(132, 128)
		var active := i == 0
		card.add_theme_stylebox_override("panel", Chrome.card_box(active, active))
		Chrome.bind_card_hover(card)
		var box := VBoxContainer.new()
		card.add_child(box)
		box.add_child(Chrome.make_icon("☺" if active else "▢"))
		box.add_child(Chrome.label("Slot %d" % (i + 1), 13, Chrome.GOLD if active else Chrome.TEXT))
		box.add_child(Chrome.label("Ativo" if active else "Reservado", 11, Chrome.OK if active else Chrome.MUTED))
		var btn := Chrome.make_button("Usar" if not active else "Atual")
		btn.disabled = active or not can_switch
		var slot := i
		btn.pressed.connect(func() -> void:
			_try_slot(slot)
		)
		box.add_child(btn)
		_slots.add_child(card)


func _try_slot(slot: int) -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("load_slot"):
		sm.call("load_slot", slot)
		_status.text = "Slot %d carregado." % (slot + 1)
		refresh()
		return
	_status.text = "TODO: SaveManager.load_slot(%d) indisponível. Slot não alterado." % slot


func _sync_options() -> void:
	var st := get_node_or_null("/root/Settings")
	if st == null:
		return
	_master.value = float(st.get("master"))
	_sfx.value = float(st.get("sfx"))
	_music.value = float(st.get("music"))
	_full.button_pressed = bool(st.get("fullscreen"))


func _apply_options() -> void:
	var st := get_node_or_null("/root/Settings")
	if st == null:
		_status.text = "Settings indisponível."
		return
	st.set("master", float(_master.value))
	st.set("sfx", float(_sfx.value))
	st.set("music", float(_music.value))
	st.set("fullscreen", bool(_full.button_pressed))
	if st.has_method("apply"):
		st.call("apply")
		_status.text = "Opções aplicadas."
	else:
		_status.text = "TODO: Settings.apply indisponível."


func _save_now() -> void:
	var sm := get_node_or_null("/root/SaveManager")
	if sm != null and sm.has_method("store"):
		sm.call("store")
		_status.text = "Progresso salvo."
		refresh()
	else:
		_status.text = "SaveManager indisponível."


func _on_back() -> void:
	closed.emit()
	Chrome.request_close(self)
