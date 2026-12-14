## Weapon progression tests: shots per power level, symmetry, fire rate.
class_name WeaponTableTests
extends TestSuite

const WT := preload("res://scripts/logic/weapon_table.gd")

func run() -> void:
	test_shot_count_grows_with_power()
	test_all_shots_have_damage_and_speed()
	test_spread_is_symmetric()
	test_fire_rate_improves_with_power()
	test_power_clamped_to_range()
	test_missiles_appear_at_power_3()

func test_shot_count_grows_with_power() -> void:
	var prev := 0
	for level in range(1, WT.MAX_POWER + 1):
		var shots: Array = WT.shots_for_level(level)
		gt(shots.size(), 0.0, "level %d has shots" % level)
		check(shots.size() >= prev, "shot count never shrinks with power")
		prev = shots.size()
	check(prev > 1, "max power fires more than one shot")

func test_all_shots_have_damage_and_speed() -> void:
	for level in range(1, WT.MAX_POWER + 1):
		for shot: Dictionary in WT.shots_for_level(level):
			gt(shot["damage"], 0.0, "L%d shot has damage" % level)
			gt(shot["speed"], 0.0, "L%d shot has speed" % level)
			check(shot.has("offset"), "L%d shot has offset" % level)

func test_spread_is_symmetric() -> void:
	for level in range(1, WT.MAX_POWER + 1):
		var shots: Array = WT.shots_for_level(level)
		var sum_angle := 0.0
		for shot: Dictionary in shots:
			sum_angle += shot["angle"]
		near(sum_angle, 0.0, 0.001, "L%d spread symmetric around center" % level)

func test_fire_rate_improves_with_power() -> void:
	gt(WT.fire_interval(1), WT.fire_interval(WT.MAX_POWER), "higher power fires faster")
	gt(WT.fire_interval(1), 0.0, "fire interval positive")

func test_power_clamped_to_range() -> void:
	eq(WT.clamp_power(0), 1, "power clamped low")
	eq(WT.clamp_power(99), WT.MAX_POWER, "power clamped high")
	eq(WT.clamp_power(3), 3, "power kept in range")

func test_missiles_appear_at_power_3() -> void:
	eq(WT.missile_count(1), 0, "no missiles at power 1")
	eq(WT.missile_count(2), 0, "no missiles at power 2")
	gt(WT.missile_count(3), 0.0, "missiles from power 3")
	gt(WT.missile_count(WT.MAX_POWER), 0.0, "missiles at max power")