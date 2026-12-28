extends SceneTree


func _init() -> void:
	call_deferred("_capture")


func _capture() -> void:
	var out_dir: String = ProjectSettings.globalize_path("res://../docs/visual_baselines")
	DirAccess.make_dir_recursive_absolute(out_dir)

	var packed: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	if packed == null:
		printerr("VISUAL_ERR: Could not load rally_stage.tscn")
		quit(1)
		return

	var stage: Node3D = packed.instantiate() as Node3D
	root.add_child(stage)

	# Let scene settle and render 5 frames (Day Clear)
	for _i: int in range(5):
		await process_frame
	var img_day: Image = root.get_viewport().get_texture().get_image()
	var day_path: String = out_dir.path_join("rally_stage_day_clear.png")
	img_day.save_png(day_path)

	# Switch to Dusk Heavy Rain and render 5 frames
	if stage.weather_ctrl != null:
		stage.weather_ctrl.time_of_day_hours = 18.0
		stage.weather_ctrl.set_target_weather(WeatherState.WeatherType.HEAVY_RAIN)
		for _j: int in range(15):
			stage.weather_ctrl.step_simulation(0.5)
		stage.weather_ctrl.apply_to_scene(stage.sun_light, stage.world_env, stage.streamer.get_active_terrain_materials())
		if stage.vfx_ctrl != null and stage.player_vehicle != null:
			stage.vfx_ctrl.update_weather_precipitation(stage.weather_ctrl.current_weather, stage.player_vehicle.global_position)
	for _k: int in range(18):
		await process_frame
	var img_dusk: Image = root.get_viewport().get_texture().get_image()
	var dusk_path: String = out_dir.path_join("rally_stage_dusk_rain.png")
	img_dusk.save_png(dusk_path)

	var day_stats: Dictionary = _image_stats(img_day)
	var dusk_stats: Dictionary = _image_stats(img_dusk)

	stage.queue_free()
	await process_frame

	# Also capture proving_ground.tscn (matches user's initial visual baseline scene)
	var pg_stats: Dictionary = {}
	var pg_path: String = out_dir.path_join("proving_ground.png")
	var pg_packed: PackedScene = load("res://scenes/proving_ground/proving_ground.tscn") as PackedScene
	if pg_packed != null:
		var pg: Node3D = pg_packed.instantiate() as Node3D
		root.add_child(pg)
		for _m: int in range(6):
			await process_frame
		var img_pg: Image = root.get_viewport().get_texture().get_image()
		img_pg.save_png(pg_path)
		pg_stats = _image_stats(img_pg)
		pg.queue_free()
		await process_frame

	print("VISUAL_JSON:" + JSON.stringify({
		"day": day_stats,
		"dusk": dusk_stats,
		"proving_ground": pg_stats,
		"day_path": day_path,
		"dusk_path": dusk_path,
		"proving_ground_path": pg_path,
	}))
	quit(0)


func _image_stats(img: Image) -> Dictionary:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var sum_luma: float = 0.0
	var min_luma: float = 1.0
	var max_luma: float = 0.0
	var samples: int = 0
	var step_x: int = maxi(w / 32, 1)
	var step_y: int = maxi(h / 18, 1)
	for y: int in range(0, h, step_y):
		for x: int in range(0, w, step_x):
			var c: Color = img.get_pixel(x, y)
			var luma: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
			sum_luma += luma
			min_luma = minf(min_luma, luma)
			max_luma = maxf(max_luma, luma)
			samples += 1
	return {
		"width": w,
		"height": h,
		"mean_luma": snappedf(sum_luma / maxf(float(samples), 1.0), 0.001),
		"luma_range": snappedf(max_luma - min_luma, 0.001),
	}
