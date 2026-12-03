class_name TestCase
extends RefCounted
## Base class for tests. Every method named test_* in a subclass is one test.
## No addon needed (works offline at the Messe and in CI):
##   godot --headless --path pacman -s res://tests/run_tests.gd

var tree: SceneTree                   ## Set by the runner; integration tests add scenes here.
var failures: PackedStringArray = []  ## Filled by the assert_* helpers for the current test.


## Called before / after every single test. Override when needed.
func before_each() -> void:
	pass


func after_each() -> void:
	pass


func assert_true(condition: bool, message := "") -> void:
	if not condition:
		_fail("expected true", message)


func assert_false(condition: bool, message := "") -> void:
	if condition:
		_fail("expected false", message)


func assert_eq(actual: Variant, expected: Variant, message := "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		_fail("expected %s, got %s" % [var_to_str(expected), var_to_str(actual)], message)


func assert_ne(actual: Variant, unexpected: Variant, message := "") -> void:
	if typeof(actual) == typeof(unexpected) and actual == unexpected:
		_fail("did not expect %s" % var_to_str(actual), message)


func assert_almost_eq(actual: float, expected: float, epsilon := 0.01, message := "") -> void:
	if absf(actual - expected) > epsilon:
		_fail("expected %s ± %s, got %s" % [expected, epsilon, actual], message)


func assert_gt(actual: Variant, limit: Variant, message := "") -> void:
	if not actual > limit:
		_fail("expected > %s, got %s" % [limit, actual], message)


func _fail(what: String, message: String) -> void:
	var where := ""
	var stack := get_stack()
	if stack.size() > 2:
		where = " (line %d)" % stack[2]["line"]
	failures.append(what + where + (": " + message if message != "" else ""))
