## Code-built arcade HUD: score, chain bar + multiplier, power/bombs, lives,
## stage banner and boss HP bar. Driven by signals, never polled except the
## chain window bar which needs a smooth per-frame fill.
class_name HUD
extends CanvasLayer

const FONT_PATH := "res://assets/fonts/PressStart2P-Regular.ttf"
const W := 288.0

var _font: Font
var _score_label: Label
var _mult_label: Label
var _chain_bg: ColorRect
var _chain_fill: ColorRect
var _power_label: Label
var _bomb_label: Label
var _lives_label: Label
var _stage_label: Label
var _banner: Label
var _boss_bg: ColorRect
var _boss_fill: ColorRect
var _boss_label: Label
var _pause_label: Label
var _pause_menu: Label
var _toast_label: Label
var _toast_tween: Tween
var _score_sys: ScoreSystem

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = load(FONT_PATH)
	_build()
	GameState.lives_changed.connect(_on_lives)
	GameState.bombs_changed.connect(_on_bombs)
	GameState.power_changed.connect(_on_power)
	GameState.stage_changed.connect(_on_stage)
	EventBus.stage_started.connect(_on_stage_started)
	EventBus.stage_cleared.connect(_on_stage_cleared)
	EventBus.boss_spawned.connect(_on_boss_spawned)
	EventBus.game_over.connect(_on_game_over)
	_on_lives(GameState.lives)
	_on_bombs(GameState.bombs)
	_on_power(GameState.power)
	_on_stage(GameState.stage)
	_score_label.text = "0"
	_mult_label.text = "x1.0"
	_hide_boss()

## (Re)binds to the run's ScoreSystem; called by Main after start_run.
## Also resets the readouts: a fresh ScoreSystem emits nothing until the
## first kill, so the previous run's score and multiplier would otherwise
## linger on screen.
func bind_score(sys: ScoreSystem) -> void:
	_score_sys = sys
	_score_label.text = str(sys.score)
	_on_chain(0, 1.0)
	sys.score_changed.connect(func(v: int): _score_label.text = str(v))
	sys.chain_changed.connect(_on_chain)

func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 2)
	add_child(l)
	return l

func _build() -> void:
	_score_label = _label(10, Color.WHITE)
	_score_label.position = Vector2(8, 6)
	_mult_label = _label(8, Color(0.5, 0.95, 1.0))
	_mult_label.position = Vector2(8, 20)
	_chain_bg = ColorRect.new()
	_chain_bg.color = Color(0, 0, 0, 0.55)
	_chain_bg.position = Vector2(8, 32)
	_chain_bg.size = Vector2(84, 4)
	add_child(_chain_bg)
	_chain_fill = ColorRect.new()
	_chain_fill.color = Color(0.3, 0.95, 1.0)
	_chain_fill.position = _chain_bg.position + Vector2(1, 1)
	_chain_fill.size = Vector2(82, 2)
	add_child(_chain_fill)
	_power_label = _label(8, Color(1.0, 0.85, 0.3))
	_power_label.position = Vector2(W - 96, 6)
	_power_label.size = Vector2(88, 10)
	_power_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bomb_label = _label(8, Color(0.6, 1.0, 0.6))
	_bomb_label.position = Vector2(W - 96, 18)
	_bomb_label.size = Vector2(88, 10)
	_bomb_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lives_label = _label(8, Color.WHITE)
	_lives_label.position = Vector2(W - 96, 30)
	_lives_label.size = Vector2(88, 10)
	_lives_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stage_label = _label(8, Color(0.8, 0.8, 0.9))
	_stage_label.position = Vector2(0, 44)
	_stage_label.size = Vector2(W, 10)
	_stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner = _label(16, Color.WHITE)
	_banner.position = Vector2(0, 200)
	_banner.size = Vector2(W, 20)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.modulate.a = 0.0
	_boss_bg = ColorRect.new()
	_boss_bg.color = Color(0, 0, 0, 0.6)
	_boss_bg.position = Vector2(44, 58)
	_boss_bg.size = Vector2(200, 6)
	_boss_bg.visible = false
	add_child(_boss_bg)
	_boss_fill = ColorRect.new()
	_boss_fill.color = Color(1.0, 0.25, 0.3)
	_boss_fill.position = _boss_bg.position + Vector2(1, 1)
	_boss_fill.size = Vector2(198, 4)
	_boss_fill.visible = false
	add_child(_boss_fill)
	_boss_label = _label(8, Color(1.0, 0.5, 0.5))
	_boss_label.position = Vector2(0, 68)
	_boss_label.size = Vector2(W, 10)
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.visible = false
	_pause_label = _label(12, Color.WHITE)
	_pause_label.position = Vector2(0, 228)
	_pause_label.size = Vector2(W, 16)
	_pause_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_label.visible = false
	# Pause doubles as the exit menu: the quit option has to be visible
	# where the player looks for it, not hidden in a README.
	_pause_menu = _label(8, Color(0.75, 0.78, 0.9))
	_pause_menu.position = Vector2(0, 252)
	_pause_menu.size = Vector2(W, 24)
	_pause_menu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_menu.text = "P/ESC RESUME - T TITLE\nQ QUIT GAME"
	_pause_menu.visible = false
	# Short-lived status feedback (fullscreen on/off) so a WM that ignores
	# the request is still diagnosable from a screenshot.
	_toast_label = _label(8, Color(0.7, 1.0, 0.7))
	_toast_label.position = Vector2(0, 288)
	_toast_label.size = Vector2(W, 10)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.modulate.a = 0.0

func _process(_delta: float) -> void:
	if _score_sys != null and _score_sys.chain > 0:
		var frac := clampf(_score_sys.chain_timer / ScoreSystem.CHAIN_WINDOW, 0.0, 1.0)
		_chain_fill.size.x = 82.0 * frac
		_chain_bg.visible = true
		_chain_fill.visible = true
	else:
		_chain_bg.visible = false
		_chain_fill.visible = false

func _on_chain(_chain: int, mult: float) -> void:
	_mult_label.text = "x%.1f" % mult
	var heat := clampf((mult - 1.0) / (ScoreSystem.MAX_MULTIPLIER - 1.0), 0.0, 1.0)
	_mult_label.add_theme_color_override("font_color", Color(0.5 + 0.5 * heat, 0.95 - 0.5 * heat, 1.0 - 0.7 * heat))

func _on_lives(lives: int) -> void:
	_lives_label.text = "SHIP x%d" % lives

func _on_bombs(bombs: int) -> void:
	_bomb_label.text = "BOMB x%d" % bombs

func _on_power(power: int) -> void:
	_power_label.text = "POWER %d" % power

func _on_stage(stage: int) -> void:
	_stage_label.text = "STAGE %d" % stage

func _on_stage_started(stage: int) -> void:
	_hide_boss()
	_show_banner("STAGE %d" % stage)

func _on_stage_cleared(_stage: int) -> void:
	_show_banner("STAGE CLEAR!")

func _on_game_over(_score: int) -> void:
	_show_banner("GAME OVER")

func _on_boss_spawned(boss: Node) -> void:
	_boss_bg.visible = true
	_boss_fill.visible = true
	_boss_label.visible = true
	_boss_label.text = "WARNING - BOSS"
	# The boss emits its full-hp hp_changed in _ready(), before we connect
	# to it here (boss_spawned fires when it reaches FIGHT), so reset the
	# bar or it keeps the previous boss's leftover width.
	_boss_fill.size.x = 198.0
	if boss.has_signal("hp_changed"):
		boss.hp_changed.connect(_on_boss_hp)

func _on_boss_hp(hp: float, max_hp: float) -> void:
	_boss_fill.size.x = 198.0 * clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)

func _hide_boss() -> void:
	_boss_bg.visible = false
	_boss_fill.visible = false
	_boss_label.visible = false

func _show_banner(text: String) -> void:
	_banner.text = text
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	_banner.modulate.a = 0.0
	_banner.scale = Vector2(0.7, 0.7)
	_banner.pivot_offset = Vector2(144.0, 10.0)
	tw.tween_property(_banner, "modulate:a", 1.0, 0.18)
	tw.parallel().tween_property(_banner, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.3)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.4)

func show_pause(visible: bool) -> void:
	_pause_label.visible = visible
	_pause_menu.visible = visible
	_pause_label.text = "PAUSED"

func show_toast(text: String) -> void:
	_toast_label.text = text
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.set_ignore_time_scale(true)
	_toast_tween.tween_interval(1.4)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.4)