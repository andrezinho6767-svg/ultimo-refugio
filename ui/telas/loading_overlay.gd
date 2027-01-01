extends CanvasLayer
## Tela de carregamento visual entre cenas.

const ThemeKit := preload("res://ui/theme/panel_theme.gd")
const Prefs := preload("res://ui/telas/visual_prefs.gd")

const TIPS_PT := [
	"A Forja sobe o item de +1 a +12 com a Pedra do mesmo nível.",
	"A Bênção vai até 4 e reduz o dano recebido.",
	"A Loteria tem quatro caixas e um jackpot de 1%.",
	"A Árvore da Linhagem tem 10 nós.",
]
const TIPS_EN := [
	"The forge raises gear from +1 to +12 with the matching stone.",
	"Blessing goes up to 4 and reduces damage taken.",
	"The lottery has four boxes and a 1% jackpot.",
	"The lineage tree has 10 nodes.",
]

var _title: Label
var _tip: Label
var _bar: ProgressBar
var _tip_i: int = 0


func _ready() -> void:
	name = "LoadingOverlay"
	layer = 130
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	visible = false


func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "LoadingDim"
	dim.color = Color(0.04, 0.03, 0.08, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.name = "LoadingPanel"
	panel.custom_minimum_size = Vector2(560, 220)
	ThemeKit.style_panel(panel)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	_title = Label.new()
	_title.name = "LoadingTitle"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeKit.style_label(_title, true)
	box.add_child(_title)

	_bar = ProgressBar.new()
	_bar.name = "LoadingBar"
	_bar.min_value = 0.0
	_bar.max_value = 100.0
	_bar.value = 0.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(480, 16)
	box.add_child(_bar)

	_tip = Label.new()
	_tip.name = "LoadingTip"
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeKit.style_label(_tip, false)
	box.add_child(_tip)


func show_loading(dest: String, pct: float = 42.0) -> void:
	Prefs.ensure_loaded()
	visible = true
	_title.text = Prefs.t("Carregando %s...", "Loading %s...") % dest
	var tips: Array = TIPS_EN if Prefs.language == "en" else TIPS_PT
	_tip.text = str(tips[_tip_i % tips.size()])
	_tip_i += 1
	_bar.value = clampf(pct, 0.0, 100.0)


func hide_loading() -> void:
	visible = false
