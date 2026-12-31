extends Node
## Sobe o tema visual para /root e o mantém entre cenas.
## Não exige autoload em project.godot.

const BINDER_SCRIPT := preload("res://ui/theme/visual_theme_binder.gd")
const QTY_SCRIPT := preload("res://ui/quantity/quantity_host.gd")
const META_SCRIPT := preload("res://ui/hud/metamorfose_boot.gd")
const TINT_SCRIPT := preload("res://ui/visual/hero_tint_boot.gd")
const TRANSMOG_SCRIPT := preload("res://ui/transmog/transmog_bridge.gd")
const COMBAT_SCRIPT := preload("res://ui/hud/combat_polish_boot.gd")
const TELAS_SCRIPT := preload("res://ui/telas/telas_boot.gd")
const VFX_SCRIPT := preload("res://ui/vfx/vfx_boot.gd")
const TUTORIAL_SCRIPT := preload("res://ui/tutorial/tutorial_boot.gd")
const MODE_ICONS_SCRIPT := preload("res://ui/modes/mode_select_icons.gd")
const BOOT_NAME := "VisualThemeBoot"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Configurações apaga os filhos no _ready. Sobe uma cópia para /root antes disso.
	var tree := get_tree()
	if tree != null and get_parent() != tree.root and tree.root.get_node_or_null(BOOT_NAME) == null:
		var boot: Node = get_script().new()
		boot.name = BOOT_NAME
		tree.root.add_child(boot)
	call_deferred("_promote")


func _promote() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return
	var existing := tree.root.get_node_or_null(BOOT_NAME)
	if existing != null and existing != self:
		queue_free()
		return
	if get_parent() != tree.root:
		var parent := get_parent()
		if parent != null:
			parent.remove_child(self)
		tree.root.add_child(self)
	name = BOOT_NAME
	_ensure_binder()


func _ensure_binder() -> void:
	if get_node_or_null("VisualThemeBinder") == null:
		var binder: Node = BINDER_SCRIPT.new()
		binder.name = "VisualThemeBinder"
		add_child(binder)
	if get_node_or_null("QuantityHost") == null:
		var host: Node = QTY_SCRIPT.new()
		host.name = "QuantityHost"
		add_child(host)
	if get_node_or_null("MetamorfoseBoot") == null:
		var meta: Node = META_SCRIPT.new()
		meta.name = "MetamorfoseBoot"
		add_child(meta)
	if get_node_or_null("HeroTintBoot") == null:
		var tint: Node = TINT_SCRIPT.new()
		tint.name = "HeroTintBoot"
		add_child(tint)
	if get_node_or_null("TransmogBridge") == null:
		var transmog: Node = TRANSMOG_SCRIPT.new()
		transmog.name = "TransmogBridge"
		add_child(transmog)
	if get_node_or_null("CombatPolishBoot") == null:
		var combat: Node = COMBAT_SCRIPT.new()
		combat.name = "CombatPolishBoot"
		add_child(combat)
	if get_node_or_null("TelasBoot") == null:
		var telas: Node = TELAS_SCRIPT.new()
		telas.name = "TelasBoot"
		add_child(telas)
	if get_node_or_null("VfxBoot") == null:
		var vfx: Node = VFX_SCRIPT.new()
		vfx.name = "VfxBoot"
		add_child(vfx)
	if get_node_or_null("TutorialBoot") == null:
		var tutorial: Node = TUTORIAL_SCRIPT.new()
		tutorial.name = "TutorialBoot"
		add_child(tutorial)
	if get_node_or_null("ModeSelectIcons") == null:
		var modes: Node = MODE_ICONS_SCRIPT.new()
		modes.name = "ModeSelectIcons"
		add_child(modes)
	_restore_transmog()


func _restore_transmog() -> void:
	if not ResourceLoader.exists("res://scripts/systems/TransmogManager.gd"):
		return
	var script: Variant = load("res://scripts/systems/TransmogManager.gd")
	if script == null or not (script is GDScript) or not (script as GDScript).can_instantiate():
		return
	var mgr: Variant = (script as GDScript).call("obter")
	if mgr is Node and (mgr as Node).has_method("aplicar_no_visual"):
		(mgr as Node).call("aplicar_no_visual")


static func ensure(tree: SceneTree) -> Node:
	if tree == null:
		return null
	var boot := tree.root.get_node_or_null(BOOT_NAME)
	if boot == null:
		boot = load("res://ui/theme/visual_theme_boot.gd").new()
		boot.name = BOOT_NAME
		tree.root.add_child(boot)
	if boot.has_method("_ensure_binder"):
		boot.call("_ensure_binder")
	var binder := boot.get_node_or_null("VisualThemeBinder")
	if binder != null and binder.has_method("bind_now"):
		binder.call("bind_now")
	return binder
