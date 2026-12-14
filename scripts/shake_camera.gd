## Trauma-based screen shake. Shake = trauma^2 so light hits barely move and
## heavy hits punch. Decays in real time so it keeps moving during hit-stop.
## Writes only the camera offset/rotation (visual), never the game world.
class_name ShakeCamera
extends Camera2D

@export var decay := 1.4
@export var max_offset := Vector2(7.0, 5.0)
@export var max_roll := 0.03
@export var strength := 1.0

var trauma := 0.0
var _t := 0.0

func _ready() -> void:
	ignore_rotation = false

func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)

func _process(dt: float) -> void:
	if trauma <= 0.0:
		return
	var real_dt := dt / maxf(Engine.time_scale, 0.0001)
	trauma = maxf(trauma - decay * real_dt, 0.0)
	var shake := trauma * trauma * strength
	_t += real_dt * 30.0
	offset = Vector2(max_offset.x * shake * sin(_t * 1.7), max_offset.y * shake * sin(_t * 2.3))
	rotation = max_roll * shake * sin(_t * 1.1)
	if trauma == 0.0:
		offset = Vector2.ZERO
		rotation = 0.0