## Visual capture tool: boots Main on a real window, optionally starts a run
## and fast-forwards, then saves a viewport PNG for visual QA.
## Run: DISPLAY=:0 godot --path . --script res://tools/capture.gd title play /tmp/shot.png
extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := "title"
	var out := "/tmp/aerostorm_shot.png"
	var i := 0
	while i < args.size():
		match args[i]:
			"title":
				mode = "title"
			"play":
				mode = "play"
			_:
				out = args[i]
		i += 1
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	for _i in 10:
		await physics_frame
	if mode == "play":
		main.call("_start_run")
		# Let the timeline run naturally so formations descend in view.
		for _i in 540:
			await physics_frame
	for _i in 12:
		await physics_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out)
	print("CAPTURE: %s (%s)" % [out, mode])
	quit(0)