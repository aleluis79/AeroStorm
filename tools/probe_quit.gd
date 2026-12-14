extends SceneTree
var calls := 0
func _on_quit() -> void:
	calls += 1
	print("  [quit_handler fired, calls=%d]" % calls)
func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	for _i in 4:
		await physics_frame
	main.set("quit_handler", Callable(self, "_on_quit"))
	main.call("_start_run")
	await _press(main, 81, "mid-run")
	main.call("_set_paused", true)
	for _i in 4:
		await physics_frame
	await _press(main, 81, "paused")
	await _press(main, 84, "title T")
	for _i in 4:
		await physics_frame
	await _press(main, 81, "title")
	quit()
func _press(main: Node, physical: int, tag: String) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = physical
	ev.pressed = true
	Input.parse_input_event(ev)
	print("press %s: calls=%d" % [tag, calls])
	for _i in 6:
		await physics_frame
	print("after %s: calls=%d paused=%s" % [tag, calls, paused])
