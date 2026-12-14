extends SceneTree
## Fullscreen reality probe: requests each window mode and reports the ACTUAL
## window geometry (XWayland under mutter may ignore X11 fullscreen hints
## while still reporting the mode as changed).

func _size() -> String:
	var s := DisplayServer.window_get_size()
	var p := DisplayServer.window_get_position()
	return "size=%s pos=%s" % [s, p]


func _initialize() -> void:
	print("FS screen=", DisplayServer.screen_get_size(), " mode=", DisplayServer.window_get_mode())
	print("FS windowed: ", _size())
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	for _i in 30:
		await physics_frame
	print("FS after FULLSCREEN request: mode=", DisplayServer.window_get_mode(), " ", _size())
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	for _i in 30:
		await physics_frame
	print("FS after MAXIMIZED request: mode=", DisplayServer.window_get_mode(), " ", _size())
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	for _i in 30:
		await physics_frame
	print("FS after BORDERLESS+MAX: mode=", DisplayServer.window_get_mode(), " ", _size())
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
	for _i in 10:
		await physics_frame
	print("FS restored: ", _size())
	print("PROBE: OK")
	quit(0)