extends SceneTree
## Explosion lifetime probe: starts a run, spawns big_explosion mid-screen and
## samples brightness/visibility over time. Expects: animation plays ~0.9s
## (MAX_ONE_SHOT cap), then the node hides and brightness returns to baseline.

func _bright(img: Image, node: Vector2, half: float) -> int:
	var c := 0
	for y in range(int((node.y - half) * 2.0), int((node.y + half) * 2.0)):
		for x in range(int((node.x - half) * 2.0), int((node.x + half) * 2.0)):
			if img.get_pixel(x, y).get_luminance() > 0.35:
				c += 1
	return c

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for _i in 10:
		await physics_frame
	main.call("_start_run")
	for _i in 30:
		await physics_frame
	var fxm: Node = root.get_node("FxManager")
	var node := Vector2(120.0, 200.0)
	var fx: Node = fxm.call("spawn", "big_explosion", node)
	for i in 24:
		for _j in 3:
			await physics_frame
		var img := root.get_viewport().get_texture().get_image()
		print("BOOM t=%.2f frame=%d playing=%s visible=%s bright=%d" % [
			Time.get_ticks_msec() / 1000.0, (fx as FxPlayer).frame,
			(fx as FxPlayer).is_playing(), (fx as FxPlayer).visible,
			_bright(img, node, 60.0)])
	quit(0)