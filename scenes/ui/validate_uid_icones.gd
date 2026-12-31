extends SceneTree
## Falha se algum .import de ícone repetir uid, ou se a pasta canônica sumir.

const Icons := preload("res://ui/icons/IconCatalog.gd")

var passed := 0
var failed := 0


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("PASS: " + msg)
	else:
		failed += 1
		print("FAIL: " + msg)


func _initialize() -> void:
	call_deferred("_run")


func _wait(n: int) -> void:
	for _i in n:
		await process_frame


func _run() -> void:
	var dups := _uids_duplicados()
	check(dups.is_empty(), "Nenhum uid duplicado nos .import (%d)" % dups.size())
	for linha in dups:
		print("UID_DUP ", linha)
	check(Icons.CANONICAL_ROOT == "res://assets/icons", "Pasta canônica é assets/icons")
	var canon := "res://assets/icons/i/arma-warrior-n1.webp"
	var copia := "res://ui/icons/i/arma-warrior-n1.webp"
	check(FileAccess.file_exists(canon), "Ícone canônico da arma existe")
	check(FileAccess.file_exists(copia), "Cópia ui/icons da arma permanece")
	var uid_canon := Icons.uid_of(canon)
	var uid_copia := Icons.uid_of(copia)
	check(uid_canon.begins_with("uid://"), "Uid canônico da arma existe")
	check(uid_copia.begins_with("uid://"), "Uid da cópia da arma existe")
	check(uid_canon != uid_copia, "Cópia da arma tem uid diferente do canônico")
	check(Icons.path_for_item(_arma(), "warrior").begins_with("res://assets/icons/"), "Catálogo resolve pela pasta canônica")

	change_scene_to_file("res://scenes/MainMenu.tscn")
	await _wait(16)
	var boot := root.get_node_or_null("VisualThemeBoot")
	check(boot != null, "MainMenu sobe VisualThemeBoot na raiz")
	check(root.get_node_or_null("VisualThemeBoot/TransmogBridge") != null, "MainMenu encontra TransmogBridge")

	change_scene_to_file("res://scenes/lobby/Lobby.tscn")
	await _wait(20)
	check(root.get_node_or_null("VisualThemeBoot") != null, "Lobby mantém VisualThemeBoot")
	check(root.get_node_or_null("VisualThemeBoot/TransmogBridge") != null, "Lobby encontra TransmogBridge")

	print("RESULT: %d pass, %d fail" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _arma() -> ItemData:
	var item := ItemData.new()
	item.nome = "Espada"
	item.slot = "arma"
	item.categoria = ItemData.CATEGORIA_EQUIPAMENTO
	item.raridade = "comum"
	return item


func _uids_duplicados() -> PackedStringArray:
	var mapa: Dictionary = {}
	_coletar("res://", mapa)
	var out: PackedStringArray = []
	for uid in mapa.keys():
		var arquivos: Array = mapa[uid]
		if arquivos.size() > 1:
			out.append("%s => %s" % [uid, ", ".join(arquivos)])
	return out


func _coletar(dir_path: String, mapa: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var nome := dir.get_next()
	while nome != "":
		if nome.begins_with("."):
			nome = dir.get_next()
			continue
		var filho := dir_path.path_join(nome)
		if dir.current_is_dir():
			if nome != ".godot":
				_coletar(filho, mapa)
		elif nome.ends_with(".import"):
			var uid := _uid_do_import(filho)
			if uid != "":
				if not mapa.has(uid):
					mapa[uid] = []
				(mapa[uid] as Array).append(filho)
		nome = dir.get_next()
	dir.list_dir_end()


func _uid_do_import(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	for linha in FileAccess.get_file_as_string(path).split("\n"):
		if linha.begins_with("uid="):
			return linha.get_slice("\"", 1)
	return ""
