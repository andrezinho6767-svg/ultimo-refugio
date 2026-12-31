class_name VisualUISound
extends RefCounted

# ============================================================================
# Último Refúgio 3D — Ganchos Sonoros Procedurais de UI (v20)
# Gera AudioStreamWAV leves em memória (clique, janela, forja, espírito, prêmio).
# Seguro em headless/sem dispositivo de áudio (0 erros).
# ============================================================================

static var _cache: Dictionary = {}
static var _volume_db: float = -10.0
static var _muted: bool = false


static func set_volume_linear(v: float) -> void:
	var c := clampf(v, 0.0, 1.0)
	_muted = c <= 0.01
	_volume_db = linear_to_db(maxf(c, 0.02)) - 6.0


static func play(host: Node, kind: String = "click") -> void:
	if _muted or host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var st := _get_stream(kind)
	if st == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = st
	p.volume_db = _volume_db
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


static func _get_stream(kind: String) -> AudioStreamWAV:
	if _cache.has(kind):
		return _cache[kind] as AudioStreamWAV
	var freq := 520.0
	var freq2 := 780.0
	var dur := 0.065
	match kind:
		"open":
			freq = 440.0; freq2 = 660.0; dur = 0.095
		"close":
			freq = 480.0; freq2 = 320.0; dur = 0.080
		"forge":
			freq = 330.0; freq2 = 990.0; dur = 0.160
		"spirit":
			freq = 587.0; freq2 = 880.0; dur = 0.180
		"reward":
			freq = 523.0; freq2 = 1046.0; dur = 0.190
	var sr := 22050
	var n := int(sr * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t := float(i) / float(sr)
		var env := pow(1.0 - (float(i) / float(n)), 2.2)
		var f := lerpf(freq, freq2, float(i) / float(n))
		var s := (sin(TAU * f * t) * 0.65 + sin(TAU * f * 2.0 * t) * 0.25) * env * 0.35
		var v := int(clampf(s, -1.0, 1.0) * 32767.0)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = data
	_cache[kind] = wav
	return wav
