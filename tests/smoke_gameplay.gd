## Headless gameplay smoke: boots Main, starts a run, fast-forwards to the
## boss, kills it and checks the stage advances. Exits 1 on any error.
## Autoloads are reached through the root node: in --script mode their
## identifiers are not resolvable at parse time.
extends SceneTree

var failed := 0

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
	main.call("_start_run")
	for _i in 600:
		await physics_frame
	var enemies := get_nodes_in_group("enemies")
	check(not enemies.is_empty(), "enemies spawned within 10s")
	var bullets := get_nodes_in_group("player_bullets")
	check(not bullets.is_empty(), "player autofire spawns bullets")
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
		boss_ref.call("take_damage", 99999.0, false)
		for _i in 240:
			await physics_frame
	check(int(state.get("stage")) == 2, "stage advanced to 2 after boss death (got %d)" % int(state.get("stage")))
	check(not is_instance_valid(boss_ref), "boss removed after death")
	if is_instance_valid(boss_ref):
		print("DEBUG boss state=%s hp=%s tree=%s" % [str(boss_ref.get("state")), str(boss_ref.get("hp")), str(boss_ref.is_inside_tree())])
	# Player death path.
	var player := get_first_node_in_group("player") as Node
	check(player != null, "player exists")
	if player != null:
		player.call("take_damage")
		check(bool(player.get("alive")) == false, "player dies on hit")
		for _i in 120:
			await physics_frame
		check(bool(player.get("alive")) == true, "player respawns with lives left")
	print("SMOKE: score=%d stage=%d enemies=%d" % [int(state.get("score_system").score), int(state.get("stage")), get_nodes_in_group("enemies").size()])