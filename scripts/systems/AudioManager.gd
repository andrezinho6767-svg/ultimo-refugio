extends Node
# Audio (autoload) — sistema de áudio completo (Rodada 12):
# - Pool de 8 canais SFX procedurais com variação orgânica de pitch (±6%)
# - 28 cues distintos (combate, crítico, telégrafo de chefe, fúria final, elite arcano, escudo, cura, loot, marcos, UI)
# - Música procedural com progressão harmônica por cena (menu, lobby, combat, boss, emperor) e crossfade
# - Ducking dinâmico de música durante fanfarras (chefe, level up, vitória, marco, loot épico)
# - Seguro em ambiente headless (contabiliza eventos e ducking sem exigir hardware de áudio).

const SAMPLE_RATE := 22050.0
const SFX_POOL_SIZE := 8
const PITCH_VAR_CUES := ["hit", "crit", "skill", "dodge", "coin", "ui"]
const DUCK_CUES := {
	"boss": {"drop": -8.0, "hold": 0.9},
	"level_up": {"drop": -6.0, "hold": 0.7},
	"victory": {"drop": -9.0, "hold": 1.2},
	"defeat": {"drop": -8.0, "hold": 1.0},
	"milestone": {"drop": -7.0, "hold": 0.85},
	"loot_epic": {"drop": -5.5, "hold": 0.65},
	"boss_fury": {"drop": -9.0, "hold": 1.1},
}

const SFX_DEFS := {
	"hit": {"freq": 210.0, "freq2": 145.0, "dur": 0.06, "amp": 0.22},
	"crit": {"freq": 520.0, "freq2": 780.0, "dur": 0.11, "amp": 0.28},
	"skill": {"freq": 360.0, "freq2": 540.0, "dur": 0.12, "amp": 0.25},
	"potion": {"freq": 640.0, "freq2": 880.0, "dur": 0.14, "amp": 0.22},
	"dodge": {"freq": 290.0, "freq2": 180.0, "dur": 0.08, "amp": 0.20},
	"perfect_dodge": {"freq": 587.0, "freq2": 1175.0, "dur": 0.16, "amp": 0.26},
	"level_up": {"freq": 523.0, "freq2": 784.0, "dur": 0.24, "amp": 0.28},
	"coin": {"freq": 880.0, "freq2": 1175.0, "dur": 0.09, "amp": 0.20},
	"boss": {"freq": 130.0, "freq2": 92.0, "dur": 0.28, "amp": 0.30},
	"boss_telegraph": {"freq": 185.0, "freq2": 260.0, "dur": 0.20, "amp": 0.25},
	"elite_spawn": {"freq": 311.0, "freq2": 466.0, "dur": 0.18, "amp": 0.24},
	"loot_rare": {"freq": 659.0, "freq2": 988.0, "dur": 0.16, "amp": 0.23},
	"loot_epic": {"freq": 784.0, "freq2": 1318.0, "dur": 0.24, "amp": 0.27},
	"milestone": {"freq": 523.0, "freq2": 1046.0, "dur": 0.26, "amp": 0.26},
	"ui": {"freq": 480.0, "freq2": 540.0, "dur": 0.05, "amp": 0.15},
	"ui_buy": {"freq": 660.0, "freq2": 990.0, "dur": 0.11, "amp": 0.20},
	"ui_forge_ok": {"freq": 587.0, "freq2": 880.0, "dur": 0.18, "amp": 0.26},
	"ui_forge_fail": {"freq": 220.0, "freq2": 135.0, "dur": 0.16, "amp": 0.22},
	"ui_equip": {"freq": 410.0, "freq2": 620.0, "dur": 0.09, "amp": 0.19},
	"ui_claim": {"freq": 700.0, "freq2": 1046.0, "dur": 0.16, "amp": 0.23},
	"wave_clear": {"freq": 440.0, "freq2": 660.0, "dur": 0.20, "amp": 0.24},
	"victory": {"freq": 523.0, "freq2": 1046.0, "dur": 0.32, "amp": 0.28},
	"defeat": {"freq": 247.0, "freq2": 146.0, "dur": 0.30, "amp": 0.24},
	"class_switch": {"freq": 330.0, "freq2": 495.0, "dur": 0.11, "amp": 0.19},
	"elite_arcane": {"freq": 420.0, "freq2": 840.0, "dur": 0.20, "amp": 0.25},
	"boss_fury": {"freq": 110.0, "freq2": 165.0, "dur": 0.34, "amp": 0.30},
	"shield_block": {"freq": 392.0, "freq2": 523.0, "dur": 0.09, "amp": 0.19},
	"heal": {"freq": 523.0, "freq2": 784.0, "dur": 0.18, "amp": 0.22},
}

const MUSIC_CHORDS := {
	"menu": [196.0, 246.94, 293.66, 392.0],
	"lobby": [220.0, 261.63, 329.63, 440.0],
	"combat": [146.83, 174.61, 220.0, 293.66],
	"boss": [110.0, 130.81, 164.81, 220.0],
	"emperor": [98.0, 116.54, 146.83, 196.0],
}

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_active_a: bool = true
var _music_cache: Dictionary = {}
var _music_tween: Tween = null
var _duck_tween: Tween = null
var _enabled: bool = true
var played_count: int = 0
var music_switches: int = 0
var duck_count: int = 0
var current_music_track: String = ""
var _scene_check_accum: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ensure_buses()
	_enabled = DisplayServer.get_name() != "headless" and AudioServer.get_driver_name().to_lower() != "dummy"
	for _i in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_pool.append(p)
	_music_a = AudioStreamPlayer.new()
	_music_a.bus = "Music"
	_music_a.volume_db = -80.0
	add_child(_music_a)
	_music_b = AudioStreamPlayer.new()
	_music_b.bus = "Music"
	_music_b.volume_db = -80.0
	add_child(_music_b)


func ensure_buses() -> void:
	if AudioServer.get_bus_index("SFX") < 0:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")
	if AudioServer.get_bus_index("Music") < 0:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Music")
		AudioServer.set_bus_send(idx, "Master")


func _process(delta: float) -> void:
	_scene_check_accum += delta
	if _scene_check_accum < 0.35:
		return
	_scene_check_accum = 0.0
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var path := tree.current_scene.scene_file_path
	var desired := "menu"
	if path.contains("Combat"):
		var b_list := tree.get_nodes_in_group("bosses")
		if not b_list.is_empty():
			var has_emp := false
			for b in b_list:
				if is_instance_valid(b) and "boss_tier" in b and int(b.boss_tier) >= 4:
					has_emp = true
					break
			desired = "emperor" if has_emp else "boss"
		else:
			desired = "combat"
	elif path.contains("MainMenu"):
		desired = "menu"
	else:
		desired = "lobby"
	if desired != current_music_track:
		play_music(desired, 0.75)


func duck_music(drop_db: float = -6.0, hold_sec: float = 0.7) -> void:
	duck_count += 1
	if not _enabled or not is_inside_tree():
		return
	var active: AudioStreamPlayer = _music_a if _music_active_a else _music_b
	if active == null or not active.playing:
		return
	if _duck_tween != null and _duck_tween.is_valid():
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_property(active, "volume_db", -6.0 + drop_db, 0.08)
	_duck_tween.tween_interval(maxf(0.1, hold_sec))
	_duck_tween.tween_property(active, "volume_db", -6.0, 0.35)


func play_sfx(kind: String) -> void:
	played_count += 1
	if DUCK_CUES.has(kind):
		var dk: Dictionary = DUCK_CUES[kind]
		duck_music(float(dk["drop"]), float(dk["hold"]))
	if not _enabled or _sfx_pool.is_empty() or not is_inside_tree():
		return
	var d: Dictionary = SFX_DEFS.get(kind, SFX_DEFS["ui"])
	var player: AudioStreamPlayer = _sfx_pool[_sfx_idx % _sfx_pool.size()]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	var pitch_mult := randf_range(0.94, 1.06) if kind in PITCH_VAR_CUES else 1.0
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = maxf(0.1, float(d.dur) + 0.04)
	player.stream = gen
	player.play()
	var pb := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var frames := mini(int(SAMPLE_RATE * float(d.dur)), pb.get_frames_available())
	var f1 := float(d.freq) * pitch_mult
	var f2 := float(d.get("freq2", f1)) * pitch_mult
	var amp := float(d.amp)
	var phase := 0.0
	for i in frames:
		var frac := float(i) / maxf(1.0, float(frames))
		var freq := lerpf(f1, f2, frac)
		phase += TAU * freq / SAMPLE_RATE
		var env := (1.0 - frac) * minf(1.0, frac * 12.0)
		var s := sin(phase) * amp * env
		pb.push_frame(Vector2(s, s))


func _build_music_stream(track: String) -> AudioStreamWAV:
	if _music_cache.has(track):
		return _music_cache[track]
	var notes: Array = MUSIC_CHORDS.get(track, MUSIC_CHORDS["lobby"])
	var rate := 11025
	var secs := 8.0
	var total := int(float(rate) * secs)
	var data := PackedByteArray()
	data.resize(total * 2)
	var pulse_hz := 2.0 if track == "combat" else (3.5 if track == "emperor" else (3.0 if track == "boss" else 0.5))
	var alt_ratio := 0.8909 if track in ["boss", "emperor"] else 1.1225
	for i in total:
		var t := float(i) / float(rate)
		var bar2 := t >= 4.0
		var ratio := alt_ratio if bar2 else 1.0
		var pulse := 0.74 + 0.26 * sin(TAU * pulse_hz * t)
		var sample := 0.0
		for idx in notes.size():
			var f := float(notes[idx]) * ratio
			var w := 0.32 if idx == 0 else 0.17
			sample += sin(TAU * f * t) * w
		sample = clampf(sample * pulse * 0.16, -0.95, 0.95)
		var v := int(roundf(sample * 32767.0))
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total
	wav.data = data
	_music_cache[track] = wav
	return wav


func play_music(track: String, fade_sec: float = 0.75) -> void:
	if not MUSIC_CHORDS.has(track):
		track = "lobby"
	if track == current_music_track:
		return
	current_music_track = track
	music_switches += 1
	if not _enabled or not is_inside_tree():
		return
	var incoming: AudioStreamPlayer = _music_b if _music_active_a else _music_a
	var outgoing: AudioStreamPlayer = _music_a if _music_active_a else _music_b
	_music_active_a = not _music_active_a
	incoming.stream = _build_music_stream(track)
	incoming.volume_db = -42.0
	incoming.play()
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.set_parallel(true)
	_music_tween.tween_property(incoming, "volume_db", -6.0, maxf(0.05, fade_sec))
	if outgoing.playing:
		_music_tween.tween_property(outgoing, "volume_db", -48.0, maxf(0.05, fade_sec))
		_music_tween.chain().tween_callback(outgoing.stop)
