extends RefCounted


func test_skid_mark_pool_ring_buffer_and_origin_shift() -> String:
	var pool: SkidMarkPool = SkidMarkPool.new(64)
	for i: int in range(150):
		pool.emit_mark(Vector3(float(i), 0.0, 0.0), Vector3.UP, Vector3.FORWARD, 0.8, RallyEnums.SurfaceType.GRAVEL)

	var active: int = pool.get_active_count()
	var before_origin: Vector3 = pool.get_mark_origin(0)
	pool._on_origin_shifted(Vector3(-500.0, 0.0, 0.0))
	var after_origin: Vector3 = pool.get_mark_origin(0)
	pool.free()

	if active != 64:
		return "Ring buffer should cap active marks at 64, got %d" % active
	if not is_equal_approx(after_origin.x, before_origin.x - 500.0):
		return "Origin shift did not offset skid mark coordinates (%.1f -> %.1f)" % [before_origin.x, after_origin.x]
	return ""


func test_surface_vfx_telemetry_and_quality_scaling() -> String:
	var vfx: SurfaceVfxController = SurfaceVfxController.new()
	vfx.apply_quality_profile(GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH))

	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 24.0
	tel.is_airborne = false
	for i: int in range(4):
		tel.wheel_states[i].grounded = true
		tel.wheel_states[i].surface_type = RallyEnums.SurfaceType.GRAVEL
		tel.wheel_states[i].slip_ratio = 0.55
		tel.wheel_states[i].contact_point = Vector3(float(i), 0.0, 0.0)

	vfx.update_from_telemetry(tel, Vector3.FORWARD)
	var gravel_intensity: float = vfx.get_last_wheel_emission(0)
	var marks_after_drift: int = vfx.skid_pool.get_active_count()

	# Airborne should cut emission to 0 and emit no new marks
	tel.is_airborne = true
	vfx.update_from_telemetry(tel, Vector3.FORWARD)
	var air_intensity: float = vfx.get_last_wheel_emission(0)
	var marks_after_air: int = vfx.skid_pool.get_active_count()
	vfx.free()

	if gravel_intensity <= 0.35:
		return "Expected strong gravel dust emission during drift, got %.2f" % gravel_intensity
	if marks_after_drift != 4 or marks_after_air != 4:
		return "Expected 4 skid marks on drift and 0 new marks airborne (got %d -> %d)" % [marks_after_drift, marks_after_air]
	if air_intensity != 0.0:
		return "Expected 0.0 VFX intensity when airborne, got %.2f" % air_intensity
	return ""


func test_gravel_chips_and_direction_alignment() -> String:
	var vfx: SurfaceVfxController = SurfaceVfxController.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 26.0
	for i: int in range(4):
		tel.wheel_states[i].grounded = true
		tel.wheel_states[i].surface_type = RallyEnums.SurfaceType.GRAVEL
		tel.wheel_states[i].slip_ratio = 0.45

	vfx.update_from_telemetry(tel, Vector3.RIGHT)
	var chips_on_gravel: bool = vfx._gravel_emitters.size() == 4 and vfx._gravel_emitters[0].emitting
	var dust_pm: ParticleProcessMaterial = vfx._wheel_emitters[0].process_material as ParticleProcessMaterial
	var kicked_left: bool = dust_pm.direction.x < -0.5

	tel.wheel_states[0].surface_type = RallyEnums.SurfaceType.TARMAC
	tel.wheel_states[0].slip_ratio = 0.10
	vfx.update_from_telemetry(tel, Vector3.RIGHT)
	var chips_off_tarmac: bool = not vfx._gravel_emitters[0].emitting
	vfx.free()

	if not chips_on_gravel or not chips_off_tarmac or not kicked_left:
		return "Gravel chip / direction check failed (gravel=%s, tarmac_off=%s, back_dir=%s)" % [
			str(chips_on_gravel), str(chips_off_tarmac), str(kicked_left)
		]
	return ""


func test_skid_mark_spacing_deduplicates_stamps() -> String:
	var vfx: SurfaceVfxController = SurfaceVfxController.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 20.0
	for i: int in range(4):
		tel.wheel_states[i].grounded = true
		tel.wheel_states[i].surface_type = RallyEnums.SurfaceType.TARMAC
		tel.wheel_states[i].slip_ratio = 0.50
		tel.wheel_states[i].contact_point = Vector3(float(i), 0.0, 0.0)

	# Repeated calls at identical position emit only 1 mark per wheel (4 total)
	vfx.update_from_telemetry(tel, Vector3.FORWARD)
	vfx.update_from_telemetry(tel, Vector3.FORWARD)
	var after_same: int = vfx.skid_pool.get_active_count()

	# Moving 0.5m forward (> MIN_SKID_MARK_SPACING_M) emits next 4 marks (8 total)
	for i: int in range(4):
		tel.wheel_states[i].contact_point = Vector3(float(i), 0.0, -0.5)
	vfx.update_from_telemetry(tel, Vector3.FORWARD)
	var after_move: int = vfx.skid_pool.get_active_count()
	vfx.free()

	if after_same != 4 or after_move != 8:
		return "Skid spacing guard failed (same=%d expected 4, moved=%d expected 8)" % [after_same, after_move]
	return ""


func test_mud_splash_and_water_spray_roost() -> String:
	var vfx: SurfaceVfxController = SurfaceVfxController.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 22.0
	for i: int in range(4):
		tel.wheel_states[i].grounded = true
		tel.wheel_states[i].surface_type = RallyEnums.SurfaceType.TARMAC

	# Dry tarmac -> no spray
	vfx.update_from_telemetry(tel, Vector3.FORWARD, 0.0)
	var dry_spray: bool = vfx._spray_emitters[0].emitting

	# Wet tarmac -> water spray active
	vfx.update_from_telemetry(tel, Vector3.FORWARD, 0.85)
	var wet_spray: bool = vfx._spray_emitters[0].emitting
	var wet_col: Color = (vfx._spray_emitters[0].process_material as ParticleProcessMaterial).color

	# Dry mud -> mud splash active with darker brown tint
	tel.wheel_states[0].surface_type = RallyEnums.SurfaceType.MUD
	vfx.update_from_telemetry(tel, Vector3.FORWARD, 0.0)
	var mud_spray: bool = vfx._spray_emitters[0].emitting
	var mud_col: Color = (vfx._spray_emitters[0].process_material as ParticleProcessMaterial).color
	vfx.free()

	if dry_spray or not wet_spray or not mud_spray:
		return "Spray/splash gating failed (dry=%s, wet=%s, mud=%s)" % [str(dry_spray), str(wet_spray), str(mud_spray)]
	if mud_col.r >= wet_col.r:
		return "Expected mud splash darker than water spray (mud=%.2f, wet=%.2f)" % [mud_col.r, wet_col.r]
	return ""


func test_engine_damage_smoke_and_exhaust_plume() -> String:
	var vfx: SurfaceVfxController = SurfaceVfxController.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.throttle_load = 0.0
	var dmg: DamageState = DamageState.new()

	# Healthy engine + idle throttle -> both emitters off
	vfx.update_vehicle_smoke(Vector3.ZERO, Vector3.FORWARD, tel, dmg)
	var eng_off: bool = not vfx.engine_smoke_emitter.emitting
	var exh_off: bool = not vfx.exhaust_smoke_emitter.emitting

	# Severely damaged engine + full throttle -> dark smoke + exhaust plume active
	dmg.engine = 0.20
	tel.throttle_load = 0.90
	vfx.update_vehicle_smoke(Vector3.ZERO, Vector3.FORWARD, tel, dmg)
	var eng_on: bool = vfx.engine_smoke_emitter.emitting
	var exh_on: bool = vfx.exhaust_smoke_emitter.emitting
	var smoke_col: Color = (vfx.engine_smoke_emitter.process_material as ParticleProcessMaterial).color
	vfx.free()

	if not eng_off or not exh_off or not eng_on or not exh_on:
		return "Smoke emitter gating failed (eng_off=%s, exh_off=%s, eng_on=%s, exh_on=%s)" % [
			str(eng_off), str(exh_off), str(eng_on), str(exh_on)
		]
	if smoke_col.r > 0.45:
		return "Expected dark oil smoke for severely damaged engine (r=%.2f)" % smoke_col.r
	return ""


func test_weather_rain_snow_fog_and_dust_storms() -> String:
	var vfx: SurfaceVfxController = SurfaceVfxController.new()

	vfx.update_weather_precipitation(WeatherState.create_preset(WeatherState.WeatherType.HEAVY_RAIN), Vector3.ZERO)
	var rain_ok: bool = vfx.rain_emitter.emitting and not vfx.snow_emitter.emitting and not vfx.dust_storm_emitter.emitting

	vfx.update_weather_precipitation(WeatherState.create_preset(WeatherState.WeatherType.SNOWFALL), Vector3.ZERO)
	var snow_ok: bool = vfx.snow_emitter.emitting and not vfx.rain_emitter.emitting

	vfx.update_weather_precipitation(WeatherState.create_preset(WeatherState.WeatherType.DENSE_FOG), Vector3.ZERO)
	var fog_ok: bool = vfx.fog_mist_emitter.emitting and not vfx.dust_storm_emitter.emitting

	vfx.update_weather_precipitation(WeatherState.create_preset(WeatherState.WeatherType.DUST_STORM), Vector3.ZERO)
	var dust_ok: bool = vfx.dust_storm_emitter.emitting and not vfx.fog_mist_emitter.emitting
	vfx.free()

	if not (rain_ok and snow_ok and fog_ok and dust_ok):
		return "Weather emitter gating failed (rain=%s, snow=%s, fog=%s, dust=%s)" % [
			str(rain_ok), str(snow_ok), str(fog_ok), str(dust_ok)
		]
	return ""


func test_wind_drives_dust_spray_and_smoke() -> String:
	var vfx: SurfaceVfxController = SurfaceVfxController.new()
	var storm: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.DUST_STORM)
	storm.wind_vector = Vector3(14.0, 0.0, -5.0)
	vfx.update_weather_precipitation(storm, Vector3.ZERO)

	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 22.0
	tel.throttle_load = 0.85
	for i: int in range(4):
		tel.wheel_states[i].grounded = true
		tel.wheel_states[i].surface_type = RallyEnums.SurfaceType.GRAVEL
	var dmg: DamageState = DamageState.new()
	dmg.engine = 0.35

	vfx.update_from_telemetry(tel, Vector3.FORWARD, 0.5)
	vfx.update_vehicle_smoke(Vector3.ZERO, Vector3.FORWARD, tel, dmg)

	var dust_gx: float = (vfx._wheel_emitters[0].process_material as ParticleProcessMaterial).gravity.x
	var spray_gx: float = (vfx._spray_emitters[0].process_material as ParticleProcessMaterial).gravity.x
	var eng_gx: float = (vfx.engine_smoke_emitter.process_material as ParticleProcessMaterial).gravity.x
	var exh_gx: float = (vfx.exhaust_smoke_emitter.process_material as ParticleProcessMaterial).gravity.x
	vfx.free()

	if dust_gx <= 2.0 or spray_gx <= 1.0 or eng_gx <= 2.0 or exh_gx <= 1.5:
		return "Wind cross-drift missing (dust=%.2f, spray=%.2f, eng=%.2f, exh=%.2f)" % [dust_gx, spray_gx, eng_gx, exh_gx]
	return ""


func test_particle_budget_scaling_and_update_cost() -> String:
	var vfx: SurfaceVfxController = SurfaceVfxController.new()
	var totals: Array[int] = []
	for tier: RallyEnums.QualityTier in [
		RallyEnums.QualityTier.LOW,
		RallyEnums.QualityTier.MEDIUM,
		RallyEnums.QualityTier.HIGH,
		RallyEnums.QualityTier.ULTRA,
	]:
		vfx.apply_quality_profile(GraphicsQualityProfile.create_for_tier(tier))
		var t: int = (
			vfx._wheel_emitters[0].amount * 4
			+ vfx._gravel_emitters[0].amount * 4
			+ vfx._spray_emitters[0].amount * 4
			+ vfx.engine_smoke_emitter.amount
			+ vfx.exhaust_smoke_emitter.amount
			+ vfx.rain_emitter.amount
			+ vfx.snow_emitter.amount
			+ vfx.dust_storm_emitter.amount
			+ vfx.fog_mist_emitter.amount
		)
		totals.append(t)

	# 300-frame combined VFX update budget check on HIGH
	vfx.apply_quality_profile(GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH))
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 26.0
	tel.throttle_load = 0.9
	for wi: int in range(4):
		tel.wheel_states[wi].grounded = true
		tel.wheel_states[wi].surface_type = RallyEnums.SurfaceType.GRAVEL
		tel.wheel_states[wi].slip_ratio = 0.45
	var dmg: DamageState = DamageState.new()
	dmg.engine = 0.4
	var rain: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.HEAVY_RAIN)

	var t0_us: int = Time.get_ticks_usec()
	for frame: int in range(300):
		for wi: int in range(4):
			tel.wheel_states[wi].contact_point = Vector3(float(wi), 0.0, -float(frame) * 0.4)
		vfx.update_weather_precipitation(rain, Vector3(0.0, 0.0, -float(frame) * 0.4))
		vfx.update_from_telemetry(tel, Vector3.FORWARD, 0.75)
		vfx.update_vehicle_smoke(Vector3(0.0, 0.0, -float(frame) * 0.4), Vector3.FORWARD, tel, dmg)
	var mean_us: float = float(Time.get_ticks_usec() - t0_us) / 300.0
	vfx.free()

	if not (totals[0] < totals[1] and totals[1] < totals[2] and totals[2] < totals[3]):
		return "Particle budgets must scale monotonically across tiers: %s" % str(totals)
	if totals[0] > 650:
		return "LOW tier particle budget too heavy for mobile: %d" % totals[0]
	if mean_us > 500.0:
		return "VFX update exceeded 500 us/frame budget (mean=%.1f us)" % mean_us
	return ""
