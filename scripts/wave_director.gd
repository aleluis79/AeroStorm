## Consumes the seeded wave timeline: spawns formations, the boss, handles
## kill score and the stage-clear flow. Enemies and bullets live in the
## "Entities" sibling container so clearing a stage is one queue_free.
class_name WaveDirector
extends Node

const EnemyScene := preload("res://scenes/enemy.tscn")
const BossScene := preload("res://scenes/boss.tscn")

const W := 288.0

var events: Array[Dictionary] = []
var _gen: WaveGenerator
var _pending: Array[Dictionary] = []   # delayed per-slot spawns
var _boss: Boss = null
var _stage := 1
var _clearing := false
## GameState.run_time is the whole-run clock; timeline() times are relative
## to the stage. Without this offset every stage-2 event (t <= run_time)
## dispatches in one frame: the flood the playtest reported.
var _stage_start_t := 0.0

@onready var entities: Node2D = get_parent().get_node("Entities") as Node2D

func _ready() -> void:
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.boss_defeated.connect(_on_boss_defeated)

func start_stage(stage_number: int) -> void:
	_stage = stage_number
	GameState.stage = stage_number
	GameState.stage_changed.emit(stage_number)
	_clearing = false
	_pending.clear()
	_stage_start_t = GameState.run_time
	_gen = WaveGenerator.new(GameState.run_seed + stage_number * 101)
	events = _gen.timeline(stage_number)

func _physics_process(delta: float) -> void:
	if GameState.state != GameState.State.PLAYING:
		return
	if not events.is_empty():
		var t := GameState.run_time - _stage_start_t
		while not events.is_empty() and float(events[0]["t"]) <= t:
			_dispatch(events.pop_front())
	for i in range(_pending.size() - 1, -1, -1):
		if GameState.run_time >= float(_pending[i]["at"]):
			_spawn_enemy(_pending[i])
			_pending.remove_at(i)

func _dispatch(e: Dictionary) -> void:
	if String(e.get("kind", "")) == "boss":
		_boss = BossScene.instantiate()
		_boss.setup(_stage)
		entities.add_child(_boss)
		return
	_spawn_formation(String(e["enemy"]), int(e["count"]), String(e["formation"]))

func _spawn_formation(type_value: String, count: int, formation: String) -> void:
	var stagger := 0.0
	if formation == "sine_stream" or formation == "column":
		stagger = 0.16
	for i in count:
		var pos := _slot_pos(formation, i, count)
		var drift := Vector2(randf_range(-14.0, 14.0), 0.0)
		if formation == "sine_stream":
			drift = Vector2.ZERO
		var data := {"at": GameState.run_time + stagger * float(i), "type": type_value, "pos": pos, "drift": drift}
		if stagger <= 0.0:
			_spawn_enemy(data)
		else:
			_pending.append(data)

func _spawn_enemy(data: Dictionary) -> void:
	var en: Enemy = EnemyScene.instantiate()
	en.setup(String(data["type"]), _stage, data["pos"] as Vector2, data["drift"] as Vector2)
	entities.add_child(en)

## Formation slot positions relative to the top edge (y ~ -24).
func _slot_pos(formation: String, i: int, count: int) -> Vector2:
	var mid := (float(count) - 1.0) * 0.5
	match formation:
		"vee":
			return Vector2(144.0 + (float(i) - mid) * 30.0, -24.0 - absf(float(i) - mid) * 16.0)
		"column":
			return Vector2(144.0, -24.0 - float(i) * 34.0)
		"sine_stream":
			return Vector2(144.0 + sin(float(i) * 0.9) * 74.0, -24.0 - float(i) * 26.0)
		"pincer":
			var half := maxi(count >> 1, 1)
			if i < half:
				return Vector2(26.0 + float(i) * 26.0, -24.0 - float(i) * 10.0)
			return Vector2(262.0 - float(i - half) * 26.0, -24.0 - float(i - half) * 10.0)
		"burst":
			var a := TAU * float(i) / float(count) - PI * 0.5
			return Vector2(144.0 + cos(a) * 92.0, -30.0 - sin(a) * 26.0)
		_:  # line
			var t := float(i) / float(maxi(count - 1, 1))
			return Vector2(lerpf(28.0, 260.0, t), -24.0 - float(i % 2) * 8.0)

func _on_enemy_killed(points: int, world_position: Vector2, _enemy_type: String) -> void:
	if GameState.state != GameState.State.PLAYING:
		return
	GameState.score_system.add_kill(points)
	FxManager.spawn("hit_spark", world_position, {"scale": Vector2(0.55, 0.55), "z_index": 12})

func _on_boss_defeated() -> void:
	if _clearing:
		return
	_clearing = true
	_boss = null
	await get_tree().create_timer(2.4, true, false, true).timeout
	if GameState.state != GameState.State.PLAYING:
		return
	# Bonus rewards clearing the stage fast, so measure against the stage
	# clock, not the whole run (after 90 s of run time the run clock
	# always yields zero).
	var time_bonus := maxi(0, 90 - int(GameState.run_time - _stage_start_t)) * 10
	if time_bonus > 0:
		GameState.score_system.add_bonus(time_bonus)
	EventBus.stage_cleared.emit(_stage)
	_clear_stage_entities()
	_stage += 1
	EventBus.stage_started.emit(_stage)
	start_stage(_stage)

func _clear_stage_entities() -> void:
	# The player lives in this container too (so its bullets freeze with the
	# world on pause and get cleared with it), but it must survive the stage
	# transition: only enemies, bullets and pickups are cleared.
	for child in entities.get_children():
		if not child.is_in_group("player"):
			child.queue_free()