## Headless gameplay smoke: boots Main, starts a run, fast-forwards to the
## boss, kills it and checks the stage advances. Exits 1 on any error.
## Autoloads are reached through the root node: in --script mode their
## identifiers are not resolvable at parse time.
extends SceneTree

var failed := 0
var quit_calls := 0

func _on_quit() -> void:
	quit_calls += 1

## Feeds a key straight into Main's handler: in headless runs the OS input
## pipeline is not exercised (probe_keys covers it with a display), and
## calling the handler keeps the assert about *our* gating logic.
func _press_key(main: Node, physical: int) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = physical
	ev.pressed = true
	main.call("_unhandled_input", ev)
	for _i in 3:
		await physics_frame

func _initialize() -> void:
	await run()
	print("SMOKE: %s" % ("OK" if failed == 0 else "FAILED"))
	quit(1 if failed > 0 else 0)

func check(cond: bool, msg: String) -> void:
	if not cond:
		failed += 1
		print("FAIL: %s" % msg)

func gs() -> Node:
	return root.get_node("GameState")

func run() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	var main: Node = scene.instantiate()
	root.add_child(main)
	for _i in 3:
		await physics_frame
	# FX lifecycle in a quiet scene (title state: no enemies, so pooled
	# players cannot be recycled by gameplay and mask the assertion).
	var fxm: Node = root.get_node("FxManager")
	var spark: Node = fxm.call("spawn", "hit_spark", Vector2(60.0, 120.0))
	var shield: Node = fxm.call("spawn", "divine_shield", Vector2(100.0, 320.0))
	for _i in 90:
		await physics_frame
	check(not (spark as FxPlayer).is_in_use(), "one-shot spark releases itself after its animation")
	check((shield as FxPlayer).is_in_use(), "looping shield keeps spinning while owned")
	(shield as FxPlayer).stop_and_release()
	for _i in 4:
		await physics_frame
	check(not (shield as FxPlayer).is_in_use() and not fxm._active.has(shield), "shield releases on demand")
	# Long sheets are time-capped: big_explosion (217 frames) must finish in
	# ~2s and hide itself on release (no frozen residue on screen).
	var boom: Node = fxm.call("spawn", "big_explosion", Vector2(200.0, 200.0))
	for _i in 150:
		await physics_frame
	check(not (boom as FxPlayer).is_in_use(), "big_explosion capped to MAX_ONE_SHOT")
	check(not (boom as FxPlayer).visible, "released one-shot hides itself (no frozen frame)")
	main.call("_start_run")
	# Sample instead of checking the 10s mark: the player's autofire may have
	# cleared every spawned enemy by then (seed-dependent flake).
	var saw_enemies := false
	for _i in 600:
		if not get_nodes_in_group("enemies").is_empty():
			saw_enemies = true
		await physics_frame
	var enemies := get_nodes_in_group("enemies")
	check(saw_enemies, "enemies spawned within 10s")
	var bullets := get_nodes_in_group("player_bullets")
	check(not bullets.is_empty(), "player autofire spawns bullets")
	# Pause must actually freeze the world: main is PROCESS_MODE_ALWAYS and
	# process_mode is inherited, so every world container must be PAUSABLE.
	var player_ref: Node = get_nodes_in_group("player")[0]
	main.call("_set_paused", true)
	for _i in 3:
		await physics_frame
	check(paused, "pause sets the tree paused")
	var frozen_player: Vector2 = player_ref.position
	var frozen_enemy: Vector2 = enemies[0].position
	for _i in 30:
		await physics_frame
	check(player_ref.position == frozen_player, "pause freezes the player")
	check(enemies[0].position == frozen_enemy, "pause freezes enemies")
	main.call("_set_paused", false)
	for _i in 10:
		await physics_frame
	check(enemies[0].position != frozen_enemy, "resume unfreezes enemies")
	var state: Node = gs()
	check(int(state.get("score_system").score) >= 0, "score system alive")
	# Fast-forward to the boss event.
	state.set("run_time", WaveGenerator.stage_duration(1) - 0.5)
	for _i in 120:
		await physics_frame
	var bosses := get_nodes_in_group("boss")
	check(not bosses.is_empty(), "boss spawned at end of timeline")
	var boss_ref: Node = null
	if not bosses.is_empty():
		boss_ref = bosses[0]
		for _i in 400:
			if int(boss_ref.get("state")) == 1:
				break
			await physics_frame
		check(int(boss_ref.get("state")) == 1, "boss reaches FIGHT state")
		# The expanding ring (true-horizontal star sweeps) was removed: drive
		# the pattern cycle directly and assert nothing flies near-horizontal.
		# The fan's 63-degree edges are diagonal by design and must pass.
		var sample_player := get_first_node_in_group("player") as Node
		if sample_player != null:
			sample_player.set("_invuln_timer", 10.0)  # extra patterns must not hurt
		for old in get_nodes_in_group("enemy_bullets"):
			old.queue_free()
		var horizontal_seen := false
		for _i in 3:
			boss_ref.call("_run_pattern")
			for _j in 2:
				await physics_frame
			for b in get_nodes_in_group("enemy_bullets"):
				# Only boss-spawned bullets (they spawn at the boss body);
				# waves keep spawning enemies, whose aimed shots are not ours.
				if (b.position - boss_ref.global_position).length() > 48.0:
					continue
				var v: Vector2 = b.velocity
				if absf(v.x) > absf(v.y) * 2.0:
					horizontal_seen = true
		check(not horizontal_seen, "boss pattern cycle has no near-horizontal bullets (ring removed)")
		if sample_player != null:
			sample_player.set("_invuln_timer", 0.0)
		boss_ref.call("take_damage", 99999.0, false)
	var t0 := 0.0
	for _i in 300:
		if int(state.get("stage")) == 2:
			t0 = float(state.get("run_time"))
			break
		await physics_frame
	check(int(state.get("stage")) == 2, "stage advanced to 2 after boss death (got %d)" % int(state.get("stage")))
	# Stage timelines are stage-relative but GameState.run_time is the whole
	# run: without the per-stage offset every stage-2 event (boss included)
	# dispatches in the first frame. The first wave lands at stage time
	# 1.4s, so 50 frames (~0.83s) after entry the field must still be empty.
	for _i in 50:
		await physics_frame
	check(get_nodes_in_group("enemies").is_empty(), "stage 2 paces its first wave (no one-frame flood)")
	check(t0 > 0.0, "stage transition observed while sampling")
	check(not is_instance_valid(boss_ref), "boss removed after death")
	if is_instance_valid(boss_ref):
		print("DEBUG boss state=%s hp=%s tree=%s" % [str(boss_ref.get("state")), str(boss_ref.get("hp")), str(boss_ref.is_inside_tree())])
	# Player death path.
	var player := get_first_node_in_group("player") as Node
	check(player != null, "player exists")
	if player != null:
		# Death path is seed-dependent (leftover lives from the fight,
		# leftover spawn invulnerability): normalize both so the checks are
		# deterministic. take_damage ignores hits while invincible.
		state.set("lives", 2)
		if bool(player.get("invincible")):
			player.call("_end_invuln")
		player.call("take_damage")
		check(bool(player.get("alive")) == false, "player dies on hit")
		for _i in 120:
			await physics_frame
		check(bool(player.get("alive")) == true, "player respawns with lives left")
	# The player's own looping shield must die with the player.
	var player2 := get_first_node_in_group("player") as Node
	if player2 != null:
		player2.set("invincible", false)
		player2.call("take_damage")
		for _i in 10:
			await physics_frame
		var psh: Variant = player2.get("_shield_fx")
		check(psh == null or not (psh as FxPlayer).is_in_use(), "player shield released on death")
	# Quit option: gated while a run is live, honoured from the pause menu
	# and from the title; T from pause returns to the title unpaused.
	main.set("quit_handler", Callable(self, "_on_quit"))
	main.call("_start_run")
	await _press_key(main, 81)
	check(quit_calls == 0, "quit key is gated while a run is live")
	main.call("_set_paused", true)
	await _press_key(main, 81)
	check(quit_calls == 1, "quit key exits from the pause menu")
	await _press_key(main, 84)
	check(not paused, "T from pause unpauses")
	check(int(state.get("state")) == 0, "T from pause returns to TITLE")
	check(bool(main.get("_title").visible), "title visible after T from pause")
	await _press_key(main, 81)
	check(quit_calls == 2, "quit key works on the title screen")
	# The game loads imported resources, not the files on disk: a stale
	# .godot/imported cache would silently play an old loop after audio is
	# regenerated. Assert the imported stream matches the compose length.
	var mus: AudioStreamWAV = load("res://assets/audio/music/stage1.wav")
	check(mus.get_length() > 30.0, "imported stage1 music is the sectioned compose (no stale import cache)")
	print("SMOKE: score=%d stage=%d enemies=%d" % [int(state.get("score_system").score), int(state.get("stage")), get_nodes_in_group("enemies").size()])