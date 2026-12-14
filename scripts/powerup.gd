## Falling power-up: POWER (weapon level), BOMB (extra bomb), GEM (points).
## Drifts down with a sway and is magnetised towards a close player.
class_name PowerUp
extends Area2D

enum Kind { POWER, BOMB, GEM }

var kind: Kind = Kind.POWER

var _t := 0.0
var _vel := Vector2(0.0, 42.0)
var _collected := false

@onready var art: AnimatedSprite2D = $Art

func _ready() -> void:
	add_to_group("pickups")
	collision_layer = 16
	collision_mask = 1
	area_entered.connect(_on_area_entered)
	var circle := CircleShape2D.new()
	circle.radius = 8.0
	$Shape.shape = circle
	var sf := SheetCache.get_frames("pu_" + _kind_name(), "res://assets/sprites/")
	if sf != null:
		art.sprite_frames = sf
		var names := sf.get_animation_names()
		if not names.is_empty():
			art.play(names[0])

func _kind_name() -> String:
	match kind:
		Kind.POWER:
			return "power"
		Kind.BOMB:
			return "bomb"
	return "gem"

func _physics_process(delta: float) -> void:
	if _collected:
		return
	_t += delta
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null and player.alive:
		var to_player := player.global_position - global_position
		if to_player.length_squared() < 64.0 * 64.0:
			_vel = _vel.lerp(to_player.normalized() * 230.0, 6.0 * delta)
	position += _vel * delta
	position.x += sin(_t * 3.0) * 9.0 * delta
	if position.y > 545.0:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if _collected:
		return
	if area.is_in_group("player_hurtbox"):
		_collect()

func _collect() -> void:
	_collected = true
	match kind:
		Kind.POWER:
			if GameState.power < WeaponTable.MAX_POWER:
				GameState.add_power(1)
				AudioManager.play_sfx("powerup", -2.0)
			else:
				GameState.score_system.add_bonus(500)
				AudioManager.play_sfx("pickup", -2.0)
		Kind.BOMB:
			GameState.add_bomb(1)
			AudioManager.play_sfx("powerup", -2.0)
		Kind.GEM:
			GameState.score_system.add_bonus(300)
			AudioManager.play_sfx("pickup", -2.0)
	EventBus.pickup_collected.emit(_kind_name())
	FxManager.spawn("collect_burst", global_position)
	queue_free()