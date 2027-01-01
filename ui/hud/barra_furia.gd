extends Control
## Barra de fúria e feedback da Metamorfose. Lê MetamorfoseManager se existir.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Scale := preload("res://ui/theme/ui_scale.gd")
const Bridge := preload("res://ui/bridge/system_bridge.gd")

var preview_furia: float = 0.0
var preview_ativa: bool = false
var preview_restante: float = 0.0
var preview_evo: int = 0
var _bar: ProgressBar
var _label: Label
var _banner: Label
var _btn: Button
var _flash: ColorRect
var _mgr: Node = null


func _ready() -> void:
	name = "BarraFuria"
	set_process(true)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -220
	offset_top = 168
	offset_right = 220
	offset_bottom = 292
	_build()
	_bind_manager()
	refresh()


func set_preview_furia(value: float) -> void:
	preview_furia = clampf(value, 0.0, 100.0)
	refresh()


func _process(delta: float) -> void:
	if _mgr != null or not preview_ativa:
		return
	preview_restante -= delta
	if preview_restante <= 0.0:
		preview_ativa = false
		preview_restante = 0.0
		refresh()


func refresh() -> void:
	var furia := _furia()
	var ativa := _ativa()
	if _bar != null:
		_bar.value = furia
	if _label != null:
		if Bridge.metamorfose() == null:
			_label.text = "Fúria %.0f/100 · preview" % furia
		else:
			_label.text = "Fúria %.0f/100" % furia
	if _btn != null:
		_btn.disabled = ativa or furia < 100.0
		_btn.text = "Metamorfose ativa" if ativa else "Ativar Metamorfose"
		ThemeKit.style_button(_btn, furia >= 100.0 and not ativa)
	if _banner != null:
		if ativa:
			_banner.text = "Metamorfose ativa · %s" % _form_label()
			_banner.visible = true
		else:
			_banner.visible = false
	if _flash != null:
		_flash.color.a = 0.22 if ativa else 0.0


func try_activate() -> Dictionary:
	var mgr := Bridge.metamorfose()
	if mgr != null and mgr.has_method("ativar"):
		var result: Variant = mgr.call("ativar")
		refresh()
		return result if result is Dictionary else {"ok": false, "msg": "Retorno inválido"}
	if preview_furia < 100.0:
		refresh()
		return {"ok": false, "preview": true, "msg": "Fúria insuficiente no preview."}
	preview_ativa = true
	preview_furia = 0.0
	preview_restante = 10.0
	preview_evo = _weapon_evo()
	_play_activate()
	refresh()
	return {"ok": true, "preview": true, "forma": {"nome": _form_label(), "evo": preview_evo}, "msg": "Preview: Metamorfose ativa por 10 s."}


func _build() -> void:
	_flash = ColorRect.new()
	_flash.name = "MetaFlash"
	_flash.color = Color(1.0, 0.55, 0.18, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)

	var shell := PanelContainer.new()
	shell.name = "FuriaShell"
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	ThemeKit.style_panel(shell)
	add_child(shell)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.add_child(col)
	# keep a local col reference via the shell child
	_fill_furia_col(col)


func _fill_furia_col(col: VBoxContainer) -> void:
	col.add_theme_constant_override("separation", 4)
	_label = Label.new()
	_label.name = "FuriaLabel"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeKit.style_label(_label, false)
	col.add_child(_label)
	_bar = ProgressBar.new()
	_bar.name = "FuriaBar"
	_bar.min_value = 0
	_bar.max_value = 100
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 18)
	col.add_child(_bar)
	_btn = Button.new()
	_btn.name = "AtivarMeta"
	_btn.pressed.connect(func() -> void: try_activate())
	ThemeKit.style_button(_btn, false)
	col.add_child(_btn)
	_banner = Label.new()
	_banner.name = "MetaBanner"
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeKit.style_label(_banner, true)
	_banner.visible = false
	col.add_child(_banner)


func _bind_manager() -> void:
	_mgr = Bridge.metamorfose()
	if _mgr == null:
		return
	if _mgr.has_signal("furia_mudou") and not _mgr.furia_mudou.is_connected(_on_furia):
		_mgr.furia_mudou.connect(_on_furia)
	if _mgr.has_signal("metamorfose_ativada") and not _mgr.metamorfose_ativada.is_connected(_on_ativada):
		_mgr.metamorfose_ativada.connect(_on_ativada)
	if _mgr.has_signal("metamorfose_encerrada") and not _mgr.metamorfose_encerrada.is_connected(_on_encerrada):
		_mgr.metamorfose_encerrada.connect(_on_encerrada)


func _furia() -> float:
	if _mgr != null and "furia" in _mgr:
		return float(_mgr.get("furia"))
	return preview_furia


func _ativa() -> bool:
	if _mgr != null and "ativa" in _mgr:
		return bool(_mgr.get("ativa"))
	return preview_ativa


func is_meta_active() -> bool:
	return _ativa()


func form_evo() -> int:
	if _mgr != null and _mgr.has_method("_evo_arma_classe"):
		return int(_mgr.call("_evo_arma_classe"))
	return preview_evo if preview_ativa else _weapon_evo()


func _form_label() -> String:
	match form_evo():
		1:
			return "Dragão Celestial"
		2:
			return "Fênix Ancestral"
		3:
			return "Divindade Primordial"
		_:
			return "Espírito do Tigre"


func _weapon_evo() -> int:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return 0
	var sd: Variant = save.get("save_data")
	if not (sd is Dictionary):
		return 0
	var eq: Variant = (sd as Dictionary).get("eq", {})
	if not (eq is Dictionary):
		return 0
	var arma: Variant = (eq as Dictionary).get("arma", {})
	if arma is Dictionary:
		return int((arma as Dictionary).get("evo", 0))
	return 0


func _on_furia(_atual: float, _maximo: float) -> void:
	refresh()


func _on_ativada(forma: Dictionary) -> void:
	_play_activate()
	if _banner != null:
		_banner.text = str(forma.get("nome", "Metamorfose"))
		_banner.visible = true
	refresh()


func _on_encerrada() -> void:
	preview_ativa = false
	refresh()


func _play_activate() -> void:
	if _flash == null:
		return
	_flash.color = Color(1.0, 0.62, 0.22, 0.38)
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.18, 0.45)
