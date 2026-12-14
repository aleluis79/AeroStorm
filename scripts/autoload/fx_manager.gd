## Autoload: spawns and pools FX players for every pixelfx / generated sheet.
## Usage: FxManager.spawn("plasma_explosion", pos) or with options
## {scale, rotation, z_index}. Returns the FxPlayer (null if the sheet is
## missing) so owners can steer or stop looping effects.
extends Node

const FX_DIR := "res://assets/fx/"
const MAX_ACTIVE := 96

var _sheets: Dictionary = {}          # id -> FxSheet
var _pool: Dictionary = {}            # id -> Array[FxPlayer] (released)
var _active: Array[FxPlayer] = []
var _die_at: Dictionary = {}          # FxPlayer -> seconds when it must be freed

func _process(_delta: float) -> void:
	if _active.is_empty():
		return
	var now := Time.get_ticks_msec() / 1000.0
	for p: FxPlayer in _active.duplicate():
		if not is_instance_valid(p):
			_active.erase(p)
			_die_at.erase(p)
			continue
		var deadline: Variant = _die_at.get(p)
		if deadline == null:
			# Looping effects are owned by their spawner; the watchdog only
			# guards one-shots, so a missing deadline means "leave it alone".
			continue
		if now >= float(deadline):
			# Watchdog: one-shots must never outlive their animation even if
			# animation_finished ever fails to fire (paused trees, stolen nodes).
			p.stop_and_release()
			_active.erase(p)
			_die_at.erase(p)

func _ready() -> void:
	# Pooled FxPlayers are children: PAUSABLE freezes in-flight effects while
	# the tree is paused instead of letting them animate behind the overlay.
	process_mode = Node.PROCESS_MODE_PAUSABLE

func sheet(sheet_id: String) -> FxSheet:
	if _sheets.has(sheet_id):
		return _sheets[sheet_id]
	var json_path := FX_DIR + sheet_id + ".json"
	var png_path := FX_DIR + sheet_id + ".png"
	var s: FxSheet = null
	if ResourceLoader.exists(json_path) and ResourceLoader.exists(png_path):
		s = FxSheet.load_sheet(json_path, png_path)
		if s.frames_ok():
			_sheets[sheet_id] = s
		else:
			s = null
	else:
		push_warning("FxManager: sheet '%s' not found" % sheet_id)
	_sheets[sheet_id] = s if s != null else FxSheet.new()  # cache the miss
	return _sheets[sheet_id]

func spawn(sheet_id: String, pos: Vector2, opts: Dictionary = {}) -> FxPlayer:
	var s := sheet(sheet_id)
	if s == null or not s.frames_ok():
		return null
	var p := _acquire(sheet_id)
	if p == null:
		return null
	p.setup(s)
	p.z_index = int(opts.get("z_index", 10))
	p.play_at(pos, opts.get("scale", Vector2.ONE), float(opts.get("rotation", 0.0)))
	_active.append(p)
	if not s.loop:
		var dur := s.anim_duration()
		if dur > FxSheet.MAX_ONE_SHOT:
			dur = FxSheet.MAX_ONE_SHOT
		_die_at[p] = Time.get_ticks_msec() / 1000.0 + dur + 0.5
	else:
		_die_at.erase(p)
	return p

## Spawns several one-shots with a per-instance delay handled by the caller.
func spawn_many(sheet_id: String, positions: Array, opts: Dictionary = {}) -> void:
	for pos: Vector2 in positions:
		spawn(sheet_id, pos, opts)

func _acquire(sheet_id: String) -> FxPlayer:
	var pool: Array = _pool.get(sheet_id, [])
	while not pool.is_empty():
		var p: FxPlayer = pool.pop_back()
		if is_instance_valid(p) and not p.is_in_use():
			return p
	# Steal the oldest active player when the cap is hit.
	if _active.size() >= MAX_ACTIVE:
		var oldest: FxPlayer = _active.pop_front()
		if is_instance_valid(oldest):
			oldest.stop_and_release()
	var p2 := FxPlayer.new()
	p2.finished_playing.connect(_on_finished.bind(p2, sheet_id))
	add_child(p2)
	return p2

func _on_finished(p: FxPlayer, sheet_id: String) -> void:
	if not is_instance_valid(p):
		return
	_active.erase(p)
	_die_at.erase(p)
	var pool: Array = _pool.get(sheet_id, [])
	pool.append(p)
	_pool[sheet_id] = pool

func clear_all() -> void:
	for p: FxPlayer in _active.duplicate():
		if is_instance_valid(p):
			p.stop_and_release()
			_active.erase(p)
	_die_at.clear()