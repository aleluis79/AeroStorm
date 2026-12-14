## Stage boss: enters from the top, hovers, cycles attack patterns, shifts
## phase at 66% and 33% HP, then dies in a chain of explosions and drops.
class_name Boss
extends Area2D

const BULLET_SCENE := preload("res://scenes/bullet.tscn")
const POWERUP_SCENE := preload("res://scenes/powerup.tscn")

signal hp_changed(hp: float, max_hp: float)

enum State { ENTER, FIGHT, DYING }

var max_hp := 240.0
var hp := 240.0
var phase := 1
var state: State = State.ENTER

var _t := 0.0
var _attack_timer := 1.4
var _pattern := -1
var _target_y := 74.0
var _dying_t := 0.0
var _final_done := false

@onready var art: AnimatedSprite2D = $Art
@onready var hit_shape: CollisionShape2D = $HitShape

func setup(stage: int) -> void:
	max_hp = 240.0 * (1.0 + 0.45 * (stage - 1))
	hp = max_hp
	position = Vector2(144.0, -70.0)

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	collision_layer = 4
	collision_mask = 0
	var circle := CircleShape2D.new()
	circle.radius = 26.0
	hit_shape.shape = circle
	var sf := SheetCache.get_frames("boss", "res://assets/sprites/")
	if sf != null:
		art.sprite_frames = sf
		var names := sf.get_animation_names()
		if not names.is_empty():
			art.play("fly" if names.has("fly") else names[0])
	hp_changed.emit(hp, max_hp)

func _physics_process(delta: float) -> void:
	_t += delta
	match state:
		State.ENTER:
			position.y = minf(position.y + 60.0 * delta, _target_y)
			if position.y >= _target_y:
				state = State.FIGHT
				EventBus.boss_spawned.emit(self)
		State.FIGHT:
			var amp := 38.0 + 18.0 * float(phase)
			position.x = 144.0 + sin(_t * (0.4 + 0.15 * float(phase))) * amp
			position.y = _target_y + sin(_t * 0.9) * 5.0
			_check_phase()
			_attack_timer -= delta
			if _attack_timer <= 0.0:
				_run_pattern()
		State.DYING:
			_dying_t += delta
			if fmod(_dying_t, 0.18) < delta:
				FxManager.spawn("plasma_explosion", position + Vector2(randf_range(-26.0, 26.0), randf_range(-16.0, 16.0)), {"scale": Vector2(0.7, 0.7)})
				AudioManager.play_sfx("explode", -6.0, randf_range(0.8, 1.2))
				Juice.shake(0.25)
			if _dying_t > 1.9 and not _final_done:
				_final_done = true
				_explode_final()

func _check_phase() -> void:
	var frac := hp / max_hp
	var new_phase := 1
	if frac <= 0.33:
		new_phase = 3
	elif frac <= 0.66:
		new_phase = 2
	if new_phase != phase:
		phase = new_phase
		_attack_timer = 0.9
		EventBus.boss_phase_changed.emit(phase)
		Juice.flash(Color(1.0, 0.6, 0.2), 0.3, 0.2)
		AudioManager.play_sfx("phase", -4.0)

## Attack cycle: aimed burst, downward fan, laser volley. The old pattern 2
## (expanding ring) was removed on playtest feedback: its radial bolts swept
## horizontally across the player's row and made the final boss too hard.
const PATTERN_COUNT := 3

func _run_pattern() -> void:
	_pattern = (_pattern + 1) % PATTERN_COUNT
	var player := get_tree().get_first_node_in_group("player") as Node2D
	match _pattern:
		0:  # aimed burst
			if player != null:
				var base_dir := (player.global_position - global_position).normalized()
				for _i in 3:
					_shoot(base_dir.rotated(randf_range(-0.07, 0.07)), 130.0 + 12.0 * float(phase), "bolt")
			_attack_timer = 1.5 - 0.25 * float(phase)
		1:  # downward fan
			# Spread capped at +-45 degrees: the old +-1.1 rad edges flew
			# near-horizontal across the player's row (playtest: too hard).
			var n := 3 + phase
			for i in n:
				var a := lerpf(-0.78, 0.78, float(i) / float(n - 1))
				_shoot(Vector2.DOWN.rotated(a), 95.0 + 9.0 * float(phase), "bolt")
			_attack_timer = 1.7 - 0.25 * float(phase)
		2:  # laser volley
			if player != null:
				var dir := (player.global_position - global_position).normalized()
				var shots := 2 + phase
				for i in shots:
					var a := lerpf(-0.3, 0.3, float(i) / float(shots - 1))
					_shoot(dir.rotated(a), 215.0, "laser")
			_attack_timer = 1.35 - 0.2 * float(phase)

func _shoot(dir: Vector2, speed_value: float, kind_value: String) -> void:
	var b: Bullet = BULLET_SCENE.instantiate()
	b.team = Bullet.Team.ENEMY
	b.kind = kind_value
	b.damage = 1.0
	b.position = global_position + dir * 26.0
	b.velocity = dir * speed_value
	get_parent().add_child(b)

func take_damage(dmg: float, from_bomb := false) -> void:
	if state != State.FIGHT:
		return
	hp -= dmg * (0.6 if from_bomb else 1.0)
	hp = maxf(hp, 0.0)
	hp_changed.emit(hp, max_hp)
	art.modulate = Color(2.6, 2.6, 2.6)
	var tw := create_tween()
	tw.tween_property(art, "modulate", Color.WHITE, 0.09)
	if hp <= 0.0:
		state = State.DYING
		EventBus.enemy_killed.emit(4000 + 1000 * GameState.stage, global_position, "boss")
		EventBus.boss_defeated.emit()
		AudioManager.play_sfx("boss_die", 0.0)
		Juice.shake(0.8)
		Juice.hit_stop(0.1)

func _explode_final() -> void:
	FxManager.spawn("big_explosion", global_position, {"scale": Vector2(1.3, 1.3)})
	Juice.shake(1.0)
	Juice.hit_stop(0.15)
	Juice.flash(Color.WHITE, 0.8, 0.3)
	for i in 3:
		var pu: PowerUp = POWERUP_SCENE.instantiate()
		pu.kind = PowerUp.Kind.POWER if i < 2 else PowerUp.Kind.BOMB
		pu.position = global_position + Vector2(float(i - 1) * 22.0, 10.0)
		get_parent().add_child.call_deferred(pu)
	queue_free()