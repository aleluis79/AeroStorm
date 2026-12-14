## Chain/score system tests.
## Chain grows per kill within a time window; multiplier scales score;
## the timer expiring or the player being hit breaks the chain.
class_name ScoreSystemTests
extends TestSuite

const SS := preload("res://scripts/logic/score_system.gd")

func run() -> void:
	test_single_kill_scores_base()
	test_chain_grows_multiplier()
	test_multiplier_caps()
	test_chain_expires_after_window()
	test_chain_survives_within_window()
	test_player_hit_breaks_chain()
	test_score_never_decreases()
	test_signals_fire()
	test_add_bonus_does_not_touch_chain()

func test_single_kill_scores_base() -> void:
	var s := SS.new()
	var gained: int = s.add_kill(100)
	eq(gained, 100, "first kill pays base (x1.0)")
	eq(s.score, 100, "score accumulates")

func test_chain_grows_multiplier() -> void:
	var s := SS.new()
	s.add_kill(100)
	s.add_kill(100)
	s.add_kill(100)
	# 3 kills -> chain 3 -> mult 1.3 -> third kill pays 130
	eq(s.chain, 3, "chain counts kills")
	near(s.multiplier, 1.3, 0.001, "multiplier = 1 + chain*0.1")
	var s2 := SS.new()
	s2.add_kill(100)
	var gained: int = s2.add_kill(200)
	eq(gained, 220, "second kill pays base*1.1")

func test_multiplier_caps() -> void:
	var s := SS.new()
	for i in 200:
		s.add_kill(10)
	gt(s.multiplier, 1.0, "multiplier grew")
	check(s.multiplier <= SS.MAX_MULTIPLIER + 0.001, "multiplier capped at MAX_MULTIPLIER")
	check(s.chain <= SS.MAX_CHAIN, "chain capped")

func test_chain_expires_after_window() -> void:
	var s := SS.new()
	s.add_kill(100)
	s.add_kill(100)
	eq(s.chain, 2, "chain alive")
	s.update(SS.CHAIN_WINDOW + 0.1)
	eq(s.chain, 0, "chain broken after window")
	near(s.multiplier, 1.0, 0.001, "multiplier back to x1.0")

func test_chain_survives_within_window() -> void:
	var s := SS.new()
	s.add_kill(100)
	s.update(SS.CHAIN_WINDOW * 0.5)
	s.add_kill(100)
	s.update(SS.CHAIN_WINDOW * 0.4)
	eq(s.chain, 2, "kill refreshes the window")

func test_player_hit_breaks_chain() -> void:
	var s := SS.new()
	s.add_kill(100)
	s.add_kill(100)
	s.on_player_hit()
	eq(s.chain, 0, "player hit breaks chain")
	eq(s.score, 210, "player hit does not remove score (100 + 110 with chain mult)")

func test_score_never_decreases() -> void:
	var s := SS.new()
	s.add_kill(50)
	s.on_player_hit()
	s.update(99.0)
	check(s.score >= 0, "score stays positive")

func test_signals_fire() -> void:
	var s := SS.new()
	var score_hits := [0]
	var chain_hits := [0]
	var break_hits := [0]
	s.score_changed.connect(func(_v: int) -> void: score_hits[0] += 1)
	s.chain_changed.connect(func(_c: int, _m: float) -> void: chain_hits[0] += 1)
	s.chain_broken.connect(func() -> void: break_hits[0] += 1)
	s.add_kill(10)
	s.add_kill(10)
	s.update(SS.CHAIN_WINDOW + 1.0)
	gt(score_hits[0], 0.0, "score_changed emitted")
	gt(chain_hits[0], 0.0, "chain_changed emitted")
	eq(break_hits[0], 1, "chain_broken emitted once on expiry")

func test_add_bonus_does_not_touch_chain() -> void:
	var s := SS.new()
	s.add_kill(100)
	var chain_before := s.chain
	var gained: int = s.add_bonus(300)
	# chain 1 -> mult 1.1 -> 330
	eq(gained, 330, "bonus uses current multiplier")
	eq(s.chain, chain_before, "bonus does not grow the chain")