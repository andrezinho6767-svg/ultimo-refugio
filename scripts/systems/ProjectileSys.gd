extends RefCounted
# Projéteis lógicos: velocidade, alcance, colisão esférica, perfuração e pooling.
# Sem cenas de UI. O visual 3D, quando houver árvore, é um Node3D simples.

const _Data := preload("res://scripts/systems/CombatData.gd")

signal projetil_disparado(proj: Dictionary)
signal projetil_acertou(proj: Dictionary, alvo: Dictionary)
signal projetil_expirou(proj: Dictionary)

var _pool: Array[Dictionary] = []
var _ativos: Array[Dictionary] = []
var _proximo_id: int = 1
var _visuais: Dictionary = {}


func _init() -> void:
	_Data.ensure_loaded()
	var n := int(_Data.section("projeteis").get("pool_inicial", 16))
	for i in n:
		_pool.append(_novo_slot())


func spec_classe(hero_class: String) -> Dictionary:
	_Data.ensure_loaded()
	var cfg := _Data.section("projeteis")
	var mapa: Dictionary = cfg.get("por_classe", {})
	var tipo := str(mapa.get(hero_class.to_lower(), "corte"))
	return spec_tipo(tipo)


func spec_tipo(tipo: String) -> Dictionary:
	_Data.ensure_loaded()
	var tipos: Dictionary = _Data.section("projeteis").get("por_tipo", {})
	var row: Variant = tipos.get(tipo, tipos.get("flecha", {}))
	var spec: Dictionary = row.duplicate(true) if row is Dictionary else {}
	spec["tipo"] = tipo
	if not spec.has("velocidade"):
		spec["velocidade"] = 12.0
	if not spec.has("alcance"):
		spec["alcance"] = 8.0
	if not spec.has("pierce"):
		spec["pierce"] = 0
	if not spec.has("raio"):
		spec["raio"] = float(_Data.section("projeteis").get("raio_colisao", 0.55))
	if not spec.has("modo"):
		spec["modo"] = "projetil" if float(spec.get("velocidade", 0.0)) > 0.0 else "melee"
	return spec


func disparar(origem: Vector3, direcao: Vector3, spec: Dictionary, payload: Dictionary = {}) -> Dictionary:
	var dir := direcao
	dir.y = 0.0
	if dir.length() < 0.001:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var proj := _adquirir()
	proj["id"] = _proximo_id
	_proximo_id += 1
	proj["ativo"] = true
	proj["pos"] = origem
	proj["dir"] = dir
	proj["velocidade"] = float(spec.get("velocidade", 12.0))
	proj["alcance"] = float(spec.get("alcance", 8.0))
	proj["restante"] = float(proj["alcance"])
	proj["pierce"] = int(spec.get("pierce", 0))
	proj["raio"] = float(spec.get("raio", 0.55))
	proj["tipo"] = str(spec.get("tipo", "flecha"))
	proj["modo"] = str(spec.get("modo", "projetil"))
	proj["atingidos"] = []
	proj["payload"] = payload.duplicate(true)
	_ativos.append(proj)
	projetil_disparado.emit(proj)
	return proj


func ativos() -> Array[Dictionary]:
	return _ativos


func passo(delta: float, alvos: Array) -> Array[Dictionary]:
	var eventos: Array[Dictionary] = []
	if delta <= 0.0:
		return eventos
	var i := 0
	while i < _ativos.size():
		var proj: Dictionary = _ativos[i]
		if not bool(proj.get("ativo", false)):
			_ativos.remove_at(i)
			continue
		var vel := float(proj.get("velocidade", 0.0))
		var passo_dist := vel * delta
		if str(proj.get("modo", "")) == "melee" or vel <= 0.0:
			passo_dist = float(proj.get("alcance", 0.0))
			proj["restante"] = 0.0
		else:
			var pos: Vector3 = proj["pos"]
			var dir: Vector3 = proj["dir"]
			proj["pos"] = pos + dir * passo_dist
			proj["restante"] = float(proj.get("restante", 0.0)) - passo_dist
		var hits := _colidir(proj, alvos)
		for alvo in hits:
			eventos.append({"tipo": "acerto", "proj": proj, "alvo": alvo})
			projetil_acertou.emit(proj, alvo)
			if not bool(proj.get("ativo", false)):
				break
		if bool(proj.get("ativo", false)) and float(proj.get("restante", 0.0)) <= 0.0:
			proj["ativo"] = false
			eventos.append({"tipo": "expirou", "proj": proj})
			projetil_expirou.emit(proj)
		if not bool(proj.get("ativo", false)):
			_devolver(proj)
			_ativos.remove_at(i)
			continue
		i += 1
	return eventos


func limpar() -> void:
	for proj in _ativos:
		proj["ativo"] = false
		_devolver(proj)
	_ativos.clear()
	for id in _visuais.keys():
		var n: Variant = _visuais[id]
		if n is Node and is_instance_valid(n):
			(n as Node).queue_free()
	_visuais.clear()


func anexar_visual(proj: Dictionary, pai: Node, cor: Color = Color(0.95, 0.85, 0.35)) -> void:
	if pai == null or not is_instance_valid(pai):
		return
	var bola := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = float(proj.get("raio", 0.2)) * 0.45
	mesh.height = mesh.radius * 2.0
	bola.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.emission_enabled = true
	mat.emission = cor
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bola.material_override = mat
	var root := Node3D.new()
	root.name = "CombatProjectile"
	root.add_child(bola)
	var pos: Vector3 = proj.get("pos", Vector3.ZERO)
	root.position = pos
	pai.add_child(root)
	_visuais[int(proj.get("id", 0))] = root


func sincronizar_visuais() -> void:
	var vivos: Dictionary = {}
	for proj in _ativos:
		var id := int(proj.get("id", 0))
		vivos[id] = true
		var n: Variant = _visuais.get(id, null)
		if n is Node3D and is_instance_valid(n):
			(n as Node3D).global_position = proj.get("pos", Vector3.ZERO)
	var mortos: Array = []
	for id in _visuais.keys():
		if not vivos.has(id):
			mortos.append(id)
	for id in mortos:
		var n2: Variant = _visuais[id]
		if n2 is Node and is_instance_valid(n2):
			(n2 as Node).queue_free()
		_visuais.erase(id)


func _colidir(proj: Dictionary, alvos: Array) -> Array[Dictionary]:
	var hits: Array[Dictionary] = []
	var pos: Vector3 = proj.get("pos", Vector3.ZERO)
	var raio := float(proj.get("raio", 0.55))
	var ja: Array = proj.get("atingidos", [])
	var lado := str((proj.get("payload", {}) as Dictionary).get("lado", ""))
	for raw in alvos:
		if not (raw is Dictionary):
			continue
		var alvo: Dictionary = raw
		var aid := str(alvo.get("id", ""))
		if lado == "jogador" and aid.begins_with("p"):
			continue
		if lado == "inimigo" and aid.begins_with("e"):
			continue
		if aid != "" and ja.has(aid):
			continue
		if bool(alvo.get("morto", false)):
			continue
		var ap: Vector3 = alvo.get("pos", Vector3.ZERO)
		var ar := float(alvo.get("raio", 0.45))
		var d := Vector2(pos.x, pos.z).distance_to(Vector2(ap.x, ap.z))
		if d <= raio + ar:
			hits.append(alvo)
			ja.append(aid)
			proj["atingidos"] = ja
			var pierce := int(proj.get("pierce", 0))
			if pierce <= 0:
				proj["ativo"] = false
				break
			proj["pierce"] = pierce - 1
	return hits


func _adquirir() -> Dictionary:
	if _pool.is_empty():
		return _novo_slot()
	return _pool.pop_back()


func _devolver(proj: Dictionary) -> void:
	proj["ativo"] = false
	proj["payload"] = {}
	proj["atingidos"] = []
	_pool.append(proj)


func _novo_slot() -> Dictionary:
	return {
		"id": 0,
		"ativo": false,
		"pos": Vector3.ZERO,
		"dir": Vector3.FORWARD,
		"velocidade": 0.0,
		"alcance": 0.0,
		"restante": 0.0,
		"pierce": 0,
		"raio": 0.55,
		"tipo": "",
		"modo": "projetil",
		"atingidos": [],
		"payload": {},
	}
