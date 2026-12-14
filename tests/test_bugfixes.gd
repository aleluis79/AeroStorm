## Headless regression tests for the bugs found in the first review:
##   A) player bullets must freeze with the world while paused and die
##      with _clear_world() (they used to parent to Main, PROCESS_MODE_ALWAYS)
##   B) confirm on GAME OVER must show the title, not restart the run
##      (same-frame double handling of the "confirm" action)
##   C) the HUD score/chain readouts must reset on a new run, and the title
##      BEST line must refresh after a run improves the record
##   D) the boss HP bar must start full for every boss, not keep the
##      previous boss's leftover width
## Run: godot --headless --path . --script res://tests/test_bugfixes.gd
## Exits 1 if any assertion failed, 0 otherwise.
extends SceneTree

var failed := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("ok   - %s" % msg)
	else:
		failed += 1
		print("FAIL - %s" % msg)

func _initialize() -> void:
	await run()
	print("BUGFIXES: %s" % ("OK" if failed == 0 else "FAILED"))
	quit(1 if failed > 0 else 0)

func run() -> void:
	await test_bullets_pause_and_clear()
	await test_game_over_confirm()
	await test_score_and_best_reset()
	await test_boss_bar_reset()
	await test_shield_released_on_restart()

func new_main() -> Node:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for _i in 5:
		await physics_frame
	return main

func dispose(main: Node) -> void:
	main.queue_free()
	for _i in 3:
		await physics_frame

## Feeds a full Enter tap (press + release) through the real input
## pipeline. A direct _unhandled_input call would not set the Input
## singleton's just_pressed state that TitleScreen polls, and a press
## without release leaves the action permanently pressed, so a second
## press would never re-trigger just_pressed (unlike a real key).
func tap_enter() -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = 4194309 # Enter
	ev.keycode = 4194309
	ev.pressed = true
	Input.parse_input_event(ev)
	for _i in 2:
		await physics_frame
	var rel := InputEventKey.new()
	rel.physical_keycode = 4194309
	rel.keycode = 4194309
	rel.pressed = false
	Input.parse_input_event(rel)
	for _i in 2:
		await physics_frame

func test_bullets_pause_and_clear() -> void:
	print("--- A: bullets pause/clear ---")
	var main: Node = await new_main()
	main.call("_start_run")
	await physics_frame
	var player: Node = get_first_node_in_group("player")
	player.call("_fire_volley")
	await physics_frame
	var bullets: Array = get_nodes_in_group("player_bullets")
	check(not bullets.is_empty(), "A: volley spawns bullets")
	if bullets.is_empty():
		await dispose(main)
		return
	var b: Node = bullets[0]
	var parent: Node = b.get_parent()
	check(parent != main and parent.name == "Entities", "A: bullets parent to Entities, not Main")
	var p0: Vector2 = b.position
	main.call("_set_paused", true)
	for _i in 30:
		await physics_frame
	check(is_instance_valid(b) and b.position == p0, "A: bullets freeze while paused")
	main.call("_set_paused", false)
	main.call("_to_title")
	for _i in 5:
		await physics_frame
	check(get_nodes_in_group("player_bullets").is_empty(), "A: bullets cleared when returning to title")
	await dispose(main)

func test_game_over_confirm() -> void:
	print("--- B: GAME OVER + confirm ---")
	var main: Node = await new_main()
	main.call("_start_run")
	await physics_frame
	main.call("_on_game_over", 100)
	await physics_frame
	var gs: Node = root.get_node("GameState")
	check(int(gs.get("state")) == 3, "B: game over reaches GAME_OVER state")
	await tap_enter()
	check(int(gs.get("state")) == 0, "B: Enter on GAME OVER shows the title (state TITLE)")
	check(bool(main.get("_title").visible), "B: title visible after Enter")
	check(get_nodes_in_group("player").is_empty(), "B: no run started from the game-over key press")
	# A fresh tap on the visible title must still start the run.
	await tap_enter()
	check(int(gs.get("state")) == 1, "B: confirm on the title starts a run")
	await dispose(main)

func test_score_and_best_reset() -> void:
	print("--- C: score/multiplier/BEST reset ---")
	var main: Node = await new_main()
	main.call("_start_run")
	await physics_frame
	var gs: Node = root.get_node("GameState")
	var hud: Node = main.get("_hud")
	gs.get("score_system").call("add_kill", 100)
	await physics_frame
	var label: Label = hud.get("_score_label")
	var mult_label: Label = hud.get("_mult_label")
	check(label.text == "100", "C: score label tracks the run (got '%s')" % label.text)
	check(mult_label.text == "x1.1", "C: multiplier label tracks the chain (got '%s')" % mult_label.text)
	var prev_best: int = int(SaveSystem.load_stats()["best_score"])
	var new_best: int = prev_best + 1000
	main.call("_on_game_over", new_best)
	await physics_frame
	main.call("_to_title")
	for _i in 3:
		await physics_frame
	var best_label: Label = main.get("_title").get("_best_label")
	check(best_label.text == "BEST %08d" % new_best, \
			"C: title BEST refreshes after a record run (got '%s')" % best_label.text)
	main.call("_start_run")
	await physics_frame
	check(label.text == "0", "C: score label resets on a new run (got '%s')" % label.text)
	check(mult_label.text == "x1.0", "C: multiplier resets on a new run (got '%s')" % mult_label.text)
	await dispose(main)

func test_boss_bar_reset() -> void:
	print("--- D: boss HP bar per boss ---")
	var main: Node = await new_main()
	main.call("_start_run")
	await physics_frame
	var gs: Node = root.get_node("GameState")
	var hud: Node = main.get("_hud")
	var director: Node = main.get("_director")
	var player: Node = get_first_node_in_group("player")
	# Unkillable player so the stage flow cannot end mid-test, and no
	# autofire: the boss is already vulnerable during its entry, so a
	# stray bullet would damage it before the bar assertions below.
	player.set("invincible", true)
	player.set("_invuln_timer", 9999.0)
	player.set("_fire_timer", 9999.0)
	director.call("_dispatch", {"kind": "boss"})
	var boss1: Node = await _wait_boss()
	if boss1 == null:
		check(false, "D: first boss spawned")
		await dispose(main)
		return
	await _wait_state(boss1, 1) # FIGHT
	boss1.call("take_damage", float(boss1.get("max_hp")) * 0.5, false)
	await physics_frame
	var w1: float = float(hud.get("_boss_fill").size.x)
	check(absf(w1 - 99.0) < 1.0, "D: bar halves at 50%% hp (got %.1f of 198)" % w1)
	boss1.call("take_damage", 999999.0, false)
	# Wait for the director to clear the stage and start stage 2: its
	# cleanup would otherwise free a boss dispatched in the same window.
	var advanced := false
	for _i in 600:
		if int(gs.get("stage")) == 2:
			advanced = true
			break
		await physics_frame
	check(advanced, "D: stage advances after boss 1 dies")
	if not advanced:
		await dispose(main)
		return
	director.call("_dispatch", {"kind": "boss"})
	var boss2: Node = await _wait_boss()
	if boss2 == null:
		check(false, "D: second boss spawned")
		await dispose(main)
		return
	await _wait_state(boss2, 1) # FIGHT
	var w2: float = float(hud.get("_boss_fill").size.x)
	check(absf(w2 - 198.0) < 0.5, "D: bar resets to full for the next boss (got %.1f of 198)" % w2)
	await dispose(main)

func _wait_boss() -> Node:
	for _i in 300:
		var bs: Array = get_nodes_in_group("boss")
		if not bs.is_empty():
			return bs[0]
		await physics_frame
	return null

func _wait_state(node: Node, want: int) -> void:
	for _i in 400:
		if int(node.get("state")) == want:
			return
		await physics_frame

func test_shield_released_on_restart() -> void:
	print("--- E: spawn shield released when the player is freed ---")
	var main: Node = await new_main()
	var fxm: Node = root.get_node("FxManager")
	# Earlier tests may have left shields behind; measure against a baseline
	# so the assertions stay meaningful either way.
	var base := _shield_count(fxm)
	main.call("_start_run")
	await physics_frame
	var player: Node = get_first_node_in_group("player")
	check(bool(player.get("invincible")), "E: spawn invulnerability (and shield) active at run start")
	check(_shield_count(fxm) == base + 1, "E: run start spawns exactly one shield (got %d, base %d)" % [_shield_count(fxm), base])
	# Restart while the shield is still up (the R-key path): the old player
	# is freed and must release its looping shield.
	main.call("_start_run")
	for _i in 10:
		await physics_frame
	check(_shield_count(fxm) == base + 1, "E: restarting releases the old shield (got %d, expected %d)" % [_shield_count(fxm), base + 1])
	# The reported bug: pressing R repeatedly piled shields up on screen.
	for _i in 3:
		main.call("_start_run")
		for _j in 3:
			await physics_frame
	check(_shield_count(fxm) == base + 1, "E: shields do not pile up on repeated restarts (got %d, expected %d)" % [_shield_count(fxm), base + 1])
	await dispose(main)

func _shield_count(fxm: Node) -> int:
	var n := 0
	var active: Array = fxm._active
	for v: Variant in active:
		var p := v as FxPlayer
		if p != null and is_instance_valid(p) and p.is_in_use() and p._sheet != null and p._sheet.id == "divine_shield":
			n += 1
	return n