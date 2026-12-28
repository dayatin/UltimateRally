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
		if stage.hud != null:
			stage.hud.visible = false
		if stage.touch_overlay != null:
			stage.touch_overlay.visible = false
		for _w: int in range(36):
			await physics_frame
		for _p: int in range(18):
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
