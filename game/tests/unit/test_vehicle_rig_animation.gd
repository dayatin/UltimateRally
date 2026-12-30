extends RefCounted


func test_vehicle_rig_wheel_suspension_and_steering_animation() -> String:
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.wheel_states[0].compression = 0.8
	tel.wheel_states[0].steer_angle_rad = 0.45
	tel.wheel_states[0].angular_vel_rad_s = 30.0
	tel.wheel_states[2].compression = 0.2

	var inp: InputState = InputState.new()
	inp.steer = 0.75
	rig.update_from_telemetry(tel, inp, null, null, false, 0.05)

	var fl_y: float = rig.wheel_pivots[0].position.y
	var rl_y: float = rig.wheel_pivots[2].position.y
	var fl_steer: float = rig.wheel_pivots[0].rotation.y
	var fl_spin: float = rig.wheel_spindles[0].rotation.x
	var sw_rot: float = rig.steering_wheel.rotation.z
	rig.free()

	if fl_y <= rl_y:
		return "Higher compression FL (%.3f) should sit higher than RL (%.3f)" % [fl_y, rl_y]
	if not is_equal_approx(fl_steer, 0.45):
		return "FL steer yaw mismatch: %.3f" % fl_steer
	if is_zero_approx(fl_spin):
		return "Wheel spindle failed to rotate from angular_vel_rad_s"
	if absf(sw_rot) < 1.0:
		return "Interior steering wheel did not rotate with steer input"
	return ""


func test_vehicle_rig_wipers_and_lights() -> String:
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.gear = -1
	var inp: InputState = InputState.new()
	inp.brake = 0.9
	var rain: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.HEAVY_RAIN)
	var dmg: DamageState = DamageState.new()

	rig.update_from_telemetry(tel, inp, rain, dmg, true, 0.25)
	var wiper_rain_angle: float = rig.wiper_left.rotation.z
	var brake_em: float = rig.brake_light_material.emission_energy_multiplier
	var rev_em: float = rig.reverse_light_material.emission_energy_multiplier
	var hl_ok: float = rig.headlights[0].light_energy

	# Broken headlights should turn off lights
	dmg.headlights = 0.0
	rig.update_from_telemetry(tel, inp, WeatherState.create_preset(WeatherState.WeatherType.CLEAR), dmg, true, 0.5)
	var hl_broken: float = rig.headlights[0].light_energy
	rig.free()

	if wiper_rain_angle <= 0.05:
		return "Wipers did not sweep in heavy rain (angle=%.3f)" % wiper_rain_angle
	if brake_em < 2.0 or rev_em < 2.0 or hl_ok < 3.0:
		return "Brake/reverse/headlights failed to illuminate"
	if hl_broken != 0.0:
		return "Damaged headlights should not emit light (got %.2f)" % hl_broken
	return ""


func test_vehicle_dimensions_and_wheel_alignment() -> String:
	var cfg: VehicleConfig = VehicleConfig.new()
	var rig: RallyVehicleRig = RallyVehicleRig.new(cfg)

	var fl: Vector3 = rig.wheel_pivots[0].position
	var fr: Vector3 = rig.wheel_pivots[1].position
	var rl: Vector3 = rig.wheel_pivots[2].position
	var rr: Vector3 = rig.wheel_pivots[3].position

	var wheelbase: float = absf(rl.z - fl.z)
	var track_f: float = absf(fr.x - fl.x)
	var track_r: float = absf(rr.x - rl.x)

	var chassis_mi: MeshInstance3D = rig.body_root.get_node_or_null("SculptedChassis") as MeshInstance3D
	var aabb: AABB = chassis_mi.mesh.get_aabb() if (chassis_mi != null and chassis_mi.mesh != null) else AABB()

	var required_spindle_parts: Array[String] = ["RadialTyre", "RimOpenBarrel", "RimHub", "BrakeDisc", "BrakeRotorHat"]
	var missing_part: String = ""
	for i: int in range(4):
		for part_name: String in required_spindle_parts:
			if rig.wheel_spindles[i].get_node_or_null(part_name) == null:
				missing_part = "Wheel %d missing %s" % [i, part_name]
		if rig.wheel_pivots[i].get_node_or_null("BrakeCaliper") == null:
			missing_part = "Wheel %d missing BrakeCaliper" % i

	rig.free()

	if not missing_part.is_empty():
		return missing_part
	if absf(wheelbase - cfg.wheelbase_m) > 0.01:
		return "Wheelbase mismatch: %.3f vs %.3f" % [wheelbase, cfg.wheelbase_m]
	if absf(track_f - cfg.track_width_m) > 0.01 or absf(track_r - cfg.track_width_m) > 0.01:
		return "Track width mismatch: F=%.3f R=%.3f vs %.3f" % [track_f, track_r, cfg.track_width_m]
	if aabb.size.z < 4.0 or aabb.size.z > 4.4 or aabb.size.x < 1.85 or aabb.size.x > 2.15:
		return "Chassis AABB out of WRC Rally1 bounds: %s" % str(aabb.size)
	return ""


func test_vehicle_lod_policy_and_mesh_cache() -> String:
	RallyCarMeshBuilder.clear_mesh_cache()
	var player_rig: RallyVehicleRig = RallyVehicleRig.new()
	var ai_rig: RallyVehicleRig = RallyVehicleRig.new()
	player_rig.apply_livery_colors(Color(0.82, 0.10, 0.08), Color(0.12, 0.12, 0.14))
	ai_rig.apply_livery_colors(Color(0.10, 0.30, 0.78), Color(0.90, 0.90, 0.92))
	player_rig.apply_lod_policy(RallyEnums.QualityTier.HIGH, true)
	ai_rig.apply_lod_policy(RallyEnums.QualityTier.LOW, false)

	var p_chassis: MeshInstance3D = player_rig.body_root.get_node("SculptedChassis") as MeshInstance3D
	var a_chassis: MeshInstance3D = ai_rig.body_root.get_node("SculptedChassis") as MeshInstance3D
	var same_mesh: bool = (p_chassis.mesh == a_chassis.mesh)
	var distinct_livery: bool = (
		p_chassis.get_surface_override_material(0) != a_chassis.get_surface_override_material(0)
	)
	var p_stats: Dictionary = player_rig.get_lod_stats()
	var a_stats: Dictionary = ai_rig.get_lod_stats()
	var p_proxy_vis: bool = player_rig.far_lod_proxy.visible
	var a_proxy_vis: bool = ai_rig.far_lod_proxy.visible
	var a_proxy_begin: float = ai_rig.far_lod_proxy.visibility_range_begin
	var a_proxy_end: float = ai_rig.far_lod_proxy.visibility_range_end

	var hi_verts: int = p_chassis.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()
	var lo_verts: int = ai_rig.far_lod_proxy.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()

	var micro_sample: GeometryInstance3D = ai_rig.wheel_spindles[0].get_node_or_null("RimSpoke_Batch_0") as GeometryInstance3D
	if micro_sample == null:
		micro_sample = ai_rig.wheel_spindles[0].get_node_or_null("RimSpoke_0_0") as GeometryInstance3D
	if micro_sample == null:
		player_rig.free()
		ai_rig.free()
		return "Missing batched rim spoke micro-LOD node on wheel_spindles[0]"
	var micro_end: float = micro_sample.visibility_range_end
	var micro_shadow: int = micro_sample.cast_shadow

	ai_rig.apply_lod_policy(RallyEnums.QualityTier.ULTRA, false)
	var ultra_proxy_end: float = ai_rig.far_lod_proxy.visibility_range_end

	player_rig.free()
	ai_rig.free()

	if not same_mesh:
		return "Shared mesh cache failed: player and AI built duplicate chassis meshes"
	if not distinct_livery:
		return "Per-car livery override materials must stay distinct when sharing chassis mesh"
	if p_proxy_vis or not a_proxy_vis:
		return "FarLodProxy visibility wrong (player=%s, ai=%s)" % [str(p_proxy_vis), str(a_proxy_vis)]
	if a_proxy_end <= a_proxy_begin or ultra_proxy_end <= a_proxy_end:
		return "LOD distance scaling invalid (LOW %.1f..%.1f, ULTRA end %.1f)" % [a_proxy_begin, a_proxy_end, ultra_proxy_end]
	if lo_verts >= hi_verts / 4:
		return "FarLodProxy not simplified enough (lo=%d verts vs hi=%d verts)" % [lo_verts, hi_verts]
	if micro_end <= 0.0 or micro_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		return "AI micro-detail LOD culling/shadow disable failed (end=%.1f, shadow=%d)" % [micro_end, micro_shadow]
	# Post-S1.1.1 static batching merges individual spokes/lugnuts/rivets/louvers into batched nodes (31 micro, 39 mid).
	if int(p_stats["micro_nodes"]) < 24 or int(a_stats["mid_nodes"]) < 20:
		return "LOD groups under-populated (micro=%d, mid=%d)" % [int(p_stats["micro_nodes"]), int(a_stats["mid_nodes"])]
	if int(a_stats["mesh_cache"]["cached_meshes"]) < 6:
		return "Expected >=6 cached vehicle meshes, got %d" % int(a_stats["mesh_cache"]["cached_meshes"])
	return ""


func test_compact_lod2_proxy_textured_grounded_and_live_lights() -> String:
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var custom_col: Color = Color(0.14, 0.44, 0.80)
	rig.apply_livery_colors(custom_col, Color(0.95, 0.80, 0.12))
	rig.apply_lod_policy(RallyEnums.QualityTier.LOW, false)
	rig.enable_compact_grid_proxy()

	var proxy: MeshInstance3D = rig.far_lod_proxy
	var pmat: ShaderMaterial = rig.get_lod2_proxy_material()
	if proxy == null or proxy.mesh == null or pmat == null or pmat.shader == null:
		rig.free()
		return "LOD2 compact proxy missing mesh or lod2_car_proxy ShaderMaterial"
	if proxy.mesh.get_surface_count() != 1:
		rig.free()
		return "LOD2 compact proxy must stay strictly 1 surface / 1 draw call (got %d)" % proxy.mesh.get_surface_count()
	if pmat.get_shader_parameter("proxy_atlas") == null:
		rig.free()
		return "LOD2 compact proxy missing procedural proxy_atlas texture"
	var aabb: AABB = proxy.mesh.get_aabb()
	if aabb.position.y > -0.50:
		rig.free()
		return "LOD2 compact proxy wheels do not reach road plane (min_y=%.3f)" % aabb.position.y

	var body_c: Color = pmat.get_shader_parameter("body_color") as Color
	if absf(body_c.b - custom_col.b) > 0.02:
		rig.free()
		return "LOD2 proxy did not sync livery body_color (%s vs %s)" % [str(body_c), str(custom_col)]

	var tel: VehicleTelemetry = VehicleTelemetry.new()
	var inp: InputState = InputState.new()
	inp.brake = 0.85
	rig.update_from_telemetry(tel, inp, null, null, true, 0.016)
	var brk_e: float = float(pmat.get_shader_parameter("brake_energy"))
	var hl_e: float = float(pmat.get_shader_parameter("headlight_energy"))
	var code: String = pmat.shader.code
	rig.free()

	if brk_e < 2.5 or hl_e < 1.8:
		return "LOD2 proxy live lights failed to illuminate (brake=%.2f, hl=%.2f)" % [brk_e, hl_e]
	if code.contains("hint_depth_texture") or code.contains("hint_screen_texture"):
		return "lod2_car_proxy.gdshader violates gl_compatibility constraints"
	return ""


func test_steering_wheel_syncs_with_front_knuckles() -> String:
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	# Simulate countersteer knuckle angle (-0.35 rad right turn) while raw input.steer = 0.0
	tel.wheel_states[0].steer_angle_rad = -0.35
	tel.wheel_states[1].steer_angle_rad = -0.35
	tel.wheel_states[0].angular_vel_rad_s = 25.0
	tel.wheel_states[2].angular_vel_rad_s = 0.0 # Rear handbrake locked
	var inp: InputState = InputState.new()
	inp.steer = 0.0
	rig.update_from_telemetry(tel, inp, null, null, false, 0.05)

	var sw_z: float = rig.steering_wheel.rotation.z
	var fl_spin: float = rig.wheel_spindles[0].rotation.x
	var rl_spin: float = rig.wheel_spindles[2].rotation.x
	rig.free()

	if sw_z >= -0.5:
		return "Steering wheel failed to track front knuckle countersteer (sw_z=%.3f)" % sw_z
	if is_zero_approx(fl_spin) or not is_zero_approx(rl_spin):
		return "Front/rear wheel spin mismatch (FL=%.3f, RL=%.3f)" % [fl_spin, rl_spin]
	return ""


func test_body_roll_pitch_and_squat_articulation() -> String:
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	var inp: InputState = InputState.new()

	# Braking dive: front compressed more than rear + brake=1.0 -> negative X pitch
	tel.wheel_states[0].compression = 0.85
	tel.wheel_states[1].compression = 0.85
	tel.wheel_states[2].compression = 0.25
	tel.wheel_states[3].compression = 0.25
	inp.brake = 1.0
	rig.update_from_telemetry(tel, inp, null, null, false, 0.08)
	var pitch_dive: float = rig.body_root.rotation.x

	# Acceleration squat + right-side cornering compression -> positive X pitch & negative Z roll
	tel.wheel_states[0].compression = 0.20
	tel.wheel_states[1].compression = 0.70
	tel.wheel_states[2].compression = 0.45
	tel.wheel_states[3].compression = 0.90
	inp.brake = 0.0
	inp.throttle = 1.0
	rig.update_from_telemetry(tel, inp, null, null, false, 0.12)
	var pitch_squat: float = rig.body_root.rotation.x
	var roll_right: float = rig.body_root.rotation.z
	rig.free()

	if pitch_dive >= 0.0:
		return "Expected nose-dive negative X pitch under braking (got %.4f)" % pitch_dive
	if pitch_squat <= 0.0:
		return "Expected positive X squat pitch under acceleration (got %.4f)" % pitch_squat
	if roll_right >= 0.0:
		return "Expected body roll lean toward compressed right side (got %.4f)" % roll_right
	return ""


func test_cockpit_interior_and_driver_animations() -> String:
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.rpm = rig.config.redline_rpm * 0.94
	tel.slip_angle_rad = 0.25
	var inp: InputState = InputState.new()
	inp.steer = 0.8
	inp.handbrake = 1.0
	rig.update_from_telemetry(tel, inp, null, null, false, 0.08)

	var has_parts: bool = (
		rig.driver_head != null
		and rig.codriver_head != null
		and rig.handbrake_lever != null
		and rig.steering_wheel.get_node_or_null("DriverHandL") != null
		and rig.steering_wheel.get_node_or_null("DriverHandR") != null
		and rig.body_root.get_node_or_null("RollCageTopBar") != null
	)
	var hb_rot: float = rig.handbrake_lever.rotation.x if rig.handbrake_lever != null else 0.0
	var head_yaw: float = rig.driver_head.rotation.y if rig.driver_head != null else 0.0
	var shift_r: float = rig.dash_shift_material.emission.r if rig.dash_shift_material != null else 0.0
	rig.free()

	if not has_parts:
		return "Cockpit interior missing expected roll cage / driver / co-driver / hand nodes"
	if hb_rot <= 0.15 or absf(head_yaw) <= 0.05 or shift_r < 0.8:
		return "Driver/interior animations did not respond (hb=%.2f, yaw=%.2f, shift_r=%.2f)" % [hb_rot, head_yaw, shift_r]
	return ""


func test_indicators_rain_fog_and_emergency_brake_lights() -> String:
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 24.0
	var inp: InputState = InputState.new()
	inp.steer = -0.8
	var rain: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.HEAVY_RAIN)

	# Step slightly forward so indicator blink phase is ON (sin >= 0)
	rig.update_from_telemetry(tel, inp, rain, null, true, 0.05)
	var left_on: float = rig.indicator_left_material.emission_energy_multiplier
	var right_off: float = rig.indicator_right_material.emission_energy_multiplier
	var fog_on: float = rig.rain_fog_light_material.emission_energy_multiplier

	# Emergency braking turns on both hazards + bright brake light
	inp.steer = 0.0
	inp.brake = 1.0
	rig.update_from_telemetry(tel, inp, WeatherState.create_preset(WeatherState.WeatherType.CLEAR), null, false, 0.01)
	var haz_l: float = rig.indicator_left_material.emission_energy_multiplier
	var haz_r: float = rig.indicator_right_material.emission_energy_multiplier
	var fog_off: float = rig.rain_fog_light_material.emission_energy_multiplier
	rig.free()

	if left_on <= 1.0 or right_off != 0.0 or fog_on <= 1.0:
		return "Turn indicator / rain fog mismatch (L=%.1f, R=%.1f, fog=%.1f)" % [left_on, right_off, fog_on]
	if haz_l <= 1.0 or haz_r <= 1.0 or fog_off != 0.0:
		return "Emergency brake hazard / clear fog-light mismatch (L=%.1f, R=%.1f, fog=%.1f)" % [haz_l, haz_r, fog_off]
	return ""


func test_exhaust_backfire_and_engine_vibration() -> String:
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.rpm = 6800.0
	var inp: InputState = InputState.new()
	inp.throttle = 0.95
	rig.update_from_telemetry(tel, inp, null, null, false, 0.02)
	var vib_y_on: float = rig.body_root.position.y

	# Throttle lift-off at high RPM triggers anti-lag exhaust backfire flames
	inp.throttle = 0.0
	rig.update_from_telemetry(tel, inp, null, null, false, 0.02)
	var flame_vis: bool = rig.exhaust_flames.size() == 2 and rig.exhaust_flames[0].visible

	# After backfire timer expires, flames extinguish
	rig.update_from_telemetry(tel, inp, null, null, false, 0.20)
	var flame_off: bool = not rig.exhaust_flames[0].visible
	rig.free()

	if not flame_vis or not flame_off:
		return "Exhaust backfire flame pulse failed (vis=%s, off=%s)" % [str(flame_vis), str(flame_off)]
	if is_nan(vib_y_on) or absf(vib_y_on) > 0.05:
		return "Engine vibration offset out of safe bounds: %.5f" % vib_y_on
	return ""


func test_damage_tilt_clearcoat_wear_and_repair() -> String:
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var dmg_ctrl: VehicleDamageController = VehicleDamageController.new()
	dmg_ctrl.apply_impact(Vector3(0.0, 0.0, -1.5), 14000.0)
	dmg_ctrl.apply_visual_damage(rig)
	var cc_damaged: float = rig.paint_material.clearcoat
	var ccr_damaged: float = rig.paint_material.clearcoat_roughness

	# Confirm damage tilt persists across telemetry animation ticks
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 12.0
	for i: int in range(4):
		tel.wheel_states[i].grounded = true
		tel.wheel_states[i].surface_type = RallyEnums.SurfaceType.GRAVEL
	var inp: InputState = InputState.new()
	rig.update_from_telemetry(tel, inp, null, dmg_ctrl.state, true, 0.1)
	var tilt_x_after: float = rig.body_root.rotation.x

	# Repair restores clearcoat gloss & clears wear tilt
	dmg_ctrl.repair_all(rig)
	var cc_repaired: float = rig.paint_material.clearcoat
	rig.free()

	if cc_damaged >= 0.90 or ccr_damaged <= 0.15:
		return "Expected scuffed clearcoat under damage (cc=%.2f, ccr=%.2f)" % [cc_damaged, ccr_damaged]
	if is_zero_approx(tilt_x_after):
		return "Expected damage chassis tilt to persist during telemetry updates"
	if cc_repaired <= cc_damaged:
		return "Repair should restore clearcoat gloss (%.2f -> %.2f)" % [cc_damaged, cc_repaired]
	return ""


func test_rig_animation_sync_and_frame_budget() -> String:
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	var inp: InputState = InputState.new()
	var rain: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.HEAVY_RAIN)
	var dmg: DamageState = DamageState.new()
	dmg.headlights = 0.45

	var t0_us: int = Time.get_ticks_usec()
	for frame: int in range(600):
		var t: float = float(frame) * (1.0 / 60.0)
		inp.steer = sin(t * 2.2) * 0.85
		inp.throttle = 0.9 if (frame % 120) < 90 else 0.1
		inp.brake = 0.9 if (frame % 120) >= 95 else 0.0
		inp.handbrake = 0.8 if (frame % 180) > 150 else 0.0
		tel.speed_mps = 22.0 + sin(t) * 6.0
		tel.rpm = 3800.0 + sin(t * 3.0) * 3200.0
		tel.slip_angle_rad = inp.steer * 0.35
		for wi: int in range(4):
			tel.wheel_states[wi].grounded = true
			tel.wheel_states[wi].compression = 0.45 + 0.30 * sin(t * 4.0 + float(wi))
			tel.wheel_states[wi].angular_vel_rad_s = tel.speed_mps / 0.33
			tel.wheel_states[wi].steer_angle_rad = -inp.steer * 0.42 if wi < 2 else 0.0
		rig.update_from_telemetry(tel, inp, rain, dmg, true, 1.0 / 60.0)
	var elapsed_us: int = Time.get_ticks_usec() - t0_us
	var mean_us: float = float(elapsed_us) / 600.0

	var finite_ok: bool = (
		is_finite(rig.body_root.rotation.x)
		and is_finite(rig.body_root.rotation.z)
		and is_finite(rig.steering_wheel.rotation.z)
		and is_finite(rig.driver_head.rotation.y)
		and is_finite(rig.handbrake_lever.rotation.x)
		and is_finite(rig.wheel_spindles[0].rotation.x)
	)
	rig.free()

	if not finite_ok:
		return "Non-finite animation transform detected during 600-frame soak"
	if mean_us > 500.0:
		return "Rig update exceeded 500 us/frame budget (mean=%.1f us)" % mean_us
	return ""


func test_surface_dirt_edge_wear_and_rust_detail() -> String:
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var dmg_ctrl: VehicleDamageController = VehicleDamageController.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	var inp: InputState = InputState.new()
	tel.speed_mps = 24.0
	for i: int in range(4):
		tel.wheel_states[i].grounded = true
		tel.wheel_states[i].surface_type = RallyEnums.SurfaceType.MUD

	# Drive in mud for 20 seconds (dt=0.5s * 40 steps)
	for _s: int in range(40):
		rig.update_from_telemetry(tel, inp, null, dmg_ctrl.state, false, 0.5)

	var dirt_after_mud: float = rig.get_dirt_wear()
	var detail_on_mud: bool = rig.paint_material.detail_enabled and rig.paint_material.detail_albedo != null
	var clearcoat_mud: float = rig.paint_material.clearcoat

	# Confirm surface dirt palette differentiation
	var mud_col: Color = PbrMaterialFactory.get_surface_dirt_color(RallyEnums.SurfaceType.MUD)
	var sand_col: Color = PbrMaterialFactory.get_surface_dirt_color(RallyEnums.SurfaceType.SAND)
	var snow_col: Color = PbrMaterialFactory.get_surface_dirt_color(RallyEnums.SurfaceType.SNOW)
	var ash_col: Color = PbrMaterialFactory.get_surface_dirt_color(RallyEnums.SurfaceType.VOLCANIC_ASH)

	# Full repair must clear dirt, edge wear, and detail grime layer
	dmg_ctrl.repair_all(rig)
	var cleared_ok: bool = rig.get_dirt_wear() == 0.0 and rig.get_edge_wear() == 0.0 and not rig.paint_material.detail_enabled
	rig.free()

	if dirt_after_mud <= 0.15 or not detail_on_mud:
		return "Expected mud driving to accumulate dirt wear and enable detail grime map (dirt=%.2f, detail=%s)" % [dirt_after_mud, str(detail_on_mud)]
	if clearcoat_mud >= 0.90:
		return "Expected mud grime to dull clearcoat (got %.2f)" % clearcoat_mud
	if mud_col == sand_col or sand_col == snow_col or snow_col == ash_col:
		return "Surface dirt palettes must be visually distinct across mud/sand/snow/ash"
	if not cleared_ok:
		return "repair_all() must reset dirt wear, edge wear, and detail grime texture"
	return ""


func test_upgraded_rig_matches_physics_mounts_and_aero() -> String:
	var cfg: VehicleConfig = VehicleConfig.new()
	var mounts: Array[Vector3] = cfg.get_wheel_local_positions()
	var rig: RallyVehicleRig = RallyVehicleRig.new(cfg)

	# Verify exact wheelbase alignment with sculpted mesh axles
	if not is_equal_approx(mounts[0].z, RallyCarMeshBuilder.FRONT_AXLE_Z) or not is_equal_approx(mounts[2].z, RallyCarMeshBuilder.REAR_AXLE_Z):
		rig.free()
		return "Physics wheel mount axles misaligned with RallyCarMeshBuilder axles"

	# Verify upgraded mechanical & rear aero nodes exist and scale with physics compression
	var has_diffuser: bool = rig.body_root.find_child("DiffuserFin_0", true, false) != null
	var has_gurney: bool = rig.rear_wing.find_child("WingGurneyFlap", true, false) != null
	var has_lug: bool = rig.wheel_spindles[0].find_child("LugNut_0_0", true, false) != null
	var has_coilover: bool = rig.suspension_arms[0].find_child("CoiloverDamper", true, false) != null

	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.wheel_states[0].grounded = true
	tel.wheel_states[0].compression = 0.5
	rig.update_from_telemetry(tel, InputState.new(), null, null, false, 0.016)
	var expected_y: float = mounts[0].y - (cfg.suspension_rest_length_m - 0.5 * cfg.suspension_travel_m)
	var got_y: float = rig.wheel_pivots[0].position.y
	rig.free()

	if not (has_diffuser and has_gurney and has_lug and has_coilover):
		return "Missing upgraded aero/mechanical nodes (diffuser=%s, gurney=%s, lug=%s, coilover=%s)" % [
			str(has_diffuser), str(has_gurney), str(has_lug), str(has_coilover)
		]
	if absf(got_y - expected_y) > 0.002:
		return "Wheel pivot Y misaligned with physics suspension travel (expected=%.4f, got=%.4f)" % [expected_y, got_y]
	return ""


func test_glb_adapter_wheel_steer_spin_and_airborne_droop() -> String:
	var adapter: GlbVehicleAdapter = GlbVehicleAdapter.new()
	var ok: bool = adapter.load_glb_vehicle("res://assets/models/vehicles/car_ext_quaternius_sportscar/car_ext_quaternius_sportscar.glb", 1.0, 0.0)
	var bound: int = adapter.get_bound_wheel_count()
	if not ok or bound < 3:
		adapter.free()
		return "Expected Quaternius sportscar GLB to bind front wheels + rear axle (>=3, got %d)" % bound
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	for i: int in range(4):
		tel.wheel_states[i].grounded = false
		tel.wheel_states[i].angular_vel_rad_s = 40.0
		tel.wheel_states[i].steer_angle_rad = 0.35
	var cfg: VehicleConfig = VehicleConfig.new()
	var rest_fl: float = adapter._wheel_nodes[0].position.y
	adapter.update_from_telemetry(tel, cfg, 0.1)
	var droop_fl: float = adapter._wheel_nodes[0].position.y
	var steer_fl: float = adapter._wheel_nodes[0].rotation.y
	var steer_rl: float = adapter._wheel_nodes[2].rotation.y
	var spin_fl: float = adapter._wheel_nodes[0].rotation.x
	adapter.free()

	if droop_fl >= rest_fl:
		return "Airborne wheel should droop below rest height (rest=%.4f, got=%.4f)" % [rest_fl, droop_fl]
	if absf(steer_fl - 0.35) > 0.01:
		return "Front wheel steer mismatch: %.3f" % steer_fl
	if absf(steer_rl) > 0.001:
		return "Rear wheel must not steer (got %.3f)" % steer_rl
	if is_zero_approx(spin_fl):
		return "Front wheel did not spin from angular_vel_rad_s"
	return ""


func test_all_23_vehicles_models_materials_animations_and_consistency() -> String:
	var roster: Array[Dictionary] = VehicleRoster.get_all_vehicles()
	if roster.size() != 23:
		return "Expected 23 vehicles in VehicleRoster, got %d" % roster.size()

	var seen_ids: Dictionary = {}
	var proc_count: int = 0
	var glb_count: int = 0

	for entry: Dictionary in roster:
		var vid: StringName = entry.get("id", &"") as StringName
		if vid == &"" or seen_ids.has(vid):
			return "Duplicate or empty vehicle id: %s" % str(vid)
		seen_ids[vid] = true

		var cfg: VehicleConfig = entry.get("config", null) as VehicleConfig
		if cfg == null or cfg.mass_kg <= 0.0 or cfg.peak_torque_nm <= 0.0:
			return "Invalid config for vehicle %s" % str(vid)

		var tel: VehicleTelemetry = VehicleTelemetry.new()
		for i: int in range(4):
			tel.wheel_states[i].grounded = true
			tel.wheel_states[i].compression = 0.7 if i < 2 else 0.3
			tel.wheel_states[i].steer_angle_rad = 0.25 if i < 2 else 0.0
			tel.wheel_states[i].angular_vel_rad_s = 32.0

		var glb_path: String = str(entry.get("external_glb_path", ""))
		if glb_path.is_empty():
			proc_count += 1
			var rig: RallyVehicleRig = RallyVehicleRig.new(cfg)
			rig.apply_livery_colors(entry["primary_color"], entry["secondary_color"])
			rig.apply_lod_policy(RallyEnums.QualityTier.HIGH, true)
			rig.update_from_telemetry(tel, InputState.new(), null, null, false, 0.05)
			var spin_ok: bool = not is_zero_approx(rig.wheel_spindles[0].rotation.x)
			var steer_ok: bool = absf(rig.wheel_pivots[0].rotation.y - 0.25) < 0.01
			var wheel_ok: bool = rig.wheel_pivots.size() == 4 and rig.wheel_spindles.size() == 4
			rig.free()
			if not (wheel_ok and spin_ok and steer_ok):
				return "Procedural vehicle %s failed rig/anim check (wheel=%s, spin=%s, steer=%s)" % [str(vid), str(wheel_ok), str(spin_ok), str(steer_ok)]
		else:
			glb_count += 1
			var adapter: GlbVehicleAdapter = GlbVehicleAdapter.new()
			var ok: bool = adapter.load_glb_vehicle(glb_path, float(entry.get("glb_scale", 1.0)), float(entry.get("glb_yaw_offset_deg", 180.0)))
			if not ok:
				adapter.free()
				return "External GLB vehicle %s failed to load: %s" % [str(vid), glb_path]
			var bound: int = adapter.get_bound_wheel_count()
			var bounds: AABB = adapter.compute_model_bounds()
			var has_shadow: bool = adapter.get_node_or_null("ContactShadowQuad") != null
			adapter.apply_lod_policy(RallyEnums.QualityTier.LOW, false)
			adapter.update_from_telemetry(tel, cfg, 0.05)
			var spin_ok: bool = not is_zero_approx(adapter._wheel_nodes[0].rotation.x) if adapter._wheel_nodes[0] != null else false
			var steer_ok: bool = absf(adapter._wheel_nodes[0].rotation.y - 0.25) < 0.01 if adapter._wheel_nodes[0] != null else false
			adapter.free()
			if bound < 3:
				return "External GLB vehicle %s bound too few wheels: %d" % [str(vid), bound]
			if bounds.size.x <= 0.2 or bounds.size.y <= 0.2 or bounds.size.z <= 0.5:
				return "External GLB vehicle %s invalid bounds: %s" % [str(vid), str(bounds.size)]
			if not (has_shadow and spin_ok and steer_ok):
				return "External GLB vehicle %s failed QA check (shadow=%s, spin=%s, steer=%s)" % [str(vid), str(has_shadow), str(spin_ok), str(steer_ok)]

	if proc_count != 14 or glb_count != 9:
		return "Expected 14 procedural + 9 GLB vehicles, got %d + %d" % [proc_count, glb_count]
	return ""


func test_all_23_vehicles_exterior_microdetails_and_tucked_suspension() -> String:
	var nrm: ImageTexture = PbrMaterialFactory.get_panel_gap_normal_map()
	if nrm == null or nrm.get_width() != 256 or not nrm.get_image().has_mipmaps():
		return "Expected 256x256 mipmapped panel-gap normal map"

	# 1. Verify all 14 procedural vehicles carry splitter, grille, tow hook, mirrors, wipers & mudflaps
	for entry: Dictionary in VehicleRoster.get_all_vehicles():
		var cfg: VehicleConfig = entry["config"] as VehicleConfig
		var vid: String = str(entry["id"])
		if not entry.has("external_glb_path"):
			var rig: RallyVehicleRig = RallyVehicleRig.new(cfg)
			var ok_p: bool = (
				rig.body_root.get_node_or_null("WiperLeft") != null
				and rig.body_root.get_node_or_null("WiperRight") != null
				and rig._mudflap_nodes.size() == 4
				and (
					rig.body_root.find_child("FrontSplitter", true, false) != null
					or rig.body_root.find_child("BodyTrim_Batch_0", true, false) != null
				)
			)
			rig.free()
			if not ok_p:
				return "Procedural vehicle %s missing required S5.1.1 exterior microdetails" % vid
		else:
			var adapter: GlbVehicleAdapter = GlbVehicleAdapter.new()
			var ok_g: bool = adapter.load_glb_vehicle(
				str(entry["external_glb_path"]),
				float(entry.get("glb_scale", 1.0)),
				float(entry.get("glb_yaw_offset_deg", 180.0))
			)
			var det: Node = adapter.get_node_or_null("BodyPivot/ExteriorMicrodetails")
			var req_parts: Array[String] = ["FrontSplitter", "FrontGrille", "FrontTowHook", "RearTowHook", "Mirror_L", "Mirror_R", "DoorHandle_L", "DoorHandle_R", "Wiper_L", "Wiper_R", "ExhaustTip_L", "ExhaustTip_R", "Mudflap_0", "Mudflap_3"]
			var missing: String = ""
			if det == null:
				missing = "ExteriorMicrodetails"
			else:
				for p_name: String in req_parts:
					if det.get_node_or_null(p_name) == null:
						missing = p_name
						break
			# Verify Q-Dakar / GLB suspension articulation stays strictly tucked
			var tel: VehicleTelemetry = VehicleTelemetry.new()
			for wi: int in range(4):
				tel.wheel_states[wi].grounded = true
				tel.wheel_states[wi].compression = 1.0
			for _s: int in range(12):
				adapter.update_from_telemetry(tel, cfg, 0.05)
			var heave_clamped: bool = absf(adapter._body_pivot.position.y) <= 0.05
			adapter.free()
			if not ok_g or not missing.is_empty():
				return "GLB vehicle %s missing S5.1.1 part '%s'" % [vid, missing]
			if not heave_clamped:
				return "GLB vehicle %s suspension heave exceeded tucked clamp (y=%.3f)" % [vid, adapter._body_pivot.position.y]
	return ""


func test_transparent_safety_glass_3d_lights_calipers_and_dirt_masks() -> String:
	# 1. Procedural automotive safety glass must be transparent (not opaque black!)
	var glass: StandardMaterial3D = PbrMaterialFactory.create_automotive_glass_material()
	if glass.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA or glass.albedo_color.a > 0.65:
		return "Automotive safety glass must be alpha-transparent <= 0.65 (got alpha=%.2f)" % glass.albedo_color.a

	# 2. Verify CC0 GLB (Q-Dakar 4x4) gets 3D headlight housings, multi-segment taillights, brake rotors/calipers & dirt wear
	var entry: Dictionary = VehicleRoster.get_vehicle_by_id(&"car_ext_quaternius_suv")
	var adapter: GlbVehicleAdapter = GlbVehicleAdapter.new()
	var ok: bool = adapter.load_glb_vehicle(
		str(entry["external_glb_path"]),
		float(entry.get("glb_scale", 1.0)),
		float(entry.get("glb_yaw_offset_deg", 180.0))
	)
	var det: Node = adapter.get_node_or_null("BodyPivot/ExteriorMicrodetails")
	var req_s512: Array[String] = ["HeadlightHousing_L", "HeadlightProjector_R", "TaillightOuter_L", "TaillightInner_R", "TaillightCenterBar", "BrakeRotor_0", "BrakeCaliper_3"]
	var missing: String = ""
	for n: String in req_s512:
		if det == null or det.get_node_or_null(n) == null:
			missing = n
			break
	adapter.apply_wear_state(0.8, Color(0.45, 0.32, 0.20))
	var worn_ok: bool = adapter._paint_mats.is_empty() or adapter._paint_mats[0].roughness > 0.55
	adapter.free()
	if not ok or not missing.is_empty():
		return "Q-Dakar GLB missing S5.1.2 part '%s'" % missing
	if not worn_ok:
		return "GLB progressive dirt/mud wear mask failed to roughen clearcoat paint"
	return ""


func test_shared_class_matched_cockpit_interiors_all_vehicles() -> String:
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 35.0
	tel.rpm = 6800.0
	tel.gear = 4
	# 1. Procedural RallyVehicleRig cockpit extras + live digital readout + 5 shift LEDs
	var proc_cfg: VehicleConfig = VehicleConfig.new()
	var rig: RallyVehicleRig = RallyVehicleRig.new(proc_cfg)
	rig.update_from_telemetry(tel, InputState.new(), null, null, false, 0.05)
	var disp_p: Label3D = rig.body_root.find_child("CockpitDigitalDisplay", true, false) as Label3D
	var rvm_p: Node = rig.body_root.find_child("RearviewMirror", true, false)
	var apl_p: Node = rig.body_root.find_child("APillar_L", true, false)
	var led_p: Node = rig.body_root.find_child("ShiftLED_4", true, false)
	var p_ok: bool = disp_p != null and disp_p.text.find("126") >= 0 and disp_p.text.find("G4") >= 0 and rvm_p != null and apl_p != null and led_p != null
	rig.free()
	if not p_ok:
		return "Procedural RallyVehicleRig missing S5.2.1 live digital cockpit display/mirror/A-pillars/LEDs"

	# 2. CC0 GLB shared cockpit shell (dash, roll-cage, seats, steering wheel, digital display, mirror, A-pillars)
	var entry: Dictionary = VehicleRoster.get_vehicle_by_id(&"car_ext_quaternius_suv")
	var adapter: GlbVehicleAdapter = GlbVehicleAdapter.new()
	adapter.load_glb_vehicle(str(entry["external_glb_path"]), float(entry.get("glb_scale", 1.0)), float(entry.get("glb_yaw_offset_deg", 180.0)))
	adapter.update_from_telemetry(tel, entry["config"] as VehicleConfig, 0.05)
	var disp_g: Label3D = adapter.find_child("CockpitDigitalDisplay", true, false) as Label3D
	var sw_g: Node = adapter.find_child("GlbSteeringWheel", true, false)
	var cage_g: Node = adapter.find_child("GlbRollCageTop", true, false)
	var g_ok: bool = disp_g != null and disp_g.text.find("126") >= 0 and sw_g != null and cage_g != null
	adapter.free()
	if not g_ok:
		return "CC0 GLB vehicle missing shared S5.2.1 class-matched cockpit shell"
	return ""


func test_s215_cockpit_material_separation_and_damage_polish() -> String:
	var host: Node3D = Node3D.new()
	var h: Dictionary = CockpitInteriorBuilder.build_cockpit_extras(host, 0.0, true)
	var mats: Dictionary = h.get("materials", {}) as Dictionary
	var alc: StandardMaterial3D = mats.get("alcantara") as StandardMaterial3D
	var carb: StandardMaterial3D = mats.get("carbon") as StandardMaterial3D
	var cage: StandardMaterial3D = mats.get("roll_cage") as StandardMaterial3D
	var gauge: StandardMaterial3D = mats.get("gauge_backlight") as StandardMaterial3D
	var sep_ok: bool = (
		alc != null and carb != null and cage != null and gauge != null
		and alc.roughness >= 0.90 and alc.metallic < 0.05
		and carb.clearcoat_enabled and carb.albedo_texture != null
		and cage.metallic >= 0.90
		and gauge.emission_enabled and gauge.emission_energy_multiplier >= 0.5
		and host.find_child("DigitalDashBacklight", true, false) != null
		and host.find_child("CarbonCenterConsole", true, false) != null
	)
	host.free()
	if not sep_ok:
		return "CockpitInteriorBuilder failed S2.1.5 material separation (Alcantara/carbon/roll cage/backlit gauges)"

	var dmg_ctrl: VehicleDamageController = VehicleDamageController.new()
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var world_n: Node3D = Node3D.new()
	dmg_ctrl.apply_impact(Vector3(0.0, 0.3, -1.8), 15000.0, 1.0)
	dmg_ctrl.apply_impact(Vector3(0.0, 0.3, 1.8), 15000.0, 1.0)
	dmg_ctrl.apply_visual_damage(rig)
	var deb: RigidBody3D = dmg_ctrl.spawn_detached_debris(world_n, Vector3(0.0, -2.0, 0.0), Color(0.12, 0.13, 0.15), 0.5)
	var spk: CPUParticles3D = dmg_ctrl.spawn_impact_sparks(world_n, Vector3.ZERO, Vector3.UP, 0.85)
	var glass_n: MeshInstance3D = rig.body_root.get_node_or_null("GreenhouseGlass") as MeshInstance3D
	var dmg_ok: bool = (
		dmg_ctrl.glass_cracked and dmg_ctrl.rear_wing_detached and dmg_ctrl.headlights_broken
		and glass_n != null and glass_n.material_override != null
		and rig.body_root.scale.z < 0.98
		and deb != null and deb.position.y >= 0.5
		and spk != null and spk.one_shot and spk.amount >= 20
	)
	world_n.free()
	rig.free()
	if not dmg_ok:
		return "VehicleDamageController failed S2.1.5 crumple/cracked-glass/sparks/grounded-debris checks"
	return ""


func test_dual_beam_headlights_cones_and_brake_bounce() -> String:
	var cone_src: String = FileAccess.get_file_as_string("res://src/rendering/shaders/headlight_cone.gdshader")
	if cone_src.is_empty() or cone_src.contains("sampler2D") or cone_src.contains("hint_depth_texture"):
		return "headlight_cone.gdshader must exist with 0 texture samplers and no depth texture"

	var rig: RallyVehicleRig = RallyVehicleRig.new()
	rig.apply_lod_policy(RallyEnums.QualityTier.HIGH, true)
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 24.0
	var inp: InputState = InputState.new()
	inp.brake = 0.85

	# Headlights ON + High Beam ON + Braking
	rig.set_high_beams(true)
	rig.update_from_telemetry(tel, inp, WeatherState.create_preset(WeatherState.WeatherType.HEAVY_RAIN), null, true, 0.05)
	var low_range: float = rig.headlights[0].spot_range if not rig.headlights.is_empty() else 0.0
	var low_energy: float = rig.headlights[0].light_energy if not rig.headlights.is_empty() else 0.0
	var pod_range: float = rig.rally_pod_spot.spot_range if rig.rally_pod_spot != null else 0.0
	var pod_energy_on: float = rig.rally_pod_spot.light_energy if rig.rally_pod_spot != null else 0.0
	var cone_vis_on: bool = rig._rally_pod_cone != null and rig._rally_pod_cone.visible
	var brk_energy_on: float = rig.brake_bounce_light.light_energy if rig.brake_bounce_light != null else 0.0

	# Toggle High Beam OFF (Low beam remains active)
	rig.set_high_beams(false)
	inp.brake = 0.0
	rig.update_from_telemetry(tel, inp, null, null, true, 0.05)
	var pod_energy_off: float = rig.rally_pod_spot.light_energy if rig.rally_pod_spot != null else -1.0
	var pod_cone_off: bool = rig._rally_pod_cone != null and not rig._rally_pod_cone.visible
	var brk_energy_off: float = rig.brake_bounce_light.light_energy if rig.brake_bounce_light != null else -1.0

	# AI LOD disables pod beam, cones & brake bounce
	rig.set_high_beams(true)
	inp.brake = 0.9
	rig.apply_lod_policy(RallyEnums.QualityTier.HIGH, false)
	rig.update_from_telemetry(tel, inp, null, null, true, 0.05)
	var ai_pod_off: bool = rig.rally_pod_spot != null and rig.rally_pod_spot.light_energy == 0.0
	var ai_brk_off: bool = rig.brake_bounce_light != null and rig.brake_bounce_light.light_energy == 0.0
	rig.free()

	if low_range < 55.0 or low_range > 65.0 or low_energy <= 5.0:
		return "Low beam range/energy invalid (range=%.1f energy=%.1f)" % [low_range, low_energy]
	if pod_range < 115.0 or pod_range > 145.0 or pod_energy_on <= 10.0 or not cone_vis_on:
		return "High beam / rally pod invalid (range=%.1f energy=%.1f cone=%s)" % [pod_range, pod_energy_on, str(cone_vis_on)]
	if pod_energy_off != 0.0 or not pod_cone_off:
		return "High beam toggle off failed (energy=%.1f cone_off=%s)" % [pod_energy_off, str(pod_cone_off)]
	if brk_energy_on <= 1.0 or brk_energy_off != 0.0:
		return "Crimson brake bounce light invalid (on=%.2f off=%.2f)" % [brk_energy_on, brk_energy_off]
	if not ai_pod_off or not ai_brk_off:
		return "AI LOD must disable rally pod & brake bounce lights"
	return ""
