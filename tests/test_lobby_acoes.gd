extends SceneTree
# Fumaça do Lobby: instancia a cena e dispara a ação principal de cada tela
# pelos managers que a UI já chama. Não edita scenes/ nem ui/.

var passes := 0
var fails := 0
var erros_sistema: Array[String] = []
var erros_ui: Array[String] = []


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("PASS: " + msg)
	else:
		fails += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load("res://scenes/lobby/Lobby.tscn") as PackedScene
	check(packed != null, "Lobby.tscn carrega")
	if packed == null:
		_finish()
		return
	var lobby := packed.instantiate()
	check(lobby != null, "Lobby instancia")
	root.add_child(lobby)
	await process_frame
	await process_frame

	var save := root.get_node_or_null("SaveManager")
	var forge := root.get_node_or_null("ForgeSys")
	var eco := root.get_node_or_null("EconomyManager")
	if save != null:
		save.save_data["ouro"] = 100000
		save.save_data["cristais"] = 5000
		save.save_data["jade"] = 500
		save.save_data["energia"] = 100
		if not (save.save_data.get("mat", null) is Dictionary):
			save.save_data["mat"] = {}
		save.save_data.mat["pedra"] = 20
		save.save_data.mat["pedra_1"] = 20
		save.save_data.mat["frag"] = 80
		save.save_data.mat["selo"] = 8
		save.save_data.mat["essencia"] = 30
		save.save_data.mat["perola"] = 2
		if save.save_data.get("inv", []).is_empty() and forge != null:
			save.save_data["inv"] = [forge.make_item("Arma de Fumaça", "arma", {"atk": 8}, "comum")]
		elif forge != null and forge.has_method("make_item"):
			var inv: Array = save.save_data.get("inv", [])
			inv.append(forge.make_item("Arma de Fumaça", "arma", {"atk": 8}, "comum"))
			save.save_data["inv"] = inv

	_acao("Forja subir +", func(): return forge.forge(_idx_arma(save)))
	_acao("Forja fundir pedra", func(): return forge.fuse_stones(1, 1))
	_acao("Refino", func(): return forge.forge_spiritual(_idx_arma(save), "atk"))
	_acao("Bênção", func(): return forge.bless_item(_idx_arma(save)))
	_acao("Qualidade", func(): return forge.upgrade_quality(_idx_arma(save)))
	_acao("Evolução", func(): return forge.evolve_rarity(_idx_arma(save)))

	var lot := root.get_node_or_null("LoteriaManager")
	if lot == null:
		lot = load("res://scripts/systems/LoteriaManager.gd").new()
		root.add_child(lot)
	if lot != null and lot.has_method("girar"):
		for caixa in ["comum", "rara", "epica", "lendaria"]:
			var nome: String = caixa
			_acao("Loteria " + nome, func(): return lot.girar(nome))
	else:
		_falha_sistema("Loteria", "girar ausente")

	_acao_mochila(save)
	_acao_sets()
	_acao_trajes(eco)
	_acao_linhagem(eco)
	_acao_metamorfose()
	_acao_missoes()
	_acao_ranking()
	_acao_loja(eco)
	_acao_transmog()
	_acao_habilidades()
	_abrir_paineis(lobby)

	check(erros_sistema.is_empty(), "Nenhuma ação de sistema gerou erro")
	for e in erros_sistema:
		print("ERRO_SISTEMA: " + e)
	for e in erros_ui:
		print("ERRO_UI: " + e)
	_finish()


func _idx_arma(save: Node) -> int:
	if save == null:
		return 0
	var inv: Array = save.save_data.get("inv", [])
	for i in inv.size():
		if inv[i] is Dictionary and str(inv[i].get("slot", "")) != "":
			return i
	return 0


func _acao(nome: String, fn: Callable) -> void:
	var resultado: Variant = fn.call()
	check(resultado != null, nome + " respondeu")
	if resultado is Dictionary:
		print("ACAO %s -> %s" % [nome, str((resultado as Dictionary).get("msg", resultado))])
	else:
		print("ACAO %s -> %s" % [nome, str(resultado)])


func _falha_sistema(nome: String, motivo: String) -> void:
	erros_sistema.append("%s: %s" % [nome, motivo])
	check(false, nome + " — " + motivo)


func _acao_mochila(save: Node) -> void:
	var inv := root.get_node_or_null("InventorySys")
	check(inv != null and inv.has_method("get_entries"), "Mochila abre pelo InventorySys")
	if inv != null and inv.has_method("normalize_inventory"):
		inv.normalize_inventory()
	var equip := root.get_node_or_null("ItemEquip")
	var idx := _idx_arma(save)
	if equip != null and equip.has_method("equip_from_inventory"):
		var ok: Variant = equip.equip_from_inventory(idx, "arma")
		check(ok is bool, "Mochila equipa sem erro de script")
	else:
		_falha_sistema("Mochila", "equip_from_inventory ausente")
	if save != null and forge_item_extra(save):
		pass
	if equip != null and equip.has_method("sell_from_inventory"):
		var inv_arr: Array = save.save_data.get("inv", [])
		if not inv_arr.is_empty():
			var venda: Variant = equip.sell_from_inventory(inv_arr.size() - 1)
			check(venda is int, "Mochila vende sem erro de script")
	else:
		_falha_sistema("Mochila", "sell_from_inventory ausente")


func forge_item_extra(save: Node) -> bool:
	var forge := root.get_node_or_null("ForgeSys")
	if forge == null or save == null:
		return false
	var inv: Array = save.save_data.get("inv", [])
	inv.append(forge.make_item("Item para venda", "anel", {"atk": 2}, "comum"))
	save.save_data["inv"] = inv
	return true


func _acao_sets() -> void:
	var scr: Variant = load("res://scripts/systems/SetManager.gd")
	if scr == null or not scr.has_method("obter"):
		_falha_sistema("Sets", "SetManager.obter ausente")
		return
	var sets: Variant = scr.obter()
	if sets != null and sets.has_method("avaliar"):
		var res: Variant = sets.avaliar()
		check(res is Dictionary, "Sets avalia a combinação")
	else:
		_falha_sistema("Sets", "avaliar ausente")


func _acao_trajes(eco: Node) -> void:
	var trajes := root.get_node_or_null("TrajesManager")
	if trajes == null:
		_falha_sistema("Trajes", "TrajesManager ausente")
		return
	if eco != null:
		eco.add("cristais", 200, "fumaca_traje")
	var compra: Dictionary = trajes.comprar("dragao")
	check(compra is Dictionary, "Trajes comprar responde")
	if bool(compra.get("ok", false)) or trajes.desbloqueados().has("dragao"):
		var eq: Dictionary = trajes.equipar("dragao")
		check(eq is Dictionary, "Trajes equipar responde")


func _acao_linhagem(eco: Node) -> void:
	var arv := root.get_node_or_null("ArvoreLinhagem")
	if arv == null:
		_falha_sistema("Linhagem", "ArvoreLinhagem ausente")
		return
	if eco != null:
		eco.add("pb", 20, "fumaca_linhagem")
	var up: Dictionary = arv.upar("raiz")
	check(up is Dictionary, "Linhagem upar responde")


func _acao_metamorfose() -> void:
	var meta := root.get_node_or_null("MetamorfoseManager")
	if meta == null:
		_falha_sistema("Metamorfose", "MetamorfoseManager ausente")
		return
	if meta.has_method("adicionar_furia"):
		meta.adicionar_furia(100.0)
	var at: Dictionary = meta.ativar()
	check(at is Dictionary, "Metamorfose ativar responde")


func _acao_missoes() -> void:
	var daily := root.get_node_or_null("DailyMissions")
	if daily == null or not daily.has_method("claim_id"):
		_falha_sistema("Missões", "claim_id ausente")
		return
	daily.reportar_mapa("ads", 1)
	var res: Dictionary = daily.claim_id("ads")
	check(res is Dictionary, "Missões resgatar responde")


func _acao_ranking() -> void:
	var pb := root.get_node_or_null("PoderBatalha")
	if pb != null and pb.has_method("calcular"):
		var poder: Variant = pb.calcular()
		check(int(poder) >= 0, "Ranking/PB calcula o poder")
	else:
		_falha_sistema("Ranking", "PoderBatalha.calcular ausente")


func _acao_loja(eco: Node) -> void:
	if eco == null or not eco.has_method("buy_shop_item"):
		_falha_sistema("Loja", "buy_shop_item ausente")
		return
	var compra: Dictionary = eco.buy_shop_item("pocao_vida", 1)
	check(compra is Dictionary, "Loja compra poção")


func _acao_transmog() -> void:
	var scr: Variant = load("res://scripts/systems/TransmogManager.gd")
	var tm: Node = root.get_node_or_null("TransmogManager")
	if tm == null and scr != null:
		tm = scr.new()
		root.add_child(tm)
	if tm != null and tm.has_method("gravar_escolha_visual"):
		var res: Dictionary = tm.gravar_escolha_visual("warrior", "padrao")
		check(res is Dictionary, "Transmog grava escolha")
	else:
		_falha_sistema("Transmog", "gravar_escolha_visual ausente")


func _acao_habilidades() -> void:
	var sys := root.get_node_or_null("SkillSystem")
	if sys == null or not sys.has_method("upgrade"):
		_falha_sistema("Habilidades", "SkillSystem.upgrade ausente")
		return
	var res: Dictionary = sys.upgrade("warrior", 0)
	check(res is Dictionary, "Habilidades upgrade responde")


func _abrir_paineis(lobby: Node) -> void:
	var fabricas := {
		"Oficina": "res://ui/oficina/oficina_factory.gd",
		"Loteria painel": "res://ui/lottery/lottery_factory.gd",
		"Missões painel": "res://ui/missions/missions_factory.gd",
		"Trajes painel": "res://ui/trajes/trajes_factory.gd",
		"Linhagem painel": "res://ui/linhagem/linhagem_factory.gd",
		"Habilidades painel": "res://ui/skills/skills_factory.gd",
		"Ranking painel": "res://ui/ranking/ranking_factory.gd",
		"Transmog painel": "res://ui/transmog/transmog_factory.gd",
		"Mochila painel": "res://ui/bag/bag_overlay_factory.gd",
	}
	for nome in fabricas:
		var scr: Variant = load(str(fabricas[nome]))
		if scr == null:
			erros_ui.append("%s: factory não carregou (%s)" % [nome, fabricas[nome]])
			continue
		if scr.has_method("open_overlay"):
			var painel: Variant = scr.open_overlay(lobby)
			if painel == null:
				erros_ui.append("%s: open_overlay devolveu nulo" % nome)
			else:
				check(true, nome + " abriu")
		else:
			erros_ui.append("%s: factory sem open_overlay" % nome)


func _finish() -> void:
	print("RESULTADO LOBBY ACOES: %d PASS, %d FAIL" % [passes, fails])
	quit(1 if fails > 0 else 0)
