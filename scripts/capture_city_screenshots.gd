extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var out_dir: String = "res://../docs/visual_checks"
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
		for _i: int in range(30):
			await physics_frame
		for _j: int in range(10):
			await process_frame
		var img: Image = root.get_texture().get_image()
		var out_path: String = ProjectSettings.globalize_path(out_dir.path_join("%s.png" % String(eid)))
		img.save_png(out_path)
		print("SAVED_SCREENSHOT=%s (%dx%d)" % [out_path, img.get_width(), img.get_height()])

		# Advance player car mid-avenue (~260m) to capture cross-streets, pedestrians, traffic & skyline
		var pv: Node3D = stage.get("player_vehicle") as Node3D
		var streamer: Object = stage.get("streamer") as Object
		if pv != null and streamer != null and streamer.get("spline") != null:
			var spline_obj: Object = streamer.get("spline") as Object
			var mid_s: Object = spline_obj.call("sample_at_distance", 260.0) as Object
			pv.global_position = (mid_s.get("position") as Vector3) + Vector3(0.0, 0.75, 0.0)
			pv.global_transform.basis = Basis.looking_at(mid_s.get("forward") as Vector3, Vector3.UP)
			streamer.call("update_for_focus", pv.global_position)
			for _m: int in range(24):
				await physics_frame
			for _n: int in range(10):
				await process_frame
			var img2: Image = root.get_texture().get_image()
			var mid_path: String = ProjectSettings.globalize_path(out_dir.path_join("%s_mid.png" % String(eid)))
			img2.save_png(mid_path)
			print("SAVED_SCREENSHOT=%s (%dx%d)" % [mid_path, img2.get_width(), img2.get_height()])

		stage.queue_free()
		for _k: int in range(4):
			await physics_frame
	quit(0)
