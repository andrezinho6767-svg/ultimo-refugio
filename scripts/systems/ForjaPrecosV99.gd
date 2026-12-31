extends RefCounted
class_name ForjaPrecosV99
# Preços de compra das Pedras +1..+5 (mapa v99, seção 3.1).
# ForgeManager.gd não é alterado nesta rodada; a loja e os testes leem daqui
# ou de data/materials.json (PD_PRECO).

const DATA_PATH := "res://data/materials.json"
const PD_PRECO: Array[int] = [500, 2000, 6000, 18000, 50000]


static func precos() -> Array[int]:
	var parsed := _read()
	var raw: Variant = parsed.get("PD_PRECO", PD_PRECO)
	var out: Array[int] = []
	if raw is Array and (raw as Array).size() == 5:
		for v in raw:
			out.append(int(v))
		return out
	return PD_PRECO.duplicate()


static func preco_pedra(nivel: int) -> int:
	if nivel < 1 or nivel > 5:
		return 0
	return precos()[nivel - 1]


static func _read() -> Dictionary:
	if not FileAccess.file_exists(DATA_PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	return parsed if parsed is Dictionary else {}
