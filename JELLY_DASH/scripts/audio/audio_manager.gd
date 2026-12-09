extends Node
## Sound, music and haptics (autoload "AudioManager").
## Phase 1 sounds are synthesised at startup (no third-party audio, tiny build).
## Phase 2 can swap any entry for a recorded file without touching gameplay:
## gameplay only ever calls AudioManager.play("<name>").

const MIX_RATE := 22050
const VOICES := 8

var _sfx := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _music_wanted := "jelly_land"
var _music_cache := {}
var _sfx_bus := 0
var _music_bus := 0
## Landing sound for the current world (soft snow crunch in the Christmas world).
var land_sound := "land"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sfx_bus = _ensure_bus("SFX", -2.0)
	_music_bus = _ensure_bus("Music", -9.0)
	_build_sfx()
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	apply_settings()
	play_world_music("jelly_land")


## Each world has its own loop (tempo, key, mode, lead sound from worlds.json).
## The loops are synthesised by this script ahead of time (tools/render_music.gd)
## into res://assets/audio/music/<world>.wav, so switching worlds only loads a
## file: no worker thread and no CPU spike on the phone. A world without a
## rendered file falls back to synthesising its loop here, on the main thread.
const MUSIC_DIR := "res://assets/audio/music/"


func play_world_music(world_id: String) -> void:
	_music_wanted = world_id
	var stream: AudioStream = _music_cache.get(world_id)
	if stream == null:
		stream = _load_music(world_id)
		_music_cache[world_id] = stream
	CrashTrail.mark("music " + world_id)
	if _music.stream != stream:
		_music.stream = stream
		_music.play()


func _load_music(world_id: String) -> AudioStream:
	var path := MUSIC_DIR + world_id + ".wav"
	if ResourceLoader.exists(path):
		return load(path)
	push_warning("AudioManager: no pre-rendered music for %s, synthesising it now" % world_id)
	return render_music(WorldData.get_world(world_id).get("music", {}))


func _ensure_bus(bus_name: String, volume_db: float) -> int:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_volume_db(idx, volume_db)
	return idx


func apply_settings() -> void:
	AudioServer.set_bus_mute(_sfx_bus, not SaveManager.get_setting("sound"))
	AudioServer.set_bus_mute(_music_bus, not SaveManager.get_setting("music"))


func set_enabled(setting: String, enabled: bool) -> void:
	SaveManager.set_setting(setting, enabled)
	apply_settings()


func play(sfx_name: String, pitch_jitter: float = 0.0, volume_db: float = 0.0) -> void:
	if not _sfx.has(sfx_name):
		push_warning("AudioManager: unknown sfx %s" % sfx_name)
		return
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	if CrashTrail.enabled:
		CrashTrail.mark("sfx " + sfx_name)
	p.stream = _sfx[sfx_name]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.volume_db = volume_db
	p.play()


func vibrate(ms: int) -> void:
	if SaveManager.get_setting("vibration"):
		CrashTrail.mark("vibrate %d" % ms)
		Input.vibrate_handheld(ms)


func has_sfx(sfx_name: String) -> bool:
	return _sfx.has(sfx_name)


# ------------------------------------------------------------------ synthesis

func _build_sfx() -> void:
	# notes: [freq_start, freq_end, duration, volume, wave]
	_sfx["jump"] = _render([[330.0, 720.0, 0.16, 0.5, "sine"], [660.0, 1300.0, 0.12, 0.15, "sine"]])
	_sfx["land"] = _render([[170.0, 90.0, 0.09, 0.55, "sine"]])
	_sfx["coin"] = _seq([[1318.5, 0.06], [1975.5, 0.16]], 0.32, "square_soft")
	_sfx["hit"] = _render([[420.0, 90.0, 0.32, 0.55, "square_soft"], [0.0, 0.0, 0.18, 0.35, "noise"]])
	_sfx["click"] = _render([[900.0, 600.0, 0.05, 0.4, "sine"]])
	_sfx["game_over"] = _seq([[523.3, 0.16], [440.0, 0.16], [349.2, 0.34]], 0.38, "triangle")
	_sfx["new_best"] = _seq([[523.3, 0.1], [659.3, 0.1], [784.0, 0.1], [1046.5, 0.3]], 0.35, "triangle")
	_sfx["whoosh"] = _render([[0.0, 0.0, 0.22, 0.18, "noise_soft"]])
	_sfx["countdown"] = _seq([[880.0, 0.12]], 0.3, "triangle")
	_sfx["go"] = _seq([[1174.7, 0.22]], 0.35, "triangle")
	_sfx["combo"] = _seq([[784.0, 0.06], [987.8, 0.06], [1318.5, 0.14]], 0.3, "square_soft")
	_sfx["milestone"] = _seq([[659.3, 0.08], [880.0, 0.08], [1318.5, 0.08], [1760.0, 0.22]], 0.3, "triangle")
	_sfx["unlock"] = _seq([[523.3, 0.07], [784.0, 0.07], [1046.5, 0.07], [1568.0, 0.28]], 0.32, "triangle")
	_sfx["purchase"] = _seq([[1318.5, 0.05], [1975.5, 0.05], [2637.0, 0.18]], 0.26, "square_soft")
	_sfx["reward"] = _seq([[784.0, 0.09], [1046.5, 0.09], [1318.5, 0.09], [1568.0, 0.09], [2093.0, 0.3]], 0.3, "triangle")
	_sfx["error"] = _render([[220.0, 180.0, 0.18, 0.35, "square_soft"]])
	# Seasonal sounds (all synthesised here: original, no third-party audio).
	_sfx["snowflake"] = _seq([[2093.0, 0.05], [2637.0, 0.05], [3136.0, 0.14]], 0.2, "bell")
	_sfx["star_chime"] = _seq([[1568.0, 0.06], [2093.0, 0.06], [2637.0, 0.2]], 0.22, "bell")
	_sfx["gift_pop"] = _render([[300.0, 900.0, 0.08, 0.4, "sine"], [0.0, 0.0, 0.06, 0.22, "noise"], [1760.0, 1760.0, 0.25, 0.12, "bell"]])
	_sfx["bell"] = _seq([[1318.5, 0.12], [1760.0, 0.4]], 0.26, "bell")
	_sfx["jingle"] = _seq([[2349.3, 0.07], [2637.0, 0.07], [3136.0, 0.07], [2637.0, 0.22]], 0.16, "bell")
	_sfx["snow_step"] = _render([[0.0, 0.0, 0.09, 0.3, "noise_soft"], [220.0, 140.0, 0.06, 0.18, "sine"]])
	_sfx["envelope"] = _render([[0.0, 0.0, 0.12, 0.2, "noise_soft"], [1174.7, 1174.7, 0.3, 0.18, "bell"], [1760.0, 1760.0, 0.36, 0.1, "bell"]])
	_sfx["coin_tet"] = _seq([[1318.5, 0.05], [1760.0, 0.05], [2637.0, 0.16]], 0.24, "bell")
	_sfx["petal"] = _render([[1760.0, 1975.5, 0.2, 0.2, "pluck"], [0.0, 0.0, 0.12, 0.06, "noise_soft"]])
	_sfx["firework"] = _render([[1400.0, 600.0, 0.25, 0.1, "sine"], [0.0, 0.0, 0.45, 0.22, "noise_soft"]])
	_sfx["swallow"] = _render([[3000.0, 3800.0, 0.06, 0.12, "sine"], [3400.0, 4300.0, 0.08, 0.1, "sine"]])
	_sfx["drum"] = _render([[110.0, 55.0, 0.2, 0.5, "sine"], [0.0, 0.0, 0.05, 0.12, "noise"]])


func _osc(wave: String, phase: float) -> float:
	match wave:
		"sine":
			return sin(TAU * phase)
		"triangle":
			return 1.0 - 4.0 * absf(fposmod(phase, 1.0) - 0.5)
		"square_soft":
			return tanh(sin(TAU * phase) * 3.0) * 0.7
		"noise":
			return randf_range(-1.0, 1.0)
		"noise_soft":
			return randf_range(-1.0, 1.0) * 0.6
		"bell":
			# Inharmonic partials: a small glassy bell.
			return (sin(TAU * phase) + 0.5 * sin(TAU * phase * 2.76) + 0.25 * sin(TAU * phase * 5.4)) * 0.55
		"pluck":
			# Bright plucked string (zither-like), decays with the note envelope.
			return (sin(TAU * phase) + 0.45 * sin(TAU * phase * 2.0) + 0.2 * sin(TAU * phase * 3.0) + 0.08 * sin(TAU * phase * 4.0)) * 0.58
	return 0.0


## Layered sweeps mixed together.
func _render(layers: Array) -> AudioStreamWAV:
	var dur := 0.0
	for l in layers:
		dur = maxf(dur, l[2])
	var n := int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for l in layers:
		var phase := 0.0
		var ln := int(float(l[2]) * MIX_RATE)
		for i in ln:
			var u := float(i) / ln
			var f: float = lerpf(l[0], l[1], u)
			phase += f / MIX_RATE
			var env := minf(1.0, i / (0.004 * MIX_RATE)) * pow(1.0 - u, 2.0)
			buf[i] += _osc(l[4], phase) * env * float(l[3])
	return _to_wav(buf)


## A short melodic sequence of [freq, duration] notes.
func _seq(notes: Array, volume: float, wave: String) -> AudioStreamWAV:
	var buf := PackedFloat32Array()
	for nt in notes:
		var ln := int(float(nt[1]) * MIX_RATE)
		var phase := 0.0
		for i in ln:
			var u := float(i) / ln
			phase += float(nt[0]) / MIX_RATE
			var env := minf(1.0, i / (0.005 * MIX_RATE)) * pow(1.0 - u, 1.5)
			buf.append(_osc(wave, phase) * env * volume)
	return _to_wav(buf)


func _to_wav(buf: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = MIX_RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = buf.size()
	return w


const MODES := {
	"major": [0, 2, 4, 5, 7, 9, 11],
	"minor": [0, 2, 3, 5, 7, 8, 10],
	"dorian": [0, 2, 3, 5, 7, 9, 10],
	# Five-note scale, the backbone of Vietnamese folk melodies.
	"pentatonic": [0, 2, 4, 7, 9],
}
## Chord roots (scale degrees) per mode: major I–vi–IV–V, minor i–VI–III–VII, dorian i–IV–i–VII.
const PROGRESSIONS := {"major": [0, 5, 3, 4], "minor": [0, 5, 2, 6], "dorian": [0, 3, 0, 6], "pentatonic": [0, 3, 4, 1]}


## Frequency of scale degree `deg` (may exceed 7 → next octaves).
static func _degree_hz(root: float, steps: Array, deg: int) -> float:
	var n := steps.size()
	var octave := int(floor(deg / float(n)))
	var semis: int = steps[posmod(deg, n)] + 12 * octave
	return root * pow(2.0, semis / 12.0)


## 8-bar loop: soft bass, plucked chords and a melody walking the scale.
## `params` is the world's "music" entry in worlds.json.
func render_music(params: Dictionary) -> AudioStreamWAV:
	var bpm := float(params.get("tempo", 112.0))
	var root := float(params.get("root", 261.6))
	var mode := String(params.get("mode", "major"))
	var lead := String(params.get("lead", "triangle"))
	var steps: Array = MODES.get(mode, MODES.major)
	var prog: Array = PROGRESSIONS.get(mode, PROGRESSIONS.major)
	var beat := 60.0 / bpm
	var bars := 8
	var total := int(bars * 4 * beat * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(total)
	var melody := [0, 2, 4, 2, 7, 4, 2, 0, 9, 7, 4, 2, 4, 7, 9, 11]
	if steps.size() == 5:
		melody = [0, 1, 2, 1, 3, 2, 1, 0, 4, 3, 2, 3, 5, 4, 3, 2]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(root * 10.0) + int(bpm)
	for bar in bars:
		var deg: int = prog[bar % 4]
		var bar_start := int(bar * 4 * beat * MIX_RATE)
		var bass_hz := _degree_hz(root, steps, deg) * 0.25
		for b in 4:
			var s := bar_start + int(b * beat * MIX_RATE)
			_add_note(buf, s, bass_hz * (2.0 if b % 2 == 1 else 1.0), beat * 0.9, 0.22, "triangle")
			for k in 3:
				_add_note(buf, s + int(beat * 0.5 * MIX_RATE), _degree_hz(root, steps, deg + k * 2), beat * 0.45, 0.06, "sine")
		for e in 8:
			if rng.randf() < 0.72:
				var m: int = melody[(bar * 8 + e) % melody.size()]
				_add_note(buf, bar_start + int(e * beat * 0.5 * MIX_RATE), _degree_hz(root * 2.0, steps, m), beat * 0.42, 0.06 if lead == "square_soft" else 0.07, lead)
	# Seasonal colour: soft sleigh-bell shaker (Christmas) or a light festival
	# drum with woodblock ticks (Tết). Original patterns, not existing songs.
	match String(params.get("style", "")):
		"christmas":
			for e in bars * 8:
				var st := int(e * beat * 0.5 * MIX_RATE)
				_add_noise(buf, st, 0.06, 0.045 if e % 2 == 1 else 0.025)
				if e % 8 == 0:
					_add_note(buf, st, root * 4.0, beat * 0.9, 0.03, "bell")
		"tet":
			for b in bars * 4:
				var st := int(b * beat * MIX_RATE)
				if b % 2 == 0:
					_add_sweep(buf, st, 0.22, 110.0, 55.0, 0.16)
				_add_note(buf, st + int(beat * 0.5 * MIX_RATE), 1760.0, 0.05, 0.03, "sine")
	return _to_wav(buf, true)


func _add_noise(buf: PackedFloat32Array, start: int, dur: float, vol: float) -> void:
	var n := int(dur * MIX_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = start
	for i in n:
		var idx := start + i
		if idx >= buf.size():
			return
		var u := float(i) / n
		buf[idx] += rng.randf_range(-1.0, 1.0) * vol * pow(1.0 - u, 3.0)


func _add_sweep(buf: PackedFloat32Array, start: int, dur: float, f0: float, f1: float, vol: float) -> void:
	var n := int(dur * MIX_RATE)
	var phase := 0.0
	for i in n:
		var idx := start + i
		if idx >= buf.size():
			return
		var u := float(i) / n
		phase += lerpf(f0, f1, u) / MIX_RATE
		buf[idx] += sin(TAU * phase) * vol * pow(1.0 - u, 2.0)


func _add_note(buf: PackedFloat32Array, start: int, freq: float, dur: float, vol: float, wave: String) -> void:
	var n := int(dur * MIX_RATE)
	var phase := 0.0
	for i in n:
		var idx := start + i
		if idx >= buf.size():
			return
		var u := float(i) / n
		phase += freq / MIX_RATE
		var env := minf(1.0, i / (0.01 * MIX_RATE)) * pow(1.0 - u, 1.8)
		buf[idx] += _osc(wave, phase) * env * vol
