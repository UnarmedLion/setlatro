class_name SfxEngine
extends Node

# Procedural retro Balatro-inspired sound synthesizer!
# Zero external audio assets needed; creates crisp 16-bit PCM AudioStreamWAVs on startup.

const SAMPLE_RATE = 22050
var enabled: bool = true
var haptics_enabled: bool = true

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _player_idx: int = 0

func _ready() -> void:
	for _i in range(8):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	_build_sounds()

func _build_sounds() -> void:
	_streams["click"] = _gen_tone(520.0, 680.0, 0.055, "tri", 0.35)
	_streams["card"] = _gen_card_snap()
	_streams["chip"] = _gen_tone(640.0, 880.0, 0.11, "sine", 0.45)
	_streams["mult"] = _gen_tone(310.0, 490.0, 0.14, "saw", 0.40)
	_streams["xmult"] = _gen_chord([440.0, 660.0, 880.0], 0.22, "saw", 0.38)
	_streams["coin"] = _gen_two_step(988.0, 1318.5, 0.06, 0.14, 0.42)
	_streams["win"] = _gen_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.075, 0.45)
	_streams["set_hit"] = _gen_arpeggio([587.33, 739.99, 880.0, 1174.66], 0.065, 0.46)
	_streams["shatter"] = _gen_tone(420.0, 95.0, 0.28, "saw", 0.45)
	_streams["discard"] = _gen_two_step(340.0, 240.0, 0.05, 0.08, 0.32)
	_streams["nope"] = _gen_two_step(290.0, 210.0, 0.08, 0.16, 0.42)
	_streams["special"] = _gen_arpeggio([440.0, 554.37, 659.25, 880.0], 0.06, 0.40)
	_streams["pack"] = _gen_arpeggio([392.0, 493.88, 587.33, 783.99], 0.07, 0.42)

func play(sound_name: String, pitch: float = 1.0, vibrate_ms: int = 0) -> void:
	if haptics_enabled and vibrate_ms > 0:
		Input.vibrate_handheld(vibrate_ms)
	if not enabled or not _streams.has(sound_name):
		return
	var p := _players[_player_idx]
	_player_idx = (_player_idx + 1) % _players.size()
	p.stream = _streams[sound_name]
	p.pitch_scale = clampf(pitch, 0.5, 2.2)
	p.play()

func _make_wav(samples: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = samples
	return wav

func _write_i16(buf: PackedByteArray, idx: int, v: float) -> void:
	var s := int(clampf(v, -1.0, 1.0) * 32767.0)
	buf[idx * 2] = s & 0xFF
	buf[idx * 2 + 1] = (s >> 8) & 0xFF

func _osc(phase: float, wave: String) -> float:
	var f := fposmod(phase, 1.0)
	match wave:
		"sine": return sin(f * TAU)
		"tri": return 1.0 - 4.0 * absf(f - 0.5)
		"saw": return 2.0 * f - 1.0
		"sq": return 1.0 if f < 0.5 else -1.0
	return sin(f * TAU)

func _gen_tone(f0: float, f1: float, dur: float, wave: String, gain: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var ph := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var freq := lerpf(f0, f1, t)
		ph += freq / float(SAMPLE_RATE)
		var env := minf(1.0, t * 25.0) * pow(1.0 - t, 1.6)
		_write_i16(buf, i, _osc(ph, wave) * env * gain)
	return _make_wav(buf)

func _gen_card_snap() -> AudioStreamWAV:
	var dur := 0.075
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2121
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(n)
		var white := rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, white, 0.35)
		var click := sin(t * 28.0) * exp(-t * 14.0) * 0.4
		var env := pow(1.0 - t, 2.2)
		_write_i16(buf, i, (lp * 0.55 + click) * env * 0.55)
	return _make_wav(buf)

func _gen_two_step(f1: float, f2: float, d1: float, d2: float, gain: float) -> AudioStreamWAV:
	var n1 := int(SAMPLE_RATE * d1)
	var n2 := int(SAMPLE_RATE * d2)
	var buf := PackedByteArray()
	buf.resize((n1 + n2) * 2)
	var ph := 0.0
	for i in range(n1 + n2):
		var freq := f1 if i < n1 else f2
		var t := float(i) / float(n1 + n2)
		ph += freq / float(SAMPLE_RATE)
		var env := minf(1.0, t * 30.0) * pow(1.0 - t, 1.3)
		_write_i16(buf, i, _osc(ph, "tri") * env * gain)
	return _make_wav(buf)

func _gen_chord(freqs: Array, dur: float, wave: String, gain: float) -> AudioStreamWAV:
	var n := int(SAMPLE_RATE * dur)
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var phases: Array[float] = []
	for _f in freqs:
		phases.append(0.0)
	for i in range(n):
		var t := float(i) / float(n)
		var s := 0.0
		for k in range(freqs.size()):
			phases[k] += float(freqs[k]) / float(SAMPLE_RATE)
			s += _osc(phases[k], wave)
		s /= float(freqs.size())
		var env := minf(1.0, t * 22.0) * pow(1.0 - t, 1.4)
		_write_i16(buf, i, s * env * gain)
	return _make_wav(buf)

func _gen_arpeggio(notes: Array, step_dur: float, gain: float) -> AudioStreamWAV:
	var step_n := int(SAMPLE_RATE * step_dur)
	var tail_n := int(SAMPLE_RATE * 0.12)
	var total := step_n * notes.size() + tail_n
	var buf := PackedByteArray()
	buf.resize(total * 2)
	var ph := 0.0
	for i in range(total):
		var idx := mini(notes.size() - 1, i / step_n)
		var local_t := float(i - idx * step_n) / float(step_n + tail_n)
		ph += float(notes[idx]) / float(SAMPLE_RATE)
		var env := clampf(1.0 - local_t * 0.85, 0.0, 1.0)
		if i > total - tail_n:
			env *= float(total - i) / float(tail_n)
		_write_i16(buf, i, (_osc(ph, "tri") * 0.7 + _osc(ph * 2.0, "sine") * 0.3) * env * gain)
	return _make_wav(buf)
