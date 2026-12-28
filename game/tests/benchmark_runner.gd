extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var suite_script: Script = load("res://tests/benchmark_suite.gd") as Script
	if suite_script == null:
		printerr("ERROR: Failed to load res://tests/benchmark_suite.gd")
		quit(1)
		return
	var suite: Object = suite_script.new()
	suite.call("run_all", self)
	quit(0)
