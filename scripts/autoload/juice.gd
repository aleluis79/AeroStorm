## Autoload: game feel channels — trauma screen shake (via the active camera),
## hit-stop and screen flash. Scenes call Juice.shake()/hit_stop()/flash().
extends Node

var camera: Camera2D = null

var _hit_stop_id := 0
var _flash_layer: CanvasLayer
var _flash_rect: ColorRect

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_flash_layer = CanvasLayer.new()
	_flash_layer.layer = 60
	add_child(_flash_layer)
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(1, 1, 1, 0)
	_flash_layer.add_child(_flash_rect)

func shake(amount: float) -> void:
	if camera != null and camera.has_method("add_trauma"):
		camera.add_trauma(amount)

## Slows time for `duration` real seconds. Only the newest call restores.
func hit_stop(duration := 0.08, slow := 0.05) -> void:
	_hit_stop_id += 1
	var my_id := _hit_stop_id
	Engine.time_scale = slow
	await get_tree().create_timer(duration, true, false, true).timeout
	if my_id == _hit_stop_id:
		Engine.time_scale = 1.0

func flash(color := Color.WHITE, strength := 0.6, duration := 0.14) -> void:
	_flash_rect.color = Color(color.r, color.g, color.b, strength)
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(_flash_rect, "color:a", 0.0, duration)