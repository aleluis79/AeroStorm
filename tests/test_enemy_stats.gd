## Enemy stats table tests: every type defined, sane values,
## stage scaling is monotonic and capped.
class_name EnemyStatsTests
extends TestSuite

const ES := preload("res://scripts/logic/enemy_stats.gd")

func run() -> void:
	test_all_types_defined()
	test_sane_base_values()
	test_hp_scales_with_stage()
	test_speed_scales_with_stage()
	test_scaling_capped()
	test_points_positive()

func test_all_types_defined() -> void:
	for t: String in ES.types():
		var s: Dictionary = ES.stats(t)
		check(s.has("hp"), "%s has hp" % t)
		check(s.has("speed"), "%s has speed" % t)
		check(s.has("points"), "%s has points" % t)
		check(s.has("drop_chance"), "%s has drop_chance" % t)

func test_sane_base_values() -> void:
	for t: String in ES.types():
		var s: Dictionary = ES.stats(t)
		gt(s["hp"], 0.0, "%s hp positive" % t)
		gt(s["speed"], 0.0, "%s speed positive" % t)
		check(s["drop_chance"] >= 0.0 and s["drop_chance"] <= 1.0, "%s drop_chance in [0,1]" % t)

func test_hp_scales_with_stage() -> void:
	for t: String in ES.types():
		var hp1: float = ES.stats(t, 1)["hp"]
		var hp3: float = ES.stats(t, 3)["hp"]
		gt(hp3, hp1, "%s hp grows by stage 3" % t)

func test_speed_scales_with_stage() -> void:
	for t: String in ES.types():
		var sp1: float = ES.stats(t, 1)["speed"]
		var sp4: float = ES.stats(t, 4)["speed"]
		gt(sp4, sp1, "%s speed grows by stage 4" % t)

func test_scaling_capped() -> void:
	for t: String in ES.types():
		var hp_far: float = ES.stats(t, 50)["hp"]
		check(hp_far <= ES.MAX_HP_SCALE * ES.stats(t, 1)["hp"] + 0.001, "%s hp scaling capped" % t)

func test_points_positive() -> void:
	for t: String in ES.types():
		gt(ES.stats(t)["points"], 0.0, "%s points positive" % t)