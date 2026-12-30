extends RefCounted

var _tree: SceneTree


func set_scene_tree(tree: SceneTree) -> void:
	_tree = tree


func test_main_menu_and_touch_overlay_and_hud() -> String:
	var menu_packed: PackedScene = load("res://scenes/main_menu/main_menu.tscn") as PackedScene
	if menu_packed == null:
		return "Failed to load main_menu.tscn"
	var menu: Control = menu_packed.instantiate() as Control
	_tree.root.add_child(menu)
	await _tree.physics_frame
	var has_title_credits: bool = menu.credits_label != null and not menu.credits_label.text.is_empty()
	var grid: GridContainer = menu.find_child("MenuButtonGrid", true, false) as GridContainer
	var has_grid: bool = grid != null and grid.columns == 2 and grid.get_child_count() == 10
	menu.queue_free()
	await _tree.physics_frame

	var touch: TouchControlsOverlay = TouchControlsOverlay.new()
	touch.set_virtual_state(false, true, true, false, false)
	var polled: InputState = RallyInput.poll_input(0.0, 0.016)
	touch.set_virtual_state(false, false, false, false, false)
	touch.free()

	if not has_title_credits or not has_grid:
		return "MainMenu failed layout/credits check (credits=%s, grid=%s)" % [str(has_title_credits), str(has_grid)]
	if polled.steer <= 0.5 or polled.throttle <= 0.5:
		return "TouchControlsOverlay failed to inject steer/throttle into RallyInput"
	return ""


func test_hud_speedometer_rpm_gear_and_shift_light() -> String:
	var hud: RallyHud = RallyHud.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 35.0 # 126 km/h
	tel.rpm = 7200.0 # Above 6800 redline
	tel.gear = 4
	tel.boost_bar = 1.45
	tel.wheel_states[0].slip_ratio = -0.32
	tel.wheel_states[2].slip_ratio = 0.52
	var dmg: DamageState = DamageState.new()
	hud.update_telemetry(tel, null, dmg, 2, 4)

	var ok_vals: bool = (
		hud.tachometer.speed_kmh == 126
		and hud.tachometer.gear == 4
		and is_equal_approx(hud.tachometer.boost_bar, 1.45)
		and hud.tachometer.shift_light_on
		and hud.tachometer.abs_active
		and hud.tachometer.tc_active
		and hud.speed_label.text == "126 km/h"
		and hud.gear_label.text == "GEAR 4"
		and hud.tachometer.get_needle_inner_radius() > hud.tachometer.get_digital_hub_radius()
	)
	hud.free()
	if not ok_vals:
		return "HUD/TachometerDial failed to bind telemetry, shift light, or ABS/TC badges"
	return ""


func test_hud_race_timing_modes_penalties_and_sectors() -> String:
	var hud: RallyHud = RallyHud.new()
	var ctrl: RaceModeController = RaceModeController.new()
	ctrl.configure_race(RaceModeController.RaceMode.TIME_TRIAL, 3000.0, &"tt_hud")
	ctrl.start_countdown()
	ctrl.step_race(0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 3.1)
	ctrl.step_race(1050.0, Vector3(0.0, 0.0, -1050.0), 0.0, 0.0, 28.0, 32.5)
	ctrl.add_time_penalty(2.5)
	hud.update_telemetry(null, ctrl, null, 1, 4)

	var ok_tt: bool = (
		hud.timer_label.text.contains("(+2.5s)")
		and hud.sector_label.visible
		and hud.sector_label.text.contains("CP 1")
		and hud.distance_label.text == "1.05 km"
	)

	ctrl.configure_race(RaceModeController.RaceMode.DRIFT_ATTACK, 2000.0, &"drift_hud")
	ctrl.start_countdown()
	ctrl.step_race(0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 3.1)
	ctrl.step_race(300.0, Vector3(0.0, 0.0, -300.0), 0.0, 0.5, 22.0, 2.0)
	hud.update_telemetry(null, ctrl, null, 1, 1)
	var ok_drift: bool = hud.position_label.text.begins_with("DRIFT ")

	ctrl.free()
	hud.free()
	if not ok_tt or not ok_drift:
		return "HUD mode/penalty/sector binding failed (tt=%s, drift=%s)" % [str(ok_tt), str(ok_drift)]
	return ""


func test_minimap_danger_markers_and_pacenote_severity_colors() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(2026)
	var hud: RallyHud = RallyHud.new()
	var s: SplineSample = spline.sample_at_distance(200.0)
	hud.update_minimap(spline, 200.0, s.position, s.forward, [])

	var note: PaceNoteEvent = PaceNoteEvent.new()
	note.severity = 2
	hud.show_pace_note("HARD LEFT 2", note)

	var ok_map: bool = hud.minimap.get_track_point_count() >= 18 and not hud.minimap.get_surface_label().is_empty()
	var ok_note: bool = hud.pacenote_panel.visible and hud.pacenote_label.text == "HARD LEFT 2"
	hud.show_pace_note("")
	var ok_clear: bool = not hud.pacenote_panel.visible
	hud.free()

	if not ok_map or not ok_note or not ok_clear:
		return "Minimap/pace-note validation failed (map=%s, note=%s, clear=%s)" % [str(ok_map), str(ok_note), str(ok_clear)]
	return ""


func test_pause_overlay_graphics_audio_and_control_settings() -> String:
	var overlay: PauseSettingsOverlay = PauseSettingsOverlay.new()
	_tree.root.add_child(overlay)
	await _tree.physics_frame

	var seen_vol: Array[float] = []
	var seen_sens: Array[float] = []
	overlay.master_volume_changed.connect(func(v: float) -> void: seen_vol.append(v))
	overlay.steer_sensitivity_changed.connect(func(s: float) -> void: seen_sens.append(s))

	overlay.master_volume_slider.value = 0.65
	overlay.steer_sens_slider.value = 1.25
	await _tree.physics_frame

	var ok_gfx: bool = overlay.quality_option != null and overlay.quality_option.item_count == 4
	var ok_audio: bool = seen_vol.size() >= 1 and is_equal_approx(seen_vol[seen_vol.size() - 1], 0.65)
	var ok_ctrl: bool = seen_sens.size() >= 1 and is_equal_approx(seen_sens[seen_sens.size() - 1], 1.25)
	overlay.queue_free()
	await _tree.physics_frame

	if not ok_gfx or not ok_audio or not ok_ctrl:
		return "Pause settings check failed (gfx=%s, audio=%s, ctrl=%s)" % [str(ok_gfx), str(ok_audio), str(ok_ctrl)]
	return ""


func test_responsive_landscape_hud_layouts() -> String:
	var hud: RallyHud = RallyHud.new()
	var sizes: Array[Vector2] = [
		Vector2(1024.0, 768.0), # Tablet 4:3
		Vector2(1280.0, 720.0), # HD 16:9
		Vector2(2400.0, 1080.0), # Ultra-wide phone 20:9
		Vector2(3840.0, 2160.0), # 4K desktop
	]
	for sz: Vector2 in sizes:
		hud.apply_responsive_layout(sz)
		var map_w: float = hud.minimap.offset_right - hud.minimap.offset_left
		var tacho_w: float = hud.tachometer.offset_right - hud.tachometer.offset_left
		var aspect: float = sz.x / sz.y
		if map_w < 120.0 or tacho_w < 160.0:
			hud.free()
			return "HUD collapsed on %s (map=%.0f, tacho=%.0f)" % [str(sz), map_w, tacho_w]
		if map_w + tacho_w + 80.0 > sz.x:
			hud.free()
			return "HUD bottom elements overlap on %s" % str(sz)
		if aspect > 2.0 and hud.minimap.offset_left < 40.0:
			hud.free()
			return "Ultra-wide safe margin missing on %s" % str(sz)
	hud.free()
	return ""


func test_hud_accessibility_high_contrast_and_scaling() -> String:
	var hud: RallyHud = RallyHud.new()
	hud.apply_accessibility(1.25, true)
	var ok_scale: bool = is_equal_approx(hud.hud_scale, 1.25) and is_equal_approx(hud.tachometer.scale.x, 1.25) and is_equal_approx(hud.minimap.scale.x, 1.25)
	var ok_hc: bool = hud.high_contrast_mode and hud.tachometer.high_contrast
	hud.apply_accessibility(2.5, false) # Must clamp to 1.35
	var ok_clamp: bool = is_equal_approx(hud.hud_scale, 1.35) and not hud.high_contrast_mode
	hud.free()
	if not ok_scale or not ok_hc or not ok_clamp:
		return "Accessibility scaling/contrast check failed (scale=%s, hc=%s, clamp=%s)" % [str(ok_scale), str(ok_hc), str(ok_clamp)]
	return ""


func test_full_end_to_end_rally_stage_scene_runs_cleanly() -> String:
	var stage_packed: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	if stage_packed == null:
		return "Failed to load rally_stage.tscn"
	var stage: Node3D = stage_packed.instantiate() as Node3D
	_tree.root.add_child(stage)

	for _i: int in range(20):
		await _tree.physics_frame

	var ok_car: bool = stage.player_vehicle != null and not is_nan(stage.player_vehicle.global_position.y) and stage.player_vehicle.continuous_cd
	var ok_hud: bool = stage.hud != null and stage.hud.speed_label != null and stage.hud.tachometer != null and stage.hud.minimap != null
	var ok_chunks: bool = stage.streamer != null and int(stage.streamer.get_metrics()["active_chunks"]) > 0
	var ok_ai: bool = stage.ai_vehicles.size() == 3 and stage.ai_coordinator != null
	stage.player_vehicle.set_damage_modifiers(stage.damage_ctrl.compute_mechanical_modifiers())
	var ok_dmg: bool = stage.player_vehicle.damage_modifiers.has("engine_power_mult")

	# R00.2.1: Verify high-drop landing containment AND below-terrain safety recovery
	stage.player_vehicle.global_position += Vector3(0.0, 3.5, 0.0)
	var min_y_drop: float = 999.0
	for _d: int in range(140):
		await _tree.physics_frame
		min_y_drop = minf(min_y_drop, stage.player_vehicle.global_position.y)
	var ok_drop: bool = min_y_drop > -0.5

	stage.player_vehicle.global_position = Vector3(stage.player_vehicle.global_position.x, -25.0, stage.player_vehicle.global_position.z)
	await _tree.physics_frame
	var ok_recovery: bool = stage.player_vehicle.global_position.y > -1.0

	stage.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()

	# Also verify career_menu.tscn instantiates with all 10 championship events
	var career_packed: PackedScene = load("res://scenes/career/career_menu.tscn") as PackedScene
	var ok_career: bool = false
	if career_packed != null:
		var cm: Control = career_packed.instantiate() as Control
		_tree.root.add_child(cm)
		await _tree.physics_frame
		ok_career = cm.event_buttons.size() == 13
		cm.queue_free()
		await _tree.physics_frame

	if not ok_car or not ok_hud or not ok_chunks or not ok_ai or not ok_dmg or not ok_career or not ok_drop or not ok_recovery:
		return "Full rally_stage failed end-to-end check (car=%s, hud=%s, chunks=%s, ai=%s, dmg=%s, career=%s, drop=%.2f, rec=%s)" % [
			str(ok_car), str(ok_hud), str(ok_chunks), str(ok_ai), str(ok_dmg), str(ok_career), min_y_drop, str(ok_recovery)
		]
	return ""


func test_multi_chunk_driving_and_collision_alignment() -> String:
	var stage_packed: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	if stage_packed == null:
		return "Failed to load rally_stage.tscn"
	var stage: Node3D = stage_packed.instantiate() as Node3D
	_tree.root.add_child(stage)
	stage.race_ctrl.state = RallyEnums.RaceState.RACING
	stage.player_vehicle.use_rally_input_autoload = false
	# Use AWD Rally1 config to cross the 100m chunk seam rapidly
	stage.player_vehicle.config = VehicleRoster.get_vehicle_by_id(&"rally_awd_wrc")["config"] as VehicleConfig
	stage.player_vehicle._initialize_vehicle()

	# 1. Raycast verify terrain collision alignment at chunk seams (10m, 50m, 100m, 150m, 200m)
	await _tree.physics_frame
	var space: PhysicsDirectSpaceState3D = stage.get_world_3d().direct_space_state
	var car_rids: Array[RID] = [stage.player_vehicle.get_rid()]
	for av: RallyVehicleBody in stage.ai_vehicles:
		car_rids.append(av.get_rid())
	for check_d: float in [10.0, 50.0, 100.0, 150.0, 200.0]:
		var sp: SplineSample = stage.streamer.spline.sample_at_distance(check_d)
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			sp.position + Vector3(0.0, 10.0, 0.0),
			sp.position - Vector3(0.0, 10.0, 0.0),
			1,
			car_rids
		)
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			stage.queue_free()
			await _tree.physics_frame
			return "Missing terrain collision ray hit at spline dist=%.1fm" % check_d
		var err_y: float = absf((hit["position"] as Vector3).y - (sp.position.y + 0.03))
		if err_y > 0.15:
			stage.queue_free()
			await _tree.physics_frame
			return "Terrain collision misaligned with road spline at %.1fm (err=%.3fm)" % [check_d, err_y]

	# 1b. Raycast verify outer ridged hillside collision matches mesh vertex positions at 100m chunk seam
	var seam_chunk: TerrainChunkData = stage.streamer.terrain_builder.build_chunk(1, stage.streamer.spline)
	for lat_idx: int in [1, 3, 21]:
		var target_v: Vector3 = seam_chunk.vertices[lat_idx]
		var q_hill: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			target_v + Vector3(0.0, 40.0, 0.0),
			target_v - Vector3(0.0, 40.0, 0.0),
			1,
			car_rids
		)
		var h_hill: Dictionary = space.intersect_ray(q_hill)
		if h_hill.is_empty():
			stage.queue_free()
			await _tree.physics_frame
			return "Missing outer hillside collision at chunk seam col=%d" % lat_idx
		var hill_err: float = absf((h_hill["position"] as Vector3).y - target_v.y)
		if hill_err > 0.25:
			var sp_s: SplineSample = stage.streamer.spline.sample_at_distance(100.0)
			var col_name: String = str(h_hill["collider"].get_parent().name) if h_hill["collider"].get_parent() != null else "?"
			stage.queue_free()
			await _tree.physics_frame
			return "Outer hillside collision mismatch at col=%d (err=%.3fm, target=%s, hit=%s, hit_node=%s, curv=%.4f)" % [
				lat_idx, hill_err, str(target_v), str(h_hill["position"]), col_name, sp_s.curvature
			]

	# 2. Drive across the 100m chunk 0 -> chunk 1 boundary and verify zero fall-throughs
	var min_rel_y: float = 999.0
	var max_dist: float = 0.0
	for _t: int in range(960):
		var pv: RallyVehicleBody = stage.player_vehicle
		var proj_d: float = stage.streamer.spline.project_position_to_distance(pv.global_position, stage.streamer.current_distance_m, 60.0)
		var sp_now: SplineSample = stage.streamer.spline.sample_at_distance(proj_d)
		var sp_ahead: SplineSample = stage.streamer.spline.sample_at_distance(proj_d + 18.0)
		var to_t: Vector3 = (sp_ahead.position - pv.global_position).normalized()
		var inp: InputState = InputState.new()
		inp.throttle = 1.0 if pv.telemetry.speed_mps < 32.0 else 0.3
		inp.steer = clampf(to_t.dot(pv.global_transform.basis.x) * 2.4, -1.0, 1.0)
		pv.set_input_state(inp)

		await _tree.physics_frame
		min_rel_y = minf(min_rel_y, pv.global_position.y - sp_now.position.y)
		max_dist = maxf(max_dist, proj_d)
		if max_dist >= 120.0:
			break

	stage.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()

	if max_dist < 105.0:
		return "AWD vehicle did not cross 100m chunk seam in 600 ticks (max_dist=%.1fm)" % max_dist
	if min_rel_y < 0.20:
		return "Vehicle dipped/penetrated terrain during multi-chunk drive (min_rel_y=%.3fm)" % min_rel_y
	return ""


func test_per_wheel_road_shoulder_offroad_and_wetness_binding() -> String:
	var stage: Node3D = (load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene).instantiate()
	_tree.root.add_child(stage)
	await _tree.physics_frame

	var sp: SplineSample = stage.streamer.spline.sample_at_distance(50.0)
	stage.weather_ctrl.current_weather.surface_wetness = 0.65
	var road_hit: SurfaceSample = stage.player_vehicle.surface_query_callback.call(sp.position) as SurfaceSample
	var shoulder_hit: SurfaceSample = stage.player_vehicle.surface_query_callback.call(sp.position + sp.right * (sp.road_half_width + 1.2)) as SurfaceSample
	var offroad_hit: SurfaceSample = stage.player_vehicle.surface_query_callback.call(sp.position + sp.right * 16.0) as SurfaceSample

	stage.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()

	if road_hit == null or shoulder_hit == null or offroad_hit == null:
		return "surface_query_callback returned null"
	if road_hit.surface_type != sp.surface_type:
		return "Road surface mismatch: got %d vs %d" % [road_hit.surface_type, sp.surface_type]
	if offroad_hit.surface_type != RallyEnums.SurfaceType.GRASS:
		return "Off-road contact should resolve GRASS, got %d" % offroad_hit.surface_type
	if not is_equal_approx(road_hit.wetness, 0.65) or not is_equal_approx(offroad_hit.wetness, 0.65):
		return "Weather wetness failed to propagate into wheel SurfaceSample (road=%.2f, offroad=%.2f)" % [road_hit.wetness, offroad_hit.wetness]
	return ""


func test_mobile_lifecycle_pause_and_resume_behavior() -> String:
	var stage: Node3D = (load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene).instantiate()
	_tree.root.add_child(stage)
	await _tree.physics_frame

	stage.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var paused_after_bg: bool = _tree.paused and stage.hud != null and stage.hud.pause_overlay != null and stage.hud.pause_overlay.visible

	stage.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	var still_paused_after_resume: bool = _tree.paused and stage.hud != null and stage.hud.pause_overlay != null and stage.hud.pause_overlay.visible

	# Verify mobile graphics presets apply cleanly to the live stage lighting manager.
	var mobile_battery: GraphicsQualityProfile = GraphicsQualityProfile.create_mobile_preset(true)
	var applied: GraphicsQualityProfile = stage.quality_mgr.apply_profile(mobile_battery, stage.world_env, stage.sun_light, _tree.root)
	var mobile_ok: bool = applied == mobile_battery and stage.quality_mgr.active_profile.is_mobile_preset and not stage.world_env.environment.ssao_enabled

	_tree.paused = false
	stage.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()

	if not paused_after_bg:
		return "NOTIFICATION_APPLICATION_PAUSED must pause stage and show pause overlay"
	if not still_paused_after_resume:
		return "NOTIFICATION_APPLICATION_RESUMED must keep pause overlay visible until user resumes"
	if not mobile_ok:
		return "Mobile battery graphics preset failed to apply cleanly to live rally stage"
	return ""


func test_championship_events_launch_distinct_locked_biomes() -> String:
	var events: Array[Dictionary] = CareerManager.get_championship_events()
	if events.size() != 13:
		return "Expected 13 championship events, got %d" % events.size()

	var scene: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	for ev: Dictionary in events:
		StageLaunchConfig.configure_career_event(ev)
		var stage: Node3D = scene.instantiate() as Node3D
		_tree.root.add_child(stage)
		await _tree.physics_frame

		var expected_biome: int = int(ev["biome"])
		var expected_id: StringName = ev["id"] as StringName
		var b_start: int = int(stage.streamer.spline.sample_at_distance(0.0).biome_id)
		var b_mid: int = int(stage.streamer.spline.sample_at_distance(2000.0).biome_id)
		var got_id: StringName = stage.race_ctrl.stage_id
		var got_tod: float = stage.weather_ctrl.time_of_day_hours

		stage.queue_free()
		await _tree.physics_frame
		WorldOrigin.reset_origin()

		if got_id != expected_id:
			StageLaunchConfig.configure_endless()
			return "Event ID mismatch for %s (got %s)" % [str(expected_id), str(got_id)]
		if b_start != expected_biome or b_mid != expected_biome:
			StageLaunchConfig.configure_endless()
			return "Biome mismatch for %s (expected=%d, start=%d, mid=%d)" % [str(expected_id), expected_biome, b_start, b_mid]
		if absf(got_tod - float(ev["time_of_day_hour"])) > 0.05:
			StageLaunchConfig.configure_endless()
			return "Time-of-day mismatch for %s (expected=%.2f, got=%.2f)" % [str(expected_id), float(ev["time_of_day_hour"]), got_tod]

	StageLaunchConfig.configure_endless()
	return ""


func test_event_specific_surface_grip_and_stage_lengths() -> String:
	var scene: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	var mus: Dictionary = {}
	var lengths: Dictionary = {}
	for ev: Dictionary in CareerManager.get_championship_events():
		StageLaunchConfig.configure_career_event(ev)
		var stage: Node3D = scene.instantiate() as Node3D
		_tree.root.add_child(stage)
		await _tree.physics_frame
		var sp: SplineSample = stage.streamer.spline.sample_at_distance(25.0)
		var s_hit: SurfaceSample = stage.player_vehicle.surface_query_callback.call(sp.position) as SurfaceSample
		var eid: String = str(ev["id"])
		mus[eid] = s_hit.grip_multiplier * float(SurfacePhysicsTable.get_params(s_hit.surface_type)["mu_long"]) if s_hit != null else 0.0
		lengths[eid] = stage.race_ctrl.stage_length_m
		stage.queue_free()
		await _tree.physics_frame
		WorldOrigin.reset_origin()
	StageLaunchConfig.configure_endless()

	var m_tarmac: float = float(mus["alpine_tarmac_cup"])
	var m_gravel: float = float(mus["club_forest_rally"])
	var m_sand: float = float(mus["desert_canyon_raid"])
	var m_snow: float = float(mus["nordic_ice_masters"])
	if not (m_tarmac > m_gravel and m_gravel > m_sand and m_sand > m_snow):
		return "Expected physical grip ordering tarmac > gravel > sand > snow (got %.2f, %.2f, %.2f, %.2f)" % [
			m_tarmac, m_gravel, m_sand, m_snow
		]
	if not (float(lengths["club_forest_rally"]) < float(lengths["alpine_tarmac_cup"]) and float(lengths["alpine_tarmac_cup"]) < float(lengths["desert_canyon_raid"]) and float(lengths["desert_canyon_raid"]) < float(lengths["nordic_ice_masters"])):
		return "Expected monotonically increasing stage lengths across Championship events"
	return ""


func test_floating_origin_rebase_keeps_vehicle_on_road_and_async_streaming() -> String:
	var events: Array[Dictionary] = CareerManager.get_championship_events()
	var nordic_ev: Dictionary = {}
	for ev: Dictionary in events:
		if str(ev.get("id", "")) == "nordic_ice_masters":
			nordic_ev = ev
			break
	if nordic_ev.is_empty():
		return "Missing nordic_ice_masters championship event"

	WorldOrigin.reset_origin()
	StageLaunchConfig.configure_career_event(nordic_ev)
	var scene: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	var stage: Node3D = scene.instantiate() as Node3D
	_tree.root.add_child(stage)
	await _tree.physics_frame

	if not stage.streamer.use_background_threads:
		stage.queue_free()
		await _tree.physics_frame
		WorldOrigin.reset_origin()
		StageLaunchConfig.configure_endless()
		return "Expected streamer.use_background_threads == true after _ready()"

	var distances: Array[float] = [600.0, 1100.0, 1600.0]
	for d: float in distances:
		var sp: SplineSample = stage.streamer.spline.sample_at_distance(d)
		var origin_off: Vector3 = stage.streamer._accumulated_origin_offset
		stage.player_vehicle.global_position = (sp.position - origin_off) + Vector3(0.0, 0.5, 0.0)
		var shift: Vector3 = WorldOrigin.check_and_rebase(stage.player_vehicle.global_position)
		if shift != Vector3.ZERO:
			stage.player_vehicle.global_position += shift
		stage.streamer.update_for_focus(stage.player_vehicle.global_position)
		stage._enforce_terrain_containment(stage.player_vehicle, stage.streamer.current_distance_m)

		var new_off: Vector3 = stage.streamer._accumulated_origin_offset
		var world_pos: Vector3 = stage.player_vehicle.global_position + new_off
		if stage.player_vehicle.global_position.length() >= 550.0:
			stage.queue_free()
			await _tree.physics_frame
			WorldOrigin.reset_origin()
			StageLaunchConfig.configure_endless()
			return "Vehicle local pos did not stay near origin at d=%.0f (len=%.1f)" % [d, stage.player_vehicle.global_position.length()]
		if world_pos.distance_to(sp.position) >= 5.0:
			stage.queue_free()
			await _tree.physics_frame
			WorldOrigin.reset_origin()
			StageLaunchConfig.configure_endless()
			return "Vehicle teleported off road at d=%.0f (world=%s, road=%s, dist=%.2f)" % [
				d, str(world_pos), str(sp.position), world_pos.distance_to(sp.position)
			]

	var rebases: int = WorldOrigin.rebase_count
	stage.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()
	StageLaunchConfig.configure_endless()

	if rebases < 2:
		return "Expected at least 2 floating-origin rebases across 1600m (got %d)" % rebases
	return ""


func test_city_tracks_spawn_ai_landmarks_and_complete_race() -> String:
	var city_ids: Array[String] = ["new_york_city_gp", "desert_city_mirage", "russian_city_winter_gp"]
	var scene: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	for cid: String in city_ids:
		var ev: Dictionary = CareerManager.get_event_by_id(StringName(cid))
		if ev.is_empty():
			return "Missing city championship event: %s" % cid
		StageLaunchConfig.configure_career_event(ev)
		var stage: Node3D = scene.instantiate() as Node3D
		_tree.root.add_child(stage)
		await _tree.physics_frame

		var landmarks: Node3D = stage.get_node_or_null("TrackLandmarks") as Node3D
		var lm_count: int = landmarks.get_child_count() if landmarks != null else 0
		var ai_count: int = stage.ai_vehicles.size()
		var ai_ok: bool = ai_count == (AiRaceCoordinator.MAX_GRID_CARS_DESKTOP - 1)
		for av: RallyVehicleBody in stage.ai_vehicles:
			var d_ai: float = stage.streamer.spline.project_position_to_distance(av.global_position, 45.0, 140.0)
			var sp_ai: SplineSample = stage.streamer.spline.sample_at_distance(d_ai)
			var lat_err: float = absf((av.global_position - sp_ai.position).dot(sp_ai.right))
			if lat_err > sp_ai.road_half_width:
				ai_ok = false

		# Verify sector checkpoints & race completion on the city circuit
		stage.race_ctrl.start_countdown()
		stage.race_ctrl.step_race(0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 3.1)
		var len_m: float = stage.race_ctrl.stage_length_m
		for frac: float in [0.26, 0.51, 0.76, 1.02]:
			stage.race_ctrl.step_race(len_m * frac, Vector3(0.0, 0.0, -len_m * frac), 0.0, 0.0, 45.0, 12.0)
		var finished: bool = (stage.race_ctrl.state == RallyEnums.RaceState.FINISHED)

		stage.queue_free()
		await _tree.physics_frame
		WorldOrigin.reset_origin()

		if lm_count < 20:
			StageLaunchConfig.configure_endless()
			return "Expected >= 20 live TrackLandmarks on %s, got %d" % [cid, lm_count]
		if not ai_ok:
			StageLaunchConfig.configure_endless()
			return "AI grid spawn out of roadbed bounds on %s (count=%d)" % [cid, ai_count]
		if not finished:
			StageLaunchConfig.configure_endless()
			return "City race did not complete after clearing all sectors on %s" % cid

	StageLaunchConfig.configure_endless()
	return ""


func test_unique_vehicle_plates_and_distinct_ai_team_liveries() -> String:
	var tex_a: Texture2D = RallyCarMeshBuilder.create_rally_plate_texture("NY-204")
	var tex_b: Texture2D = RallyCarMeshBuilder.create_rally_plate_texture("DX-819")
	if tex_a == null or tex_b == null or tex_a == tex_b:
		return "Dynamic plate textures must be distinct non-null resources"
	var num_a: Texture2D = RallyCarMeshBuilder.create_race_number_texture("24", Color(0.10, 0.32, 0.78))
	var num_b: Texture2D = RallyCarMeshBuilder.create_race_number_texture("55", Color(0.88, 0.68, 0.08))
	if num_a == null or num_b == null or num_a == num_b:
		return "Dynamic race number textures must be distinct non-null resources"

	StageLaunchConfig.configure_endless()
	StageLaunchConfig.ai_opponent_count = 3
	var scene: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	var stage: Node3D = scene.instantiate() as Node3D
	_tree.root.add_child(stage)
	await _tree.physics_frame

	var seen_plates: Array[String] = []
	var seen_liveries: Array[StringName] = []
	var player_plate: String = stage.player_rig.applied_plate_text
	if player_plate.is_empty() or player_plate == "UR-07":
		stage.queue_free()
		await _tree.physics_frame
		return "Player plate invalid or legacy UR-07: '%s'" % player_plate
	seen_plates.append(player_plate)

	if stage.ai_build_specs.size() != stage.ai_vehicles.size() or stage.ai_build_specs.size() < 3:
		var sz: int = stage.ai_build_specs.size()
		stage.queue_free()
		await _tree.physics_frame
		return "Expected 3 AI build specs, got %d" % sz

	for i: int in range(stage.ai_build_specs.size()):
		var ai_spec: VehicleBuildSpec = stage.ai_build_specs[i]
		if ai_spec.plate_text.is_empty() or ai_spec.plate_text == "UR-07":
			stage.queue_free()
			await _tree.physics_frame
			return "AI %d plate invalid or UR-07: '%s'" % [i, ai_spec.plate_text]
		if ai_spec.plate_text in seen_plates:
			stage.queue_free()
			await _tree.physics_frame
			return "Duplicate vehicle plate on grid: '%s'" % ai_spec.plate_text
		seen_plates.append(ai_spec.plate_text)
		if ai_spec.livery_id in seen_liveries:
			stage.queue_free()
			await _tree.physics_frame
			return "Duplicate AI team livery on grid: '%s'" % String(ai_spec.livery_id)
		seen_liveries.append(ai_spec.livery_id)
		if stage.ai_rigs[i].applied_plate_text != ai_spec.plate_text:
			stage.queue_free()
			await _tree.physics_frame
			return "AI %d rig plate mismatch: rig='%s' spec='%s'" % [i, stage.ai_rigs[i].applied_plate_text, ai_spec.plate_text]

	stage.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()
	return ""


func test_start_grid_staggered_spacing_eliminates_bumper_rubbing() -> String:
	StageLaunchConfig.configure_endless()
	StageLaunchConfig.ai_opponent_count = 3
	var scene: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	var stage: Node3D = scene.instantiate() as Node3D
	_tree.root.add_child(stage)
	await _tree.physics_frame

	var slots: Array[Dictionary] = stage.ai_coordinator.start_grid_slots
	if slots.size() != 4:
		var sz: int = slots.size()
		stage.queue_free()
		await _tree.physics_frame
		return "Expected 4 staggered start grid slots (1 player + 3 AI), got %d" % sz

	for k: int in range(slots.size() - 1):
		var d0: float = float(slots[k]["spline_dist"])
		var d1: float = float(slots[k + 1]["spline_dist"])
		var lat0: float = float(slots[k]["lateral_offset"])
		var lat1: float = float(slots[k + 1]["lateral_offset"])
		if (d1 - d0) < 6.5:
			stage.queue_free()
			await _tree.physics_frame
			return "Longitudinal grid spacing too small between slot %d and %d: %.2fm (< 6.5m)" % [k, k + 1, d1 - d0]
		if absf(lat1 - lat0) < 3.79:
			stage.queue_free()
			await _tree.physics_frame
			return "Lateral staggered separation too small between slot %d and %d: %.2fm (< 3.8m)" % [k, k + 1, absf(lat1 - lat0)]

	# Verify actual spawned 3D vehicle bodies have zero bumper-rubbing overlap (all pairwise >= 6.5m)
	var all_cars: Array[RallyVehicleBody] = [stage.player_vehicle]
	for av: RallyVehicleBody in stage.ai_vehicles:
		all_cars.append(av)
	for a: int in range(all_cars.size()):
		for b: int in range(a + 1, all_cars.size()):
			var sep: float = all_cars[a].global_position.distance_to(all_cars[b].global_position)
			if sep < 6.5:
				stage.queue_free()
				await _tree.physics_frame
				return "Bumper-rubbing spawn detected between car %d and %d: %.2fm (< 6.5m)" % [a, b, sep]

	stage.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()
	return ""
