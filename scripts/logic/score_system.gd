## Pure score/chain logic, no node dependencies so it is unit-testable.
## Chain: each kill inside CHAIN_WINDOW extends the chain; the multiplier
## is 1 + chain * CHAIN_STEP, capped. Expiry or a player hit breaks it.
class_name ScoreSystem
extends RefCounted

signal score_changed(value: int)
signal chain_changed(chain: int, multiplier: float)
signal chain_broken()

const CHAIN_WINDOW := 2.5
const CHAIN_STEP := 0.1
const MAX_CHAIN := 90
const MAX_MULTIPLIER := 1.0 + MAX_CHAIN * CHAIN_STEP

var score := 0
var chain := 0
var chain_max := 0
var chain_timer := 0.0

var multiplier: float:
	get:
		return minf(1.0 + chain * CHAIN_STEP, MAX_MULTIPLIER)

## Registers a kill. The current chain sets the multiplier for this kill
## (first kill x1.0), then the chain grows. Returns points actually gained.
func add_kill(base_points: int) -> int:
	var gained := int(round(base_points * multiplier))
	chain = mini(chain + 1, MAX_CHAIN)
	chain_timer = CHAIN_WINDOW
	chain_max = maxi(chain_max, chain)
	score += gained
	score_changed.emit(score)
	chain_changed.emit(chain, multiplier)
	return gained

## Adds flat points (gems, bonuses) without touching the chain.
func add_bonus(base_points: int) -> int:
	var gained := int(round(base_points * multiplier))
	score += gained
	score_changed.emit(score)
	return gained

## Advances the chain timer. Call every physics tick with the delta.
func update(dt: float) -> void:
	if chain > 0:
		chain_timer -= dt
		if chain_timer <= 0.0:
			_break_chain()

## The player took a hit: the chain breaks, the score stays.
func on_player_hit() -> void:
	if chain > 0:
		_break_chain()

func _break_chain() -> void:
	chain = 0
	chain_timer = 0.0
	chain_changed.emit(chain, multiplier)
	chain_broken.emit()