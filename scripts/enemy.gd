## Enemy ship: behaviour per type (drone, weaver, kamikaze, gunship, bomber),
## aimed fire, hit flash, death FX, score event and power-up drops.
class_name Enemy
extends Area2D

const BULLET_SCENE := preload("res://scenes/bullet.tscn")
const POWERUP_SCENE := preload("res://scenes/powerup.tscn")

var type := "drone"
var stats: Dictionary = {}
var hp := 1.0
var speed := 90.0
var drift := Vector2.ZERO

var _t := 0.0
var _base_x := 0.0
var _phase := 0.0
var _fire_timer := 2.0
var _dying := false
var _dive_dir := Vector2.DOWN
var _hover_y := 90.0
var _life_timer := 0.0

@onready var art: AnimatedSprite2D = $Art
@onready var hit_shape: CollisionShape2D = $HitShape

func setup(type_value: String, stage: int, spawn_pos: Vector2, drift_value: Vector2 = Vector2.ZERO) -> void:
	type = type_value
	stats = EnemyStats.stats(type_value, stage)
	if stats.is_empty():
		stats = EnemyStats.stats("drone", stage)
	hp = float(stats.get("hp", 1.0))
	speed = float(stats.get("speed", 90.0))
	drift = drift_value
	position = spawn_pos

func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 0
	_base_x = position.x
	_phase = randf() * TAU
	_fire_timer = float(stats.get("fire_cooldown", 2.0)) * randf_range(0.4, 1.0)
	var circle := CircleShape2D.new()
	circle.radius = float(stats.get("radius", 8.0))
	hit_shape.shape = circle
	var sf := SheetCache.get_frames(type, "res://assets/sprites/")
	if sf != null:
		art.sprite_frames = sf
		var names := sf.get_animation_names()
		if not names.is_empty():
			art.play(names[0])

func _physics_process(delta: float) -> void:
	if _dying:
		return
	_t += delta
	_life_timer += delta
	match type:
		"drone":
			position += Vector2(0.0, speed) * delta
			position.x += drift.x * delta
		"weaver":
			position.y += speed * delta
			position.x = _base_x + sin(_t * 2.4 + _phase) * 44.0 + drift.x * _t
		"kamikaze":
			var to_player := _dir_to_player()
			if to_player != Vector2.ZERO:
				if _t < 0.4:
					_dive_dir = to_player.normalized()
				else:
					_dive_dir = _dive_dir.lerp(to_player.normalized(), 1.6 * delta).normalized()
			speed = minf(speed + 130.0 * delta, 320.0)
			position += _dive_dir * speed * delta
			art.rotation = _dive_dir.angle() - PI * 0.5
		"gunship":
			if position.y < _hover_y:
				position.y += speed * delta
			elif _life_timer < 7.0:
				position.x = _base_x + sin(_t * 0.9) * 30.0
				position.y = _hover_y + sin(_t * 1.7) * 6.0
			else:
				position.y += speed * 1.7 * delta
		"bomber":
			position.y += speed * delta
			position.x += drift.x * delta + sin(_t * 1.2 + _phase) * 14.0 * delta
	if _can_fire():
		_fire()
	if position.y > 560.0 or position.x < -48.0 or position.x > 336.0:
		queue_free()

func _can_fire() -> bool:
	if type == "kamikaze" or _fire_timer > 0.0:
		return false
	return position.y > 4.0 and position.y < 430.0

func _fire() -> void:
	_fire_timer = float(stats.get("fire_cooldown", 2.0)) * randf_range(0.8, 1.3)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	match type:
		"drone":
			_shoot_aimed(player.global_position, 105.0, "bolt")
		"weaver":
			_shoot_aimed(player.global_position, 118.0, "bolt")
		"gunship":
			var base_dir := (player.global_position - global_position).normalized()
			for i in range(-1, 2):
				_spawn_bullet(global_position + Vector2(0.0, 10.0), base_dir.rotated(float(i) * 0.24) * 100.0, "bolt", 1.0)
		"bomber":
			_spawn_bullet(global_position + Vector2(0.0, 12.0), Vector2(0.0, 72.0), "heavy", 2.0)

func _shoot_aimed(target: Vector2, speed_value: float, kind_value: String) -> void:
	var dir := (target - global_position).normalized()
	_spawn_bullet(global_position + dir * 10.0, dir * speed_value, kind_value, 1.0)

func _spawn_bullet(pos: Vector2, vel: Vector2, kind_value: String, dmg: float) -> void:
	var b: Bullet = BULLET_SCENE.instantiate()
	b.team = Bullet.Team.ENEMY
	b.kind = kind_value
	b.damage = dmg
	b.position = pos
	b.velocity = vel
	get_parent().add_child(b)

func _dir_to_player() -> Vector2:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return Vector2.ZERO
	return player.global_position - global_position

func take_damage(dmg: float, _from_bomb := false) -> void:
	if _dying:
		return
	hp -= dmg
	_flash()
	if hp <= 0.0:
		_die()

func _flash() -> void:
	art.modulate = Color(2.6, 2.6, 2.6)
	var tw := create_tween()
	tw.tween_property(art, "modulate", Color.WHITE, 0.09)

func _die() -> void:
	_dying = true
	var points := int(stats.get("points", 100))
	EventBus.enemy_killed.emit(points, global_position, type)
	var fx_id := "plasma_explosion"
	var fx_scale := Vector2.ONE
	if type == "kamikaze":
		fx_id = "implosion"
	elif type == "gunship" or type == "bomber":
		fx_id = "big_explosion"
		fx_scale = Vector2(0.55, 0.55)
	FxManager.spawn(fx_id, global_position, {"scale": fx_scale})
	AudioManager.play_sfx("explode", -4.0, randf_range(0.9, 1.12))
	Juice.shake(0.1 if fx_id == "plasma_explosion" else 0.3)
	if randf() < float(stats.get("drop_chance", 0.1)):
		_drop_powerup()
	queue_free()

func _drop_powerup() -> void:
	var pu: PowerUp = POWERUP_SCENE.instantiate()
	pu.kind = _pick_powerup_kind()
	pu.position = position
	# Deaths happen inside physics callbacks: defer to avoid flushing queries.
	get_parent().add_child.call_deferred(pu)

func _pick_powerup_kind() -> int:
	var r := randf()
	if r < 0.5:
		return PowerUp.Kind.POWER
	elif r < 0.82:
		return PowerUp.Kind.BOMB
	return PowerUp.Kind.GEM