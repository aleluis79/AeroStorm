## Minimal assertion helpers shared by all test suites.
## Suites extend RefCounted and call run() from tests/test_runner.gd.
class_name TestSuite
extends RefCounted

var passed := 0
var failed := 0
var _failures: Array[String] = []

func check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		_failures.append(label)
		push_error("FAIL [%s]: expected true" % label)

func eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		_failures.append(label)
		push_error("FAIL [%s]: expected %s, got %s" % [label, str(expected), str(actual)])

func near(actual: float, expected: float, eps: float, label: String) -> void:
	if absf(actual - expected) <= eps:
		passed += 1
	else:
		failed += 1
		_failures.append(label)
		push_error("FAIL [%s]: expected ~%s, got %s" % [label, str(expected), str(actual)])

func gt(a: float, b: float, label: String) -> void:
	check(a > b, "%s (%s > %s)" % [label, str(a), str(b)])

func run() -> void:
	# Overridden by concrete suites.
	pass

func summary() -> String:
	var s := "  passed=%d failed=%d" % [passed, failed]
	if not _failures.is_empty():
		s += " failures: " + ", ".join(_failures)
	return s