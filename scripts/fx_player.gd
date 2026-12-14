## A pooled sprite player for one-shot FX. FxManager acquires these, plays a
## sheet animation and recycles them through the `finished_playing` signal.
## Looping sheets (shields, lasers) are stopped explicitly by their owner.
class_name FxPlayer
extends AnimatedSprite2D

signal finished_playing

var _sheet: FxSheet
var _anim := ""
var _in_use := false

func _ready() -> void:
	animation_finished.connect(_on_animation_finished)
	z_index = 10
	hide()
	# NOTE: process must stay ON — AnimatedSprite2D advances its animation
	# player from idle processing; disabling it froze one-shots on frame 0
	# forever (animation_finished never fired).

func setup(sheet: FxSheet) -> void:
	_sheet = sheet
	sprite_frames = sheet.build_sprite_frames()
	# AnimatedSprite2D draws frames centered on the node; the sheet centroid of
	# frame 0 is compensated here so each effect lands on its spawn point.
	offset = sheet.center_offset
	var names := sprite_frames.get_animation_names()
	_anim = names[0] if not names.is_empty() else ""

func play_at(pos: Vector2, scale_value: Vector2 = Vector2.ONE, rot: float = 0.0) -> void:
	global_position = pos
	scale = scale_value
	rotation = rot
	_in_use = true
	if _anim.is_empty():
		finished_playing.emit()
		return
	frame = 0
	play(_anim)
	show()

func stop_and_release() -> void:
	if not _in_use:
		return
	_in_use = false
	stop()
	hide()
	finished_playing.emit()

func is_in_use() -> bool:
	return _in_use

func _on_animation_finished() -> void:
	if _sheet != null and _sheet.loop:
		return
	if not _in_use:
		return
	_in_use = false
	# Hide here too: the pool release path does not touch visibility, and a
	# finished one-shot left its last frame frozen on screen forever.
	hide()
	finished_playing.emit()