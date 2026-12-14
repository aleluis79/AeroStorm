## Headless sprite generator: paints every entity sheet from character maps
## into res://assets/sprites/ as PNG + Aseprite-style JSON (FxSheet format).
## Run: godot --headless --path . --script res://tools/gen_sprites.gd
extends SceneTree

const PAL := {
	"K": Color8(10, 14, 34),
	"B": Color8(27, 42, 107),
	"b": Color8(42, 92, 255),
	"C": Color8(65, 240, 255),
	"c": Color8(168, 251, 255),
	"W": Color8(255, 255, 255),
	"G": Color8(138, 147, 176),
	"g": Color8(74, 85, 120),
	"O": Color8(255, 154, 60),
	"Y": Color8(255, 225, 77),
	"R": Color8(255, 60, 90),
	"r": Color8(168, 31, 61),
	"M": Color8(196, 77, 255),
	"E": Color8(53, 255, 154),
	"e": Color8(14, 143, 90),
	"P": Color8(122, 77, 255),
	"S": Color8(216, 220, 232),
}

const PLAYER_A := [
	".......WW.......",
	"......WCCW......",
	"......WCCW......",
	".....CWCCWC.....",
	".....CWCCWC.....",
	"....GCWCCWCG....",
	".G..GCWCCWCG..G.",
	".GG.GCWCCWCG.GG.",
	".GGGCWWCCWWCGGG.",
	".GGGCWCCCCWCGGG.",
	"..GGCWCCCCWCGG..",
	"...GCWCCCCWCG...",
	"....GCBBBBBG....",
	".....OB...BO....",
	"....OYY...YYO...",
	".....Y.....Y....",
]
const PLAYER_B := [
	".......WW.......",
	"......WCCW......",
	"......WCCW......",
	".....CWCCWC.....",
	".....CWCCWC.....",
	"....GCWCCWCG....",
	".G..GCWCCWCG..G.",
	".GG.GCWCCWCG.GG.",
	".GGGCWWCCWWCGGG.",
	".GGGCWCCCCWCGGG.",
	"..GGCWCCCCWCGG..",
	"...GCWCCCCWCG...",
	"....GCBBBBBG....",
	".....OB...BO....",
	"......Y...Y.....",
	"................",
]

const DRONE_A := [
	"....KKKK....",
	"...KGGGGK...",
	"..KGCWWCGK..",
	".KGCWCCWCGK.",
	".KGCCCCCCGK.",
	"KGGKGGGGKGGK",
	"KGK..KK..KGK",
	"KGK......KGK",
	".K........K.",
	"..K......K..",
	"...K....K...",
	"............",
]
const DRONE_B := [
	"....KKKK....",
	"...KGGGGK...",
	"..KGCWWCGK..",
	".KGCWCCWCGK.",
	".KGCCCCCCGK.",
	"KGGKGGGGKGGK",
	".GK..KK..KG.",
	".GK......KG.",
	"..K......K..",
	"...K....K...",
	"....K..K....",
	"............",
]

const WEAVER_A := [
	"......KK......",
	".....KMMK.....",
	".....KWMMK....",
	"....KMWWWMMK..",
	"...KMMWCWMMK..",
	"..KMMMMWMMMMK.",
	".KMMKMMMMKMMMK",
	".KGK.MMMK.KGK.",
	".KK..KMMK..KK.",
	"......KK......",
	".....KOOK.....",
	".....KYYK.....",
	"......KK......",
	"..............",
]
const WEAVER_B := [
	"......KK......",
	".....KMMK.....",
	".....KWMMK....",
	"....KMWWWMMK..",
	"...KMMWCWMMK..",
	"..KMMMMWMMMMK.",
	".KMMKMMMMKMMMK",
	".KGK.MMMK.KGK.",
	".KK..KMMK..KK.",
	"......KK......",
	"......OK......",
	"......YK......",
	"......KK......",
	"..............",
]

const KAMIKAZE_A := [
	".....RR.....",
	"....KRRK....",
	"....KWWR....",
	"...KWRWRK...",
	"...KWRRWK...",
	"..KKWRRWKK..",
	".KRKWWWWKRK.",
	".KRK.WW.KRK.",
	".KRK.KK.KRK.",
	"..K..KK..K..",
	".....YY.....",
	".....YY.....",
]

const GUNSHIP_A := [
	"....KKKKKKKK....",
	"...KEEEEEEEEEK...",
	"..KEEGGGGGGEEK..",
	".KEGGECCWCGGKE.",
	"KEGGGECWCWCEGGKE",
	"KEGKGGGGGGGGKGEK",
	"KEGGKKGGGGKKGGKE",
	".KEGGK.KKKK.KGGE",
	".KEEGK..KK..KEEK",
	"..KEEK..KK..KEEK",
	"...KEK..KK..KEK.",
	"....K...KK...K..",
	"................",
	"................",
]
const GUNSHIP_B := [
	"....KKKKKKKK....",
	"...KEEEEEEEEEK...",
	"..KEEGGGGGGEEK..",
	".KEGGECCWCGGKE.",
	"KEGGGECWCWCEGGKE",
	"KEGKGGGGGGGGKGEK",
	"KEGGKKGGGGKKGGKE",
	".KEGGK.KKKK.KGGE",
	".KEEGK..KK..KEEK",
	"..KEEK..KK..KEEK",
	"...KEK..KK..KEK.",
	"....K...KK...K..",
	"................",
	"................",
]

const BOMBER_A := [
	".....KKKKKKKK.....",
	"....KROOOOOORK....",
	"...KROOYYYYOORK...",
	"..KROOYYWWYYOORK..",
	".KROOOYWWWWYOOORK.",
	"KROOOOYWWWWYOOOORK",
	"KROKKOOYWWYOOKKORK",
	"KROK.KOOYYOOK.KORK",
	"KROK..KOOOK..KORK.",
	".KRK...KK...KRK...",
	"..KK...KK...KK....",
	"..................",
]

const PU_POWER_A := [
	"....KKKK....",
	"..KKYYYYKK..",
	".KYYWWWWYYK.",
	"KYYWWKKWWYYK",
	"KYWWK..KWWYK",
	"KYWWK..WWKYK",
	"KYWWKK..KKWK",
	"KYYWWKKKKWWK",
	".KYYWWWWYYK.",
	"..KKYYYYKK..",
	"....KKKK....",
	"............",
]
const PU_BOMB_A := [
	".....KK.....",
	"....KYYK....",
	"...KK..K....",
	"..KKEEEKK...",
	".KEEEWWEEEK.",
	".KEEWEEEKEK.",
	".KEEEEEEEK..",
	".KEeEEEEeK..",
	"..KEeeeeEK..",
	"...KKKKKK...",
	"............",
	"............",
]
const PU_GEM_A := [
	"....KKKK....",
	"...KCCWWK...",
	"..KCWWWWCK..",
	".KCWWCCWWCK.",
	"KCWWCCCCWWCK",
	"KCWCCCCCCWCK",
	"KCCCCCCCCCCK",
	".KCWCCCCCCCK",
	"..KCWWWWCK..",
	"...KCCCCCK..",
	"....KKKK....",
	"............",
]

const BULLET_PLAYER_A := [
	".WW.",
	"WCCW",
	"WCCW",
	"WCCW",
	"WCCW",
	".CC.",
	".CC.",
	"..C.",
]
const BULLET_ENEMY_A := [
	".KKKK.",
	"KRRRRK",
	"KRWWRK",
	"KRWWRK",
	"KRRRRK",
	".KKKK.",
]
const BULLET_HEAVY_A := [
	"..KKKK..",
	".KOOOOK.",
	"KOYYYYOK",
	"KOWWWWOK",
	"KOWWWWOK",
	"KOYYYYOK",
	".KOOOOK.",
	"..KKKK..",
]
const MISSILE_A := [
	"..WW..",
	"..WW..",
	".WRRW.",
	".WRRW.",
	".WRRW.",
	".WGGW.",
	".WGGW.",
	".KOOK.",
	"..YY..",
	"..OO..",
	"...Y..",
	"......",
]
const MISSILE_B := [
	"..WW..",
	"..WW..",
	".WRRW.",
	".WRRW.",
	".WRRW.",
	".WGGW.",
	".WGGW.",
	".KOOK.",
	"..OO..",
	"......",
	"......",
	"......",
]

func _initialize() -> void:
	var dir := "res://assets/sprites/"
	DirAccess.make_dir_recursive_absolute(dir)
	_sheet(dir, "player", [PLAYER_A, PLAYER_B], 16, 16, "fly", 10, true)
	_sheet(dir, "drone", [DRONE_A, DRONE_B], 12, 12, "fly", 8, true)
	_sheet(dir, "weaver", [WEAVER_A, WEAVER_B], 14, 14, "fly", 8, true)
	_sheet(dir, "kamikaze", [KAMIKAZE_A], 12, 12, "fly", 1, false)
	_sheet(dir, "gunship", [GUNSHIP_A, GUNSHIP_B], 16, 14, "fly", 6, true)
	_sheet(dir, "bomber", [BOMBER_A], 18, 12, "fly", 1, false)
	_sheet(dir, "boss", [_boss_frame(0), _boss_frame(1)], 48, 30, "fly", 8, true)
	_sheet(dir, "bullet_player", [BULLET_PLAYER_A], 4, 8, "fly", 1, false)
	_sheet(dir, "bullet_enemy", [BULLET_ENEMY_A], 6, 6, "fly", 1, false)
	_sheet(dir, "bullet_heavy", [BULLET_HEAVY_A], 8, 8, "fly", 1, false)
	_sheet(dir, "bullet_missile", [MISSILE_A, MISSILE_B], 6, 12, "fly", 12, true)
	_sheet(dir, "pu_power", [PU_POWER_A], 12, 12, "fly", 1, false)
	_sheet(dir, "pu_bomb", [PU_BOMB_A], 12, 12, "fly", 1, false)
	_sheet(dir, "pu_gem", [PU_GEM_A], 12, 12, "fly", 1, false)
	print("sprites: done")
	quit(0)

func _sheet(dir: String, id: String, maps: Array, fw: int, fh: int, anim: String, fps: int, loop: bool) -> void:
	var n := maps.size()
	var img := Image.create(fw * n, fh, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for fi in n:
		var frame_variant: Variant = maps[fi]
		if frame_variant is Image:
			var src: Image = frame_variant
			img.blit_rect(src, Rect2i(0, 0, src.get_width(), src.get_height()), Vector2i(fi * fw, 0))
			continue
		var map: Array = maps[fi]
		for y in mini(map.size(), fh):
			var row: String = map[y]
			if row.length() < fw:
				row += ".".repeat(fw - row.length())
			elif row.length() > fw:
				row = row.substr(0, fw)
			for x in fw:
				var ch := row[x]
				if ch == "." or not PAL.has(ch):
					continue
				img.set_pixel(fi * fw + x, y, PAL[ch])
	img.save_png(dir + id + ".png")
	var frames_json: Array = []
	for i in n:
		frames_json.append({"frame": {"x": i * fw, "y": 0, "w": fw, "h": fh}, "duration": int(1000.0 / fps)})
	var data := {
		"frames": frames_json,
		"meta": {
			"image": id + ".png",
			"frameTags": [{"name": anim, "from": 0, "to": n - 1}],
			"pixelfx": {"fps": fps, "loop": loop, "pivot": [fw * 0.5, fh * 0.5], "frameSize": [fw, fh]},
		},
	}
	var f := FileAccess.open(dir + id + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()

## Procedural boss hull: symmetric profile + cockpit + flickering engines.
func _boss_frame(flick: int) -> Image:
	var w := 48
	var h := 30
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var profile := [3, 7, 11, 15, 19, 22, 24, 24, 23, 21, 19, 17, 15, 13, 12, 11, 10, 9, 8, 7, 6, 5, 5, 4, 4, 3, 3, 2, 2, 1]
	for y in h:
		var hw: int = profile[y]
		for x in range(24 - hw, 24 + hw):
			var edge := hw - absi(x - 24) + 1
			var col: Color
			if edge <= 2:
				col = PAL["K"]
			elif y < 6:
				col = PAL["g"]
			elif y < 20:
				col = PAL["B"] if edge > 6 else PAL["g"]
			else:
				col = PAL["K"]
			img.set_pixel(x, y, col)
	# wing tips
	for y in range(4, 10):
		var lx: int = 24 - profile[y] - 1
		var rx: int = 24 + profile[y]
		if lx >= 0:
			img.set_pixel(lx, y, PAL["R"])
		if rx < w:
			img.set_pixel(rx, y, PAL["R"])
	# cockpit
	for y in range(6, 11):
		var cw := 4 - absi(y - 8)
		for x in range(24 - cw, 24 + cw):
			img.set_pixel(x, y, PAL["C"] if (x + y) % 2 == 0 else PAL["c"])
	# core lights
	img.set_pixel(20, 14, PAL["M"])
	img.set_pixel(27, 14, PAL["M"])
	# engines
	var flame := 3 if flick == 0 else 1
	for y in range(24, 24 + flame):
		for x in range(20, 23):
			img.set_pixel(x, y, PAL["Y"] if flick == 0 else PAL["O"])
			img.set_pixel(x + 5, y, PAL["Y"] if flick == 0 else PAL["O"])
	return img