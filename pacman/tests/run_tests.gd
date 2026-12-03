extends SceneTree
## Headless test runner. From the repo root:
##   godot --headless --path pacman -s res://tests/run_tests.gd
## Optional filter:  ... -s res://tests/run_tests.gd -- grid
## Exit code 0 = all green, 1 = failures (usable in CI / git hooks).

const TEST_DIR := "res://tests"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var filter := ""
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		filter = args[0]
	var passed := 0
	var failed: PackedStringArray = []
	var started := Time.get_ticks_msec()

	for file in _test_files(filter):
		var script: GDScript = load(TEST_DIR.path_join(file))
		if script == null:
			failed.append("%s: could not load (parse error?)" % file)
			continue
		print("\n%s" % file)
		for test_name in _test_methods(script):
			var test: TestCase = script.new()
			test.tree = self
			test.before_each()
			await test.call(test_name)
			await process_frame  # leave any signal emission the test awaited before cleaning up
			test.after_each()
			if test.failures.is_empty():
				passed += 1
				print("  ok    %s" % test_name)
			else:
				for f in test.failures:
					failed.append("%s › %s: %s" % [file, test_name, f])
				print("  FAIL  %s\n        %s" % [test_name, "\n        ".join(test.failures)])

	print("\n%d passed, %d failed  (%d ms)" % [passed, failed.size(), Time.get_ticks_msec() - started])
	if not failed.is_empty():
		print("\nFailures:\n  " + "\n  ".join(failed))
	quit(0 if failed.is_empty() else 1)


func _test_files(filter: String) -> PackedStringArray:
	var files: PackedStringArray = []
	for f in DirAccess.get_files_at(TEST_DIR):
		if f.begins_with("test_") and f.ends_with(".gd") and f != "test_case.gd" and (filter == "" or f.contains(filter)):
			files.append(f)
	files.sort()
	return files


func _test_methods(script: GDScript) -> PackedStringArray:
	var names: PackedStringArray = []
	for m in script.get_script_method_list():
		var n: String = m["name"]
		if n.begins_with("test_") and not names.has(n):
			names.append(n)
	return names
