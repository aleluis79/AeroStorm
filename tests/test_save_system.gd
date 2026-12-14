## Persistence tests: high score round-trip, defaults on missing file,
## records keep the best across runs.
class_name SaveSystemTests
extends TestSuite

const SV := preload("res://scripts/logic/save_system.gd")

const TMP := "user://test_save.cfg"

func run() -> void:
	test_defaults_when_file_missing()
	test_round_trip()
	test_record_keeps_best()
	test_stats_persist()

func _cleanup() -> void:
	if FileAccess.file_exists(TMP):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP))

func test_defaults_when_file_missing() -> void:
	_cleanup()
	var stats: Dictionary = SV.load_stats(TMP)
	eq(stats["best_score"], 0, "default best_score")
	eq(stats["best_chain"], 0, "default best_chain")
	eq(stats["best_stage"], 0, "default best_stage")
	eq(stats["runs"], 0, "default runs")

func test_round_trip() -> void:
	_cleanup()
	SV.save_stats({"best_score": 4200, "best_chain": 17, "best_stage": 3, "runs": 2}, TMP)
	var stats: Dictionary = SV.load_stats(TMP)
	eq(stats["best_score"], 4200, "best_score round-trip")
	eq(stats["best_chain"], 17, "best_chain round-trip")
	eq(stats["best_stage"], 3, "best_stage round-trip")
	eq(stats["runs"], 2, "runs round-trip")
	_cleanup()

func test_record_keeps_best() -> void:
	_cleanup()
	SV.record_run(1000, 5, 1, TMP)
	SV.record_run(500, 9, 2, TMP)
	SV.record_run(2500, 3, 4, TMP)
	var stats: Dictionary = SV.load_stats(TMP)
	eq(stats["best_score"], 2500, "best score kept")
	eq(stats["best_chain"], 9, "best chain kept across runs")
	eq(stats["best_stage"], 4, "best stage kept")
	eq(stats["runs"], 3, "runs counted")
	_cleanup()

func test_stats_persist() -> void:
	_cleanup()
	SV.record_run(777, 1, 1, TMP)
	# A fresh "session" reads the same file.
	var stats: Dictionary = SV.load_stats(TMP)
	eq(stats["best_score"], 777, "written stats survive reload")
	eq(stats["runs"], 1, "run counted once")
	_cleanup()