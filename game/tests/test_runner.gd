extends SceneTree

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	var unit_files: Array[String] = _discover_tests("res://tests/unit")
	var integration_files: Array[String] = _discover_tests("res://tests/integration")
	unit_files.sort()
	integration_files.sort()

	var all_files: Array[String] = []
	all_files.append_array(unit_files)
	all_files.append_array(integration_files)

	if all_files.is_empty():
		push_error("No test files discovered under res://tests/unit or res://tests/integration")
		quit(1)
		return

	print("=== Ultimate Rally Headless Test Suite (%d unit, %d integration files) ===" % [unit_files.size(), integration_files.size()])
	for path: String in all_files:
		await _run_suite(path)

	print("=== Summary: %d passed, %d failed ===" % [_passed, _failed])
	if _failed > 0:
		for msg: String in _failures:
			printerr("FAIL: %s" % msg)
		quit(1)
		return
	quit(0)


func _discover_tests(dir_path: String) -> Array[String]:
	var results: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return results
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.begins_with("test_") and fname.ends_with(".gd"):
			results.append(dir_path.path_join(fname))
		fname = dir.get_next()
	dir.list_dir_end()
	return results


func _run_suite(script_path: String) -> void:
	var script_res: Script = load(script_path) as Script
	if script_res == null:
		_failed += 1
		_failures.append("Could not load test script: %s" % script_path)
		return
	var suite: Object = script_res.new()
	if suite == null:
		_failed += 1
		_failures.append("Could not instantiate test suite: %s" % script_path)
		return

	if suite.has_method("set_scene_tree"):
		suite.call("set_scene_tree", self)

	var methods: Array[Dictionary] = suite.get_method_list()
	for m: Dictionary in methods:
		var mname: String = str(m["name"])
		if mname.begins_with("test_"):
			var res: Variant = await suite.call(mname)
			var err: String = str(res)
			if err == "":
				_passed += 1
				print("  [PASS] %s::%s" % [script_path.get_file(), mname])
			else:
				_failed += 1
				var full: String = "%s::%s -> %s" % [script_path.get_file(), mname, err]
				_failures.append(full)
				print("  [FAIL] %s" % full)
