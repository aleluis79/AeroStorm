## Parallax starfield + stage-tinted nebula bands, drawn with _draw() so it
## costs nothing beyond 80 filled rects per frame.
class_name Background
extends Node2D

const W := 288.0
const H := 512.0

var _stars: Array[Dictionary] = []
var _t := 0.0

func _ready() -> void:
	z_index = -10
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	for i in 84:
		var layer := i % 3
		_stars.append({
			"p": Vector2(rng.randf_range(0.0, W), rng.randf_range(0.0, H)),
			"s": 10.0 + float(layer) * 24.0 + rng.randf_range(0.0, 12.0),
			"l": layer,
			"b": rng.randf_range(0.35, 1.0),
		})

func _process(delta: float) -> void:
	_t += delta
	for s in _stars:
		var p: Vector2 = s.p
		p.y += float(s.s) * delta
		if p.y >= H:
			p.y -= H + 2.0
			p.x = randf() * W
		s.p = p
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0.0, 0.0, W, H), Color(0.012, 0.014, 0.05))
	var tint: Color = Color.from_hsv(fmod(float(GameState.stage) * 0.13, 1.0), 0.65, 1.0)
	for i in 3:
		var y := fmod(_t * (5.0 + float(i) * 3.0), H + 260.0) - 130.0
		draw_rect(Rect2(0.0, y, W, 70.0), Color(tint.r, tint.g, tint.b, 0.028 + 0.014 * float(i)))
	for s in _stars:
		var l: int = s.l
		var size := 1.0 if l < 2 else 2.0
		var col := Color(0.55 + 0.15 * float(l), 0.62 + 0.12 * float(l), 0.95, float(s.b) * (0.3 + 0.28 * float(l)))
		draw_rect(Rect2(s.p as Vector2, Vector2(size, size)), col)