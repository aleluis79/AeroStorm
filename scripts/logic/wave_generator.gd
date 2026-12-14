## Seeded wave timeline generation. Same (seed, stage) always produces the
## same timeline; difficulty grows with the stage. Pure logic, unit-testable.
class_name WaveGenerator
extends RefCounted

const FORMATIONS := ["line", "vee", "column", "sine_stream", "pincer", "burst"]
const STAGE_BASE_DURATION := 62.0
const STAGE_DURATION_STEP := 4.0
const FIRST_SPAWN_DELAY := 1.4
const BOSS_LEEWAY := 6.0

var _rng := RandomNumberGenerator.new()

func _init(seed_value: int = 0) -> void:
	_rng.seed = seed_value

static func stage_duration(stage: int) -> float:
	return STAGE_BASE_DURATION + STAGE_DURATION_STEP * (stage - 1)

## Timeline of events sorted by time:
##   spawn: {t, kind:"spawn", enemy, count, formation}
##   boss:  {t, kind:"boss"}
func timeline(stage: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var end := stage_duration(stage)
	var difficulty := 1.0 + 0.35 * (stage - 1)
	var t := FIRST_SPAWN_DELAY
	while true:
		var gap := _rng.randf_range(1.7, 3.4) / sqrt(difficulty)
		t += gap
		if t >= end - BOSS_LEEWAY:
			break
		var count := maxi(1, int(round(_rng.randf_range(2.0, 5.0) * difficulty)))
		events.append({
			"t": t,
			"kind": "spawn",
			"enemy": _pick_type(stage),
			"count": count,
			"formation": FORMATIONS[_rng.randi_range(0, FORMATIONS.size() - 1)],
		})
	events.append({"t": end, "kind": "boss"})
	return events

## Early stages are drones and weavers; heavies unlock as stages climb.
func _pick_type(stage: int) -> String:
	var roll := _rng.randf()
	if stage <= 1:
		return "drone" if roll < 0.72 else "weaver"
	if stage == 2:
		if roll < 0.42:
			return "drone"
		elif roll < 0.72:
			return "weaver"
		elif roll < 0.87:
			return "kamikaze"
		else:
			return "gunship"
	if roll < 0.30:
		return "drone"
	elif roll < 0.52:
		return "weaver"
	elif roll < 0.70:
		return "kamikaze"
	elif roll < 0.87:
		return "gunship"
	else:
		return "bomber"