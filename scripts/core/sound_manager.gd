extends Node

# Procedural retro-atmospheric audio synthesizer (no external files required).
# Generates cached 16-bit PCM AudioStreamWAV clips for SFX, ambient & gentle music.

const MIX_RATE: int = 22050

var _sfx_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _ambient_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _music_timer: float = 0.0
var _music_note_idx: int = 0
var _current_mood: String = "explore"
var _current_weather: int = GameConstants.Weather.CLEAR

const EXPLORE_SCALE: Array[float] = [220.0, 261.63, 293.66, 329.63, 392.0, 440.0, 329.63, 293.66]
const NIGHT_SCALE: Array[float] = [196.0, 220.0, 261.63, 246.94, 174.61, 196.0, 220.0, 164.81]
const COMBAT_SCALE: Array[float] = [146.83, 174.61, 220.0, 207.65, 164.81, 146.83, 130.81, 146.83]

func _ready() -> void:
	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)
	_ambient_player = AudioStreamPlayer.new()
	add_child(_ambient_player)
	_music_player = AudioStreamPlayer.new()
	add_child(_music_player)
	_build_sfx_cache()
	update_volumes()

func _process(delta: float) -> void:
	if GameState.settings.get("muted", false):
		return
	var mus_vol: float = float(GameState.settings.get("vol_music", 0.45))
	if mus_vol <= 0.01:
		return
	_music_timer -= delta
	if _music_timer <= 0.0:
		_play_music_note(mus_vol)
		if _current_mood == "combat":
			_music_timer = 0.55
		elif _current_mood == "night":
			_music_timer = 2.6
		else:
			_music_timer = 2.1

func set_mood(mood: String) -> void:
	_current_mood = mood

func set_weather(w: int) -> void:
	if _current_weather == w:
		return
	_current_weather = w
	_update_ambient()

func update_volumes() -> void:
	var muted: bool = bool(GameState.settings.get("muted", false))
	var amb_vol: float = 0.0 if muted else float(GameState.settings.get("vol_ambient", 0.4))
	if _ambient_player:
		_ambient_player.volume_db = _lin_to_db(amb_vol * 0.45)
		if amb_vol <= 0.01:
			_ambient_player.stop()
		else:
			_update_ambient()

func _update_ambient() -> void:
	if GameState.settings.get("muted", false):
		_ambient_player.stop()
		return
	var key := "amb_wind"
	if _current_weather == GameConstants.Weather.RAIN or _current_weather == GameConstants.Weather.STORM:
		key = "amb_rain"
	elif _current_weather == GameConstants.Weather.SNOW:
		key = "amb_wind"
	else:
		key = "amb_forest"
	if _sfx_cache.has(key):
		var stream: AudioStreamWAV = _sfx_cache[key]
		if _ambient_player.stream != stream or not _ambient_player.playing:
			_ambient_player.stream = stream
			_ambient_player.play()

func play_sfx(sfx_name: String, pitch_jitter: float = 0.06, is_ui: bool = false) -> void:
	if GameState.settings.get("muted", false):
		return
	var setting_key := "vol_ui" if is_ui else "vol_sfx"
	var vol: float = float(GameState.settings.get(setting_key, 0.7))
	if vol <= 0.01:
		return
	if not _sfx_cache.has(sfx_name):
		return
	for p in _sfx_players:
		if not p.playing:
			p.stream = _sfx_cache[sfx_name]
			p.volume_db = _lin_to_db(vol * 0.65)
			p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
			p.play()
			return

func play_ui_click() -> void:
	play_sfx("ui_click", 0.04, true)

func play_ui_open() -> void:
	play_sfx("ui_open", 0.02, true)

func play_ui_error() -> void:
	play_sfx("ui_error", 0.02, true)

func _play_music_note(mus_vol: float) -> void:
	var scale_arr: Array[float] = EXPLORE_SCALE
	var dur: float = 1.4
	if _current_mood == "combat":
		scale_arr = COMBAT_SCALE
		dur = 0.35
	elif _current_mood == "night":
		scale_arr = NIGHT_SCALE
		dur = 1.8
	var freq: float = scale_arr[_music_note_idx % scale_arr.size()]
	_music_note_idx += 1
	if _music_note_idx % 4 == 0 and _current_mood != "combat":
		freq *= 0.5
	_music_player.stream = _gen_tone(freq, dur, "soft_tri", 0.22)
	_music_player.volume_db = _lin_to_db(mus_vol * 0.42)
	_music_player.play()

func _lin_to_db(v: float) -> float:
	if v <= 0.001:
		return -80.0
	return linear_to_db(v)

func _build_sfx_cache() -> void:
	_sfx_cache["step"] = _gen_noise(0.06, 0.25, 0.3)
	_sfx_cache["chop"] = _gen_impact(120.0, 60.0, 0.14, 0.55)
	_sfx_cache["mine"] = _gen_impact(420.0, 140.0, 0.16, 0.5)
	_sfx_cache["pickup"] = _gen_sweep(520.0, 880.0, 0.11, 0.35)
	_sfx_cache["hit"] = _gen_impact(180.0, 50.0, 0.12, 0.65)
	_sfx_cache["hurt"] = _gen_sweep(240.0, 90.0, 0.18, 0.55)
	_sfx_cache["attack"] = _gen_noise(0.09, 0.4, 0.55)
	_sfx_cache["bow"] = _gen_sweep(380.0, 190.0, 0.12, 0.4)
	_sfx_cache["magic"] = _gen_sweep(440.0, 980.0, 0.22, 0.35)
	_sfx_cache["dodge"] = _gen_noise(0.14, 0.32, 0.25)
	_sfx_cache["build"] = _gen_impact(200.0, 100.0, 0.18, 0.5)
	_sfx_cache["craft"] = _gen_chord([392.0, 523.25, 659.25], 0.25, 0.32)
	_sfx_cache["level_up"] = _gen_arpeggio([392.0, 493.88, 587.33, 783.99], 0.48, 0.36)
	_sfx_cache["quest_done"] = _gen_arpeggio([329.63, 440.0, 554.37, 659.25], 0.42, 0.34)
	_sfx_cache["eat"] = _gen_noise(0.14, 0.28, 0.35)
	_sfx_cache["drink"] = _gen_sweep(320.0, 620.0, 0.16, 0.3)
	_sfx_cache["splash"] = _gen_noise(0.28, 0.38, 0.4)
	_sfx_cache["thunder"] = _gen_noise(0.95, 0.65, 0.18)
	_sfx_cache["death"] = _gen_sweep(260.0, 58.0, 0.65, 0.5)
	_sfx_cache["ui_click"] = _gen_tone(640.0, 0.045, "square", 0.16)
	_sfx_cache["ui_open"] = _gen_sweep(380.0, 540.0, 0.08, 0.18)
	_sfx_cache["ui_error"] = _gen_sweep(210.0, 140.0, 0.12, 0.22)
	_sfx_cache["amb_rain"] = _gen_loop_noise(2.0, 0.16, 0.35)
	_sfx_cache["amb_wind"] = _gen_loop_noise(2.5, 0.11, 0.12)
	_sfx_cache["amb_forest"] = _gen_loop_noise(2.5, 0.06, 0.08)

func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32767, 32767)
		bytes.encode_s16(i * 2, v)
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav

func _gen_tone(freq: float, dur: float, wave: String, amp: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var p: float = float(i) / float(maxi(count, 1))
		var env: float = sin(p * PI) if wave == "soft_tri" else (1.0 - p)
		if wave == "soft_tri":
			env = minf(1.0, p * 12.0) * pow(1.0 - p, 1.4)
		var phase: float = t * freq * TAU
		var s: float = 0.0
		if wave == "square":
			s = 0.7 if sin(phase) >= 0.0 else -0.7
		elif wave == "soft_tri":
			s = (2.0 / PI) * asin(sin(phase)) * 0.75 + sin(phase * 2.0) * 0.12
		else:
			s = sin(phase)
		buf[i] = s * env * amp
	return _make_wav(buf)

func _gen_sweep(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var phase: float = 0.0
	for i in range(count):
		var p: float = float(i) / float(maxi(count, 1))
		var freq: float = lerpf(f0, f1, p)
		phase += (freq * TAU) / float(MIX_RATE)
		var env: float = pow(1.0 - p, 1.2)
		buf[i] = sin(phase) * env * amp
	return _make_wav(buf)

func _gen_impact(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var phase: float = 0.0
	for i in range(count):
		var p: float = float(i) / float(maxi(count, 1))
		var freq: float = lerpf(f0, f1, pow(p, 0.5))
		phase += (freq * TAU) / float(MIX_RATE)
		var env: float = pow(1.0 - p, 1.8)
		var n: float = (randf() * 2.0 - 1.0) * 0.35 * pow(1.0 - p, 3.0)
		buf[i] = (sin(phase) * 0.75 + n) * env * amp
	return _make_wav(buf)

func _gen_noise(dur: float, amp: float, brightness: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var last: float = 0.0
	for i in range(count):
		var p: float = float(i) / float(maxi(count, 1))
		var env: float = sin(p * PI)
		var raw: float = randf() * 2.0 - 1.0
		last = lerpf(last, raw, brightness)
		buf[i] = last * env * amp
	return _make_wav(buf)

func _gen_loop_noise(dur: float, amp: float, brightness: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var last: float = 0.0
	for i in range(count):
		var raw: float = randf() * 2.0 - 1.0
		last = lerpf(last, raw, brightness)
		buf[i] = last * amp
	# Smooth crossfade loop seam
	var fade: int = mini(512, count / 8)
	for i in range(fade):
		var t: float = float(i) / float(fade)
		buf[i] = lerpf(buf[count - fade + i], buf[i], t)
	return _make_wav(buf, true)

func _gen_chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t: float = float(i) / float(MIX_RATE)
		var p: float = float(i) / float(maxi(count, 1))
		var env: float = pow(1.0 - p, 1.3)
		var s: float = 0.0
		for f in freqs:
			s += sin(t * float(f) * TAU)
		buf[i] = (s / float(maxi(freqs.size(), 1))) * env * amp
	return _make_wav(buf)

func _gen_arpeggio(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var count: int = int(MIX_RATE * dur)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var seg: int = maxi(1, count / maxi(freqs.size(), 1))
	for i in range(count):
		var idx: int = clampi(i / seg, 0, freqs.size() - 1)
		var local_p: float = float(i % seg) / float(seg)
		var t: float = float(i) / float(MIX_RATE)
		var env: float = minf(1.0, local_p * 10.0) * pow(1.0 - local_p, 0.9)
		buf[i] = sin(t * float(freqs[idx]) * TAU) * env * amp
	return _make_wav(buf)
