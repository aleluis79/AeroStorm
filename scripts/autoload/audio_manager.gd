## Streams SFX and music from res://assets/audio. Everything is optional:
## a missing file is skipped, so the game runs before audio exists.
extends Node

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"

var _sfx_streams: Dictionary = {}
var _music: AudioStreamPlayer
var _current_track := ""
var muted := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.bus = &"Master"
	add_child(_music)

func play_sfx(sfx_name: String, volume_db := 0.0, pitch := 1.0) -> void:
	if muted:
		return
	var stream := _get_sfx(sfx_name)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func play_music(track: String) -> void:
	if _current_track == track and _music.playing:
		return
	_current_track = track
	var path := MUSIC_DIR + track + ".wav"
	if not ResourceLoader.exists(path):
		_music.stop()
		return
	_music.stream = load(path)
	if _music.stream is AudioStreamWAV:
		var wav: AudioStreamWAV = _music.stream
		var sample_bytes := 1 if wav.format == AudioStreamWAV.FORMAT_8_BITS else 2
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = wav.data.size() / sample_bytes
	_music.volume_db = -6.0
	_music.play()

func stop_music() -> void:
	_current_track = ""
	_music.stop()

func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)

func _get_sfx(sfx_name: String) -> AudioStream:
	if _sfx_streams.has(sfx_name):
		return _sfx_streams[sfx_name]
	var path := SFX_DIR + sfx_name + ".wav"
	if not ResourceLoader.exists(path):
		return null
	var stream: AudioStream = load(path)
	_sfx_streams[sfx_name] = stream
	return stream