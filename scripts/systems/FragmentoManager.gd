extends Node
class_name FragmentoManager
# Fragmentos de item (Menor, Médio, Maior) e Grau

signal grau_aumentado(item: Dictionary, grau: int)

const TIPOS := ["menor", "medio", "maior"]
const VALOR := {"menor": 1, "medio": 3, "maior": 10}

func adicionar_fragmento(item: Dictionary, tipo: String, qtd: int) -> void:
	if not TIPOS.has(tipo):
		return
	var chave := "frag_" + tipo
	item[chave] = int(item.get(chave, 0)) + qtd

func calcular_grau(item: Dictionary) -> int:
	var total := 0
	for t in TIPOS:
		total += int(item.get("frag_" + t, 0)) * int(VALOR.get(t, 1))
	return mini(total / 10, 5)
