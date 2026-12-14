## Wave generation tests: deterministic, sorted, boss at the end,
## difficulty scales with stage, enemy types are valid.
class_name WaveGeneratorTests
extends TestSuite

const WG := preload("res://scripts/logic/wave_generator.gd")
const ES := preload("res://scripts/logic/enemy_stats.gd")

func run() -> void:
	test_deterministic_same_seed()
	test_different_seeds_differ()
	test_events_sorted_by_time()
	test_boss_event_last()
	test_all_enemy_types_valid()
	test_formations_valid()
	test_more_enemies_at_higher_stage()
	test_no_spawns_before_first_event()

func test_deterministic_same_seed() -> void:
	var a := WG.new(1234).timeline(1)
	var b := WG.new(1234).timeline(1)
	eq(a.size(), b.size(), "same seed -> same event count")
	for i in a.size():
		eq(str(a[i]), str(b[i]), "event %d identical" % i)

func test_different_seeds_differ() -> void:
	var a := WG.new(1).timeline(1)
	var b := WG.new(999).timeline(1)
	check(str(a) != str(b), "different seeds -> different timelines")

func test_events_sorted_by_time() -> void:
	for seed_value in [7, 42, 1234]:
		var timeline: Array = WG.new(seed_value).timeline(2)
		var prev := -1.0
		for event: Dictionary in timeline:
			gt(event["t"], prev, "events sorted (seed %d)" % seed_value)
			prev = event["t"]

func test_boss_event_last() -> void:
	for stage in [1, 2, 3]:
		var timeline: Array = WG.new(55).timeline(stage)
		var last: Dictionary = timeline[timeline.size() - 1]
		eq(last["kind"], "boss", "stage %d ends with boss" % stage)

func test_all_enemy_types_valid() -> void:
	for seed_value in [3, 77]:
		for stage in [1, 4]:
			for event: Dictionary in WG.new(seed_value).timeline(stage):
				if event["kind"] == "spawn":
					check(ES.types().has(event["enemy"]), "enemy type '%s' exists" % event["enemy"])
					gt(event["count"], 0.0, "spawn count positive")

func test_formations_valid() -> void:
	var valid: Array = WG.FORMATIONS
	for seed_value in [5, 55, 555]:
		for event: Dictionary in WG.new(seed_value).timeline(3):
			if event["kind"] == "spawn":
				check(valid.has(event["formation"]), "formation '%s' valid" % event["formation"])

func test_more_enemies_at_higher_stage() -> void:
	var total1 := 0
	var total5 := 0
	for event: Dictionary in WG.new(9).timeline(1):
		if event["kind"] == "spawn":
			total1 += event["count"]
	for event: Dictionary in WG.new(9).timeline(5):
		if event["kind"] == "spawn":
			total5 += event["count"]
	gt(total5, total1, "stage 5 spawns more than stage 1")

func test_no_spawns_before_first_event() -> void:
	var timeline: Array = WG.new(11).timeline(1)
	var first: Dictionary = timeline[0]
	gt(first["t"], 0.0, "first event not at t=0")