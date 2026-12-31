extends Node
# CombatSys — fachada dos sistemas avançados de combate v99.
# Não é autoload (project.godot fora da área permitida): o jogador cria o nó no grupo combat_sys.

const _Data := preload("res://scripts/systems/CombatData.gd")
const _Rng := preload("res://scripts/systems/CombatRng.gd")
const _Pipeline := preload("res://scripts/systems/CombatPipeline.gd")
const _Stats := preload("res://scripts/systems/CombatStats.gd")
const _Mana := preload("res://scripts/systems/ManaSys.gd")
const _Fury := preload("res://scripts/systems/FurySys.gd")
const _Proj := preload("res://scripts/systems/ProjectileSys.gd")

signal critico(alvo: Node, dano: float)
signal esquiva(alvo: Node, origem: String)
signal lifesteal(quantidade: float, origem: Node)
signal furia_cheia
signal furia_changed(atual: float, maximo: float)
signal furia_estado(ativo: bool)
signal sem_mana(custo: float, atual: float)
signal mana_changed(atual: float, maximo: float)
signal golpe_resolvido(resultado: Dictionary)

var rng = _Rng.new(99)
var mana = _Mana.new()
var furia = _Fury.new()
var projeteis = _Proj.new()
var stats_jogador: Dictionary = {}
var classe: String = "warrior"
var _jogador: Node = null
var _basic_cd: float = 0.0
var _pronto: bool = false


static func garantir(host: Node) -> Node:
	if host == null or not host.is_inside_tree():
		return null
	var existentes := host.get_tree().get_nodes_in_group("combat_sys")
	if not existentes.is_empty() and is_instance_valid(existentes[0]):
		return existentes[0]
	var no := Node.new()
	no.set_script(load("res://scripts/systems/CombatSys.gd"))
	no.name = "CombatSys"
	var pai: Node = host.get_tree().current_scene
	if pai == null:
		pai = host.get_tree().root
	pai.add_child(no)
	return no


static func atual(host: Node) -> Node:
	if host == null or not host.is_inside_tree():
		return null
	var existentes := host.get_tree().get_nodes_in_group("combat_sys")
	if existentes.is_empty():
		return null
	return existentes[0]


func _ready() -> void:
	add_to_group("combat_sys")
	_Data.reload()
	_ligar_sinais()
	_pronto = true


func _ligar_sinais() -> void:
	if not mana.mana_changed.is_connected(_on_mana_changed):
		mana.mana_changed.connect(_on_mana_changed)
	if not mana.sem_mana.is_connected(_on_sem_mana):
		mana.sem_mana.connect(_on_sem_mana)
	if not furia.furia_changed.is_connected(_on_furia_changed):
		furia.furia_changed.connect(_on_furia_changed)
	if not furia.furia_cheia.is_connected(_on_furia_cheia):
		furia.furia_cheia.connect(_on_furia_cheia)
	if not furia.furia_estado.is_connected(_on_furia_estado):
		furia.furia_estado.connect(_on_furia_estado)


func _on_mana_changed(atual: float, maximo: float) -> void:
	mana_changed.emit(atual, maximo)
	_espelhar_skill_system()


func _on_sem_mana(custo: float, atual: float) -> void:
	sem_mana.emit(custo, atual)


func _on_furia_changed(atual: float, maximo: float) -> void:
	furia_changed.emit(atual, maximo)


func _on_furia_cheia() -> void:
	furia_cheia.emit()


func _on_furia_estado(ativo: bool) -> void:
	furia_estado.emit(ativo)


func semear(seed_value: int) -> void:
	rng.semear(seed_value)


func injetar_rng(fila: Array) -> void:
	rng.injetar_fila(fila)


func vincular_jogador(player: Node) -> void:
	_jogador = player
	classe = str(player.classe).to_lower() if player != null and "classe" in player else "warrior"
	recalcular_stats()
	mana.configurar(classe, 0.0)
	mana.max_mana = float(stats_jogador.get("mana_max", mana.max_mana))
	mana.mana = mana.max_mana
	mana.regen = float(stats_jogador.get("mana_regen", mana.regen))
	furia.configurar(classe, 0.0, 0.0)
	furia.max_furia = float(stats_jogador.get("furia_max", furia.max_furia))
	furia.ganho_mult = float(stats_jogador.get("furia_ganho", furia.ganho_mult))
	_aplicar_stats_no_jogador()
	_espelhar_skill_system()


func recalcular_stats() -> void:
	stats_jogador = _Stats.de_nos(classe)
	if _jogador != null:
		_aplicar_stats_no_jogador()


func _aplicar_stats_no_jogador() -> void:
	if _jogador == null:
		return
	_jogador.set("crit_chance", float(stats_jogador.get("crit", 0.0)))
	_jogador.set("combat_stats", stats_jogador)
	if "defense" in _jogador:
		# Mantém o campo legado como fração de redução aproximada para HUD antigo.
		var arm := float(stats_jogador.get("armadura", 0.0))
		var k := float(_Data.section("reducao").get("k_armadura", 100.0))
		var mitig := arm / (arm + k) if arm > 0.0 else 0.0
		var red := float(stats_jogador.get("reducao", 0.0))
		_jogador.defense = clampf(1.0 - (1.0 - mitig) * (1.0 - red), 0.0, 0.75)


func _process(delta: float) -> void:
	mana.tick(delta)
	furia.tick(delta)
	if _basic_cd > 0.0:
		_basic_cd = maxf(0.0, _basic_cd - delta)
	_espelhar_skill_system()


func _physics_process(delta: float) -> void:
	if not is_inside_tree():
		return
	var alvos := _alvos_mundo()
	var eventos: Array = projeteis.passo(delta, alvos)
	for ev in eventos:
		if str(ev.get("tipo", "")) != "acerto":
			continue
		_resolver_acerto_projetil(ev.get("proj", {}), ev.get("alvo", {}))
	projeteis.sincronizar_visuais()


func ataque_basico(player: Node) -> bool:
	if player == null or _basic_cd > 0.0:
		return false
	_basic_cd = 0.45
	vincular_se_preciso(player)
	recalcular_stats()
	var spec: Dictionary = projeteis.spec_classe(classe)
	var origem: Vector3 = player.global_position + Vector3(0, float(_Data.section("projeteis").get("altura", 0.9)), 0) if player is Node3D else Vector3.ZERO
	var dir := _direcao_ataque(player)
	if str(spec.get("modo", "")) == "melee" or float(spec.get("velocidade", 0.0)) <= 0.0:
		_golpes_melee(player, spec)
		return true
	var payload := {
		"lado": "jogador",
		"dano": _atk_jogador(player) * furia.multiplicador() * _combo(),
		"from_skill": false,
	}
	var proj: Dictionary = projeteis.disparar(origem, dir, spec, payload)
	if player.is_inside_tree() and player.get_tree().current_scene != null:
		projeteis.anexar_visual(proj, player.get_tree().current_scene, Color(0.95, 0.82, 0.35))
	return true


func disparar_inimigo(inimigo: Node3D, destino: Vector3, dano: float) -> void:
	var spec: Dictionary = projeteis.spec_tipo("inimigo")
	var origem := inimigo.global_position + Vector3(0, 0.9, 0)
	var dir := destino - origem
	var payload := {"lado": "inimigo", "dano": dano, "atacante": inimigo}
	var proj: Dictionary = projeteis.disparar(origem, dir, spec, payload)
	if inimigo.is_inside_tree() and inimigo.get_tree().current_scene != null:
		projeteis.anexar_visual(proj, inimigo.get_tree().current_scene, Color(0.95, 0.3, 1.0))


func resolver_contra_inimigo(inimigo: Node, dano: float, opts: Dictionary = {}) -> Dictionary:
	var atacante := stats_jogador.duplicate(true)
	if atacante.is_empty():
		atacante = _Stats.coletar(classe)
	var onda := 1
	if inimigo != null and inimigo.has_method("current_wave"):
		onda = int(inimigo.current_wave())
	var elite := bool(inimigo.get("is_elite")) if inimigo != null and "is_elite" in inimigo else false
	var chefe := bool(inimigo.get("is_boss")) if inimigo != null and "is_boss" in inimigo else false
	var defesa := _Stats.stats_inimigo(onda, elite, chefe)
	defesa["escudo"] = 0.0
	defesa["invulneravel"] = false
	var golpe := {
		"dano": dano,
		"kind": str(opts.get("kind", "hit")),
		"is_crit": bool(opts.get("is_crit", false)),
		"crit_resolvido": bool(opts.get("crit_resolvido", false)),
		"crit_ja_aplicado": bool(opts.get("crit_ja_aplicado", false)),
	}
	var res: Dictionary = _Pipeline.resolver(atacante, defesa, golpe, rng)
	res["alvo"] = inimigo
	if bool(res.get("esquivou", false)):
		esquiva.emit(inimigo, "passiva")
		golpe_resolvido.emit(res)
		return res
	if bool(res.get("critico", false)):
		critico.emit(inimigo, float(res.get("dano_vida", 0.0)))
	golpe_resolvido.emit(res)
	return res


func resolver_contra_jogador(player: Node, dano: float, opts: Dictionary = {}) -> Dictionary:
	vincular_se_preciso(player)
	var atacante := _Stats.stats_inimigo(1, false, false)
	if opts.has("atacante_stats") and opts["atacante_stats"] is Dictionary:
		atacante = opts["atacante_stats"]
	var defesa := stats_jogador.duplicate(true)
	defesa["escudo"] = float(player.shield) if player != null and "shield" in player else 0.0
	defesa["invulneravel"] = player != null and "invuln_timer" in player and float(player.invuln_timer) > 0.0
	if player != null and "defense_buff" in player:
		defesa["reducao"] = clampf(float(defesa.get("reducao", 0.0)) + float(player.defense_buff), 0.0, 0.9)
	var golpe := {
		"dano": dano,
		"kind": str(opts.get("kind", "hit")),
		"is_crit": bool(opts.get("is_crit", false)),
		"crit_resolvido": bool(opts.get("crit_resolvido", true)),
	}
	var res: Dictionary = _Pipeline.resolver(atacante, defesa, golpe, rng)
	res["alvo"] = player
	if bool(res.get("esquivou", false)):
		esquiva.emit(player, "invuln" if bool(res.get("invulneravel", false)) else "passiva")
		if not bool(res.get("invulneravel", false)):
			furia.ganhar_esquiva()
		golpe_resolvido.emit(res)
		return res
	if bool(res.get("critico", false)):
		critico.emit(player, float(res.get("dano_vida", 0.0)))
	golpe_resolvido.emit(res)
	return res


func apos_dano_em_inimigo(player: Node, dano_vida: float) -> void:
	if dano_vida <= 0.0:
		return
	furia.ganhar_dano_causado(dano_vida)
	var taxa := float(stats_jogador.get("roubo_vida", 0.0))
	var cura: float = _Pipeline.cura_roubo(dano_vida, taxa)
	if cura > 0.0 and player != null and player.has_method("heal"):
		player.heal(cura)
		lifesteal.emit(cura, player)


func apos_dano_no_jogador(dano_vida: float) -> void:
	if dano_vida > 0.0:
		furia.ganhar_dano_recebido(dano_vida)


func pagar_habilidade(skill: Dictionary) -> bool:
	var custo_mana := float(skill.get("mana", 0.0))
	var custo_furia := furia.custo_habilidade(str(skill.get("id", "")))
	if not mana.pode_pagar(custo_mana):
		sem_mana.emit(custo_mana, mana.mana)
		return false
	if custo_furia > 0.0 and not furia.pode_gastar(custo_furia):
		furia.furia_insuficiente.emit(custo_furia, furia.furia)
		return false
	return true


func confirmar_gasto_habilidade(skill: Dictionary, mana_antes: float) -> void:
	# SkillSystem já desconta a própria mana; alinhamos o pool canônico e cobramos fúria.
	var sys := get_node_or_null("/root/SkillSystem")
	if sys != null:
		mana.definir(float(sys.mana), float(sys.max_mana))
	else:
		mana.gastar(maxf(0.0, mana_antes - mana.mana))
	var custo_furia := furia.custo_habilidade(str(skill.get("id", "")))
	if custo_furia > 0.0:
		furia.gastar(custo_furia)
	if str(skill.get("id", "")) == "furia_laminas":
		furia.ativar_estado()


func restaurar_mana(quantidade: float) -> void:
	mana.restaurar(quantidade)
	_espelhar_skill_system()


func vincular_se_preciso(player: Node) -> void:
	if _jogador == null and player != null:
		vincular_jogador(player)


func _golpes_melee(player: Node, spec: Dictionary) -> void:
	if player == null or not player.is_inside_tree():
		return
	var alcance := float(spec.get("alcance", 2.8))
	var dano := _atk_jogador(player) * furia.multiplicador() * _combo()
	var acertou := false
	for e in player.get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node3D):
			continue
		if player is Node3D and (player as Node3D).global_position.distance_to((e as Node3D).global_position) > alcance:
			continue
		if e.has_method("receber_golpe_combate"):
			e.receber_golpe_combate(dano, {"kind": "hit", "from_skill": false, "atacante": player})
			acertou = true
		elif e.has_method("take_damage"):
			e.take_damage(dano)
			acertou = true
	if acertou and player.get_tree().root.get_node_or_null("Combo"):
		player.get_tree().root.get_node("Combo").register_hit()


func _resolver_acerto_projetil(proj: Dictionary, alvo: Dictionary) -> void:
	var payload: Dictionary = proj.get("payload", {})
	var lado := str(payload.get("lado", "jogador"))
	var no: Variant = alvo.get("node", null)
	if no == null or not is_instance_valid(no):
		return
	var dano := float(payload.get("dano", 0.0))
	if lado == "jogador":
		if no.has_method("receber_golpe_combate"):
			no.receber_golpe_combate(dano, {"kind": "hit", "from_skill": false, "atacante": _jogador})
		elif no.has_method("take_damage"):
			no.take_damage(dano)
		if _jogador != null and _jogador.get_tree().root.get_node_or_null("Combo"):
			_jogador.get_tree().root.get_node("Combo").register_hit()
	else:
		if no.has_method("take_damage"):
			no.take_damage(dano, {"kind": "hit", "origem": "projetil"})


func _alvos_mundo() -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node3D:
			out.append({
				"id": "e%d" % e.get_instance_id(),
				"pos": (e as Node3D).global_position,
				"raio": 0.5,
				"node": e,
				"morto": ("health" in e and float(e.health) <= 0.0),
			})
	for p in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(p) and p is Node3D:
			out.append({
				"id": "p%d" % p.get_instance_id(),
				"pos": (p as Node3D).global_position,
				"raio": 0.45,
				"node": p,
				"morto": ("is_dead" in p and p.is_dead),
			})
	return out


func _direcao_ataque(player: Node) -> Vector3:
	if player is Node3D and player.is_inside_tree():
		var nearest: Node3D = null
		var best := 99.0
		for e in player.get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e is Node3D:
				var d := (player as Node3D).global_position.distance_to((e as Node3D).global_position)
				if d < best:
					best = d
					nearest = e
		if nearest != null:
			var to := nearest.global_position - (player as Node3D).global_position
			to.y = 0.0
			if to.length() > 0.05:
				return to.normalized()
		var f := -(player as Node3D).global_transform.basis.z
		f.y = 0.0
		if f.length() > 0.05:
			return f.normalized()
	return Vector3.FORWARD


func _atk_jogador(player: Node) -> float:
	var a := float(player.atk) if player != null and "atk" in player else 18.0
	var buffs := get_node_or_null("/root/Buffs")
	if buffs != null and buffs.has_method("get_bonus"):
		a *= 1.0 + float(buffs.get_bonus("atk"))
	return a


func _combo() -> float:
	var combo := get_node_or_null("/root/Combo")
	if combo != null and combo.has_method("get_multiplier"):
		return float(combo.get_multiplier())
	return 1.0


func _espelhar_skill_system() -> void:
	var sys := get_node_or_null("/root/SkillSystem")
	if sys == null:
		return
	sys.max_mana = mana.max_mana
	sys.mana = mana.mana
	sys.mana_regen = mana.regen
