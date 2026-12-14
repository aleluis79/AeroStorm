## Prints what the GAME actually loads for each music track: the imported
## resource length, not the file on disk. Stale .godot/imported caches make
## the game play an old version of a regenerated wav.
extends SceneTree
func _initialize() -> void:
	for track in ["stage1", "title"]:
		var res: Resource = ResourceLoader.load("res://assets/audio/music/%s.wav" % track)
		if res is AudioStreamWAV:
			var wav := res as AudioStreamWAV
			print("MUSIC %s length=%.1fs loop=%s bytes=%d" % [track, wav.get_length(), wav.loop_mode, wav.data.size()])
		else:
			print("MUSIC %s not a wav: %s" % [track, str(res)])
	quit()
