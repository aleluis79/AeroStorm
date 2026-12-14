extends SceneTree
## End-to-end key probe: inject synthetic key events (as the OS delivers them,
## with keycode+physical_keycode filled) and assert pause/fullscreen respond.

func _key(code: int, pressed: bool, echo: bool = false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	e.echo = echo
	return e


func _press(code: int, echo: bool = false) -> void:
	Input.parse_input_event(_key(code, true, echo))
	Input.parse_input_event(_key(code, false, echo))


func _initialize() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var main: Node = packed.instantiate()
	root.add_child(main)
	for _i in 10:
		await physics_frame
	var gs: Node = root.get_node("GameState")
	gs.set_state(gs.State.PLAYING)
	print("DBG state=PLAYING paused=", main.get("_paused"))
	for _i in 5:
		await physics_frame
	_press(4194305)  # ESC
	for _i in 5:
		await physics_frame
	print("DBG after ESC: paused=", main.get("_paused"), " (expect true)")
	# Auto-repeat echoes must not flip-flop the pause state.
	for _i in 5:
		await physics_frame
	_press(4194305, true)
	_press(4194305, true)
	for _i in 5:
		await physics_frame
	print("DBG after echo ESC x2: paused=", main.get("_paused"), " (expect true)")
	_press(4194305)
	for _i in 5:
		await physics_frame
	print("DBG after ESC again: paused=", main.get("_paused"), " (expect false)")
	_press(4194343)  # F11
	for _i in 10:
		await physics_frame
	print("DBG after F11: mode=", DisplayServer.window_get_mode(),
			" size=", DisplayServer.window_get_size(), " (expect 3 + full screen)")
	_press(4194343)
	for _i in 10:
		await physics_frame
	print("DBG after F11 again: mode=", DisplayServer.window_get_mode(),
			" size=", DisplayServer.window_get_size(), " (expect 0 + windowed)")
	# Alt+Enter combo (physical Enter + alt).
	for pressed in [true, false]:
		var alt_enter := InputEventKey.new()
		alt_enter.physical_keycode = 4194309
		alt_enter.alt_pressed = true
		alt_enter.pressed = pressed
		Input.parse_input_event(alt_enter)
	for _i in 10:
		await physics_frame
	print("DBG after Alt+Enter: mode=", DisplayServer.window_get_mode(),
			" size=", DisplayServer.window_get_size(), " (expect 3 + full screen)")
	_press(4194343)
	for _i in 10:
		await physics_frame
	_press(70)  # F fallback key
	for _i in 10:
		await physics_frame
	print("DBG after F: mode=", DisplayServer.window_get_mode(),
			" size=", DisplayServer.window_get_size(), " (expect 3 + full screen)")
	_press(70)
	for _i in 10:
		await physics_frame
	print("DBG after F again: mode=", DisplayServer.window_get_mode(),
			" size=", DisplayServer.window_get_size(), " (expect 0 + windowed)")
	print("DBG tree_paused=", paused)
	print("PROBE: OK")
	quit(0)