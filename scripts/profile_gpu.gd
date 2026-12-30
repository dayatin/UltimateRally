extends SceneTree

func _init() -> void:
	call_deferred("_run_gpu_profile")

func _run_gpu_profile() -> void:
	var preset_name: String = "default"
	var event_name: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--preset="):
			preset_name = arg.substr(9).to_lower()
		elif arg.begins_with("--event="):
			event_name = arg.substr(8)

	if not event_name.is_empty():
		var tc: TrackConfig = TrackConfig.get_track_by_event_id(StringName(event_name))
		if tc != null:
			StageLaunchConfig.configure_track(tc)

	var packed: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	var stage: Node3D = packed.instantiate() as Node3D
	root.add_child(stage)

	var applied_profile: GraphicsQualityProfile = null
	match preset_name:
		"mobile_battery":
			applied_profile = GraphicsQualityProfile.create_mobile_preset(true)
		"mobile_balanced":
			applied_profile = GraphicsQualityProfile.create_mobile_preset(false)
		"low":
			applied_profile = GraphicsQualityProfile.create_desktop_preset(RallyEnums.QualityTier.LOW)
		"medium":
			applied_profile = GraphicsQualityProfile.create_desktop_preset(RallyEnums.QualityTier.MEDIUM)
		"high":
			applied_profile = GraphicsQualityProfile.create_desktop_preset(RallyEnums.QualityTier.HIGH)
		"ultra":
			applied_profile = GraphicsQualityProfile.create_desktop_preset(RallyEnums.QualityTier.ULTRA)
		"desktop_high":
			applied_profile = GraphicsQualityProfile.create_desktop_high_compat_preset()
		"desktop_ultra":
			applied_profile = GraphicsQualityProfile.create_desktop_ultra_compat_preset()

	if applied_profile != null:
		var mgr: LightingAndQualityManager = LightingAndQualityManager.new()
		var w_env: WorldEnvironment = stage.find_child("WorldEnvironment", true, false) as WorldEnvironment
		var sun: DirectionalLight3D = stage.find_child("SunLight", true, false) as DirectionalLight3D
		if sun == null:
			sun = stage.find_child("DirectionalLight3D", true, false) as DirectionalLight3D
		mgr.apply_profile(applied_profile, w_env, sun, root)
		mgr.free()

	for _w: int in range(30):
		await physics_frame
	for _p: int in range(15):
		await process_frame

	var draw_calls: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var primitives: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var objects_in_frame: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var vram_mb: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
	var tex_mb: float = Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / (1024.0 * 1024.0)
	var buf_mb: float = Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / (1024.0 * 1024.0)
	var static_mb: float = Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)

	print("PROFILE_GPU_JSON=" + JSON.stringify({
		"preset": preset_name,
		"draw_calls": draw_calls,
		"budget_dc": applied_profile.max_draw_calls_budget if applied_profile != null else 650,
		"atlas_resolution": applied_profile.atlas_resolution if applied_profile != null else 512,
		"anisotropy_level": applied_profile.anisotropy_level if applied_profile != null else 2,
		"primitives": primitives,
		"objects_in_frame": objects_in_frame,
		"vram_mb": snappedf(vram_mb, 0.01),
		"texture_mem_mb": snappedf(tex_mb, 0.01),
		"buffer_mem_mb": snappedf(buf_mb, 0.01),
		"static_mem_mb": snappedf(static_mb, 0.01),
		"resolution_scale": root.scaling_3d_scale,
	}))

	stage.queue_free()
	for _end_f: int in range(3):
		await process_frame
	quit(0)
