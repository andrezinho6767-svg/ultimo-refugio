class_name NumberFormat
extends RefCounted
# Formatação consistente de números em toda a UI e feedback de combate.
# Regras:
#  - HP, mana, dano, ouro, XP e atributos inteiros: nunca exibem ".0".
#  - Porcentagens: sempre inteiras ("15%").
#  - Recargas (cooldown): <10s com 1 casa decimal apenas quando não termina em ".0"
#    (ex.: 4.4s, 6s, 0.9s); >=10s sempre inteiro (ex.: 12s).
#  - Multiplicadores (combo): sem zeros finais desnecessários (ex.: x1, x1.1, x1.25, x2).


static func fmt_int(v: float) -> String:
	return str(int(roundf(v)))


static func fmt_hp(cur: float, max_v: float) -> String:
	return "%d/%d" % [int(roundf(cur)), int(roundf(max_v))]


static func fmt_pct(ratio: float) -> String:
	return "%d%%" % int(roundf(ratio * 100.0))


static func fmt_cooldown(seconds: float) -> String:
	if seconds <= 0.0:
		return ""
	if seconds >= 10.0:
		return "%ds" % int(ceilf(seconds))
	var snapped := snappedf(seconds, 0.1)
	var tenths := int(roundf(snapped * 10.0))
	if tenths <= 0:
		return "0.1s"
	if tenths % 10 == 0:
		return "%ds" % int(tenths / 10)
	return "%.1fs" % (float(tenths) / 10.0)


static func fmt_mult(mult: float) -> String:
	var hundredths := int(roundf(mult * 100.0))
	if hundredths % 100 == 0:
		return "x%d" % int(hundredths / 100)
	if hundredths % 10 == 0:
		return "x%.1f" % (float(hundredths) / 100.0)
	return "x%.2f" % (float(hundredths) / 100.0)


static func fmt_decimal(v: float, max_decimals: int = 1) -> String:
	var scale := pow(10.0, max_decimals)
	var rounded := roundf(v * scale) / scale
	if is_equal_approx(rounded, roundf(rounded)):
		return str(int(roundf(rounded)))
	return ("%." + str(max_decimals) + "f") % rounded


static func has_trailing_dot_zero(text: String) -> bool:
	var rx := RegEx.new()
	rx.compile("\\d+\\.0+(?![\\d])")
	return rx.search(text) != null
