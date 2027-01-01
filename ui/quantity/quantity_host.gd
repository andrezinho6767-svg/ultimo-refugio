extends Node
## Liga o modo segurar em Fundir Pedras, Loja e ações repetíveis.

const PANEL_SCENE := preload("res://scenes/ui/QuantityPanel.tscn")
const HoldScript := preload("res://ui/quantity/hold_button.gd")
const HoldAction := preload("res://ui/quantity/hold_action.gd")

var _panel: QuantityPanel
var _pending: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)
	_ensure_panel()


func _process(_delta: float) -> void:
	_wire_tree(get_tree().root if get_tree() != null else null)


func panel() -> QuantityPanel:
	_ensure_panel()
	return _panel


func _ensure_panel() -> void:
	if _panel != null and is_instance_valid(_panel):
		return
	_panel = PANEL_SCENE.instantiate() as QuantityPanel
	_panel.name = "QuantityPanel"
	_panel.confirmed.connect(_on_confirmed)
	_panel.z_index = 200
	_panel.z_as_relative = false
	add_child(_panel)


func _wire_tree(node: Node) -> void:
	if node == null:
		return
	if node.name == "Forge" or _script_ends(node, "ForgePanel.gd"):
		_wire_forge(node)
	elif node.name == "Bag" or _script_ends(node, "BagUI.gd"):
		_wire_bag(node)
	elif node.name == "Shop" or _script_ends(node, "ShopUI.gd"):
		_wire_shop(node)
	elif node.name == "LobbyTabs" or _script_ends(node, "lobby_tabs.gd"):
		_wire_lobby_shop(node)
	for child in node.get_children():
		_wire_tree(child)


func _script_ends(node: Node, suffix: String) -> bool:
	var script: Variant = node.get_script()
	return script != null and str(script.resource_path).ends_with(suffix)


func _wire_forge(forge: Node) -> void:
	var fuse := forge.get_node_or_null("Panel/FuseBtn") as Button
	if fuse != null:
		_make_hold(fuse, "fuse")
		fuse.text = "Fundir Pedras"
	var forge_btn := forge.get_node_or_null("Panel/ForgeBtn") as Button
	if forge_btn != null:
		_make_hold(forge_btn, "forge")


func _wire_bag(bag: Node) -> void:
	var sell := bag.get_node_or_null("ActionBar/SellBtn") as Button
	if sell != null:
		_make_hold(sell, "bag_sell")
		sell.text = "Vender Item"
	var use_btn := bag.get_node_or_null("ActionBar/UseBtn") as Button
	if use_btn != null:
		_make_hold(use_btn, "bag_use")
		use_btn.text = "Usar Poção"


func _wire_shop(shop: Node) -> void:
	var buy := shop.get_node_or_null("Panel/Buy") as Button
	if buy == null:
		return
	_make_hold(buy, "shop")
	buy.text = "Comprar Item"


func _wire_lobby_shop(tabs: Node) -> void:
	var extra := tabs.find_child("TabExtra", true, false)
	if extra == null:
		extra = tabs.get("_extra")
	if extra == null:
		return
	for row in extra.get_children():
		if not (row is HBoxContainer):
			continue
		for child in row.get_children():
			if child is Button and str((child as Button).text).begins_with("Comprar"):
				(child as Button).text = "Comprar Item"
				_make_hold(child as Button, "lobby_shop")


func _make_hold(btn: Button, kind: String) -> void:
	if btn.has_meta("hold_wired"):
		return
	btn.set_meta("hold_wired", true)
	btn.set_meta("hold_kind", kind)
	HoldAction.attach(btn, _on_unit.bind(btn), _on_quantity.bind(btn))
	# Corta o pressed original para o clique curto não disparar duas vezes.
	HoldAction.disconnect_pressed(btn)


func _on_unit(btn: Button) -> void:
	_run_batch(btn, 1)


func _on_quantity(btn: Button) -> void:
	_pending = {"btn": btn, "kind": str(btn.get_meta("hold_kind", ""))}
	_ensure_panel()
	var kind := str(_pending.kind)
	if kind == "fuse":
		_panel.open_for("Fundir Pedras", _max_fuse.bind(btn), _cost_fuse.bind(btn), 0, "fusões")
	elif kind == "forge":
		_panel.open_for("Forjar item", _max_forge.bind(btn), _cost_forge.bind(btn), 0, "forjas")
	elif kind == "bag_sell":
		_panel.open_for("Vender Item", _max_bag_sell.bind(btn), _cost_bag_sell.bind(btn), 0, "vendas")
	elif kind == "bag_use":
		_panel.open_for("Usar Poção", _max_bag_use.bind(btn), func(_n: int) -> int: return 0, 0, "usos")
	elif kind == "skill_upgrade":
		_panel.open_for("Melhorar habilidade", _max_skill.bind(btn), _cost_skill.bind(btn), 1, "pontos")
	elif kind == "shop" or kind == "lobby_shop":
		_panel.open_for("Comprar Item", _max_shop.bind(btn), _cost_shop.bind(btn), 0, "ouro")
	else:
		_panel.open_for("Quantidade", func() -> int: return 1)


func _on_confirmed(amount: int) -> void:
	var btn: Button = _pending.get("btn") as Button
	_pending.clear()
	if btn != null:
		_run_batch(btn, amount)


func _run_batch(btn: Button, amount: int) -> void:
	var kind := str(btn.get_meta("hold_kind", ""))
	var done := 0
	var last_msg := ""
	for _i in amount:
		var result := _step(btn, kind)
		if not bool(result.get("ok", false)):
			last_msg = str(result.get("msg", "Ação interrompida"))
			break
		done += 1
		last_msg = str(result.get("msg", ""))
	_refresh_owner(btn, kind, done, last_msg)


func _step(btn: Button, kind: String) -> Dictionary:
	if kind == "fuse":
		return _step_fuse(btn)
	if kind == "forge":
		return _step_forge(btn)
	if kind == "bag_sell":
		return _step_bag_sell(btn)
	if kind == "bag_use":
		return _step_bag_use(btn)
	if kind == "skill_upgrade":
		return _step_skill(btn)
	if kind == "shop":
		return _step_shop(btn)
	if kind == "lobby_shop":
		return _step_lobby_shop(btn)
	return {"ok": false, "msg": "Ação desconhecida"}


func _step_fuse(btn: Button) -> Dictionary:
	var forge_ui := _owner_with_script(btn, "ForgePanel.gd")
	var forge := get_node_or_null("/root/ForgeSys")
	if forge == null or not forge.has_method("fuse_stones"):
		return {"ok": false, "msg": "Forja indisponível"}
	var level := 1
	if forge_ui != null:
		level = int(forge_ui.get("_fuse_level"))
	var r: Dictionary = forge.fuse_stones(level)
	return {"ok": bool(r.get("success", false)), "msg": str(r.get("msg", ""))}


func _step_shop(btn: Button) -> Dictionary:
	var shop_ui := _owner_with_script(btn, "ShopUI.gd")
	var shop := get_node_or_null("/root/Shop")
	if shop_ui == null or shop == null or not shop.has_method("buy"):
		return {"ok": false, "msg": "Loja indisponível"}
	var list := shop_ui.get_node_or_null("Panel/List") as ItemList
	if list == null:
		return {"ok": false, "msg": "Selecione um item"}
	var sel: PackedInt32Array = list.get_selected_items()
	if sel.is_empty():
		return {"ok": false, "msg": "Selecione um item"}
	var visible: Array = shop_ui.get("_visible_indices")
	var list_idx := int(sel[0])
	if list_idx < 0 or list_idx >= visible.size():
		return {"ok": false, "msg": "Item inválido"}
	var ok := bool(shop.buy(int(visible[list_idx])))
	return {"ok": ok, "msg": "Comprado!" if ok else "Ouro insuficiente"}


func _step_lobby_shop(btn: Button) -> Dictionary:
	var shop := get_node_or_null("/root/Shop")
	if shop == null or not shop.has_method("buy"):
		return {"ok": false, "msg": "Loja indisponível"}
	var idx := int(btn.get_meta("shop_index", -1))
	if idx < 0:
		idx = _lobby_shop_index(btn)
		btn.set_meta("shop_index", idx)
	if idx < 0:
		return {"ok": false, "msg": "Item inválido"}
	var ok := bool(shop.buy(idx))
	return {"ok": ok, "msg": "Compra realizada." if ok else "Ouro insuficiente ou item inválido."}


func _lobby_shop_index(btn: Button) -> int:
	var row := btn.get_parent()
	if row == null or row.get_parent() == null:
		return -1
	var extra := row.get_parent()
	var i := 0
	for child in extra.get_children():
		if child is HBoxContainer:
			for sub in child.get_children():
				if sub == btn:
					return i
			i += 1
	return -1


func _step_forge(btn: Button) -> Dictionary:
	var forge_ui := _owner_with_script(btn, "ForgePanel.gd")
	var forge := get_node_or_null("/root/ForgeSys")
	if forge == null or not forge.has_method("forge"):
		return {"ok": false, "msg": "Forja indisponível"}
	var idx := int(forge_ui.get("_item_index")) if forge_ui != null else -1
	if idx < 0:
		return {"ok": false, "msg": "Selecione um item"}
	var r: Dictionary = forge.forge(idx)
	return {"ok": bool(r.get("success", false)), "msg": str(r.get("msg", ""))}


func _step_bag_sell(btn: Button) -> Dictionary:
	var bag := _owner_with_script(btn, "BagUI.gd")
	if bag == null:
		return {"ok": false, "msg": "Mochila indisponível"}
	var idx := int(bag.get("_selected_inv"))
	if idx < 0:
		return {"ok": false, "msg": "Selecione um item"}
	var equip := get_node_or_null("/root/ItemEquip")
	if equip != null and equip.has_method("sell_from_inventory"):
		equip.sell_from_inventory(idx)
		return {"ok": true, "msg": "Item vendido."}
	var inv := get_node_or_null("/root/InventorySys")
	if inv != null and inv.has_method("remove_item"):
		inv.remove_item(idx)
		return {"ok": true, "msg": "Item removido."}
	return {"ok": false, "msg": "Venda indisponível"}


func _step_bag_use(btn: Button) -> Dictionary:
	var bag := _owner_with_script(btn, "BagUI.gd")
	if bag == null:
		return {"ok": false, "msg": "Mochila indisponível"}
	var idx := int(bag.get("_selected_inv"))
	if idx < 0:
		return {"ok": false, "msg": "Selecione um item"}
	var inv := get_node_or_null("/root/InventorySys")
	if inv != null and inv.has_method("remove_item"):
		inv.remove_item(idx)
		return {"ok": true, "msg": "Item usado."}
	return {"ok": false, "msg": "Uso indisponível"}


func _step_skill(btn: Button) -> Dictionary:
	var panel := _owner_with_script(btn, "skills_panel.gd")
	if panel == null or not panel.has_method("try_upgrade_selected"):
		return {"ok": false, "msg": "Habilidades indisponíveis"}
	var ok := bool(panel.call("try_upgrade_selected"))
	var status := panel.get("_status") as Label
	var msg := status.text if status != null else ("Melhorada." if ok else "Não foi possível melhorar.")
	return {"ok": ok, "msg": msg}


func _max_forge(btn: Button) -> int:
	var forge_ui := _owner_with_script(btn, "ForgePanel.gd")
	if forge_ui == null or int(forge_ui.get("_item_index")) < 0:
		return 0
	return 12


func _cost_forge(_amount: int, _btn: Button) -> int:
	return _amount


func _max_bag_sell(btn: Button) -> int:
	var bag := _owner_with_script(btn, "BagUI.gd")
	if bag == null:
		return 0
	var item: Variant = bag.get("_selected_item")
	if item == null:
		return 0
	return maxi(1, int(item.quantidade) if "quantidade" in item else 1)


func _cost_bag_sell(_amount: int, _btn: Button) -> int:
	return _amount


func _max_bag_use(btn: Button) -> int:
	return _max_bag_sell(btn)


func _max_skill(btn: Button) -> int:
	var panel := _owner_with_script(btn, "skills_panel.gd")
	if panel == null:
		return 0
	var Catalog := preload("res://ui/skills/skills_catalog.gd")
	var V99 := preload("res://ui/skills/skills_v99.gd")
	var points := int(Catalog.skill_points(panel))
	var level := int(panel.call("selected_level")) if panel.has_method("selected_level") else 0
	var room := maxi(0, int(V99.MAX_LEVEL) - level)
	return mini(room, points)


func _cost_skill(amount: int, _btn: Button) -> int:
	return amount


func _max_fuse(btn: Button) -> int:
	var forge_ui := _owner_with_script(btn, "ForgePanel.gd")
	var forge := get_node_or_null("/root/ForgeSys")
	if forge == null:
		return 0
	var level := int(forge_ui.get("_fuse_level")) if forge_ui != null else 1
	var ratio := int(forge.fusion_ratio(level)) if forge.has_method("fusion_ratio") else 0
	if ratio <= 0:
		return 0
	var have := int(forge.get_stone_count(level)) if forge.has_method("get_stone_count") else 0
	return int(have / ratio)


func _cost_fuse(_amount: int, _btn: Button) -> int:
	return _amount


func _max_shop(btn: Button) -> int:
	var price := _shop_price(btn)
	if price <= 0:
		return 0
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return 0
	return int(int(save.save_data.get("ouro", 0)) / price)


func _cost_shop(amount: int, btn: Button) -> int:
	return _shop_price(btn) * amount


func _shop_price(btn: Button) -> int:
	var kind := str(btn.get_meta("hold_kind", ""))
	var shop := get_node_or_null("/root/Shop")
	if shop == null or not (shop.get("stock") is Array):
		return 0
	var stock: Array = shop.get("stock")
	var idx := -1
	if kind == "shop":
		var shop_ui := _owner_with_script(btn, "ShopUI.gd")
		if shop_ui != null:
			var list := shop_ui.get_node_or_null("Panel/List") as ItemList
			var visible: Array = shop_ui.get("_visible_indices")
			if list != null:
				var sel: PackedInt32Array = list.get_selected_items()
				if not sel.is_empty() and int(sel[0]) < visible.size():
					idx = int(visible[int(sel[0])])
	else:
		idx = int(btn.get_meta("shop_index", _lobby_shop_index(btn)))
	if idx < 0 or idx >= stock.size() or not (stock[idx] is Dictionary):
		return 0
	return int((stock[idx] as Dictionary).get("preco", 0))


func _refresh_owner(btn: Button, kind: String, done: int, msg: String) -> void:
	if kind == "fuse" or kind == "forge":
		var forge_ui := _owner_with_script(btn, "ForgePanel.gd")
		if forge_ui != null:
			if forge_ui.has_method("_set_msg"):
				forge_ui.call("_set_msg", msg if done <= 1 else "%s (%d)" % [msg, done], done > 0)
			if forge_ui.has_method("refresh"):
				forge_ui.call("refresh")
	elif kind == "bag_sell" or kind == "bag_use":
		var bag := _owner_with_script(btn, "BagUI.gd")
		if bag != null and bag.has_method("_refresh"):
			bag.call("_refresh")
	elif kind == "skill_upgrade":
		var panel := _owner_with_script(btn, "skills_panel.gd")
		if panel != null and panel.has_method("_refresh"):
			panel.call("_refresh")
	elif kind == "shop":
		var shop_ui := _owner_with_script(btn, "ShopUI.gd")
		if shop_ui != null:
			var msg_lbl := shop_ui.get_node_or_null("Panel/Msg") as Label
			if msg_lbl != null:
				msg_lbl.text = msg if done <= 1 else "%s (%d compras)" % [msg, done]
			if shop_ui.has_method("refresh"):
				shop_ui.call("refresh")
	elif kind == "lobby_shop":
		var tabs := _owner_with_script(btn, "lobby_tabs.gd")
		if tabs != null:
			tabs.set("_shop_msg", msg if done <= 1 else "%s (%d compras)" % [msg, done])
			if tabs.has_method("_show_panel"):
				tabs.call("_show_panel", "loja")


func _owner_with_script(node: Node, suffix: String) -> Node:
	var cur := node
	while cur != null:
		if _script_ends(cur, suffix):
			return cur
		cur = cur.get_parent()
	return null
