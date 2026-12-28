extends SceneTree

func _init() -> void:
	call_deferred("_capture_all")

func _capture_all() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/previews"))
	var scene: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	var wo: Node = root.get_node("WorldOrigin")
	var targets: Array[Dictionary] = []
	for tc: TrackConfig in TrackConfig.get_all_tracks():
		targets.append({"event_id": tc.event_id, "file": tc.preview_path})
	for t: Dictionary in targets:
		var tc: TrackConfig = TrackConfig.get_track_by_event_id(t["event_id"] as StringName)
		StageLaunchConfig.configure_track(tc)
		var stage: Node3D = scene.instantiate() as Node3D
		root.add_child(stage)
		# Hide HUD, touch overlay, player car, and ALL AI opponents for pure scenic track/environment previews
		if stage.hud != null:
			stage.hud.visible = false
		if stage.touch_overlay != null:
			stage.touch_overlay.visible = false
		if stage.player_rig != null:
			stage.player_rig.visible = false
		if stage.ai_rigs != null:
			for ar: Node3D in stage.ai_rigs:
				if ar != null:
					ar.visible = false
		if stage.ghost_rig != null:
			stage.ghost_rig.visible = false
		for _w: int in range(30):
			await physics_frame
		# Position a clean scenic camera looking straight down the rally stage
		var cam_rig: Node3D = stage.camera_rig as Node3D
		if cam_rig != null:
			cam_rig.set_physics_process(false)
			cam_rig.set_process(false)
		var active_cam: Camera3D = root.get_camera_3d()
		var s0: SplineSample = stage.streamer.spline.sample_at_distance(24.0)
		var s_look: SplineSample = stage.streamer.spline.sample_at_distance(78.0)
		if active_cam != null and s0 != null and s_look != null:
			active_cam.fov = 58.0
			active_cam.global_position = s0.position + Vector3(0.0, 2.85, 0.0)
			active_cam.look_at(s_look.position + Vector3(0.0, 1.35, 0.0), Vector3.UP)
		for _p: int in range(12):
			await process_frame
		var img: Image = root.get_texture().get_image()
		var out_path: String = ProjectSettings.globalize_path(str(t["file"]))
		img.save_png(out_path)
		var mean_luma: float = _mean_luma(img)
		print("PREVIEW_SAVED=" + JSON.stringify({
			"event_id": str(tc.event_id),
			"biome": int(tc.biome),
			"path": out_path,
			"width": img.get_width(),
			"height": img.get_height(),
			"mean_luma": snappedf(mean_luma, 0.001),
		}))
		stage.queue_free()
		await physics_frame
		wo.call("reset_origin")
	StageLaunchConfig.configure_endless()
	quit(0)

func _mean_luma(img: Image) -> float:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var sum: float = 0.0
	var count: int = 0
	for y: int in range(0, h, 8):
		for x: int in range(0, w, 8):
			var c: Color = img.get_pixel(x, y)
			sum += c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722
			count += 1
	return sum / maxf(float(count), 1.0)
