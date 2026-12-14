extends SceneTree
## Blob analyser: connected components of bright pixels in a screenshot.
## Prints centroid/size per blob so patterns (rows, streams, clusters) can be
## identified without vision. Usage: --script res://tools/probe_blob.gd -- file.png

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path := "/tmp/shot_user.png"
	if not args.is_empty():
		path = args[0]
	var img := Image.load_from_file(path)
	if img == null:
		print("BLOB: cannot load ", path)
		quit(1)
		return
	var w := img.get_width()
	var h := img.get_height()
	var seen := {}
	var blobs: Array[Dictionary] = []
	var stack: Array[Vector2i] = []
	for y in h:
		for x in w:
			var k := Vector2i(x, y)
			if seen.has(k):
				continue
			if img.get_pixel(x, y).get_luminance() <= 0.45:
				seen[k] = true
				continue
			# flood fill
			var comp: Array[Vector2i] = []
			stack.clear()
			stack.push_back(k)
			seen[k] = true
			while not stack.is_empty():
				var p: Vector2i = stack.pop_back()
				comp.push_back(p)
				var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
				for d in dirs:
					var q: Vector2i = p + d
					if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
						continue
					if seen.has(q):
						continue
					seen[q] = true
					if img.get_pixel(q.x, q.y).get_luminance() > 0.45:
						stack.push_back(q)
			if comp.size() < 4:
				continue
			var sx := 0
			var sy := 0
			var cr := 0.0
			var cg := 0.0
			var cb := 0.0
			var minx := 99999
			var maxx := -1
			var miny := 99999
			var maxy := -1
			for p in comp:
				sx += p.x
				sy += p.y
				var px := img.get_pixel(p.x, p.y)
				cr += px.r
				cg += px.g
				cb += px.b
				minx = mini(minx, p.x)
				maxx = maxi(maxx, p.x)
				miny = mini(miny, p.y)
				maxy = maxi(maxy, p.y)
			blobs.push_back({"n": comp.size(), "c": Vector2(float(sx) / comp.size(), float(sy) / comp.size()), "b": Rect2(minx, miny, maxx - minx + 1, maxy - miny + 1), "col": Vector3(cr, cg, cb) / float(comp.size())})
	blobs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["c"] as Vector2).x < (b["c"] as Vector2).x)
	print("BLOB img=", w, "x", h, " blobs=", blobs.size())
	for b in blobs:
		var c: Vector2 = b["c"]
		var r: Rect2 = b["b"]
		var col: Vector3 = b["col"]
		print("BLOB n=%d c=(%.0f,%.0f) size=%dx%d aspect=%.2f col=(%.2f,%.2f,%.2f)" % [b["n"], c.x, c.y, r.size.x, r.size.y, float(r.size.x) / maxf(r.size.y, 1.0), col.x, col.y, col.z])
	quit(0)