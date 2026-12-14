## Loads an Aseprite-style sheet JSON (pixelfx format) into AtlasTextures
## and builds ready-to-use SpriteFrames. Used for pixelfx VFX sheets and for
## the generated entity sheets (player, enemies, boss, pickups).
class_name FxSheet
extends RefCounted

var id := ""
var texture: Texture2D
var fps := 30.0
var loop := false
var pivot := Vector2.ZERO
var frame_size := Vector2.ZERO
## Offset that centers the frame content on the node (AnimatedSprite2D draws
## frames centered; pixelfx content is not always centered in its box).
var center_offset := Vector2.ZERO
## animation name -> frames (each entry: {atlas: AtlasTexture, duration: float})
var anims: Dictionary = {}

func frames_ok() -> bool:
	return not anims.is_empty()
## cached SpriteFrames built from anims
var _sprite_frames: SpriteFrames

static func load_sheet(json_path: String, png_path: String) -> FxSheet:
	var sheet := FxSheet.new()
	var text := FileAccess.get_file_as_string(json_path)
	if text.is_empty():
		push_warning("FxSheet: missing %s" % json_path)
		return sheet
	var data: Variant = JSON.parse_string(text)
	if not (data is Dictionary):
		push_warning("FxSheet: bad JSON in %s" % json_path)
		return sheet
	var dict: Dictionary = data
	var meta: Dictionary = dict.get("meta", {})
	var pixelfx: Dictionary = meta.get("pixelfx", {})
	sheet.id = json_path.get_file().get_basename()
	sheet.texture = load(png_path)
	if sheet.texture == null:
		push_warning("FxSheet: missing texture %s" % png_path)
		return sheet
	sheet.fps = float(pixelfx.get("fps", 30))
	sheet.loop = bool(pixelfx.get("loop", false))
	var pv: Variant = pixelfx.get("pivot", null)
	if pv is Array and pv.size() == 2:
		sheet.pivot = Vector2(float(pv[0]), float(pv[1]))
	var fs: Variant = pixelfx.get("frameSize", null)
	if fs is Array and fs.size() == 2:
		sheet.frame_size = Vector2(float(fs[0]), float(fs[1]))
	elif not (dict.get("frames", []) as Array).is_empty():
		var fr: Dictionary = (dict["frames"] as Array)[0]
		sheet.frame_size = Vector2(float(fr["frame"]["w"]), float(fr["frame"]["h"]))

	var frames_arr: Array = dict.get("frames", [])
	sheet.center_offset = _compute_center_offset(sheet, frames_arr)
	var tags: Array = meta.get("frameTags", [])
	# Group frames into animations by tag; untagged sheets get one "default".
	if tags.is_empty():
		sheet.anims["default"] = _collect_frames(frames_arr, 0, frames_arr.size())
	else:
		for tag: Dictionary in tags:
			var from := int(tag.get("from", 0))
			var to := int(tag.get("to", frames_arr.size() - 1))
			sheet.anims[String(tag["name"])] = _collect_frames(frames_arr, from, to + 1)
	return sheet

## Centroid of frame 0's opaque pixels, converted to the offset that places it
## at the node origin. Returns ZERO when the frame or image is unreadable.
static func _compute_center_offset(sheet: FxSheet, frames_arr: Array) -> Vector2:
	if frames_arr.is_empty() or sheet.texture == null or sheet.frame_size == Vector2.ZERO:
		return Vector2.ZERO
	var box: Dictionary = (frames_arr[0] as Dictionary)["frame"]
	var img: Image = sheet.texture.get_image()
	if img == null:
		return Vector2.ZERO
	var x0 := int(box.get("x", 0))
	var y0 := int(box.get("y", 0))
	var x1 := mini(x0 + int(box.get("w", 0)), img.get_width())
	var y1 := mini(y0 + int(box.get("h", 0)), img.get_height())
	var tot := 0.0
	var cx := 0.0
	var cy := 0.0
	for y in range(y0, y1):
		for x in range(x0, x1):
			var a: float = img.get_pixel(x, y).a
			if a > 0.03:
				tot += a
				cx += x * a
				cy += y * a
	if tot <= 0.0:
		return Vector2.ZERO
	var centroid_local := Vector2(cx / tot, cy / tot) - Vector2(x0, y0)
	return sheet.frame_size * 0.5 - centroid_local

static func _collect_frames(frames_arr: Array, from: int, to: int) -> Array:
	var out: Array = []
	for i in range(from, mini(to, frames_arr.size())):
		var fr: Dictionary = frames_arr[i]
		var box: Dictionary = fr["frame"]
		var atlas := AtlasTexture.new()
		atlas.region = Rect2(float(box["x"]), float(box["y"]), float(box["w"]), float(box["h"]))
		out.append({"atlas": atlas, "duration": float(fr.get("duration", 33)) / 1000.0})
	return out

## Total duration in seconds of one playthrough of an animation (first by default).
func anim_duration(anim_name := "") -> float:
	var key := anim_name
	if key.is_empty():
		var names := anims.keys()
		if names.is_empty():
			return 0.0
		key = String(names[0])
	if not anims.has(key):
		return 0.0
	var total := 0.0
	for entry: Dictionary in anims[key]:
		total += float(entry.get("duration", 0.033))
	# One-shots are time-scaled to MAX_ONE_SHOT (see build_sprite_frames),
	# so the effective duration is the capped one.
	if not loop and total > MAX_ONE_SHOT:
		return MAX_ONE_SHOT
	return total

## Gameplay feel cap: pixelfx sheets can run for seconds (big_explosion is
## 217 frames ~ 7s); explosions must read as a punch, not a burn. One-shots
## are time-scaled down to MAX_ONE_SHOT seconds; loops keep native speed.
## 2.0s keeps big_explosion readable (~108fps source over a 60Hz display)
## while still cutting its native 7.2s burn by ~72%.
const MAX_ONE_SHOT := 2.0

## Builds (and caches) SpriteFrames covering every animation in the sheet.
func build_sprite_frames() -> SpriteFrames:
	if _sprite_frames != null:
		return _sprite_frames
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim_name: String in anims:
		var entries: Array = anims[anim_name]
		if entries.is_empty():
			continue
		# Animations default to loop=true; one-shots must not loop or
		# animation_finished never fires and they only die via the watchdog.
		sf.add_animation(anim_name)
		sf.set_animation_loop(anim_name, loop)
		var total := 0.0
		for entry: Dictionary in entries:
			total += float(entry.get("duration", 0.033))
		# set_animation_speed takes a MULTIPLIER over native frame speed
		# (1.0 = as authored), not frames per second: compressing a 7.2s
		# sheet into MAX_ONE_SHOT seconds means speed = total / MAX.
		var speed := 1.0
		if not loop and total > MAX_ONE_SHOT:
			speed = total / MAX_ONE_SHOT
		sf.set_animation_speed(anim_name, speed)
		for entry: Dictionary in entries:
			var atlas: AtlasTexture = entry["atlas"]
			atlas.atlas = texture
			sf.add_frame(anim_name, atlas, float(entry["duration"]))
	_sprite_frames = sf
	return sf