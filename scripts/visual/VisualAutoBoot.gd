extends Node

const _Ornaments := preload("res://scripts/visual/VisualUIOrnaments.gd")
const _CombatResults := preload("res://scripts/visual/VisualCombatResults.gd")
const _CombatHUD := preload("res://scripts/visual/VisualCombatHUD.gd")
const _Applier := preload("res://scripts/visual/KayKitPainterlyApplier.gd")
const _MainMenu := preload("res://scripts/visual/VisualMainMenu.gd")
const _LobbyHub := preload("res://scripts/visual/VisualLobbyHub.gd")

## v5 — VisualAutoBoot (autoload recomendado).
## Anexa automaticamente o VisualBootstrap (VisualSceneBootstrap) ao Combat e
## ao Lobby sem precisar editar nenhuma cena.
##
## Ativar em project.godot [autoload]:
##   VisualAutoBoot="*res://scripts/visual/VisualAutoBoot.gd"
##
## API pública (v5):
##   VisualAutoBoot.set_quality(0..3)     # troca qualidade em tempo real (LOW..ULTRA)
##   VisualAutoBoot.get_quality() -> int  # qualidade ativa
##   VisualAutoBoot.get_preset() -> int   # 0=Combat, 1=Lobby, -1=outra cena
##   VisualAutoBoot.get_active_bootstrap() -> Node
##   VisualAutoBoot.restyle_active_scene()

const BOOTSTRAP_SCRIPT_PATH := "res://scripts/visual/VisualSceneBootstrap.gd"
const BOOTSTRAP_NODE_NAME := "VisualBootstrap"

const SCENE_PRESETS := {
	"res://scenes/combat/Combat.tscn": 0,
	"res://scenes/lobby/Lobby.tscn": 1,
}

const ROOT_NAME_PRESETS := {
	"Combat": 0,
	"Lobby": 1,
}

@export var enabled: bool = true

var _last_scene: Node = null
var _active_bootstrap: Node = null
var _active_preset: int = -1
var _quality_override: int = -1
var _pending: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tree: SceneTree = get_tree()
	if tree != null and not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)
	_schedule_check()


func _process(_delta: float) -> void:
	if not enabled:
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var scene: Node = tree.current_scene
	if scene != _last_scene:
		_schedule_check()
	elif scene != null and is_instance_valid(scene) and _preset_for_scene(scene) >= 0 and not _scene_has_bootstrap(scene):
		_schedule_check()


func _on_node_added(_node: Node) -> void:
	_schedule_check()


func _schedule_check() -> void:
	if _pending:
		return
	_pending = true
	call_deferred("_check_scene")


func _check_scene() -> void:
	_pending = false
	if not enabled:
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var scene: Node = tree.current_scene
	if scene == null or not is_instance_valid(scene):
		_last_scene = null
		_active_bootstrap = null
		_active_preset = -1
		return
	if scene == _last_scene and _scene_has_bootstrap(scene):
		return
	_last_scene = scene

	if scene is Control and (scene.scene_file_path == "res://scenes/MainMenu.tscn" or scene.name == "MainMenu"):
		_active_preset = -1
		_active_bootstrap = null
		_MainMenu.attach_to(scene as Control)
		return

	var preset: int = _preset_for_scene(scene)
	_active_preset = preset
	if preset < 0:
		_active_bootstrap = null
		return

	var existing: Node = _find_bootstrap(scene)
	if existing != null:
		_active_bootstrap = existing
		if preset == 1:
			_LobbyHub.attach_to(scene)
		elif preset == 0:
			_attach_combat_nav(scene)
		if _quality_override >= 0 and existing.has_method("apply_quality"):
			existing.set("quality_override", _quality_override)
			existing.call("apply_quality", _quality_override)
		return

	if not ResourceLoader.exists(BOOTSTRAP_SCRIPT_PATH):
		push_warning("VisualAutoBoot: %s não encontrado." % BOOTSTRAP_SCRIPT_PATH)
		return
	var script: Script = load(BOOTSTRAP_SCRIPT_PATH) as Script
	if script == null or not script.can_instantiate():
		push_warning("VisualAutoBoot: não foi possível carregar o VisualSceneBootstrap.")
		return

	var boot := Node3D.new()
	boot.name = BOOTSTRAP_NODE_NAME
	boot.set_script(script)
	boot.set("preset", preset)
	if _quality_override >= 0:
		boot.set("quality_override", _quality_override)
	scene.add_child(boot)
	_active_bootstrap = boot
	if preset == 1:
		_LobbyHub.attach_to(scene)
	elif preset == 0:
		_attach_combat_nav(scene)


# ---------------------------------------------------------------- API pública v5

## Define a qualidade gráfica em tempo real (0=LOW, 1=MEDIUM, 2=HIGH, 3=ULTRA).
## Passar -1 volta a seguir o autoload Settings.
func set_quality(quality: int) -> void:
	if quality < 0:
		_quality_override = -1
	else:
		_quality_override = clampi(quality, 0, 3)

	var tree: SceneTree = get_tree()
	if tree != null and _quality_override >= 0:
		var settings: Node = tree.root.get_node_or_null("Settings")
		if settings == null:
			settings = tree.root.get_node_or_null("SettingsManager")
		if settings != null and "graphics_quality" in settings:
			settings.set("graphics_quality", _quality_override)

	var boot: Node = get_active_bootstrap()
	if boot != null:
		boot.set("quality_override", _quality_override)
		var q: int = _quality_override if _quality_override >= 0 else _Applier.get_current_quality(tree)
		if boot.has_method("apply_quality"):
			boot.call("apply_quality", q)


func get_quality() -> int:
	var boot: Node = get_active_bootstrap()
	if boot != null and boot.has_method("get_quality"):
		return int(boot.call("get_quality"))
	if _quality_override >= 0:
		return _quality_override
	return _Applier.get_current_quality(get_tree())


func get_preset() -> int:
	return _active_preset


func get_active_bootstrap() -> Node:
	if _active_bootstrap != null and is_instance_valid(_active_bootstrap):
		return _active_bootstrap
	var tree: SceneTree = get_tree()
	if tree != null and tree.current_scene != null:
		_active_bootstrap = _find_bootstrap(tree.current_scene)
	return _active_bootstrap


func set_ui_theme_enabled(flag: bool) -> void:
	var boot: Node = get_active_bootstrap()
	if boot != null:
		boot.set("enable_ui_theme", flag)
		var ui_scr := load("res://scripts/visual/VisualUITheme.gd")
		if ui_scr != null and get_tree().current_scene != null:
			ui_scr.call("apply_to_scene", get_tree().current_scene, flag)


func play_fx(effect_name: String, pos: Vector3, options: Dictionary = {}) -> Node3D:
	var fx_scr := load("res://scripts/visual/VisualFX.gd")
	if fx_scr != null:
		return fx_scr.call("play", effect_name, pos, options) as Node3D
	return null


func set_skins_enabled(flag: bool) -> void:
	var boot: Node = get_active_bootstrap()
	if boot != null:
		boot.set("enable_character_skins", flag)


func restyle_active_scene() -> void:
	var boot: Node = get_active_bootstrap()
	if boot != null and boot.has_method("restyle_scene"):
		boot.call("restyle_scene")


# ---------------------------------------------------------------- helpers

func _preset_for_scene(scene: Node) -> int:
	var path: String = scene.scene_file_path
	if SCENE_PRESETS.has(path):
		return int(SCENE_PRESETS[path])
	var root_name: String = String(scene.name)
	if ROOT_NAME_PRESETS.has(root_name):
		return int(ROOT_NAME_PRESETS[root_name])
	var lower: String = root_name.to_lower()
	if lower.begins_with("combat"):
		return 0
	if lower.begins_with("lobby"):
		return 1
	var file: String = path.get_file().to_lower()
	if file.begins_with("combat"):
		return 0
	if file.begins_with("lobby"):
		return 1
	return -1


func _find_bootstrap(scene: Node) -> Node:
	for child in scene.get_children():
		var s: Script = child.get_script() as Script
		if s != null and s.resource_path == BOOTSTRAP_SCRIPT_PATH:
			return child
	return null


func _scene_has_bootstrap(scene: Node) -> bool:
	return _find_bootstrap(scene) != null


# ---------------------------------------------------------------- v20: Transição suave entre telas
var _transition_layer: CanvasLayer = null
var _transition_rect: ColorRect = null
var _transition_busy: bool = false


const _LOADING_TIPS := [
	"Dica: Use a Forja do Ferreiro para elevar equipamentos com Pedras +1 e Pérolas.",
	"Dica: Na Forja Espiritual Astral, infunda Jade e Fragmentos para bônus arcanos extras.",
	"Dica: Invista seus pontos na Árvore de Talentos — cada classe possui 4 talentos exclusivos.",
	"Dica: Conclua Missões e Conquistas no Santuário para acumular Ouro, Cristais e Essências.",
	"Dica: Pressione Espaço ou Shift em Combate para esquivar com quadros de invulnerabilidade.",
]

var _loading_card: Control = null
var _loading_title_lbl: Label = null
var _loading_tip_lbl: Label = null
var _loading_bar: ProgressBar = null
var _tip_idx: int = 0


func _ensure_transition_layer() -> void:
	if _transition_layer != null and is_instance_valid(_transition_layer):
		return
	_transition_layer = CanvasLayer.new()
	_transition_layer.name = "VisualTransitionLayer"
	_transition_layer.layer = 120
	_transition_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_transition_layer)

	_transition_rect = ColorRect.new()
	_transition_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_transition_rect.color = Color(0.04, 0.03, 0.10, 0.0)
	_transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_layer.add_child(_transition_rect)

	# Card de Carregamento com Brasão, Barra Dourada e Dicas em pt-BR
	_loading_card = VBoxContainer.new()
	_loading_card.name = "VisualLoadingCard"
	_loading_card.set_anchors_preset(Control.PRESET_CENTER)
	_loading_card.offset_left = -290.0; _loading_card.offset_top = -125.0
	_loading_card.offset_right = 290.0; _loading_card.offset_bottom = 125.0
	_loading_card.alignment = BoxContainer.ALIGNMENT_CENTER
	_loading_card.add_theme_constant_override("separation", 12)
	_loading_card.visible = false
	_loading_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_layer.add_child(_loading_card)

	var cw := CenterContainer.new()
	cw.add_child(_Ornaments.HeraldicCrestControl.new())
	_loading_card.add_child(cw)

	_loading_title_lbl = Label.new()
	_loading_title_lbl.text = "CARREGANDO SANTUÁRIO DO REFÚGIO..."
	_loading_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_title_lbl.add_theme_font_size_override("font_size", 22)
	_loading_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	_loading_card.add_child(_loading_title_lbl)

	_loading_bar = ProgressBar.new()
	_loading_bar.min_value = 0.0; _loading_bar.max_value = 100.0; _loading_bar.value = 0.0
	_loading_bar.show_percentage = false
	_loading_bar.custom_minimum_size = Vector2(460, 12)
	var bfill := StyleBoxFlat.new()
	bfill.bg_color = Color(0.98, 0.80, 0.34, 0.96)
	bfill.set_corner_radius_all(6)
	var bbg := StyleBoxFlat.new()
	bbg.bg_color = Color(0.10, 0.10, 0.22, 0.92)
	bbg.border_color = Color(0.56, 0.86, 0.96, 0.72)
	bbg.set_border_width_all(1)
	bbg.set_corner_radius_all(6)
	_loading_bar.add_theme_stylebox_override("fill", bfill)
	_loading_bar.add_theme_stylebox_override("background", bbg)
	_loading_card.add_child(_loading_bar)

	_loading_tip_lbl = Label.new()
	_loading_tip_lbl.text = _LOADING_TIPS[0]
	_loading_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_loading_tip_lbl.add_theme_font_size_override("font_size", 13)
	_loading_tip_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	_loading_card.add_child(_loading_tip_lbl)


func show_loading_preview(dest_title: String = "Santuário do Refúgio", pct: float = 68.0) -> void:
	_ensure_transition_layer()
	_transition_rect.color = Color(0.04, 0.03, 0.10, 0.94)
	_loading_title_lbl.text = "CARREGANDO %s..." % dest_title.to_upper()
	_loading_tip_lbl.text = _LOADING_TIPS[_tip_idx % _LOADING_TIPS.size()]
	_tip_idx += 1
	_loading_bar.value = pct
	_loading_card.visible = true
	_loading_card.modulate.a = 1.0


func hide_loading_preview() -> void:
	if _loading_card != null:
		_loading_card.visible = false
	if _transition_rect != null:
		_transition_rect.color.a = 0.0


func transition_to_scene(scene_path: String, dest_title: String = "") -> void:
	var tree: SceneTree = get_tree()
	if tree == null or _transition_busy:
		return
	_transition_busy = true
	_ensure_transition_layer()
	_transition_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var label_txt := dest_title if dest_title != "" else ("Campo de Batalha" if "Combat" in scene_path else ("Santuário do Refúgio" if "Lobby" in scene_path else "Menu Principal"))
	_loading_title_lbl.text = "CARREGANDO %s..." % label_txt.to_upper()
	_loading_tip_lbl.text = _LOADING_TIPS[_tip_idx % _LOADING_TIPS.size()]
	_tip_idx += 1
	_loading_bar.value = 15.0
	_loading_card.visible = true
	_loading_card.modulate.a = 0.0

	var tw_out := create_tween()
	tw_out.set_parallel(true)
	tw_out.tween_property(_transition_rect, "color:a", 0.95, 0.20).set_trans(Tween.TRANS_SINE)
	tw_out.tween_property(_loading_card, "modulate:a", 1.0, 0.20)
	tw_out.tween_property(_loading_bar, "value", 65.0, 0.22)
	await tw_out.finished

	tree.change_scene_to_file(scene_path)
	await tree.process_frame
	await tree.process_frame

	var tw_in := create_tween()
	tw_in.tween_property(_loading_bar, "value", 100.0, 0.14)
	tw_in.chain().set_parallel(true)
	tw_in.tween_property(_loading_card, "modulate:a", 0.0, 0.22)
	tw_in.tween_property(_transition_rect, "color:a", 0.0, 0.26).set_trans(Tween.TRANS_SINE)
	await tw_in.finished
	_loading_card.visible = false
	_transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_busy = false


func _attach_combat_nav(combat_scene: Node) -> void:
	if combat_scene == null or not is_instance_valid(combat_scene):
		return
	_CombatResults.attach_to(combat_scene)
	_CombatHUD.attach_to(combat_scene)
	if combat_scene.has_node("VisualCombatNavLayer"):
		return
	var cl := CanvasLayer.new()
	cl.name = "VisualCombatNavLayer"
	cl.layer = 60
	cl.process_mode = Node.PROCESS_MODE_ALWAYS
	combat_scene.add_child(cl)

	var make_pill := func(txt: String, w: float, h: float = 36.0) -> Button:
		var b := Button.new()
		b.text = txt
		b.custom_minimum_size = Vector2(w, h)
		b.add_theme_font_size_override("font_size", 14)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.08, 0.18, 0.90)
		sb.border_color = Color(0.92, 0.76, 0.36, 0.92)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal", sb)
		var sh := sb.duplicate() as StyleBoxFlat
		sh.bg_color = Color(0.18, 0.15, 0.32, 0.96)
		b.add_theme_stylebox_override("hover", sh)
		b.add_theme_stylebox_override("pressed", sh)
		b.add_theme_color_override("font_color", Color(1.0, 0.94, 0.76))
		return b

	var top_bar := HBoxContainer.new()
	top_bar.position = Vector2(523, 12)
	top_bar.add_theme_constant_override("separation", 8)
	cl.add_child(top_bar)

	var pause_btn: Button = make_pill.call("☰ Menu", 108.0)
	var lobby_btn: Button = make_pill.call("↩ Lobby", 118.0)
	top_bar.add_child(pause_btn)
	top_bar.add_child(lobby_btn)

	# Overlay de Pausa / Menu Rápido de Combate
	var shade := ColorRect.new()
	shade.name = "CombatPauseOverlay"
	shade.visible = false
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.03, 0.09, 0.68)
	cl.add_child(shade)

	var card := PanelContainer.new()
	card.position = Vector2(450, 175)
	card.size = Vector2(380, 336)
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.07, 0.06, 0.16, 0.96)
	csb.border_color = Color(0.96, 0.80, 0.38, 0.95)
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(14)
	csb.content_margin_left = 24; csb.content_margin_right = 24
	csb.content_margin_top = 20; csb.content_margin_bottom = 20
	card.add_theme_stylebox_override("panel", csb)
	shade.add_child(card)

	card.add_child(_Ornaments.CornerFiligreeControl.new(Color(0.98, 0.84, 0.42, 0.90), 14.0))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var tl := Label.new()
	tl.text = "✦ MENU DE COMBATE ✦"
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.add_theme_font_size_override("font_size", 22)
	tl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	vb.add_child(tl)

	var resume_btn: Button = make_pill.call("▶  CONTINUAR COMBATE", 320.0, 44.0)
	var r_sb := StyleBoxFlat.new()
	r_sb.bg_color = Color(0.36, 0.24, 0.10, 0.96)
	r_sb.border_color = Color(1.0, 0.86, 0.44, 0.98)
	r_sb.set_border_width_all(2)
	r_sb.set_corner_radius_all(9)
	resume_btn.add_theme_stylebox_override("normal", r_sb)
	var r_sbh := r_sb.duplicate() as StyleBoxFlat
	r_sbh.bg_color = Color(0.48, 0.33, 0.14, 0.98)
	resume_btn.add_theme_stylebox_override("hover", r_sbh)
	resume_btn.add_theme_stylebox_override("pressed", r_sbh)
	vb.add_child(resume_btn)

	var ql := Label.new()
	ql.text = "Qualidade Gráfica:"
	ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ql.add_theme_font_size_override("font_size", 13)
	ql.add_theme_color_override("font_color", Color(0.84, 0.86, 0.94))
	vb.add_child(ql)

	var qrow := HBoxContainer.new()
	qrow.alignment = BoxContainer.ALIGNMENT_CENTER
	qrow.add_theme_constant_override("separation", 10)
	vb.add_child(qrow)
	var q_btns: Array = []
	var sync_q := func() -> void:
		for bi in range(q_btns.size()):
			var b_ref: Button = q_btns[bi] as Button
			var is_sel: bool = (bi == get_quality())
			var qsb := StyleBoxFlat.new()
			qsb.bg_color = Color(0.36, 0.24, 0.10, 0.96) if is_sel else Color(0.08, 0.08, 0.18, 0.90)
			qsb.border_color = Color(1.0, 0.86, 0.44, 1.0) if is_sel else Color(0.76, 0.62, 0.32, 0.80)
			qsb.set_border_width_all(2)
			qsb.set_corner_radius_all(8)
			b_ref.add_theme_stylebox_override("normal", qsb)
			b_ref.add_theme_color_override("font_color", Color(1.0, 0.95, 0.72) if is_sel else Color(0.86, 0.84, 0.78))
	for qi in [[0, "LOW"], [1, "MED"], [2, "HIGH"]]:
		var qb: Button = make_pill.call(String(qi[1]), 92.0, 34.0)
		var qval: int = int(qi[0])
		qb.pressed.connect(func():
			set_quality(qval)
			sync_q.call()
		)
		qrow.add_child(qb)
		q_btns.append(qb)
	sync_q.call()

	var back_lobby: Button = make_pill.call("↩  VOLTAR AO LOBBY", 320.0, 44.0)
	vb.add_child(back_lobby)

	var back_menu: Button = make_pill.call("⌂  MENU PRINCIPAL", 320.0, 40.0)
	vb.add_child(back_menu)

	var toggle_pause := func(open: bool) -> void:
		shade.visible = open
		get_tree().paused = open

	pause_btn.pressed.connect(func(): toggle_pause.call(not shade.visible))
	resume_btn.pressed.connect(func(): toggle_pause.call(false))
	lobby_btn.pressed.connect(func():
		get_tree().paused = false
		transition_to_scene("res://scenes/lobby/Lobby.tscn")
	)
	back_lobby.pressed.connect(func():
		get_tree().paused = false
		transition_to_scene("res://scenes/lobby/Lobby.tscn")
	)
	back_menu.pressed.connect(func():
		get_tree().paused = false
		transition_to_scene("res://scenes/MainMenu.tscn")
	)
