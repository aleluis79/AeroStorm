## Runtime game state: score/chain, lives, bombs, power, stage, run seed.
## The score math lives in ScoreSystem (pure, tested); this node owns the
## run lifecycle and broadcasts changes through signals.
extends Node

enum State { TITLE, PLAYING, PAUSED, GAME_OVER }

const START_LIVES := 3
const START_BOMBS := 2

var state: State = State.TITLE
var run_time := 0.0
var score_system := ScoreSystem.new()
var lives := START_LIVES
var bombs := START_BOMBS
var power := 1
var stage := 1
var run_seed := 0

signal state_changed(state: State)
signal lives_changed(lives: int)
signal bombs_changed(bombs: int)
signal power_changed(power: int)
signal stage_changed(stage: int)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _physics_process(delta: float) -> void:
	if state == State.PLAYING and not get_tree().paused:
		run_time += delta

func start_run(seed_value: int) -> void:
	run_time = 0.0
	run_seed = seed_value
	score_system = ScoreSystem.new()
	lives = START_LIVES
	bombs = START_BOMBS
	power = 1
	stage = 1
	state = State.PLAYING
	state_changed.emit(state)
	lives_changed.emit(lives)
	bombs_changed.emit(bombs)
	power_changed.emit(power)
	stage_changed.emit(stage)

func set_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	state_changed.emit(state)

func add_power(amount := 1) -> void:
	power = WeaponTable.clamp_power(power + amount)
	power_changed.emit(power)

func add_bomb(amount := 1) -> void:
	bombs = mini(bombs + amount, 5)
	bombs_changed.emit(bombs)

func use_bomb() -> bool:
	if bombs <= 0:
		return false
	bombs -= 1
	bombs_changed.emit(bombs)
	return true

func lose_life() -> bool:
	lives = maxi(lives - 1, 0)
	lives_changed.emit(lives)
	return lives > 0  # false -> game over