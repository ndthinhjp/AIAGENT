extends SceneTree
## Test runner: godot --headless --path . --script res://tests/run_tests.gd [-- filter]
## Exit code 0 = all green.

const DIRS := ["res://tests/unit", "res://tests/localization", "res://tests/gameplay", "res://tests/integration"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var filter := ""
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		filter = args[0]
	var total := 0
	var failed := 0
	var checks := 0
	for dir in DIRS:
		for f in DirAccess.get_files_at(dir):
			if not f.begins_with("test_") or not f.ends_with(".gd"):
				continue
			var path: String = dir + "/" + f
			if filter != "" and not path.contains(filter):
				continue
			var script: GDScript = load(path)
			for m in script.get_script_method_list():
				var name: String = m.name
				if not name.begins_with("test_"):
					continue
				var tc: TestCase = script.new()
				tc.tree = self
				var t0 := Time.get_ticks_msec()
				await tc.call(name)
				total += 1
				checks += tc.checks
				var ms := Time.get_ticks_msec() - t0
				if tc.failures.is_empty():
					print("  PASS  %s::%s (%d checks, %d ms)" % [f, name, tc.checks, ms])
				else:
					failed += 1
					print("  FAIL  %s::%s" % [f, name])
					for msg in tc.failures:
						print("        - ", msg)
	Engine.time_scale = 1.0
	print("\n%d tests, %d checks, %d failed" % [total, checks, failed])
	quit(1 if failed > 0 else 0)
