extends SceneTree
# Suíte do sistema de consumíveis v99: uso, estoque, cooldown, buffs com tempo
# injetado, modificadores, hotbar, auto-uso e serialize/deserialize.

const _MgrScript := preload("res://scripts/systems/ConsumivelManager.gd")

var passes := 0
var fails := 0
var _sinais: Dictionary = {}


class DummyPlayer extends Node:
	var health: float = 40.0
	var max_health: float = 100.0
	var is_dead: bool = false
	var defense_buff: float = 0.0
	var shield: float = 0.0
	var shield_timer: float = 0.0

	func heal(amount: float) -> void:
		if is_dead:
			return
		health = minf(max_health, health + amount)

	func add_shield(amount: float, duration: float) -> void:
		shield = maxf(shield, amount)
		shield_timer = maxf(shield_timer, duration)

	func add_defense_buff(reduction: float, duration: float) -> void:
		defense_buff = maxf(defense_buff, reduction)
		shield_timer = duration


func check(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("PASS: " + msg)
	else:
		fails += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _novo() -> Node:
	var mgr: Node = _MgrScript.new()
	mgr.preparar()
	mgr.definir_persistencia(false)
	mgr.definir_uso_inventario(false)
	mgr.definir_tempo_manual(true)
	mgr.espelhar_buffs_autoload = false
	mgr.reset_estado()
	mgr.definir_em_combate(true)
	mgr.definir_vivo(true)
	mgr.vincular_contexto({
		"vida": 40.0,
		"vida_max": 100.0,
		"mana": 10.0,
		"mana_max": 100.0,
		"vivo": true,
		"em_combate": true,
		"modo": "campanha",
	})
	_sinais = {
		"usado": 0, "buff_on": 0, "buff_off": 0, "cd": 0, "sem": 0, "negado": 0, "auto": 0,
		"ultimo_motivo": "",
	}
	mgr.consumivel_usado.connect(func(_id, _r): _sinais["usado"] = int(_sinais["usado"]) + 1)
	mgr.buff_aplicado.connect(func(_id, _b): _sinais["buff_on"] = int(_sinais["buff_on"]) + 1)
	mgr.buff_expirado.connect(func(_id): _sinais["buff_off"] = int(_sinais["buff_off"]) + 1)
	mgr.cooldown_iniciado.connect(func(_id, _g, _d): _sinais["cd"] = int(_sinais["cd"]) + 1)
	mgr.sem_estoque.connect(func(_id): _sinais["sem"] = int(_sinais["sem"]) + 1)
	mgr.uso_negado.connect(func(_id, motivo):
		_sinais["negado"] = int(_sinais["negado"]) + 1
		_sinais["ultimo_motivo"] = str(motivo)
	)
	mgr.auto_uso_disparado.connect(func(_id): _sinais["auto"] = int(_sinais["auto"]) + 1)
	return mgr


func _run() -> void:
	check(FileAccess.file_exists("res://data/consumiveis.json"), "data/consumiveis.json existe")
	check(FileAccess.file_exists("res://scripts/systems/ConsumivelManager.gd"), "ConsumivelManager.gd existe")

	_test_catalogo()
	_test_uso_e_estoque()
	_test_cooldown()
	_test_buffs_tempo()
	_test_modificadores()
	_test_hotbar()
	_test_auto_uso()
	_test_serialize()
	_test_restricoes()
	_test_hots_antidoto_escudo()
	_test_adaptador_jogador()
	_test_inventario_legado()
	_test_persistencia_save()
	_test_sinais_e_negacoes()

	print("RESULTADO CONSUMIVEIS V99: %d PASS, %d FAIL" % [passes, fails])
	quit(0 if fails == 0 else 1)


func _test_catalogo() -> void:
	var mgr := _novo()
	check(mgr.ids().size() >= 20, "Catálogo tem poções, buffs e antídotos (%d itens)" % mgr.ids().size())
	check(mgr.item("pocao_vida").get("nome", "") == "Poção de Vida", "pocao_vida alinhada ao id da loja/PR#11")
	check(mgr.item("pocao_mana").get("nome", "") == "Poção de Mana", "pocao_mana alinhada ao id da loja/PR#11")
	check(mgr.resolver_id("cura") == "pocao_vida", "Alias de inventário cura -> pocao_vida")
	check(mgr.resolver_id("energia") == "pocao_mana", "Alias de inventário energia -> pocao_mana")
	check(mgr.resolver_id("Poção de Vida") == "pocao_vida", "Alias de nome Poção de Vida")
	check(is_equal_approx(float(mgr.item("elixir_forca").get("efeitos", [{}])[0].get("mods", {}).get("atk", 0.0)), 0.15), "Elixir de Força reusa 15% de data/buffs.json")
	check(mgr.item("antidoto").get("categoria", "") == "antidoto", "Antídoto presente no catálogo")
	check(mgr.item("elixir_sabedoria").get("categoria", "") == "fortuna", "Buff de XP presente")
	var preco: Dictionary = mgr.preco_referencia("pocao_vida")
	check(not preco.is_empty(), "preco_referencia resolve Poção de Vida sem EconomyManager")
	mgr.free()


func _test_uso_e_estoque() -> void:
	var mgr := _novo()
	mgr.definir_estoque("pocao_vida", 2)
	check(mgr.contar("pocao_vida") == 2, "Estoque inicial de Poção de Vida = 2")
	var r: Dictionary = mgr.usar("pocao_vida")
	check(bool(r.get("ok", false)), "Uso de Poção de Vida com estoque e HP baixo")
	check(mgr.contar("pocao_vida") == 1, "Uso consome 1 unidade")
	check(is_equal_approx(float(mgr.contexto.get("vida", 0.0)), 90.0), "Cura instantânea 40 -> 90 (valor 50)")
	mgr.tick(3.0)
	mgr.vincular_contexto({"vida": 100.0})
	var cheia: Dictionary = mgr.usar("pocao_vida")
	check(not bool(cheia.get("ok", true)) and str(cheia.get("motivo", "")) == "vida_cheia", "Não consome poção com vida cheia")
	check(mgr.contar("pocao_vida") == 1, "Vida cheia preserva estoque")
	mgr.definir_estoque("pocao_mana", 1)
	var rm: Dictionary = mgr.usar("pocao_mana")
	check(bool(rm.get("ok", false)), "Uso de Poção de Mana")
	check(is_equal_approx(float(mgr.contexto.get("mana", 0.0)), 40.0), "Mana 10 -> 40 (valor 30)")
	mgr.definir_estoque("pocao_vida_maior", 1)
	mgr.tick(3.0)
	mgr.vincular_contexto({"vida": 10.0})
	var rmaior: Dictionary = mgr.usar("pocao_vida_maior")
	check(bool(rmaior.get("ok", false)) and is_equal_approx(float(mgr.contexto.get("vida", 0.0)), 100.0), "Poção Maior cura 180 e respeita o teto de HP")
	mgr.free()


func _test_cooldown() -> void:
	var mgr := _novo()
	mgr.definir_estoque("pocao_vida", 3)
	mgr.definir_estoque("pocao_mana", 2)
	check(bool(mgr.usar("pocao_vida").get("ok", false)), "Primeiro uso inicia recarga do grupo poções")
	check(mgr.cooldown_restante("pocao_vida") > 2.9, "Cooldown de poção ~3.0s (ConsumableUser)")
	var bloqueado: Dictionary = mgr.usar("pocao_mana")
	check(not bool(bloqueado.get("ok", true)) and str(bloqueado.get("motivo", "")) == "recarga", "Grupo compartilhado impede Poção de Mana durante a recarga")
	mgr.tick(1.5)
	check(mgr.cooldown_restante("pocao_vida") > 1.4 and mgr.cooldown_restante("pocao_vida") < 1.6, "Tick injetado reduz cooldown pela metade")
	mgr.tick(1.5)
	check(mgr.cooldown_restante("pocao_vida") <= 0.001, "Cooldown expira após 3.0s injetados")
	mgr.vincular_contexto({"vida": 20.0})
	check(bool(mgr.usar("pocao_vida").get("ok", false)), "Novo uso liberado após a recarga")
	mgr.free()


func _test_buffs_tempo() -> void:
	var mgr := _novo()
	mgr.definir_estoque("elixir_forca", 3)
	mgr.definir_estoque("elixir_forca_maior", 1)
	mgr.definir_estoque("elixir_critico", 3)
	check(bool(mgr.usar("elixir_forca").get("ok", false)), "Aplica Elixir de Força")
	check(mgr.tem_buff("elixir_forca"), "Buff de força fica ativo")
	check(is_equal_approx(mgr.buff_restante("elixir_forca"), 60.0), "Duração inicial 60s")
	mgr.tick(10.0)
	check(is_equal_approx(mgr.buff_restante("elixir_forca"), 50.0), "Tempo injetado reduz duração do buff")
	mgr.tick(1.0)
	check(bool(mgr.usar("elixir_forca").get("ok", false)), "Reuso do mesmo elixir")
	check(is_equal_approx(mgr.buff_restante("elixir_forca"), 60.0), "Regra maior/refresh renova duração do mesmo valor")
	check(is_equal_approx(mgr.get_modificador("atk"), 0.15), "Força base permanece 15%")
	mgr.tick(1.0)
	check(bool(mgr.usar("elixir_forca_maior").get("ok", false)), "Elixir Maior substitui o menor")
	check(is_equal_approx(mgr.get_modificador("atk"), 0.30), "Regra maior: 30% vence 15%")
	mgr.tick(1.0)
	check(bool(mgr.usar("elixir_forca").get("ok", false)), "Elixir menor usado enquanto o maior está ativo")
	check(is_equal_approx(mgr.get_modificador("atk"), 0.30), "Regra maior: o menor não rebaixa o buff ativo")
	mgr.iniciar_fase()
	mgr.tick(1.0)
	check(bool(mgr.usar("elixir_critico").get("ok", false)), "Primeiro Elixir de Crítico")
	mgr.tick(1.0)
	check(bool(mgr.usar("elixir_critico").get("ok", false)), "Segundo Elixir de Crítico empilha")
	check(int(mgr.buffs["elixir_critico"].get("stacks", 0)) == 2, "Stack de crítico chega a 2")
	check(is_equal_approx(mgr.get_modificador("crit"), 0.16), "Dois stacks de 8% = 16% crítico")
	mgr.tick(1.0)
	mgr.usar("elixir_critico")
	check(int(mgr.buffs["elixir_critico"].get("stacks", 0)) == 2, "Stack respeita stacks_max=2")
	mgr.remover_buff("elixir_forca")
	check(not mgr.tem_buff("elixir_forca"), "remover_buff tira o elixir de força")
	mgr.tick(50.0)
	check(not mgr.tem_buff("elixir_critico"), "Buff de crítico expira com tempo injetado")
	mgr.definir_estoque("elixir_velocidade", 1)
	mgr.usar("elixir_velocidade")
	mgr.limpar_buffs()
	check(mgr.buffs_ativos().is_empty(), "limpar_buffs remove todos os buffs")
	mgr.free()


func _test_modificadores() -> void:
	var mgr := _novo()
	mgr.definir_estoque("elixir_forca", 1)
	mgr.definir_estoque("elixir_furia", 1)
	mgr.definir_estoque("elixir_protecao", 1)
	mgr.definir_estoque("elixir_velocidade", 1)
	mgr.definir_estoque("elixir_esquiva", 1)
	mgr.usar("elixir_forca")
	mgr.tick(1.0)
	mgr.usar("elixir_furia")
	var mods: Dictionary = mgr.get_modificadores()
	check(is_equal_approx(float(mods.get("atk", 0.0)), 0.45), "Modificadores agregados: 15% + 30% atk")
	check(is_equal_approx(float(mods.get("vel", 0.0)), 0.20), "Elixir de Fúria contribui 20% vel")
	mgr.tick(1.0)
	mgr.usar("elixir_protecao")
	mgr.tick(1.0)
	mgr.usar("elixir_velocidade")
	mgr.iniciar_fase()
	mgr.tick(1.0)
	mgr.usar("elixir_esquiva")
	mods = mgr.get_modificadores()
	check(is_equal_approx(float(mods.get("def", 0.0)), 0.15), "Defesa agregada 15%")
	check(is_equal_approx(float(mods.get("vel", 0.0)), 0.40), "Velocidade agregada 20% + 20%")
	check(is_equal_approx(float(mods.get("esquiva", 0.0)), 0.08), "Esquiva agregada 8%")
	mgr.aplicar_buff("teto_atk", {"atk": 0.9}, 10.0, "refresh", 1)
	check(is_equal_approx(mgr.get_modificador("atk"), 1.0), "Teto de atk 1.0 corta o excesso")
	mgr.free()


func _test_hotbar() -> void:
	var mgr := _novo()
	check(mgr.hotbar_slots().size() == 4, "Hotbar lógica tem 4 slots")
	check(str(mgr.hotbar_slots()[0]) == "pocao_vida" and str(mgr.hotbar_slots()[1]) == "pocao_mana", "Slots padrão Q/E: vida e mana")
	mgr.configurar_hotbar(["pocao_mana", "elixir_forca", "", "antidoto"])
	check(str(mgr.hotbar_slots()[0]) == "pocao_mana", "Hotbar reconfigurável")
	mgr.definir_estoque("pocao_mana", 1)
	mgr.definir_estoque("elixir_forca", 1)
	var r: Dictionary = mgr.usar_atalho(0)
	check(bool(r.get("ok", false)) and str(r.get("id", "")) == "pocao_mana", "Atalho 0 usa o slot configurado")
	var vazio: Dictionary = mgr.usar_atalho(2)
	check(not bool(vazio.get("ok", true)) and str(vazio.get("motivo", "")) == "slot_vazio", "Slot vazio é recusado")
	var invalido: Dictionary = mgr.usar_atalho(9)
	check(str(invalido.get("motivo", "")) == "slot_invalido", "Índice fora da hotbar é recusado")
	mgr.tick(3.0)
	check(bool(mgr.usar_atalho(1).get("ok", false)), "Atalho 1 usa Elixir de Força")
	mgr.configurar_slot(3, "pocao_vida")
	check(str(mgr.hotbar_slots()[3]) == "pocao_vida", "configurar_slot altera um índice")
	mgr.free()


func _test_auto_uso() -> void:
	var mgr := _novo()
	check(not mgr.auto_uso_ativo(), "Auto-uso desligado por padrão")
	mgr.definir_estoque("pocao_vida", 2)
	mgr.vincular_contexto({"vida": 20.0, "vida_max": 100.0})
	mgr.tick(1.0)
	check(mgr.contar("pocao_vida") == 2, "Com auto-uso off, tick não consome poção")
	mgr.configurar_auto_uso({"ativo": true, "hp_pct": 0.35, "intervalo": 0.5})
	mgr.tick(0.5)
	check(mgr.contar("pocao_vida") == 1, "Auto-uso dispara abaixo de 35% HP")
	check(float(mgr.contexto.get("vida", 0.0)) > 20.0, "Auto-uso aplica a cura")
	check(int(_sinais.get("auto", 0)) >= 1, "Sinal auto_uso_disparado emitido")
	mgr.vincular_contexto({"vida": 90.0})
	mgr.tick(3.0)
	check(mgr.contar("pocao_vida") == 1, "Auto-uso não dispara com HP alto")
	mgr.free()


func _test_serialize() -> void:
	var mgr := _novo()
	mgr.definir_estoque("elixir_forca", 2)
	mgr.definir_estoque("pocao_vida", 4)
	mgr.configurar_hotbar(["elixir_forca", "pocao_vida", "pocao_mana", ""])
	mgr.configurar_auto_uso({"ativo": true, "hp_pct": 0.4})
	mgr.usar("elixir_forca")
	mgr.adicionar_debuff("veneno", 8.0)
	var blob: Dictionary = mgr.serialize()
	check(blob.has("estoque") and blob.has("hotbar") and blob.has("buffs"), "serialize inclui estoque, hotbar e buffs")
	var outro := _novo()
	outro.deserialize(blob)
	check(outro.contar("elixir_forca") == 1, "deserialize restaura estoque após o uso")
	check(outro.contar("pocao_vida") == 4, "deserialize restaura Poção de Vida")
	check(str(outro.hotbar_slots()[0]) == "elixir_forca", "deserialize restaura hotbar")
	check(outro.auto_uso_ativo() and is_equal_approx(float(outro.auto_uso.get("hp_pct", 0.0)), 0.4), "deserialize restaura auto-uso")
	check(outro.tem_buff("elixir_forca"), "deserialize restaura buff ativo")
	check(outro.debuffs_ativos().has("veneno"), "deserialize restaura debuff")
	outro.tick(60.0)
	check(not outro.tem_buff("elixir_forca"), "Buff restaurado ainda expira com tick")
	mgr.free()
	outro.free()


func _test_restricoes() -> void:
	var mgr := _novo()
	mgr.definir_estoque("pocao_vida", 2)
	mgr.definir_vivo(false)
	var morto: Dictionary = mgr.usar("pocao_vida")
	check(str(morto.get("motivo", "")) == "morto", "Uso negado se o herói está morto")
	mgr.definir_vivo(true)
	mgr.definir_em_combate(false)
	var fora: Dictionary = mgr.usar("pocao_vida")
	check(str(fora.get("motivo", "")) == "fora_de_combate", "Poção exige combate")
	mgr.definir_estoque("elixir_sabedoria", 1)
	var xp: Dictionary = mgr.usar("elixir_sabedoria")
	check(bool(xp.get("ok", false)), "Elixir de XP pode ser usado fora de combate")
	mgr.definir_em_combate(true)
	mgr.definir_modo("arena")
	mgr.definir_estoque("elixir_fortuna", 1)
	var arena: Dictionary = mgr.usar("elixir_fortuna")
	check(str(arena.get("motivo", "")) == "modo_proibido", "Arena proíbe buffs de fortuna")
	mgr.definir_modo("sobrevivencia_extrema")
	mgr.definir_estoque("elixir_imortalidade", 1)
	var ext: Dictionary = mgr.usar("elixir_imortalidade")
	check(str(ext.get("motivo", "")) == "modo_proibido", "Sobrevivência extrema proíbe Elixir da Última Luz")
	mgr.definir_modo("campanha")
	mgr.iniciar_fase()
	mgr.catalogo["limites_fase"]["pocoes"] = 1
	mgr.itens["pocao_vida"]["grupo_limite"] = "pocoes"
	mgr.definir_estoque("pocao_vida", 3)
	mgr.vincular_contexto({"vida": 10.0})
	check(bool(mgr.usar("pocao_vida").get("ok", false)), "Primeira poção da fase passa no limite 1")
	mgr.tick(3.0)
	mgr.vincular_contexto({"vida": 10.0})
	var lim: Dictionary = mgr.usar("pocao_vida")
	check(str(lim.get("motivo", "")) == "limite_fase", "Limite de uso por fase bloqueia a segunda poção")
	mgr.iniciar_fase()
	check(bool(mgr.usar("pocao_vida").get("ok", false)), "iniciar_fase zera o limite")
	mgr.free()


func _test_hots_antidoto_escudo() -> void:
	var mgr := _novo()
	mgr.definir_estoque("pocao_vida_regenerativa", 1)
	mgr.vincular_contexto({"vida": 40.0, "vida_max": 100.0})
	check(bool(mgr.usar("pocao_vida_regenerativa").get("ok", false)), "Usa Poção Regenerativa")
	check(mgr.hots_ativos().size() == 1, "HoT de vida fica ativo")
	mgr.tick(2.0)
	check(is_equal_approx(float(mgr.contexto.get("vida", 0.0)), 56.0), "HoT 8/s por 2s: 40 -> 56")
	mgr.tick(6.0)
	check(mgr.hots_ativos().is_empty(), "HoT expira após 8s")
	check(is_equal_approx(float(mgr.contexto.get("vida", 0.0)), 100.0), "HoT respeita vida máxima (40+64 -> 100)")
	mgr.definir_estoque("antidoto", 1)
	var sem: Dictionary = mgr.usar("antidoto")
	check(str(sem.get("motivo", "")) == "sem_debuff", "Antídoto sem veneno é recusado")
	mgr.adicionar_debuff("veneno", 10.0)
	mgr.adicionar_debuff("lentidao", 5.0)
	mgr.tick(2.0)
	check(bool(mgr.usar("antidoto").get("ok", false)), "Antídoto remove veneno")
	check(not mgr.debuffs_ativos().has("veneno") and mgr.debuffs_ativos().has("lentidao"), "Antídoto básico não remove lentidão")
	mgr.definir_estoque("antidoto_completo", 1)
	mgr.tick(2.0)
	check(bool(mgr.usar("antidoto_completo").get("ok", false)), "Antídoto Completo limpa lentidão restante")
	check(mgr.debuffs_ativos().is_empty(), "Debuffs zerados após limpeza completa")
	mgr.definir_estoque("pocao_escudo", 1)
	mgr.tick(6.0)
	check(bool(mgr.usar("pocao_escudo").get("ok", false)), "Poção de Escudo aplica escudo no contexto")
	check(is_equal_approx(float(mgr.contexto.get("escudo", 0.0)), 40.0), "Escudo 40 registrado")
	mgr.definir_estoque("pocao_espiritual", 1)
	mgr.tick(3.0)
	mgr.vincular_contexto({"vida": 50.0, "mana": 10.0})
	var hib: Dictionary = mgr.usar("pocao_espiritual")
	check(bool(hib.get("ok", false)), "Poção Espiritual híbrida")
	check(is_equal_approx(float(mgr.contexto.get("vida", 0.0)), 90.0) and is_equal_approx(float(mgr.contexto.get("mana", 0.0)), 35.0), "Híbrida cura 40 e restaura 25 de mana")
	mgr.free()


func _test_adaptador_jogador() -> void:
	var mgr := _novo()
	var dummy := DummyPlayer.new()
	dummy.health = 40.0
	mgr.vincular_jogador(dummy)
	mgr.definir_estoque("pocao_vida", 1)
	var r: Dictionary = mgr.usar("pocao_vida")
	check(bool(r.get("ok", false)), "Uso com jogador vinculado")
	check(is_equal_approx(dummy.health, 90.0), "Adaptador chama heal() do jogador (40 -> 90)")
	mgr.definir_estoque("elixir_protecao", 1)
	mgr.tick(3.0)
	mgr.usar("elixir_protecao")
	check(dummy.defense_buff >= 0.15, "Adaptador aplica add_defense_buff no jogador")
	mgr.definir_estoque("pocao_escudo", 1)
	mgr.tick(6.0)
	mgr.usar("pocao_escudo")
	check(is_equal_approx(dummy.shield, 40.0), "Adaptador chama add_shield")
	dummy.is_dead = true
	mgr.definir_estoque("pocao_vida", 1)
	mgr.tick(3.0)
	var morto: Dictionary = mgr.usar("pocao_vida")
	check(str(morto.get("motivo", "")) == "morto", "Jogador morto bloqueia o uso")
	dummy.free()
	mgr.free()


func _test_inventario_legado() -> void:
	var save := root.get_node_or_null("SaveManager")
	check(save != null, "SaveManager presente para o teste de inventário legado")
	if save == null:
		return
	var backup: Dictionary = save.save_data.duplicate(true)
	save.save_data["inv"] = [
		{"nome": "Poção de Vida", "tipo": "consumivel", "efeito": "cura", "valor": 60, "forge": 0},
		{"nome": "Poção de Mana", "tipo": "consumivel", "efeito": "energia", "valor": 35, "forge": 0},
	]
	var mgr: Node = _MgrScript.new()
	mgr.preparar()
	mgr.definir_persistencia(false)
	mgr.definir_uso_inventario(true)
	mgr.definir_tempo_manual(true)
	mgr.espelhar_buffs_autoload = false
	mgr.reset_estado()
	mgr.definir_em_combate(true)
	mgr.vincular_contexto({"vida": 10.0, "vida_max": 100.0, "mana": 10.0, "mana_max": 100.0, "vivo": true, "em_combate": true})
	check(mgr.contar("pocao_vida") == 1 and mgr.contar("cura") == 1, "Conta Poção de Vida pelo inventário legado (efeito cura)")
	var r: Dictionary = mgr.usar("pocao_vida")
	check(bool(r.get("ok", false)), "Usa poção vinda do inventário legado")
	check(is_equal_approx(float(mgr.contexto.get("vida", 0.0)), 70.0), "Respeita valor 60 do item da loja no inventário")
	check(mgr.contar("pocao_vida") == 0, "Remove a poção do inventário ao usar")
	check(save.save_data.inv.size() == 1, "Inventário fica só com a Poção de Mana")
	mgr.free()
	save.save_data = backup


func _test_persistencia_save() -> void:
	var save := root.get_node_or_null("SaveManager")
	if save == null:
		check(false, "SaveManager necessário para persistência")
		return
	var backup: Dictionary = save.save_data.duplicate(true)
	var mgr := _novo()
	mgr.definir_persistencia(true)
	mgr.definir_estoque("elixir_caca", 3)
	mgr.configurar_hotbar(["elixir_caca", "pocao_vida", "", ""])
	check(mgr.persistir_no_save_agora(), "persistir_no_save_agora grava a chave extra")
	check(save.save_data.has("consumiveis"), "Save ganha a chave pública consumiveis sem alterar SaveManager")
	var outro := _novo()
	outro.definir_persistencia(false)
	check(outro.carregar_do_save(), "carregar_do_save lê a chave extra")
	check(outro.contar("elixir_caca") == 3, "Estoque persistido volta no load")
	check(str(outro.hotbar_slots()[0]) == "elixir_caca", "Hotbar persistida volta no load")
	mgr.free()
	outro.free()
	save.save_data = backup
	if save.has_method("store"):
		save.store()


func _test_sinais_e_negacoes() -> void:
	var mgr := _novo()
	var r: Dictionary = mgr.usar("pocao_vida")
	check(str(r.get("motivo", "")) == "sem_estoque", "Sem estoque recusa o uso")
	check(int(_sinais.get("sem", 0)) == 1, "Sinal sem_estoque emitido")
	check(int(_sinais.get("negado", 0)) == 1, "Sinal uso_negado emitido")
	mgr.definir_estoque("pocao_vida", 1)
	check(bool(mgr.usar("pocao_vida").get("ok", false)), "Uso válido após repor estoque")
	check(int(_sinais.get("usado", 0)) == 1, "Sinal consumivel_usado emitido")
	check(int(_sinais.get("cd", 0)) >= 1, "Sinal cooldown_iniciado emitido")
	mgr.definir_estoque("elixir_regen", 1)
	mgr.tick(3.0)
	mgr.usar("elixir_regen")
	check(int(_sinais.get("buff_on", 0)) >= 1, "Sinal buff_aplicado emitido")
	mgr.tick(20.0)
	check(int(_sinais.get("buff_off", 0)) >= 1, "Sinal buff_expirado emitido")
	var inexistente: Dictionary = mgr.usar("item_fantasma")
	check(str(inexistente.get("motivo", "")) == "inexistente", "Id inexistente é recusado")
	var inst: Node = _MgrScript.instancia()
	check(inst != null and inst.has_method("usar"), "Singleton instancia() disponível sem autoload")
	if inst != null and is_instance_valid(inst) and not inst.is_inside_tree():
		inst.free()
	mgr.free()
