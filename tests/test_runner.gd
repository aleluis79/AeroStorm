## Headless test runner.
## Run: godot --headless --path . --script res://tests/test_runner.gd
## Exits 1 if any assertion failed, 0 otherwise.
extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	await run_all()
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)

func run_all() -> void:
	var suites: Array[TestSuite] = [
		ScoreSystemTests.new(),
		WeaponTableTests.new(),
		WaveGeneratorTests.new(),
		SaveSystemTests.new(),
		EnemyStatsTests.new(),
	]
	for suite in suites:
		await suite.run()
		passed += suite.passed
		failed += suite.failed
		print("%s:%s" % [suite.get_script().resource_path.get_file(), suite.summary()])