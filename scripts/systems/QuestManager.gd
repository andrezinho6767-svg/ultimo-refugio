extends Node

var active: Array = []
var completed: Array = []

func start_quest(id: String, nome: String) -> void:
	if id in completed or id in active:
		return
	active.append({"id": id, "nome": nome, "progress": 0})

func progress(id: String, amount: int = 1) -> void:
	for q in active:
		if q.id == id:
			q.progress += amount
			if q.progress >= 5:
				complete(id)

func complete(id: String) -> void:
	active = active.filter(func(q): return q.id != id)
	completed.append(id)
	if has_node("/root/SaveManager"):
		var s = get_node("/root/SaveManager")
		s.save_data.ouro += 100
		s.store()
