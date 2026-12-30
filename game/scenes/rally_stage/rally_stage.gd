extends Node3D

@export var world_seed: int = 2026
@export var race_mode: RaceModeController.RaceMode = RaceModeController.RaceMode.ENDLESS_HORIZON
@export var stage_length_m: float = 3000.0

var streamer: WorldStreamer
var weather_ctrl: DayNightWeatherController
var quality_mgr: LightingAndQualityManager
var adaptive_res: AdaptiveResolutionController
var sun_light: DirectionalLight3D
var moon_light: DirectionalLight3D
var world_env: WorldEnvironment
var horizon_mountains: MeshInstance3D
var landmark_root: Node3D = null
var _exposure_zones: Dictionary = {}

var player_vehicle: RallyVehicleBody
var player_rig: RallyVehicleRig
var player_glb_adapter: GlbVehicleAdapter = null
var damage_ctrl: VehicleDamageController
var vfx_ctrl: SurfaceVfxController
var audio_synth: VehicleAudioSynthesizer
var urban_ambience: UrbanAmbienceController = null
var urban_traffic: UrbanTrafficController = null
var camera_rig: RallyCameraRig
var codriver_gen: CoDriverPaceNoteGenerator
var codriver_speech: CoDriverSpeechQueue
var race_ctrl: RaceModeController
var hud: RallyHud
var touch_overlay: TouchControlsOverlay

var ai_coordinator: AiRaceCoordinator
var ai_vehicles: Array[RallyVehicleBody] = []
var ai_rigs: Array[RallyVehicleRig] = []
var ai_glb_adapters: Array[GlbVehicleAdapter] = []
var ai_build_specs: Array[VehicleBuildSpec] = []
var ghost_rig: RallyVehicleRig
var _reference_ghost: GhostRecorder
var replay_buffer: InstantReplayBuffer = InstantReplayBuffer.new()

var _finish_overlay: Control
var _finish_handled: bool = false
var _last_rank: int = 1
var _opp_positions_buf: Array[Vector3] = []
var _ai_hold_input: InputState = null
var _empty_hazards: Array[Vector3] = []
var _weather_apply_accum: float = 0.0
var _hud_update_accum: float = 0.0
var _last_applied_res_scale: float = -1.0


func _ready() -> void:
	WorldOrigin.reset_origin()

	world_seed = StageLaunchConfig.world_seed
	race_mode = StageLaunchConfig.race_mode
	stage_length_m = StageLaunchConfig.stage_length_m

	sun_light = DirectionalLight3D.new()
	add_child(sun_light)
	moon_light = DirectionalLight3D.new()
	moon_light.name = "MoonRimLight"
	moon_light.shadow_enabled = false
	moon_light.visible = false
	add_child(moon_light)
	world_env = WorldEnvironment.new()
	world_env.environment = Environment.new()
	add_child(world_env)

	var is_mobile: bool = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	var loaded_prof: SaveProfileData = SaveManager.load_profile()["profile"] as SaveProfileData
	# Respect display refresh rate (60 / 90 / 120 Hz) and smooth interpolated physics
	var supported_modes: Array[int] = AdaptiveResolutionController.get_supported_refresh_modes()
	var max_hz: int = supported_modes[supported_modes.size() - 1]
	AdaptiveResolutionController.apply_frame_pacing(max_hz)
	Engine.physics_ticks_per_second = 60 if is_mobile else 120
	quality_mgr = LightingAndQualityManager.new()
	add_child(quality_mgr)
	var startup_profile: GraphicsQualityProfile = (
		GraphicsQualityProfile.create_mobile_preset(loaded_prof.graphics_tier == RallyEnums.QualityTier.LOW)
		if is_mobile
		else GraphicsQualityProfile.create_desktop_preset(loaded_prof.graphics_tier)
	)
	quality_mgr.apply_profile(startup_profile, world_env, sun_light, get_viewport())

	weather_ctrl = DayNightWeatherController.new()
	weather_ctrl.time_of_day_hours = StageLaunchConfig.time_of_day_hour
	weather_ctrl.set_target_weather(StageLaunchConfig.weather_type)
	weather_ctrl.dynamic_weather_enabled = (race_mode == RaceModeController.RaceMode.ENDLESS_HORIZON)
	add_child(weather_ctrl)

	var is_circuit: bool = (race_mode == RaceModeController.RaceMode.CIRCUIT_LOOP or race_mode == RaceModeController.RaceMode.STAGE_RALLY)
	streamer = WorldStreamer.new()
	streamer.world_seed = world_seed
	streamer.use_background_threads = false
	streamer.chunks_ahead = clampi(quality_mgr.active_profile.chunk_view_ahead, 2, 5)
	streamer.chunks_behind = 1 if is_mobile else 2
	streamer.max_in_flight_jobs = 2 if is_mobile else 3
	streamer.closed_loop = is_circuit
	streamer.loop_length_m = maxf(round(stage_length_m / 100.0) * 100.0, 1200.0) if is_circuit else 0.0
	if StageLaunchConfig.lock_single_biome:
		streamer.custom_biomes = [BiomeDefinition.create_default(StageLaunchConfig.biome)]
	add_child(streamer)
	streamer.update_for_focus(Vector3.ZERO)
	# Switch to async background WorkerThreadPool streaming after initial spawn chunks are solid,
	# eliminating main-thread terrain/prop generation stutter during driving.
	streamer.use_background_threads = true
	weather_ctrl.step_simulation(0.016)
	weather_ctrl.apply_to_scene(sun_light, world_env, streamer.get_active_terrain_materials(), moon_light)

	# 360-degree distant mountain range skyline ring (hidden in flat urban cities — replaced by skyline)
	var is_urban_biome: bool = StageLaunchConfig.lock_single_biome and (
		StageLaunchConfig.biome == RallyEnums.BiomeType.NEW_YORK_CITY
		or StageLaunchConfig.biome == RallyEnums.BiomeType.DESERT_CITY
		or StageLaunchConfig.biome == RallyEnums.BiomeType.RUSSIAN_CITY
	)
	horizon_mountains = MeshInstance3D.new()
	horizon_mountains.name = "HorizonMountainRing"
	horizon_mountains.mesh = EnvironmentPropMeshBuilder.build_horizon_mountain_ring(world_seed)
	horizon_mountains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horizon_mountains.visible = not (is_urban_biome and StageLaunchConfig.biome != RallyEnums.BiomeType.DESERT_CITY)
	if StageLaunchConfig.biome == RallyEnums.BiomeType.DESERT_CITY:
		horizon_mountains.scale = Vector3(1.0, 0.36, 1.0)
	add_child(horizon_mountains)
	if StageLaunchConfig.lock_single_biome:
		_apply_biome_atmosphere(StageLaunchConfig.biome)

	var spawn_s: SplineSample = streamer.spline.sample_at_distance(10.0)
	var lm_vis_end: float = 420.0
	match quality_mgr.active_profile.tier:
		RallyEnums.QualityTier.LOW:
			lm_vis_end = 220.0
		RallyEnums.QualityTier.MEDIUM:
			lm_vis_end = 300.0
		RallyEnums.QualityTier.ULTRA:
			lm_vis_end = 520.0
	var lm_plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(
		StageLaunchConfig.biome,
		world_seed,
		stage_length_m
	)
	_exposure_zones = TrackLandmarkLibrary.extract_exposure_zones(lm_plan)
	landmark_root = TrackLandmarkLibrary.spawn_landmarks_for_stage(
		self,
		streamer.spline,
		StageLaunchConfig.biome,
		world_seed,
		stage_length_m,
		lm_vis_end
	)
	TrackLandmarkLibrary.update_spatial_streaming(landmark_root, spawn_s.position, 640.0)
	if is_urban_biome:
		urban_traffic = UrbanTrafficController.new()
		var enable_main_traffic: bool = StageLaunchConfig.traffic_enabled or (race_mode == RaceModeController.RaceMode.FREE_ROAM)
		urban_traffic.setup(streamer.spline, StageLaunchConfig.biome, stage_length_m, enable_main_traffic, world_seed)
		landmark_root.add_child(urban_traffic)
	var active_vid: StringName = loaded_prof.active_vehicle_id
	var player_spec: VehicleBuildSpec = StageLaunchConfig.player_build_spec
	if player_spec == null:
		player_spec = loaded_prof.get_build_spec(active_vid)
	var roster_entry: Dictionary = VehicleRoster.get_vehicle_by_id(player_spec.vehicle_id)
	var base_cfg: VehicleConfig = roster_entry["config"] as VehicleConfig
	var tuning_setup: VehicleTuningSetup = player_spec.to_tuning_setup()
	var vid_key: String = String(player_spec.vehicle_id)
	if loaded_prof.vehicle_tunings.has(vid_key) and loaded_prof.vehicle_tunings[vid_key] is Dictionary:
		tuning_setup = VehicleTuningSetup.from_dict(loaded_prof.vehicle_tunings[vid_key] as Dictionary)

	var spawn_y: float = _compute_spawn_height(base_cfg)
	var effective_cfg: VehicleConfig = tuning_setup.apply_to_config(base_cfg)
	effective_cfg.lsd_lock_ratio = clampf(effective_cfg.lsd_lock_ratio + 0.06 * float(clampi(player_spec.diff_level, 0, 3)), 0.20, 0.90)
	ai_coordinator = AiRaceCoordinator.new()
	add_child(ai_coordinator)
	ai_coordinator.setup(streamer.spline)
	var max_ai_for_tier: int = AiRaceCoordinator.get_max_grid_cars(quality_mgr.active_profile.tier) - 1
	var grid_ai_count: int = clampi(StageLaunchConfig.ai_opponent_count, 0, max_ai_for_tier) if race_mode != RaceModeController.RaceMode.TIME_TRIAL else 0
	var player_spawn_pos: Vector3 = spawn_s.position + Vector3(0.0, spawn_y, 0.0)
	var player_spawn_fwd: Vector3 = spawn_s.forward
	if grid_ai_count > 0:
		ai_coordinator.build_start_grid(1 + grid_ai_count, 10.0)
		var p_slot: Dictionary = ai_coordinator.get_start_grid_slot(0)
		if not p_slot.is_empty():
			player_spawn_pos = (p_slot["position"] as Vector3) + Vector3(0.0, spawn_y, 0.0)
			player_spawn_fwd = p_slot["forward"] as Vector3
	player_vehicle = _create_rally_vehicle(effective_cfg, true, player_spawn_pos, player_spawn_fwd)
	player_vehicle.nitrous.configure_level(player_spec.nitrous_level)
	player_rig = RallyVehicleRig.new(player_vehicle.config)
	tuning_setup.apply_to_rig(player_rig)
	player_rig.apply_build_spec(player_spec)
	player_rig.apply_lod_policy(quality_mgr.active_profile.tier, true)
	player_vehicle.add_child(player_rig)
	if roster_entry.has("external_glb_path"):
		player_glb_adapter = GlbVehicleAdapter.new()
		player_glb_adapter.position = Vector3(0.0, -0.32, 0.0)
		var g_loaded: bool = player_glb_adapter.load_glb_vehicle(
			str(roster_entry["external_glb_path"]),
			float(roster_entry.get("glb_scale", 1.0)),
			float(roster_entry.get("glb_yaw_offset_deg", 180.0))
		)
		if g_loaded:
			player_glb_adapter.apply_build_spec(player_spec)
			player_glb_adapter.apply_lod_policy(quality_mgr.active_profile.tier, true)
			player_vehicle.add_child(player_glb_adapter)
			player_rig.visible = false
		else:
			player_glb_adapter.free()
			player_glb_adapter = null
	# Note: ReflectionProbe removed from moving player_vehicle because a static UPDATE_ONCE box probe
	# creates a hard-edged 26x26m rectangular artifact following the car across terrain (especially in OpenGL3).
	# Global sky IBL (REFLECTION_SOURCE_SKY) provides seamless reflections with zero moving boundaries.
	add_child(player_vehicle)

	# Spawn live multi-car AI opponents or Time Trial Ghost Car
	if race_mode != RaceModeController.RaceMode.TIME_TRIAL:
		_spawn_ai_opponents(StageLaunchConfig.ai_opponent_count, StageLaunchConfig.ai_skill)
	else:
		_spawn_ghost_car(base_cfg)
		_reference_ghost = GhostRecorder.new()

	adaptive_res = AdaptiveResolutionController.new()
	adaptive_res.configure_from_profile(quality_mgr.active_profile)
	if quality_mgr.active_profile.tier != RallyEnums.QualityTier.LOW:
		var max_supported_fps: int = supported_modes[supported_modes.size() - 1]
		adaptive_res.target_fps = float(max_supported_fps)
		adaptive_res.smoothed_frame_ms = adaptive_res.get_target_frame_ms()

	damage_ctrl = VehicleDamageController.new()
	vfx_ctrl = SurfaceVfxController.new()
	vfx_ctrl.apply_quality_profile(quality_mgr.active_profile)
	add_child(vfx_ctrl)

	audio_synth = VehicleAudioSynthesizer.new()
	audio_synth.configure_engine_profile(VehicleAudioSynthesizer.profile_from_body_style(effective_cfg.body_style, effective_cfg.peak_torque_nm))
	player_vehicle.add_child(audio_synth)
	audio_synth.trigger_engine_startup()

	if is_urban_biome:
		urban_ambience = UrbanAmbienceController.new()
		add_child(urban_ambience)
		urban_ambience.setup_for_biome(StageLaunchConfig.biome)

	camera_rig = RallyCameraRig.new()
	add_child(camera_rig)

	codriver_gen = CoDriverPaceNoteGenerator.new()
	add_child(codriver_gen)
	codriver_speech = CoDriverSpeechQueue.new()
	add_child(codriver_speech)
	codriver_gen.pace_note_called.connect(codriver_speech.enqueue_callout)

	race_ctrl = RaceModeController.new()
	add_child(race_ctrl)
	if is_circuit:
		var target_laps: int = 0 if race_mode == RaceModeController.RaceMode.CIRCUIT_LOOP else maxi(StageLaunchConfig.target_laps, 1)
		race_ctrl.configure_circuit(streamer.loop_length_m, target_laps, StageLaunchConfig.event_id, race_mode)
	else:
		race_ctrl.configure_race(race_mode, stage_length_m, StageLaunchConfig.event_id)
	race_ctrl.start_countdown()

	hud = RallyHud.new()
	add_child(hud)
	codriver_speech.callout_started.connect(hud.show_pace_note)
	codriver_speech.callout_finished.connect(func() -> void: hud.show_pace_note(""))
	_wire_pause_menu()

	touch_overlay = TouchControlsOverlay.new()
	add_child(touch_overlay)
	touch_overlay.pause_requested.connect(func() -> void:
		if hud != null and hud.pause_overlay != null:
			hud.pause_overlay.toggle_pause()
	)
	touch_overlay.camera_cycle_requested.connect(func() -> void:
		if camera_rig != null:
			camera_rig.cycle_mode()
			hud.set_camera_mode_name(camera_rig.get_mode_name())
			audio_synth.set_interior_mix(camera_rig.get_mode_name().to_upper().contains("COCKPIT"))
	)
	touch_overlay.reset_requested.connect(func() -> void:
		_enforce_terrain_containment(player_vehicle, streamer.current_distance_m)
	)


func _apply_biome_atmosphere(b_type: RallyEnums.BiomeType) -> void:
	var bp: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(b_type)
	if weather_ctrl != null:
		weather_ctrl.biome_fog_override = bp.fog_color
		weather_ctrl.biome_fog_blend = 0.55
		match b_type:
			RallyEnums.BiomeType.NORDIC_SNOW:
				weather_ctrl.biome_exposure_bias = -0.12
			RallyEnums.BiomeType.FOREST_GRAVEL:
				weather_ctrl.biome_exposure_bias = -0.03
			RallyEnums.BiomeType.ALPINE_PASS:
				weather_ctrl.biome_exposure_bias = 0.02
			RallyEnums.BiomeType.NEW_YORK_CITY:
				weather_ctrl.biome_exposure_bias = 0.00
			RallyEnums.BiomeType.DESERT_CITY:
				weather_ctrl.biome_exposure_bias = -0.14
			RallyEnums.BiomeType.RUSSIAN_CITY:
				weather_ctrl.biome_exposure_bias = -0.14
			RallyEnums.BiomeType.VOLCANIC_ASH:
				weather_ctrl.biome_exposure_bias = 0.22
			_:
				weather_ctrl.biome_exposure_bias = 0.0
	if world_env != null and world_env.environment != null:
		world_env.environment.fog_light_color = world_env.environment.fog_light_color.lerp(bp.fog_color, 0.55)
		world_env.environment.fog_density = lerpf(world_env.environment.fog_density, bp.fog_density, 0.45)
	if horizon_mountains != null:
		var m_mat: StandardMaterial3D = PbrMaterialFactory.create_surface_pbr_material("rock")
		# Fog-matched aerial perspective blend for 1.2-3.5 km distant vista rings (S3.1.1)
		m_mat.albedo_color = PbrMaterialFactory.clamp_pbr_albedo(bp.rock_color.lerp(bp.fog_color, 0.44))
		m_mat.vertex_color_use_as_albedo = true
		m_mat.roughness = 0.96
		m_mat.normal_scale = 1.2
		m_mat.uv1_triplanar = true
		m_mat.uv1_scale = Vector3(0.008, 0.008, 0.008)
		horizon_mountains.material_override = m_mat
	if sun_light != null:
		match b_type:
			RallyEnums.BiomeType.DESERT_CANYON:
				sun_light.light_color = Color(1.0, 0.90, 0.76)
				sun_light.light_energy = maxf(sun_light.light_energy, 1.35)
			RallyEnums.BiomeType.NORDIC_SNOW, RallyEnums.BiomeType.RUSSIAN_CITY:
				sun_light.light_color = Color(0.84, 0.91, 1.0)
				sun_light.light_energy = minf(sun_light.light_energy, 1.15)
			RallyEnums.BiomeType.ALPINE_PASS:
				sun_light.light_color = Color(0.88, 0.92, 0.98)


func _compute_spawn_height(cfg: VehicleConfig) -> float:
	# Equilibrium ride height (~rest_len + wheel_r - static sag) + small settle margin over +0.03m road crown
	return cfg.suspension_rest_length_m + cfg.wheel_radius_m + 0.04


func _create_rally_vehicle(cfg: VehicleConfig, is_player: bool, pos: Vector3, fwd: Vector3) -> RallyVehicleBody:
	var v: RallyVehicleBody = RallyVehicleBody.new()
	v.config = cfg
	v.use_rally_input_autoload = is_player
	v.position = pos
	if fwd.length_squared() > 1e-4:
		v.basis = Basis.looking_at(fwd.normalized(), Vector3.UP)
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	# Raised slightly above wheel mount y=0 so full 0.24m suspension travel clears crests without belly snagging
	box.size = Vector3(1.78, 0.78, 4.05)
	col.shape = box
	col.position = Vector3(0.0, 0.42, 0.0)
	v.add_child(col)
	v.surface_query_callback = func(hit_pt: Vector3) -> SurfaceSample:
		if streamer == null or streamer.spline == null:
			return null
		var origin_off: Vector3 = streamer.get_accumulated_origin_offset() if streamer.has_method("get_accumulated_origin_offset") else streamer._accumulated_origin_offset
		var wet: float = weather_ctrl.current_weather.surface_wetness if weather_ctrl != null else 0.0
		var sample: SurfaceSample = TerrainChunkBuilder.query_surface_at_position(hit_pt + origin_off, streamer.spline, streamer.current_distance_m, wet)
		if weather_ctrl != null:
			SurfacePhysicsTable.apply_weather_effects(sample, weather_ctrl.current_weather)
		return sample
	return v


func _spawn_ai_opponents(count: int, skill: AiDifficultyProfile.SkillTier) -> void:
	var roster: Array[Dictionary] = VehicleRoster.get_all_vehicles()
	# Distinct visual archetypes per opponent (truck, Group B box, GT coupe, or CC0 external GLB)
	var ai_indices: Array[int] = [12, 11, 10]
	if roster.size() >= 23:
		var pick_set: int = abs(world_seed) % 3
		if pick_set == 0:
			ai_indices = [12, 11, 20] # Outback V8 Raid, Valhalla S1 Quattro, Q-Rally GT (CC0)
		elif pick_set == 1:
			ai_indices = [19, 10, 14] # K-Baja Truck (CC0), Stuttgart 911 Dakar, K-Hatch Sport (CC0)
		else:
			ai_indices = [22, 13, 16] # Q-Dakar 4x4 (CC0), Dune Raider T1+, K-Apex Cup (CC0)
	ai_glb_adapters.clear()
	ai_build_specs.clear()
	var used_plates: Array[String] = []
	if player_rig != null and not player_rig.applied_plate_text.is_empty():
		used_plates.append(player_rig.applied_plate_text)
	var player_base_tq: float = player_vehicle.config.peak_torque_nm if player_vehicle != null and player_vehicle.config != null else 480.0
	var player_dt: VehicleConfig.DrivetrainType = player_vehicle.config.drivetrain if player_vehicle != null and player_vehicle.config != null else VehicleConfig.DrivetrainType.FWD
	var ai_tq_mults: Array[float] = [0.85, 0.90, 0.95, 0.92, 0.88, 0.94, 0.96, 0.89, 0.91, 0.93, 0.87]
	var max_ai_for_tier: int = AiRaceCoordinator.get_max_grid_cars(quality_mgr.active_profile.tier) - 1
	var spawn_count: int = clampi(count, 0, max_ai_for_tier)
	if ai_coordinator.start_grid_slots.size() < 1 + spawn_count:
		ai_coordinator.build_start_grid(1 + spawn_count, 10.0)
	for i: int in range(spawn_count):
		var slot: Dictionary = ai_coordinator.get_start_grid_slot(i + 1)
		var start_d: float = float(slot.get("spline_dist", 10.0 + float(i + 1) * AiRaceCoordinator.GRID_LONGITUDINAL_SPACING_M))
		var lat_off: float = float(slot.get("lateral_offset", 0.0))
		var s: SplineSample = slot.get("sample", streamer.spline.sample_at_distance(start_d)) as SplineSample
		var r_idx: int = ai_indices[i] if i < ai_indices.size() else (i * 2 + 1)
		var entry: Dictionary = roster[r_idx % roster.size()]
		var base_ai_cfg: VehicleConfig = entry["config"] as VehicleConfig
		var cfg: VehicleConfig = base_ai_cfg.duplicate(true) as VehicleConfig
		# Keep AI performance fairly matched to the player's car while preserving unique body designs
		cfg.peak_torque_nm = player_base_tq * ai_tq_mults[i % ai_tq_mults.size()]
		cfg.drivetrain = player_dt
		var spawn_pos: Vector3 = (slot.get("position", s.position + s.right * lat_off) as Vector3) + Vector3(0.0, _compute_spawn_height(cfg), 0.0)
		var ai_car: RallyVehicleBody = _create_rally_vehicle(cfg, false, spawn_pos, s.forward)
		ai_car.name = "AiRallyCar_%d" % i
		var ai_spec: VehicleBuildSpec = VehicleBuildSpec.create_ai_team_spec(entry, i + 1, used_plates)
		used_plates.append(ai_spec.plate_text)
		ai_build_specs.append(ai_spec)
		var rig: RallyVehicleRig = RallyVehicleRig.new(cfg)
		rig.apply_build_spec(ai_spec)
		var use_compact_proxy: bool = (spawn_count >= 5 and i >= 2)
		var ai_lod_tier: RallyEnums.QualityTier = quality_mgr.active_profile.tier if not use_compact_proxy else RallyEnums.QualityTier.LOW
		rig.apply_lod_policy(ai_lod_tier, false)
		if use_compact_proxy:
			rig.enable_compact_grid_proxy()
		ai_car.add_child(rig)
		var glb_ad: GlbVehicleAdapter = null
		if i < 2 and entry.has("external_glb_path"):
			glb_ad = GlbVehicleAdapter.new()
			glb_ad.position = Vector3(0.0, -0.32, 0.0)
			if glb_ad.load_glb_vehicle(
				str(entry["external_glb_path"]),
				float(entry.get("glb_scale", 1.0)),
				float(entry.get("glb_yaw_offset_deg", 180.0))
			):
				glb_ad.apply_build_spec(ai_spec)
				glb_ad.apply_lod_policy(ai_lod_tier, false)
				ai_car.add_child(glb_ad)
				rig.visible = false
			else:
				glb_ad.free()
				glb_ad = null
		add_child(ai_car)
		ai_vehicles.append(ai_car)
		ai_rigs.append(rig)
		ai_glb_adapters.append(glb_ad)
		ai_coordinator.register_ai(StringName("ai_%d" % i), skill, start_d, lat_off, i)


func _spawn_ghost_car(cfg: VehicleConfig) -> void:
	ghost_rig = RallyVehicleRig.new(cfg)
	ghost_rig.name = "TimeTrialGhostCar"
	ghost_rig.apply_livery_colors(Color(0.20, 0.85, 0.98), Color(0.80, 0.96, 1.0))
	if ghost_rig.paint_material != null:
		ghost_rig.paint_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost_rig.paint_material.albedo_color.a = 0.42
	ghost_rig.visible = false
	ghost_rig.apply_lod_policy(quality_mgr.active_profile.tier, false)
	add_child(ghost_rig)


func _wire_pause_menu() -> void:
	if hud == null or hud.pause_overlay == null:
		return
	hud.pause_overlay.resume_requested.connect(func() -> void: _set_paused(false))
	hud.pause_overlay.restart_requested.connect(func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene()
	)
	hud.pause_overlay.quit_to_menu_requested.connect(func() -> void:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
	)
	hud.pause_overlay.quality_tier_selected.connect(func(tier: RallyEnums.QualityTier) -> void:
		quality_mgr.apply_quality_tier(tier, world_env, sun_light, get_viewport())
		if adaptive_res != null:
			adaptive_res.configure_from_profile(quality_mgr.active_profile)
		vfx_ctrl.apply_quality_profile(quality_mgr.active_profile)
		if player_rig != null:
			player_rig.apply_lod_policy(tier, true)
		for ai_r: RallyVehicleRig in ai_rigs:
			ai_r.apply_lod_policy(tier, false)
		if ghost_rig != null:
			ghost_rig.apply_lod_policy(tier, false)
	)
	hud.pause_overlay.camera_cycle_requested.connect(func() -> void:
		camera_rig.cycle_mode()
		hud.set_camera_mode_name(camera_rig.get_mode_name())
		audio_synth.set_interior_mix(camera_rig.get_mode_name().to_upper().contains("COCKPIT"))
	)
	hud.pause_overlay.high_contrast_toggled.connect(func(on: bool) -> void:
		hud.apply_accessibility(1.0, on)
	)


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	if hud != null and hud.pause_overlay != null:
		hud.pause_overlay.visible = paused


func _exit_tree() -> void:
	# Release cached landmark GLB PackedScenes so switching tracks never accumulates city libraries in RAM.
	TrackLandmarkLibrary.clear_scene_cache()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if is_inside_tree() and not _finish_handled and not get_tree().paused:
			_set_paused(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		# Keep the game paused on resume so mobile players can regain grip before continuing.
		if is_inside_tree() and not _finish_handled and hud != null and hud.pause_overlay != null:
			hud.pause_overlay.visible = get_tree().paused
	elif what == NOTIFICATION_OS_MEMORY_WARNING:
		# Release unused static asset caches on mobile OS memory pressure to prevent OOM kills.
		TrackLandmarkLibrary.clear_scene_cache()
		PbrMaterialFactory.clear_caches()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _finish_handled:
		_set_paused(not get_tree().paused)
	elif event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_H and player_rig != null:
				player_rig.set_high_beams(not player_rig.is_high_beam_enabled())
			elif ke.keycode == KEY_M and player_vehicle != null:
				player_vehicle.set_manual_transmission(not player_vehicle.is_manual_transmission())
			elif ke.keycode == KEY_E and player_vehicle != null and player_vehicle.is_manual_transmission():
				player_vehicle.drivetrain.request_shift_up(player_vehicle.config)
			elif ke.keycode == KEY_Q and player_vehicle != null and player_vehicle.is_manual_transmission():
				player_vehicle.drivetrain.request_shift_down(player_vehicle.config)
			elif ke.keycode == KEY_BRACKETLEFT and player_vehicle != null:
				player_vehicle.adjust_brake_bias(-0.02)
			elif ke.keycode == KEY_BRACKETRIGHT and player_vehicle != null:
				player_vehicle.adjust_brake_bias(0.02)
			elif ke.keycode == KEY_P and replay_buffer != null:
				if replay_buffer.is_active():
					replay_buffer.stop_replay()
				else:
					replay_buffer.start_replay()


func _physics_process(delta: float) -> void:
	if player_vehicle == null:
		return

	# Floating-origin rebase check
	var shift: Vector3 = WorldOrigin.check_and_rebase(player_vehicle.global_position)
	if shift != Vector3.ZERO:
		player_vehicle.global_position += shift
		for ai_v: RallyVehicleBody in ai_vehicles:
			ai_v.global_position += shift
		if ghost_rig != null:
			ghost_rig.global_position += shift
		if landmark_root != null:
			landmark_root.global_position += shift

	streamer.update_for_focus(player_vehicle.global_position)
	if horizon_mountains != null:
		horizon_mountains.global_position = Vector3(player_vehicle.global_position.x, player_vehicle.global_position.y - 18.0, player_vehicle.global_position.z)
	_enforce_terrain_containment(player_vehicle, streamer.current_distance_m)
	var exp_zone: Dictionary = TrackLandmarkLibrary.evaluate_exposure_zone_at(
		streamer.current_distance_m,
		stage_length_m,
		streamer.spline.closed_loop,
		_exposure_zones
	)
	weather_ctrl.update_exposure_zone(bool(exp_zone["in_tunnel"]), float(exp_zone["streetlamp_factor"]))
	if audio_synth != null:
		audio_synth.set_acoustic_environment(bool(exp_zone["in_tunnel"]), false)
	weather_ctrl.step_simulation(delta)
	_weather_apply_accum += delta
	if _weather_apply_accum >= 0.05:
		_weather_apply_accum = 0.0
		weather_ctrl.apply_to_scene(sun_light, world_env, streamer.get_active_terrain_materials(), moon_light)
	EnvironmentPropMeshBuilder.update_foliage_interactions(
		weather_ctrl.current_weather.wind_vector,
		player_vehicle.global_position,
		player_vehicle.telemetry.speed_mps
	)

	var tel: VehicleTelemetry = player_vehicle.telemetry
	var inp: InputState = player_vehicle.current_input
	if inp.camera_cycle:
		camera_rig.cycle_mode()
		hud.set_camera_mode_name(camera_rig.get_mode_name())
		audio_synth.set_interior_mix(camera_rig.get_mode_name().to_upper().contains("COCKPIT"))
	if tel.impact_impulse > VehicleDamageController.MIN_IMPACT_IMPULSE_NS:
		var dmg_res: Dictionary = damage_ctrl.apply_impact(Vector3(0.0, 0.3, -1.5), tel.impact_impulse)
		damage_ctrl.apply_visual_damage(player_rig, player_glb_adapter)
		if not (dmg_res.get("detached_parts", []) as Array).is_empty():
			damage_ctrl.spawn_detached_debris(self, player_vehicle.global_position + Vector3(0.0, 0.6, 0.0))
		player_vehicle.set_damage_modifiers(damage_ctrl.compute_mechanical_modifiers())

	# Step live AI opponents & collect world-space positions (reusing buffers to eliminate 60–120Hz GC churn)
	var origin_off: Vector3 = streamer._accumulated_origin_offset
	_opp_positions_buf.clear()
	if _ai_hold_input == null:
		_ai_hold_input = InputState.new()
		_ai_hold_input.brake = 1.0
	var can_drive: bool = race_ctrl.state == RallyEnums.RaceState.RACING
	for i: int in range(ai_vehicles.size()):
		var ai_v: RallyVehicleBody = ai_vehicles[i]
		var ai_in: InputState = _ai_hold_input
		if can_drive:
			ai_in = ai_coordinator.step_agent_input(
				i,
				ai_v.global_position + origin_off,
				-ai_v.global_transform.basis.z,
				ai_v.global_transform.basis.x,
				ai_v.telemetry.speed_mps,
				streamer.current_distance_m,
				_empty_hazards,
				weather_ctrl.current_weather.surface_wetness,
				delta
			)
		ai_v.set_input_state(ai_in)
		_enforce_terrain_containment(ai_v, streamer.current_distance_m)
		if i < ai_glb_adapters.size() and ai_glb_adapters[i] != null:
			ai_glb_adapters[i].update_from_telemetry(ai_v.telemetry, ai_v.config, delta)
		else:
			ai_rigs[i].update_from_telemetry(ai_v.telemetry, ai_in, weather_ctrl.current_weather, null, weather_ctrl.headlights_recommended, delta)
		_opp_positions_buf.append(ai_v.global_position + origin_off)

	# Update Time Trial Ghost Car playback from reference best-run ghost (not live recording)
	if ghost_rig != null and _reference_ghost != null and not _reference_ghost.samples.is_empty():
		var g_sample: Dictionary = _reference_ghost.sample_at_time(race_ctrl.elapsed_time_s)
		if bool(g_sample.get("valid", false)):
			ghost_rig.visible = true
			ghost_rig.global_position = (g_sample["pos"] as Vector3) - origin_off
			ghost_rig.rotation = Vector3(0.0, float(g_sample["yaw"]), 0.0)
	elif ghost_rig != null:
		ghost_rig.visible = false

	if adaptive_res != null:
		var next_scale: float = adaptive_res.record_frame(delta)
		if not is_equal_approx(next_scale, _last_applied_res_scale):
			_last_applied_res_scale = next_scale
			adaptive_res.apply_to_viewport(get_viewport())

	# Compute live standings rank & refresh HUD/minimap at ~30 Hz (saves ~75% UI/sort CPU at 120 Hz physics)
	var total_racers: int = 1 + ai_vehicles.size()
	_hud_update_accum += delta
	var should_update_hud: bool = _hud_update_accum >= 0.033
	if should_update_hud:
		_hud_update_accum = 0.0
		if landmark_root != null:
			TrackLandmarkLibrary.update_spatial_streaming(landmark_root, player_vehicle.global_position, 640.0)
			var now_s: float = Time.get_ticks_msec() * 0.001
			TrackLandmarkLibrary.update_urban_animations(landmark_root, now_s)
			if urban_traffic != null:
				urban_traffic.step(0.033, now_s)
				if urban_traffic.check_near_miss(player_vehicle.global_position + origin_off, player_vehicle.telemetry.speed_mps):
					player_vehicle.nitrous.award_near_miss()
		var standings: Array[Dictionary] = ai_coordinator.get_standings(streamer.current_distance_m)
		_last_rank = 1
		for idx: int in range(standings.size()):
			if bool(standings[idx].get("is_player", false)):
				_last_rank = idx + 1
				break

	if player_glb_adapter != null:
		player_glb_adapter.update_from_telemetry(tel, player_vehicle.config, delta)
	else:
		player_rig.update_from_telemetry(tel, inp, weather_ctrl.current_weather, damage_ctrl.state, weather_ctrl.headlights_recommended, delta)
	vfx_ctrl.update_from_telemetry(tel, -player_vehicle.global_transform.basis.z, weather_ctrl.current_weather.surface_wetness)
	vfx_ctrl.update_vehicle_smoke(player_vehicle.global_position, -player_vehicle.global_transform.basis.z, tel, damage_ctrl.state)
	# 30-second instant replay recording / playback (S7.3.2)
	if replay_buffer != null:
		if replay_buffer.is_active():
			var rep_f: Dictionary = replay_buffer.step_replay(delta)
			if bool(rep_f.get("valid", false)):
				player_vehicle.global_transform = Transform3D(rep_f["basis"] as Basis, rep_f["pos"] as Vector3)
				camera_rig.update_camera(player_vehicle.global_transform, tel, delta)
				return
		elif race_ctrl.state == RallyEnums.RaceState.RACING:
			replay_buffer.record_sample(player_vehicle.global_position, player_vehicle.global_transform.basis, tel.speed_mps, tel.gear, tel.rpm, inp.steer, inp.brake, delta)

	vfx_ctrl.update_weather_precipitation(
		weather_ctrl.current_weather,
		player_vehicle.global_position,
		-player_vehicle.global_transform.basis.z,
		weather_ctrl.headlights_recommended,
		StageLaunchConfig.biome,
		weather_ctrl.sun_elevation_deg
	)
	audio_synth.update_from_telemetry(tel, weather_ctrl.current_weather, inp.handbrake, delta)
	camera_rig.update_camera(player_vehicle.global_transform, tel, delta)

	codriver_gen.update_for_vehicle(streamer.current_distance_m, tel.speed_mps, streamer.spline)
	codriver_speech.step_queue(delta)
	race_ctrl.step_race(streamer.current_distance_m, player_vehicle.global_position + origin_off, player_vehicle.rotation.y, tel.slip_angle_rad, tel.speed_mps, delta)
	if should_update_hud:
		var cur_sp: SplineSample = streamer.spline.sample_at_distance(streamer.current_distance_m)
		var player_lat_m: float = ((player_vehicle.global_position + origin_off) - cur_sp.position).dot(cur_sp.right)
		race_ctrl.step_track_limits(player_lat_m, cur_sp.road_half_width, tel.speed_mps, delta)
		var leader_dist_m: float = streamer.current_distance_m
		for ag_s: Dictionary in ai_coordinator.agents:
			leader_dist_m = maxf(leader_dist_m, float(ag_s.get("spline_dist", 0.0)))
		var gap_s: float = maxf(leader_dist_m - streamer.current_distance_m, 0.0) / maxf(tel.speed_mps, 18.0)
		hud.update_telemetry(tel, race_ctrl, damage_ctrl.state, _last_rank, total_racers, gap_s)
		hud.update_minimap(streamer.spline, streamer.current_distance_m, player_vehicle.global_position + origin_off, -player_vehicle.global_transform.basis.z, _opp_positions_buf)

	if race_ctrl.state == RallyEnums.RaceState.FINISHED and not _finish_handled:
		_handle_stage_finished()


func _enforce_terrain_containment(v: RallyVehicleBody, hint_dist_m: float) -> void:
	if v == null or streamer == null or streamer.spline == null:
		return
	var origin_off: Vector3 = streamer._accumulated_origin_offset
	var world_pos: Vector3 = v.global_position + origin_off
	var proj_d: float = streamer.spline.project_position_to_distance(world_pos, hint_dist_m, 160.0)
	var sp: SplineSample = streamer.spline.sample_at_distance(proj_d)
	var lat_dist: float = absf((world_pos - sp.position).dot(sp.right))
	# Recover to exact LOCAL coordinates on shifted terrain chunks if vehicle drops below or exits outer 72m boundary
	if world_pos.y < sp.position.y - 4.5 or lat_dist > 72.0:
		v.global_position = (sp.position - origin_off) + Vector3(0.0, 1.0, 0.0)
		if sp.forward.length_squared() > 1e-4:
			v.basis = Basis.looking_at(sp.forward.normalized(), Vector3.UP)
		v.linear_velocity = Vector3.ZERO
		v.angular_velocity = Vector3.ZERO


func _handle_stage_finished() -> void:
	_finish_handled = true
	var loaded: Dictionary = SaveManager.load_profile()
	var prof: SaveProfileData = loaded["profile"] as SaveProfileData
	var result_dict: Dictionary = race_ctrl.get_result_summary()
	var reward: Dictionary = CareerManager.record_event_result(prof, StageLaunchConfig.event_id, _last_rank, result_dict)
	var podium_bd: Dictionary = race_ctrl.build_podium_breakdown(_last_rank, 1 + ai_vehicles.size(), int(reward.get("credits_earned", 0)), str(reward.get("medal", "")))
	if hud != null:
		hud.show_podium_breakdown(podium_bd)
	SaveManager.save_profile(prof)
	_show_finish_podium_overlay(result_dict, reward)


func _show_finish_podium_overlay(result_dict: Dictionary, reward: Dictionary) -> void:
	if hud == null:
		return
	var overlay: CenterContainer = CenterContainer.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(460.0, 320.0)
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.07, 0.11, 0.94)
	st.border_color = Color(1.0, 0.78, 0.18, 0.95)
	st.border_width_top = 4
	st.corner_radius_top_left = 8
	st.corner_radius_top_right = 8
	st.corner_radius_bottom_left = 8
	st.corner_radius_bottom_right = 8
	st.content_margin_left = 26.0
	st.content_margin_right = 26.0
	st.content_margin_top = 22.0
	st.content_margin_bottom = 22.0
	panel.add_theme_stylebox_override("panel", st)
	overlay.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var title: Label = Label.new()
	title.text = "STAGE COMPLETE — P%d" % _last_rank
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	vb.add_child(title)

	var summary: Label = Label.new()
	summary.text = "Distance: %.2f km  |  Time: %.1f s\nMedal: %s  |  Earned: +%d Cr" % [
		float(result_dict.get("distance_m", 0.0)) / 1000.0,
		float(result_dict.get("total_time_s", 0.0)),
		str(reward.get("medal", "FINISHED")),
		int(reward.get("credits_earned", 0)),
	]
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.add_theme_font_size_override("font_size", 17)
	vb.add_child(summary)

	var again_btn: Button = Button.new()
	again_btn.text = "RACE AGAIN"
	again_btn.custom_minimum_size = Vector2(0.0, 42.0)
	again_btn.pressed.connect(func() -> void: get_tree().reload_current_scene())
	vb.add_child(again_btn)

	var career_btn: Button = Button.new()
	career_btn.text = "CAREER CHAMPIONSHIP"
	career_btn.custom_minimum_size = Vector2(0.0, 38.0)
	career_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/career/career_menu.tscn"))
	vb.add_child(career_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "MAIN MENU"
	menu_btn.custom_minimum_size = Vector2(0.0, 38.0)
	menu_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn"))
	vb.add_child(menu_btn)

	hud.add_child(overlay)
	_finish_overlay = overlay
