## The player ship: 8-way movement (CharacterBody2D floating), focus mode,
## autofire with power levels, homing missiles, bombs, lives and respawns.
class_name Player
extends CharacterBody2D

const BULLET_SCENE := preload("res://scenes/bullet.tscn")

const SPEED := 175.0
const FOCUS_SPEED := 72.0
const MIN_X := 10.0
const MAX_X := 278.0
const MIN_Y := 24.0
const MAX_Y := 500.0
const RESPAWN_POS := Vector2(144.0, 468.0)
const RESPAWN_DELAY := 1.1
const SPAWN_INVULN := 2.5
const HIT_INVULN := 2.0
const BOMB_INVULN := 1.8

var alive := true
var invincible := false
var focus := false

var _invuln_timer := 0.0
var _blink_t := 0.0
var _fire_timer := 0.0
var _missile_timer := 0.6
var _respawn_timer := -1.0
var _shield_fx: FxPlayer = null

@onready var ship: AnimatedSprite2D = $Ship
@onready var hurtbox: Area2D = $Hurtbox
@onready var hit_dot: Sprite2D = $HitDot
@onready var trail: CPUParticles2D = $Trail

func _ready() -> void:
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	hurtbox.collision_layer = 1
	hurtbox.collision_mask = 8 | 4 | 16  # ebullet | enemy | pickup
	hurtbox.add_to_group("player_hurtbox")
	hurtbox.area_entered.connect(_on_hurtbox_entered)
	var sf := SheetCache.get_frames("player", "res://assets/sprites/")
	if sf != null:
		ship.sprite_frames = sf
		ship.play("fly")
	hit_dot.visible = false
	var dot := Image.create(3, 3, false, Image.FORMAT_RGBA8)
	dot.fill(Color(1.0, 0.35, 0.45, 0.95))
	hit_dot.texture = ImageTexture.create_from_image(dot)
	trail.emitting = true
	set_invincible(SPAWN_INVULN)

func _physics_process(delta: float) -> void:
	if not alive:
		if _respawn_timer > 0.0:
			_respawn_timer -= delta
			if _respawn_timer <= 0.0:
				_do_respawn()
		return

	focus = Input.is_action_pressed("focus")
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * (FOCUS_SPEED if focus else SPEED)
	move_and_slide()
	position = Vector2(clampf(position.x, MIN_X, MAX_X), clampf(position.y, MIN_Y, MAX_Y))
	ship.rotation = lerpf(ship.rotation, dir.x * 0.10, 12.0 * delta)
	hit_dot.visible = focus

	if invincible:
		_blink_t += delta
		_invuln_timer -= delta
		ship.modulate.a = 0.55 + 0.45 * absf(sin(_blink_t * 14.0))
		if _shield_fx != null and is_instance_valid(_shield_fx):
			_shield_fx.global_position = global_position
		if _invuln_timer <= 0.0:
			_end_invuln()

	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = WeaponTable.fire_interval(GameState.power)
		_fire_volley()

	var missiles := WeaponTable.missile_count(GameState.power)
	if missiles > 0:
		_missile_timer -= delta
		if _missile_timer <= 0.0:
			_missile_timer = WeaponTable.missile_interval(GameState.power)
			_fire_missiles(missiles)

	if Input.is_action_just_pressed("bomb"):
		_use_bomb()

func _fire_volley() -> void:
	var nose := global_position + Vector2(0.0, -14.0)
	var angle_scale := 0.45 if focus else 1.0
	var parent := get_parent()
	for shot: Dictionary in WeaponTable.shots_for_level(GameState.power):
		var b: Bullet = BULLET_SCENE.instantiate()
		b.team = Bullet.Team.PLAYER
		b.damage = shot["damage"]
		b.kind = "bolt"
		b.velocity = Vector2.UP.rotated(float(shot["angle"]) * angle_scale) * float(shot["speed"])
		# Bullets parent to the Entities container (at origin), so global == local.
		b.position = nose + shot["offset"]
		parent.add_child(b)
	AudioManager.play_sfx("shoot", -9.0, randf_range(0.94, 1.06))
	EventBus.player_shot_fired.emit()

func _fire_missiles(count: int) -> void:
	var parent := get_parent()
	for i in count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var b: Bullet = BULLET_SCENE.instantiate()
		b.team = Bullet.Team.PLAYER
		b.kind = "missile"
		b.damage = 3.0
		b.position = global_position + Vector2(9.0 * side, -2.0)
		b.velocity = Vector2(34.0 * side, -130.0)
		parent.add_child(b)
	AudioManager.play_sfx("missile", -6.0)

func _use_bomb() -> void:
	if not GameState.use_bomb():
		return
	EventBus.bomb_fired.emit()
	AudioManager.play_sfx("bomb", 0.0)
	Juice.shake(0.9)
	Juice.hit_stop(0.12, 0.04)
	Juice.flash(Color(0.7, 0.9, 1.0), 0.75, 0.25)
	FxManager.spawn("emp_blast", global_position, {"scale": Vector2(1.7, 1.7)})
	set_invincible(BOMB_INVULN)
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if e.has_method("take_damage"):
			e.take_damage(12.0, true)
	for b: Node in get_tree().get_nodes_in_group("enemy_bullets"):
		if b is Bullet:
			FxManager.spawn("hit_spark", (b as Node2D).global_position, {"scale": Vector2(0.5, 0.5)})
			b.queue_free()

func _on_hurtbox_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_bullets"):
		area.queue_free()
		if alive and not invincible:
			take_damage()
	elif area.is_in_group("enemies"):
		if not alive or invincible:
			return
		if area.has_method("take_damage"):
			area.take_damage(3.0)
		take_damage()

func take_damage() -> void:
	if not alive or invincible:
		return
	alive = false
	velocity = Vector2.ZERO
	ship.hide()
	trail.emitting = false
	hit_dot.visible = false
	_release_shield()
	AudioManager.play_sfx("player_die", 0.0)
	FxManager.spawn("big_explosion", global_position, {"scale": Vector2(0.8, 0.8)})
	Juice.shake(1.0)
	Juice.hit_stop(0.12)
	Juice.flash(Color(1.0, 0.35, 0.2), 0.5)
	GameState.score_system.on_player_hit()
	EventBus.player_hit.emit()
	GameState.power = maxi(1, GameState.power - 1)
	GameState.power_changed.emit(GameState.power)
	var has_lives := GameState.lose_life()
	if has_lives:
		_respawn_timer = RESPAWN_DELAY
	else:
		EventBus.game_over.emit(GameState.score_system.score)

func _do_respawn() -> void:
	alive = true
	position = RESPAWN_POS
	ship.show()
	ship.modulate.a = 1.0
	trail.emitting = true
	set_invincible(SPAWN_INVULN)

func set_invincible(duration: float) -> void:
	invincible = true
	_invuln_timer = duration
	if _shield_fx == null or not is_instance_valid(_shield_fx):
		_shield_fx = FxManager.spawn("divine_shield", global_position, {"scale": Vector2(0.85, 0.85)})

func _end_invuln() -> void:
	invincible = false
	ship.modulate.a = 1.0
	_release_shield()

## The shield sheet loops; every exit path from invincibility must release it
## or it would spin forever at the last position.
func _release_shield() -> void:
	if _shield_fx != null and is_instance_valid(_shield_fx):
		_shield_fx.stop_and_release()
	_shield_fx = null

## The player can be freed while its spawn shield is still looping (restart
## with R, back to title): release it or the FxPlayer would spin forever at
## the last position, and repeated restarts would pile shields up on screen.
func _exit_tree() -> void:
	_release_shield()