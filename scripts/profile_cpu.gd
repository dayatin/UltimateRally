extends SceneTree

func _init() -> void:
	call_deferred("_run_profile")

func _run_profile() -> void:
	var packed: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	var stage: Node3D = packed.instantiate() as Node3D
	root.add_child(stage)

	# Warmup 30 physics frames so initial chunks attach cleanly
	for _w: int in range(30):
		await physics_frame

	var t_start_us: int = Time.get_ticks_usec()
	var steps: int = 120
	var max_step_us: int = 0
	for _i: int in range(steps):
		var s0: int = Time.get_ticks_usec()
		await physics_frame
		var s_dt: int = Time.get_ticks_usec() - s0
		if s_dt > max_step_us:
			max_step_us = s_dt
	var total_us: int = Time.get_ticks_usec() - t_start_us

	var avg_step_ms: float = (float(total_us) / float(steps)) / 1000.0
	var phys_mon_ms: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var proc_mon_ms: float = Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var static_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var nodes: int = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))

	print("PROFILE_CPU_JSON=" + JSON.stringify({
		"steps": steps,
		"avg_wall_step_ms": snappedf(avg_step_ms, 0.01),
		"max_wall_step_ms": snappedf(float(max_step_us) / 1000.0, 0.01),
		"perf_time_physics_ms": snappedf(phys_mon_ms, 0.01),
		"perf_time_process_ms": snappedf(proc_mon_ms, 0.01),
		"memory_static_mb": snappedf(static_mb, 0.01),
		"node_count": nodes,
	}))

	stage.queue_free()
	await physics_frame
	quit(0)
