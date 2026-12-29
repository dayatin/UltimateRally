extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var out_dir: String = "res://../docs/visual_checks/sequences"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var events: Array[StringName] = [&"new_york_city_gp", &"desert_city_mirage", &"russian_city_winter_gp"]
	for eid: StringName in events:
		var tc: TrackConfig = TrackConfig.get_track_by_event_id(eid)
		if tc == null:
			continue
		StageLaunchConfig.configure_track(tc)
		var packed: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
		var stage: Node3D = packed.instantiate() as Node3D
		root.add_child(stage)

		# Skip countdown so car drives immediately at full throttle
		for _i: int in range(20):
			await physics_frame
		var rc: Object = stage.get("race_ctrl") as Object
		if rc != null:
			rc.call("step_race", 0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 4.0)

		var pv: Object = stage.get("player_vehicle") as Object
		var start_pos: Vector3 = (pv as Node3D).global_position if pv is Node3D else Vector3.ZERO
		Input.action_press("throttle")
		for seq_idx: int in range(1, 4):
			for _f: int in range(60):
				await physics_frame
			await process_frame
			var img: Image = root.get_texture().get_image()
			var path: String = ProjectSettings.globalize_path(out_dir.path_join("%s_seq_%02d.png" % [String(eid), seq_idx]))
			img.save_png(path)
			var cur_pos: Vector3 = (pv as Node3D).global_position if pv is Node3D else Vector3.ZERO
			var dist_m: float = cur_pos.distance_to(start_pos)
			print("SEQ_FRAME=%s dist_m=%.1f" % [path, dist_m])
		Input.action_release("throttle")

		stage.queue_free()
		for _k: int in range(4):
			await physics_frame
	quit(0)
