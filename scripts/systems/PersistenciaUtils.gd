extends RefCounted
# Normalização comum dos blocos persistentes de Loteria, Ranking e Sets.

static func numero(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v))

static func inteiro(v: Variant, padrao: int = 0) -> int:
	if not numero(v):
		return padrao
	return int(clampf(float(v), 0.0, 1000000000000.0))

static func json_seguro(v: Variant) -> Variant:
	match typeof(v):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
			return v
		TYPE_STRING_NAME:
			return str(v)
		TYPE_FLOAT:
			return v if is_finite(v) else null
		TYPE_ARRAY:
			var out: Array = []
			for item in v:
				out.append(json_seguro(item))
			return out
		TYPE_DICTIONARY:
			var out: Dictionary = {}
			for k in v:
				if k is String or k is StringName or k is int or k is float:
					out[str(k)] = json_seguro(v[k])
			return out
		_:
			return null
