## QA helper: prints an ASCII luminance downsample + palette histogram of a
## PNG so the screen can be inspected without image vision.
## Run: godot --headless --path . --script res://tools/inspect_png.gd -- /tmp/x.png
extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path := "/tmp/aerostorm_shot.png"
	if not args.is_empty():
		path = args[0]
	var img := Image.load_from_file(path)
	if img == null:
		print("INSPECT: cannot load %s" % path)
		quit(1)
		return
	print("INSPECT %s %dx%d" % [path, img.get_width(), img.get_height()])
	var hist: Dictionary = {}
	for y in range(0, img.get_height(), 3):
		for x in range(0, img.get_width(), 3):
			var c := img.get_pixel(x, y)
			var key := Color(c.r8, c.g8, c.b8).to_html(false)
			hist[key] = int(hist.get(key, 0)) + 1
	var top: Array = []
	for key: String in hist:
		top.append([key, hist[key]])
	top.sort_custom(func(a, b): return a[1] > b[1])
	var line := ""
	for i in mini(10, top.size()):
		line += "#%s:%d " % [top[i][0], top[i][1]]
	print("TOP: %s" % line)
	var cols := 96
	var rows := 40
	var ramp := " .,:;+=xX#%@"
	for ry in rows:
		var s := ""
		for rx in cols:
			var x := int(float(rx) / cols * img.get_width())
			var y := int(float(ry) / rows * img.get_height())
			var c := img.get_pixel(x, y)
			var lum := 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
			var idx := int(clampf(lum, 0.0, 1.0) * 15.0)
			s += ramp[clampi(idx, 0, ramp.length() - 1)]
		print(s)
	quit(0)