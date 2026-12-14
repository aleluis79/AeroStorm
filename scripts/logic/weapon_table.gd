## Static weapon progression data: shot patterns per power level,
## fire rate and homing missiles. Pure data, unit-testable.
class_name WeaponTable
extends RefCounted

const MAX_POWER := 4
const BASE_FIRE_INTERVAL := 0.14
const FIRE_STEP := 0.01
const BULLET_SPEED := 430.0
const MISSILE_SPEED := 260.0

static func clamp_power(power: int) -> int:
	return clampi(power, 1, MAX_POWER)

static func fire_interval(level: int) -> float:
	return BASE_FIRE_INTERVAL - FIRE_STEP * (clamp_power(level) - 1)

## Array of shots: {offset: Vector2, angle: float, speed: float, damage: float}
## Angle 0 means straight up; positive rotates clockwise (screen space).
static func shots_for_level(level: int) -> Array[Dictionary]:
	var shots: Array[Dictionary] = []
	match clamp_power(level):
		1:
			shots.append(_shot(Vector2.ZERO, 0.0, 1.0))
		2:
			shots.append(_shot(Vector2(-3.0, 0.0), 0.0, 1.0))
			shots.append(_shot(Vector2(3.0, 0.0), 0.0, 1.0))
		3:
			shots.append(_shot(Vector2.ZERO, 0.0, 1.0))
			shots.append(_shot(Vector2(-4.0, 0.0), -0.14, 0.9))
			shots.append(_shot(Vector2(4.0, 0.0), 0.14, 0.9))
		4:
			shots.append(_shot(Vector2.ZERO, 0.0, 1.0))
			shots.append(_shot(Vector2(-3.0, 0.0), -0.12, 0.85))
			shots.append(_shot(Vector2(3.0, 0.0), 0.12, 0.85))
			shots.append(_shot(Vector2(-6.0, 2.0), -0.26, 0.7))
			shots.append(_shot(Vector2(6.0, 2.0), 0.26, 0.7))
	return shots

## Homing missiles fired per volley (0 below power 3).
static func missile_count(level: int) -> int:
	match clamp_power(level):
		3:
			return 1
		4:
			return 2
		_:
			return 0

static func missile_interval(level: int) -> float:
	return 0.9 if clamp_power(level) >= 4 else 1.1

static func _shot(offset: Vector2, angle: float, damage: float) -> Dictionary:
	return {
		"offset": offset,
		"angle": angle,
		"speed": BULLET_SPEED,
		"damage": damage,
	}