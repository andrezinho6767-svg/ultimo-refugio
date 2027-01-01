extends Node
## Sobe o tema visual para /root e o mantém entre cenas.
## Não exige autoload em project.godot.
## add_child na raiz nunca acontece dentro de _ready: a raiz ainda está montando filhos.

const BINDER_SCRIPT := preload("res://ui/theme/visual_theme_binder.gd")
const QTY_SCRIPT := preload("res://ui/quantity/quantity_host.gd")
const META_SCRIPT := preload("res://ui/hud/metamorfose_boot.gd")
const TINT_SCRIPT := preload("res://ui/visual/hero_tint_boot.gd")
const TRANSMOG_SCRIPT := preload("res://ui/transmog/transmog_bridge.gd")
const COMBAT_SCRIPT := preload("res://ui/hud/combat_polish_boot.gd")
const TELAS_SCRIPT := preload("res://ui/telas/telas_boot.gd")
const VFX_SCRIPT := preload("res://ui/vfx/vfx_boot.gd")
const TUTORIAL_SCRIPT := preload("res://ui/tutorial/tutorial_boot.gd")
const BOOT_NAME := "VisualThemeBoot"

static var _pending_boot: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Configurações apaga os filhos no _ready. A cópia para /root entra depois, com call_deferred.
	var tree := get_tree()
	if tree != null and get_parent() != tree.root and tree.root.get_node_or_null(BOOT_NAME) == null:
		_pedir_copia(tree)
	call_deferred("_promote")


func _pedir_copia(tree: SceneTree) -> void:
	if _pending_boot != null and is_instance_valid(_pending_boot):
		return
	var boot: Node = get_script().new()
	boot.name = BOOT_NAME
	_pending_boot = boot
	tree.root.add_child.call_deferred(boot)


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
	if _pending_boot == self:
		_pending_boot = null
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


static func boot_atual(tree: SceneTree) -> Node:
	if tree == null or tree.root == null:
		return null
	var boot := tree.root.get_node_or_null(BOOT_NAME)
	if boot != null:
		return boot
	if _pending_boot != null and is_instance_valid(_pending_boot):
		return _pending_boot
	return null


static func ensure(tree: SceneTree) -> Node:
	if tree == null or tree.root == null:
		return null
	var boot := boot_atual(tree)
	if boot == null:
		boot = load("res://ui/theme/visual_theme_boot.gd").new()
		boot.name = BOOT_NAME
		_pending_boot = boot
		tree.root.add_child.call_deferred(boot)
		return null
	if boot.is_inside_tree() and boot.has_method("_ensure_binder"):
		boot.call("_ensure_binder")
	var binder := boot.get_node_or_null("VisualThemeBinder") if boot.is_inside_tree() else null
	if binder != null and binder.has_method("bind_now"):
		binder.call("bind_now")
	return binder if boot.is_inside_tree() else null
