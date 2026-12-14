## Root orchestrator: builds the scene tree in code, runs the
## TITLE -> PLAYING -> GAME_OVER state machine and owns the global keys
## (pause, mute, fullscreen, screenshot, restart).
extends Node2D

const PlayerScene := preload("res://scenes/player.tscn")
const FONT_PATH := "res://assets/fonts/PressStart2P-Regular.ttf"
const W := 288.0

var _camera: ShakeCamera
var _entities: Node2D
var _hud: HUD
var _title: TitleScreen
var _player: Player
var _director: WaveDirector
var _over_panel: Control
var _over_score: Label
var _over_best: Label
var _over_prompt: Label
var _paused := false
var _was_focused := false
var _fs_check := 0.0
var _fs_want := false
## Test seam: when set, _quit_game() calls it instead of exiting the
## process (headless smoke asserts the quit path without quitting).
var quit_handler: Callable

func _ready() -> void:
	# main stays ALWAYS so it can receive the unpause key while paused, but
	# process_mode is INHERITED: every child would also run during pause and
	# the world would never freeze. World containers are explicitly PAUSABLE.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_camera = ShakeCamera.new()
	_camera.position = Vector2(W * 0.5, 256.0)  # center the 288x512 playfield
	_camera.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_camera)
	Juice.camera = _camera
	var bg := Background.new()
	bg.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(bg)
	_entities = Node2D.new()
	_entities.name = "Entities"
	_entities.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_entities)
	_director = WaveDirector.new()
	_director.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_director)
	_hud = HUD.new()
	add_child(_hud)
	_title = TitleScreen.new()
	_title.start_pressed.connect(_start_run)
	add_child(_title)
	_build_over_panel()
	EventBus.game_over.connect(_on_game_over)

func _build_over_panel() -> void:
	_over_panel = Control.new()
	_over_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.02, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over_panel.add_child(dim)
	var font: Font = load(FONT_PATH)
	_over_score = _panel_label(font, 10, Color.WHITE, 170)
	_over_best = _panel_label(font, 8, Color(1.0, 0.85, 0.3), 196)
	_over_prompt = _panel_label(font, 8, Color.WHITE, 240)
	_over_prompt.text = "ENTER TITLE - R RETRY - Q QUIT"
	_over_panel.visible = false
	add_child(_over_panel)

func _panel_label(font: Font, size: int, color: Color, y: float) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.position = Vector2(0, y)
	l.size = Vector2(W, size + 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_over_panel.add_child(l)
	return l

## Global keys are event-driven in _unhandled_input: one event fires the
## handler exactly once (no double-toggle), and main runs with
## PROCESS_MODE_ALWAYS so pause can be toggled off while paused.
func _unhandled_input(event: InputEvent) -> void:
	# Key auto-repeat (echo) would re-trigger "just pressed" actions every
	# OS repeat tick, flip-flopping pause while the key is held.
	if event is InputEventKey and event.echo:
		return
	if event.is_action_pressed("mute"):
		AudioManager.toggle_mute()
	if event.is_action_pressed("fullscreen"):
		_toggle_fullscreen()
	if event.is_action_pressed("screenshot"):
		var img := get_viewport().get_texture().get_image()
		img.save_png("user://screenshot_%d.png" % Time.get_ticks_msec())
	if event.is_action_pressed("pause") and GameState.state == GameState.State.PLAYING:
		_set_paused(not _paused)
		get_viewport().set_input_as_handled()
	if event.is_action_pressed("quit_game"):
		_try_quit()
	if event.is_action_pressed("to_title") and (get_tree().paused or GameState.state == GameState.State.GAME_OVER):
		_to_title()
	if event.is_action_pressed("confirm") and GameState.state == GameState.State.GAME_OVER:
		_to_title()
	if event.is_action_pressed("restart") and GameState.state != GameState.State.TITLE:
		_start_run()

func _process(_delta: float) -> void:
	# Losing window focus pauses the run (alt-tab, notifications); regaining
	# it never auto-unpauses so the player decides when to resume.
	var focused := DisplayServer.window_is_focused()
	if _was_focused and not focused \
			and GameState.state == GameState.State.PLAYING and not _paused:
		_set_paused(true)
	_was_focused = focused
	# Some window managers (XWayland under mutter, tiling WMs that bind the
	# combos) swallow or ignore fullscreen requests: verify the window actually
	# resized and fall back to borderless-maximized if it did not.
	if _fs_check > 0.0:
		_fs_check -= _delta
		if _fs_check <= 0.0:
			_verify_fullscreen()

func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	var was_full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN \
			or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	_fs_want = not was_full
	if _fs_want:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_fs_check = 0.4
	_hud.show_toast("FULLSCREEN ON" if _fs_want else "FULLSCREEN OFF")
	print("FS: requested %s" % ("fullscreen" if _fs_want else "windowed"))

func _verify_fullscreen() -> void:
	var got: Vector2i = DisplayServer.window_get_size()
	var want: Vector2i = DisplayServer.screen_get_size()
	print("FS: verify want=%s got=%s screen=%s" % [_fs_want, got, want])
	if _fs_want and got != want:
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
		_hud.show_toast("FULLSCREEN (MAX)")

func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	if GameState.state == GameState.State.PLAYING:
		GameState.score_system.update(delta)

func _set_paused(value: bool) -> void:
	_paused = value
	get_tree().paused = value
	_hud.show_pause(value)

## Quit is only honoured where the game is not running mid-flight: title,
## pause menu or game over. A stray Q during a run must never kill the app.
func _try_quit() -> void:
	if GameState.state == GameState.State.PLAYING and not get_tree().paused:
		return
	_quit_game()

func _quit_game() -> void:
	if quit_handler.is_valid():
		quit_handler.call()
		return
	get_tree().quit()

func _start_run() -> void:
	GameState.start_run(randi())
	_clear_world()
	_player = PlayerScene.instantiate()
	_player.position = Vector2(144.0, 468.0)
	_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	# The player lives in the Entities container, not in Main: Main is
	# PROCESS_MODE_ALWAYS, so bullets parented to it (the player fires into
	# get_parent()) would keep flying during pause, and _clear_world() only
	# frees the container's children.
	_entities.add_child(_player)
	_hud.visible = true
	_hud.bind_score(GameState.score_system)
	_title.visible = false
	_over_panel.visible = false
	_paused = false
	get_tree().paused = false
	_hud.show_pause(false)
	_director.start_stage(1)
	EventBus.stage_started.emit(1)
	AudioManager.play_music("stage1")

func _to_title() -> void:
	GameState.set_state(GameState.State.TITLE)
	_clear_world()
	_over_panel.visible = false
	_hud.visible = false
	_title.visible = true
	_paused = false
	get_tree().paused = false
	_hud.show_pause(false)
	AudioManager.stop_music()

func _on_game_over(final_score: int) -> void:
	var stats := SaveSystem.record_run(final_score, GameState.score_system.chain_max, GameState.stage)
	GameState.set_state(GameState.State.GAME_OVER)
	AudioManager.stop_music()
	_over_score.text = "SCORE %08d" % final_score
	_over_best.text = "BEST %08d  CHAIN x%d" % [int(stats["best_score"]), int(stats["best_chain"])]
	_over_panel.visible = true

func _clear_world() -> void:
	# The player is parented to _entities too, so one pass frees everything,
	# including the player's in-flight bullets.
	for child in _entities.get_children():
		child.queue_free()
	_player = null