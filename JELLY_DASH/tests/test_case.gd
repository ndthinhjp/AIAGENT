class_name TestCase
extends RefCounted
## Minimal test base. Methods named test_* are run by tests/run_tests.gd
## (they may `await`). Use the check_* helpers; failures are collected.

var tree: SceneTree
var failures: Array[String] = []
var checks := 0


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)


func check_eq(a, b, msg: String) -> void:
	check(a == b, "%s (got %s, expected %s)" % [msg, str(a), str(b)])


func check_near(a: float, b: float, tol: float, msg: String) -> void:
	check(absf(a - b) <= tol, "%s (got %.3f, expected %.3f ± %.3f)" % [msg, a, b, tol])


func frames(n: int) -> void:
	for i in n:
		await tree.physics_frame
