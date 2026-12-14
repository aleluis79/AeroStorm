## Title screen: logo, blinking prompt, best record and controls list.
## Emits `start_pressed` on confirm; Main listens.
class_name TitleScreen
extends Control

signal start_pressed

const FONT_PATH := "res://assets/fonts/PressStart2P-Regular.ttf"
const W := 288.0

var _font: Font
var _prompt: Label
var _t := 0.0

func _ready() -> void:
	_font = load(FONT_PATH)
	_build()

func _label(size: int, color: Color, y: float) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 3)
	l.position = Vector2(0, y)
	l.size = Vector2(W, size + 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	return l

func _build() -> void:
	_label(30, Color(0.35, 0.95, 1.0), 96).text = "AERO"
	_label(30, Color(1.0, 0.45, 0.55), 132).text = "STORM"
	_prompt = _label(8, Color.WHITE, 208)
	_prompt.text = "PRESS ENTER TO START"
	var stats := SaveSystem.load_stats()
	_label(8, Color(1.0, 0.85, 0.3), 236).text = "BEST %08d" % int(stats["best_score"])
	_label(8, Color(0.75, 0.78, 0.9), 300).text = "ARROWS/WASD MOVE"
	_label(8, Color(0.75, 0.78, 0.9), 314).text = "SHIFT FOCUS - SPACE BOMB"
	_label(8, Color(0.55, 0.58, 0.75), 340).text = "M MUTE - F FULLSCREEN - P PAUSE"
	_label(8, Color(0.55, 0.58, 0.75), 354).text = "Q QUIT GAME"
	_label(8, Color(0.4, 0.42, 0.6), 470).text = "AERO STORM v1.0"

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_prompt.modulate.a = 0.35 + 0.65 * absf(sin(_t * 3.0))
	if Input.is_action_just_pressed("confirm"):
		start_pressed.emit()