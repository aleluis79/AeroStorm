## Generic bullet for both teams. Kinds: bolt, missile (homing), laser, heavy.
## Player bullets detect and damage enemies; enemy bullets are detected by
## the player hurtbox (this bullet's mask is 0 for the enemy team).
class_name Bullet
extends Area2D

enum Team { PLAYER, ENEMY }

var team: Team = Team.PLAYER
var damage := 1.0
var velocity := Vector2.ZERO
var kind := "bolt"

var _life := 4.0
var _turn_speed := 5.0

@onready var art: AnimatedSprite2D = $Art
@onready var shape: CollisionShape2D = $Shape

const BOUNDS_MARGIN := 28.0

func _ready() -> void:
	if team == Team.PLAYER:
		add_to_group("player_bullets")
	else:
		add_to_group("enemy_bullets")
	if team == Team.PLAYER:
		collision_layer = 2   # pbullet
		collision_mask = 4    # enemy
		area_entered.connect(_on_area_entered)
	else:
		collision_layer = 8   # ebullet
		collision_mask = 0    # the player hurtbox detects us
	_setup_visual()
	var circle := CircleShape2D.new()
	circle.radius = _radius_for_kind()
	shape.shape = circle

func _setup_visual() -> void:
	var sheet_id := "bullet_enemy"
	match kind:
		"missile":
			sheet_id = "bullet_missile"
		"laser":
			sheet_id = "laser_bolt"
		"heavy":
			sheet_id = "bullet_heavy"
		"bolt":
			sheet_id = "bullet_player" if team == Team.PLAYER else "bullet_enemy"
	var dir := "res://assets/fx/" if sheet_id == "laser_bolt" else "res://assets/sprites/"
	var sf := SheetCache.get_frames(sheet_id, dir)
	if sf != null:
		art.sprite_frames = sf
		var names := sf.get_animation_names()
		if not names.is_empty():
			art.play(names[0])

func _radius_for_kind() -> float:
	match kind:
		"missile":
			return 4.0
		"heavy":
			return 5.0
		"laser":
			return 3.5
		_:
			return 3.0

func _physics_process(delta: float) -> void:
	if kind == "missile":
		_steer(delta)
	position += velocity * delta
	rotation = velocity.angle() + PI * 0.5
	_life -= delta
	if _life <= 0.0 or _out_of_bounds():
		queue_free()

func _steer(delta: float) -> void:
	var target := _nearest_enemy()
	if target == null:
		return
	var desired := (target.global_position - global_position).normalized() * velocity.length()
	if desired.length() > 1.0:
		velocity = velocity.lerp(desired, clampf(_turn_speed * delta, 0.0, 1.0))

func _nearest_enemy() -> Node2D:
	var best: Node2D = null
	var best_dist := 260.0 * 260.0
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if not (e is Node2D) or not is_instance_valid(e):
			continue
		var d := (e as Node2D).global_position.distance_squared_to(global_position)
		if d < best_dist:
			best_dist = d
			best = e as Node2D
	return best

func _out_of_bounds() -> bool:
	return position.x < -BOUNDS_MARGIN or position.x > 288.0 + BOUNDS_MARGIN \
		or position.y < -40.0 or position.y > 512.0 + BOUNDS_MARGIN

func _on_area_entered(area: Area2D) -> void:
	if team != Team.PLAYER:
		return
	if area.is_in_group("enemies") and area.has_method("take_damage"):
		area.take_damage(damage)
		FxManager.spawn("hit_spark", global_position)
		AudioManager.play_sfx("hit", -10.0, randf_range(0.9, 1.15))
		queue_free()