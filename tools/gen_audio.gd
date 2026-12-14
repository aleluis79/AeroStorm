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
## Composed in sections instead of one short loop: the previous stage theme
## was a 7.6 s loop (8-note bass + 16-note lead) and felt repetitive after a
## minute. Now stage1 is 32 bars (~58 s): eight 4-bar sections over three
## chord sets, each with its own lead motif, bass style, drums and (from the
## second pass) an arpeggio layer and brighter motif treatment. The loop
## point is ~8x further away and the inside of it keeps changing.

## Triads per bar slot, Am-family so it sits under the chiptune SFX.
const _CHORD_SETS: Array = [
	[[45, 48, 52], [41, 45, 48], [48, 52, 55], [43, 47, 50]],  # Am F C G
	[[43, 47, 50], [45, 48, 52], [41, 45, 48], [40, 44, 47]],  # G Am F E
	[[41, 45, 48], [43, 47, 50], [45, 48, 52], [45, 48, 52]],  # F G Am Am
]
## Which chord set each of the eight sections uses.
const _SECTION_SETS: Array = [0, 1, 0, 2, 0, 1, 2, 1]
## Lead contours as [triad-index, octave] pairs, 4 quarter notes per bar.
## Motifs are built FROM each bar's chord (not fixed note arrays over
## changing chords: the first cut had 26/32 bars clashing, tritones and
## minor-ninths included - playtest called it "weird"). Contour variety
## comes from picking the pattern per bar; the bright pass lifts everything
## an octave instead of adding parallel-fifth counter-lines.
const _LEAD_PATTERNS: Array = [
	[[0, 0], [1, 0], [2, 0], [1, 0]],
	[[2, 0], [1, 0], [0, 0], [1, 0]],
	[[0, 1], [2, 0], [1, 1], [2, 0]],
	[[1, 0], [2, 0], [0, 1], [2, 0]],
]
## Bass patterns as [step-in-bar, semitone] pairs, three styles.
const _BASS_PATTERNS: Array = [
	[[0, 0], [2, 0], [4, 12], [6, 0]],
	[[0, 0], [3, 0], [4, 12], [6, 7]],
	[[0, 0], [1, 0], [2, 12], [3, 0], [4, 0], [5, 0], [6, 12], [7, 0]],
]

func _midi(m: int) -> float:
	return 440.0 * pow(2.0, (float(m) - 69.0) / 12.0)

func _music_stage1() -> PackedFloat32Array:
	var step := 60.0 / 132.0 / 2.0
	var bars := 32
	var out := _mk(step * bars * 8 + 0.15)
	var rng := _rng(9)
	for bar in bars:
		var sec := bar / 4
		var s0 := bar * 8
		var tri: Array = _CHORD_SETS[_SECTION_SETS[sec]][bar % 4]
		_bass_bar(out, tri, s0, step, sec % 3)
		_lead_bar(out, tri, bar % 4, s0, step, sec >= 4)
		_drums_bar(out, s0, step, rng, bar)
		if sec >= 4:
			_arp_bar(out, tri, s0, step)
	# Drum fill closing every section.
	for sec in 8:
		var fs := sec * 32 + 28
		for i in 4:
			_noise(out, (fs + i) * step, 0.06, 0.12, 0.8, 40.0, rng)
	return out

func _bass_bar(out: PackedFloat32Array, tri: Array, s0: int, step: float, style: int) -> void:
	var root: int = tri[0]
	var pattern: Array = _BASS_PATTERNS[style]
	for pair in pattern:
		var off: int = pair[0]
		var semi: int = pair[1]
		_bass_note(out, root + semi, (s0 + off) * step, step * 0.9)

func _lead_bar(out: PackedFloat32Array, tri: Array, bar_in_sec: int, s0: int, step: float, bright: bool) -> void:
	var pat: Array = _LEAD_PATTERNS[bar_in_sec % 4]
	var lift := 12 if bright else 0
	for q in 4:
		var m: int = tri[pat[q][0]] + 12 * pat[q][1] + lift
		_lead_note(out, m, (s0 + q * 2) * step, step * 1.7)

func _drums_bar(out: PackedFloat32Array, s0: int, step: float, rng: RandomNumberGenerator, bar: int) -> void:
	_tone(out, 150.0, 40.0, s0 * step, 0.12, 0.5, 1, 12.0)  # kick
	_tone(out, 150.0, 40.0, (s0 + 6) * step, 0.1, 0.34, 1, 14.0)
	_noise(out, (s0 + 4) * step, 0.08, 0.14, 0.7, 40.0, rng)  # snare
	for i in 4:
		_noise(out, (s0 + i * 2) * step, 0.03, 0.06, 0.95, 80.0, rng)  # hats
	if bar % 8 == 7:
		for i in 4:
			_noise(out, (s0 + 4 + i) * step, 0.03, 0.09, 0.9, 70.0, rng)

func _arp_bar(out: PackedFloat32Array, tri: Array, s0: int, step: float) -> void:
	for i in 8:
		var m: int = tri[i % 3] + 12 + (12 if i >= 4 else 0)
		_tone(out, _midi(m), _midi(m), (s0 + i) * step, step * 0.8, 0.05, 2, 4.0)

func _bass_note(out: PackedFloat32Array, m: int, t0: float, dur: float) -> void:
	_tone(out, _midi(m), _midi(m), t0, dur, 0.18, 0, 2.0)
	_tone(out, _midi(m - 12), _midi(m - 12), t0, dur, 0.1, 1, 2.0)

func _lead_note(out: PackedFloat32Array, m: int, t0: float, dur: float) -> void:
	# Tighter decay than before: the old smearing legato muddied the melody.
	_tone(out, _midi(m), _midi(m), t0, dur, 0.14, 2, 6.0)
	_tone(out, _midi(m), _midi(m), t0 + 0.02, dur, 0.05, 2, 6.0)

## Title theme: 96 steps (~30 s) in three passes that add layers instead of
## restarting: arpeggio only, then bells, then an octave shimmer.
func _music_title() -> PackedFloat32Array:
	var step := 60.0 / 96.0 / 2.0
	var steps := 96
	# Tail kept short: a long decay-free tail left a silent hole at the loop
	# point (one audible gap per repeat).
	var out := _mk(step * steps + 0.15)
	var prog: Array = [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]]
	var bells := [81, 79, 76, 72, 74, 76]
	for s in steps:
		var t0 := float(s) * step
		var tri: Array = prog[(s / 16) % 4]
		if s % 16 == 0:
			var root: int = tri[0]
			# The final pad rings past the file end (truncated at a low
			# amplitude) so the loop point has no silent dip.
			var pad_dur := step * 24.0 if s >= 80 else step * 15.0
			_tone(out, _midi(root - 24), _midi(root - 24), t0, pad_dur, 0.3, 1, 0.6)
		var m: int = tri[s % 3] + 12 + (12 if (s / 16) % 2 == 1 else 0)
		_tone(out, _midi(m), _midi(m), t0, step * 0.9, 0.12, 2, 2.5)
		if s >= 32 and s % 8 == 0:
			_tone(out, _midi(bells[(s / 8) % 6]), _midi(bells[(s / 8) % 6]), t0, step * 3.0, 0.1, 1, 1.2)
		if s >= 64:
			_tone(out, _midi(m + 12), _midi(m + 12), t0 + step * 0.5, step * 0.6, 0.05, 2, 3.0)
	return out