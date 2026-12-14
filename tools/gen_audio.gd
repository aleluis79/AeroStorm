## Headless audio generator: synthesizes every SFX and the music loops as
## 16-bit mono WAVs into res://assets/audio/. Pure math, no dependencies.
## Run: godot --headless --path . --script res://tools/gen_audio.gd
extends SceneTree

const RATE := 22050

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/audio/sfx/")
	DirAccess.make_dir_recursive_absolute("res://assets/audio/music/")
	_sfx("shoot", _shoot())
	_sfx("hit", _hit())
	_sfx("explode", _explode(0.4, 0.5))
	_sfx("missile", _missile())
	_sfx("bomb", _bomb())
	_sfx("player_die", _explode(0.7, 0.7))
	_sfx("powerup", _arp([660.0, 880.0, 1320.0], 0.07, 0.4))
	_sfx("pickup", _arp([1200.0, 1800.0], 0.06, 0.35))
	_sfx("boss_die", _explode(1.0, 0.8))
	_sfx("phase", _alarm())
	_wav("res://assets/audio/music/stage1.wav", _music_stage1())
	_wav("res://assets/audio/music/title.wav", _music_title())
	print("audio: done")
	quit(0)

func _sfx(name: String, samples: PackedFloat32Array) -> void:
	_wav("res://assets/audio/sfx/" + name + ".wav", samples)

func _wav(path: String, samples: PackedFloat32Array) -> void:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	wav.data = data
	wav.save_to_wav(path)

## --- primitives -----------------------------------------------------------

func _tone(out: PackedFloat32Array, f0: float, f1: float, t0: float, dur: float, amp: float, wave: int, decay: float) -> void:
	var start := int(t0 * RATE)
	var n := int(dur * RATE)
	var phase := 0.0
	for i in n:
		var idx := start + i
		if idx >= out.size():
			break
		var tt := float(i) / float(n)
		var f := lerpf(f0, f1, tt)
		phase += f / RATE
		var s := 0.0
		match wave:
			0:  # square
				s = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
			1:  # sine
				s = sin(phase * TAU)
			2:  # triangle
				s = 4.0 * absf(fmod(phase, 1.0) - 0.5) - 1.0
		var env := exp(-decay * float(i) / RATE)
		out[idx] += s * amp * env

func _noise(out: PackedFloat32Array, t0: float, dur: float, amp: float, lp: float, decay: float, rng: RandomNumberGenerator) -> void:
	var start := int(t0 * RATE)
	var n := int(dur * RATE)
	var v := 0.0
	for i in n:
		var idx := start + i
		if idx >= out.size():
			break
		v = v * (1.0 - lp) + rng.randf_range(-1.0, 1.0) * lp
		var env := exp(-decay * float(i) / RATE)
		out[idx] += v * amp * env

func _mk(sec: float) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(int(sec * RATE))
	a.fill(0.0)
	return a

## --- sfx ------------------------------------------------------------------

func _shoot() -> PackedFloat32Array:
	var out := _mk(0.12)
	_tone(out, 880.0, 300.0, 0.0, 0.1, 0.35, 0, 18.0)
	_noise(out, 0.0, 0.03, 0.12, 0.6, 60.0, _rng(1))
	return out

func _hit() -> PackedFloat32Array:
	var out := _mk(0.1)
	_noise(out, 0.0, 0.07, 0.4, 0.5, 40.0, _rng(2))
	_tone(out, 500.0, 180.0, 0.0, 0.05, 0.2, 1, 30.0)
	return out

func _explode(dur: float, amp: float) -> PackedFloat32Array:
	var out := _mk(dur + 0.2)
	_noise(out, 0.0, dur, amp, 0.12, 5.0 / dur, _rng(3))
	_tone(out, 110.0, 35.0, 0.0, dur * 0.8, amp * 0.8, 1, 4.0)
	return out

func _missile() -> PackedFloat32Array:
	var out := _mk(0.3)
	_noise(out, 0.0, 0.25, 0.2, 0.3, 8.0, _rng(4))
	_tone(out, 180.0, 640.0, 0.0, 0.25, 0.12, 2, 6.0)
	return out

func _bomb() -> PackedFloat32Array:
	var out := _mk(0.9)
	_tone(out, 240.0, 28.0, 0.0, 0.7, 0.7, 1, 3.0)
	_noise(out, 0.0, 0.6, 0.5, 0.1, 4.0, _rng(5))
	_tone(out, 1400.0, 200.0, 0.0, 0.12, 0.3, 0, 20.0)
	return out

func _arp(freqs: Array, step: float, amp: float) -> PackedFloat32Array:
	var out := _mk(step * freqs.size() + 0.15)
	for i in freqs.size():
		_tone(out, float(freqs[i]), float(freqs[i]), float(i) * step, step * 0.9, amp, 0, 6.0)
	return out

func _alarm() -> PackedFloat32Array:
	var out := _mk(0.5)
	for i in 3:
		var f := 620.0 if i % 2 == 0 else 830.0
		_tone(out, f, f, float(i) * 0.14, 0.12, 0.3, 0, 4.0)
	return out

func _rng(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed * 7919 + 13
	return r

## --- music ----------------------------------------------------------------

const _BASS := [45, 45, 48, 45, 41, 41, 43, 43]
const _LEAD := [69, 72, 76, 72, 67, 71, 74, 71, 65, 69, 72, 69, 67, 71, 74, 77]

func _midi(m: int) -> float:
	return 440.0 * pow(2.0, (float(m) - 69.0) / 12.0)

func _music_stage1() -> PackedFloat32Array:
	var step := 60.0 / 132.0 / 2.0
	var steps := 32
	var out := _mk(step * steps + 0.3)
	var rng := _rng(9)
	for s in steps:
		var t0 := float(s) * step
		_bass_note(out, _BASS[s % 8] - (12 if s >= 24 else 0), t0, step * 0.9)
		if s % 2 == 0:
			_lead_note(out, _LEAD[(s / 2) % 16], t0, step * 1.6)
		if s % 4 == 2:
			_noise(out, t0, 0.05, 0.1, 0.9, 50.0, rng)
		if s % 8 == 0:
			_tone(out, 150.0, 40.0, t0, 0.12, 0.5, 1, 12.0)  # kick
	return out

func _bass_note(out: PackedFloat32Array, m: int, t0: float, dur: float) -> void:
	_tone(out, _midi(m), _midi(m), t0, dur, 0.22, 0, 2.0)
	_tone(out, _midi(m - 12), _midi(m - 12), t0, dur, 0.12, 1, 2.0)

func _lead_note(out: PackedFloat32Array, m: int, t0: float, dur: float) -> void:
	_tone(out, _midi(m), _midi(m), t0, dur, 0.14, 2, 3.0)
	_tone(out, _midi(m), _midi(m), t0 + 0.02, dur, 0.05, 2, 3.0)

func _music_title() -> PackedFloat32Array:
	var step := 60.0 / 96.0 / 2.0
	var steps := 32
	var out := _mk(step * steps + 0.5)
	var chord := [57, 60, 64, 60]
	for s in steps:
		var t0 := float(s) * step
		if s % 8 == 0:
			var root: int = chord[(s / 8) % 4]
			_tone(out, _midi(root - 24), _midi(root - 24), t0, step * 7.5, 0.16, 1, 0.6)
		_tone(out, _midi(chord[(s / 8) % 4] + 12 + (12 if s % 4 >= 2 else 0)), _midi(chord[(s / 8) % 4] + 12), t0, step * 0.9, 0.07, 2, 2.5)
	return out