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
		# Let scene settle, build landmarks, render sky & chunks cleanly
		for _i: int in range(30):
			await physics_frame
		for _j: int in range(12):
			await process_frame
		var img: Image = root.get_texture().get_image()
		var out_path: String = ProjectSettings.globalize_path(out_dir.path_join("%s.png" % String(eid)))
		img.save_png(out_path)
		print("SAVED_SCREENSHOT=%s (%dx%d)" % [out_path, img.get_width(), img.get_height()])
		stage.queue_free()
		for _k: int in range(4):
			await physics_frame
	quit(0)
