## Static enemy stat table with stage scaling. Pure data, unit-testable.
class_name EnemyStats
extends RefCounted

const MAX_HP_SCALE := 3.0
const MAX_SPEED_SCALE := 1.6
const HP_PER_STAGE := 0.25
const SPEED_PER_STAGE := 0.08

const _BASE := {
	"drone": {"hp": 1.0, "speed": 95.0, "points": 100, "drop_chance": 0.10, "fire_cooldown": 2.4, "radius": 7.0},
	"weaver": {"hp": 2.0, "speed": 72.0, "points": 200, "drop_chance": 0.14, "fire_cooldown": 1.9, "radius": 8.0},
	"kamikaze": {"hp": 1.0, "speed": 150.0, "points": 150, "drop_chance": 0.08, "fire_cooldown": 99.0, "radius": 6.0},
	"gunship": {"hp": 6.0, "speed": 48.0, "points": 300, "drop_chance": 0.32, "fire_cooldown": 1.5, "radius": 11.0},
	"bomber": {"hp": 4.0, "speed": 56.0, "points": 250, "drop_chance": 0.24, "fire_cooldown": 2.1, "radius": 10.0},
}

static func types() -> Array[String]:
	var keys: Array[String] = []
	for key: String in _BASE:
		keys.append(key)
	return keys

## Scaled stats for a type at a stage. Returns {} for unknown types.
static func stats(type: String, stage: int = 1) -> Dictionary:
	var base: Dictionary = _BASE.get(type, {})
	if base.is_empty():
		push_error("EnemyStats: unknown enemy type '%s'" % type)
		return {}
	var s := base.duplicate(true)
	var hp_scale := minf(1.0 + HP_PER_STAGE * (stage - 1), MAX_HP_SCALE)
	var speed_scale := minf(1.0 + SPEED_PER_STAGE * (stage - 1), MAX_SPEED_SCALE)
	s["hp"] = base["hp"] * hp_scale
	s["speed"] = base["speed"] * speed_scale
	s["stage"] = stage
	return s