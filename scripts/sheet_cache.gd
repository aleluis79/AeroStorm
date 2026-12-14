## Static cache of SpriteFrames built from sheet folders, so entities and
## bullets never rebuild atlas textures. Covers res://assets/fx (pixelfx)
## and res://assets/sprites (generated entity sheets).
class_name SheetCache
extends RefCounted

static var _cache: Dictionary = {}

static func get_frames(sheet_id: String, dir := "res://assets/fx/") -> SpriteFrames:
	var key := dir + sheet_id
	if _cache.has(key):
		return _cache[key]
	var sf: SpriteFrames = null
	var json_path := dir + sheet_id + ".json"
	var png_path := dir + sheet_id + ".png"
	if ResourceLoader.exists(json_path) and ResourceLoader.exists(png_path):
		var sheet := FxSheet.load_sheet(json_path, png_path)
		if sheet.frames_ok():
			sf = sheet.build_sprite_frames()
	_cache[key] = sf
	return sf

## First frame of a sheet as a standalone texture (for static Sprite2D use).
static func get_static(sheet_id: String, dir := "res://assets/fx/") -> AtlasTexture:
	var sf := get_frames(sheet_id, dir)
	if sf == null:
		return null
	var names := sf.get_animation_names()
	if names.is_empty():
		return null
	return sf.get_frame_texture(names[0], 0) as AtlasTexture