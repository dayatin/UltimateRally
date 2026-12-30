extends RefCounted


func test_day_night_solar_elevation_and_headlights() -> String:
	var ctrl: DayNightWeatherController = DayNightWeatherController.new()
	ctrl.time_scale_hours_per_sec = 0.0

	# Noon -> high sun, high energy, headlights off
	ctrl.time_of_day_hours = 12.0
	ctrl.step_simulation(0.016)
	var noon_elev: float = ctrl.sun_elevation_deg
	var noon_energy: float = ctrl.compute_sun_energy()
	var noon_lights: bool = ctrl.headlights_recommended

	# Midnight -> negative sun, low moonlight energy, headlights on
	ctrl.time_of_day_hours = 0.0
	ctrl.step_simulation(0.016)
	var night_elev: float = ctrl.sun_elevation_deg
	var night_energy: float = ctrl.compute_sun_energy()
	var night_lights: bool = ctrl.headlights_recommended
	ctrl.free()

	if noon_elev < 60.0 or noon_lights:
		return "Noon state invalid (elev=%.1f, lights=%s)" % [noon_elev, str(noon_lights)]
	if night_elev > -50.0 or not night_lights or night_energy >= noon_energy:
		return "Night state invalid (elev=%.1f, energy=%.2f, lights=%s)" % [night_elev, night_energy, str(night_lights)]
	return ""


func test_rain_wetness_accumulation_evaporation_and_scene_apply() -> String:
	var ctrl: DayNightWeatherController = DayNightWeatherController.new()
	ctrl.time_of_day_hours = 13.0
	ctrl.time_scale_hours_per_sec = 0.0
	ctrl.set_target_weather(WeatherState.WeatherType.HEAVY_RAIN)

	for _i: int in range(25):
		ctrl.step_simulation(1.0)
	var wet_after_rain: float = ctrl.current_weather.surface_wetness

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	var w_env: WorldEnvironment = WorldEnvironment.new()
	w_env.environment = Environment.new()
	LightingAndQualityManager.configure_environment(w_env.environment, GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH))
	var mat: ShaderMaterial = PbrMaterialFactory.create_terrain_material(BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.ALPINE_PASS), 0.0)
	ctrl.apply_to_scene(sun, w_env, [mat])
	var shader_wet: float = float(mat.get_shader_parameter("wetness"))

	ctrl.set_target_weather(WeatherState.WeatherType.CLEAR)
	for _i: int in range(30):
		ctrl.step_simulation(1.0)
	var wet_after_clear: float = ctrl.current_weather.surface_wetness

	sun.free()
	w_env.free()
	ctrl.free()

	if wet_after_rain < 0.7:
		return "Expected heavy rain to saturate surface_wetness (>0.7), got %.2f" % wet_after_rain
	if not is_equal_approx(shader_wet, wet_after_rain):
		return "apply_to_scene failed to sync wetness uniform to terrain ShaderMaterial"
	if wet_after_clear >= wet_after_rain:
		return "Expected clear weather to evaporate surface wetness (%.2f -> %.2f)" % [wet_after_rain, wet_after_clear]
	return ""


func test_sunlight_matches_sky_conditions() -> String:
	var ctrl: DayNightWeatherController = DayNightWeatherController.new()
	ctrl.time_scale_hours_per_sec = 0.0
	ctrl.time_of_day_hours = 12.0
	ctrl.set_target_weather(WeatherState.WeatherType.CLEAR)
	ctrl.current_weather.cloud_cover = 0.0
	ctrl.step_simulation(0.016)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	ctrl.apply_to_scene(sun, null, [])
	var clear_energy: float = sun.light_energy
	var clear_op: float = sun.shadow_opacity
	var clear_ang: float = sun.light_angular_distance
	var clear_col: Color = sun.light_color

	ctrl.set_target_weather(WeatherState.WeatherType.HEAVY_RAIN)
	ctrl.current_weather.cloud_cover = 0.90
	ctrl.step_simulation(0.016)
	ctrl.apply_to_scene(sun, null, [])
	var rain_energy: float = sun.light_energy
	var rain_op: float = sun.shadow_opacity
	var rain_ang: float = sun.light_angular_distance
	var rain_col: Color = sun.light_color
	sun.free()
	ctrl.free()

	if rain_energy >= clear_energy or rain_op >= clear_op or rain_ang <= clear_ang:
		return "Overcast rain sunlight should be dimmer, softer, and wider than clear sun"
	if rain_col.b < clear_col.b * 0.95 or rain_col.r >= clear_col.r:
		return "Overcast sunlight should cool/desaturate relative to warm clear daylight"
	return ""


func test_dynamic_sky_and_cloud_shader_binding() -> String:
	var w_env: WorldEnvironment = WorldEnvironment.new()
	w_env.environment = Environment.new()
	LightingAndQualityManager.configure_environment(w_env.environment, GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH))
	var sky_mat: ShaderMaterial = w_env.environment.sky.sky_material as ShaderMaterial
	if sky_mat == null or sky_mat.shader == null:
		w_env.free()
		return "Expected dynamic_rally_sky ShaderMaterial on Sky"

	var ctrl: DayNightWeatherController = DayNightWeatherController.new()
	ctrl.time_scale_hours_per_sec = 0.0
	ctrl.time_of_day_hours = 12.0
	ctrl.set_target_weather(WeatherState.WeatherType.CLEAR)
	ctrl.current_weather.cloud_cover = 0.15
	ctrl.step_simulation(0.016)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	ctrl.apply_to_scene(sun, w_env, [])
	var day_f: float = float(sky_mat.get_shader_parameter("day_factor"))
	var clear_cov: float = float(sky_mat.get_shader_parameter("cloud_cover"))
	var yaw_noon: float = float(sky_mat.get_shader_parameter("panorama_yaw_offset"))

	ctrl.time_of_day_hours = 18.5
	ctrl.set_target_weather(WeatherState.WeatherType.HEAVY_RAIN)
	ctrl.current_weather.cloud_cover = 0.85
	ctrl.step_simulation(0.016)
	ctrl.apply_to_scene(sun, w_env, [])
	var dusk_f: float = float(sky_mat.get_shader_parameter("day_factor"))
	var rain_cov: float = float(sky_mat.get_shader_parameter("cloud_cover"))
	var yaw_dusk: float = float(sky_mat.get_shader_parameter("panorama_yaw_offset"))

	sun.free()
	w_env.free()
	ctrl.free()

	if dusk_f >= day_f or rain_cov <= clear_cov:
		return "Dynamic sky shader uniforms failed to track dusk/cloud transitions (day_f=%.2f->%.2f, cov=%.2f->%.2f)" % [day_f, dusk_f, clear_cov, rain_cov]
	if is_equal_approx(yaw_noon, yaw_dusk):
		return "Expected panorama_yaw_offset to track sun azimuth from noon (%.3f) to dusk (%.3f)" % [yaw_noon, yaw_dusk]
	return ""


func test_atmospheric_scattering_and_distance_haze() -> String:
	var w_env: WorldEnvironment = WorldEnvironment.new()
	w_env.environment = Environment.new()
	LightingAndQualityManager.configure_environment(w_env.environment, GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH))
	var env: Environment = w_env.environment
	var is_fp: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	if not env.fog_enabled or (is_fp and not env.volumetric_fog_enabled):
		w_env.free()
		return "HIGH tier must keep exponential distance fog enabled alongside volumetric fog (when Forward+)"

	var ctrl: DayNightWeatherController = DayNightWeatherController.new()
	ctrl.time_scale_hours_per_sec = 0.0
	ctrl.time_of_day_hours = 12.0
	ctrl.set_target_weather(WeatherState.WeatherType.CLEAR)
	ctrl.current_weather.fog_density_mult = 1.0
	ctrl.current_weather.cloud_cover = 0.1
	ctrl.current_weather.rain_intensity = 0.0
	ctrl.step_simulation(0.016)
	ctrl.apply_to_scene(null, w_env, [])
	var clear_fog: float = env.fog_density
	var clear_scatter: float = env.fog_sun_scatter

	ctrl.set_target_weather(WeatherState.WeatherType.DENSE_FOG)
	ctrl.current_weather.fog_density_mult = 3.5
	ctrl.current_weather.cloud_cover = 0.85
	ctrl.current_weather.rain_intensity = 0.4
	ctrl.step_simulation(0.016)
	ctrl.apply_to_scene(null, w_env, [])
	var foggy_fog: float = env.fog_density
	var foggy_scatter: float = env.fog_sun_scatter
	var foggy_height_d: float = env.fog_height_density

	w_env.free()
	ctrl.free()

	if foggy_fog <= clear_fog or foggy_scatter >= clear_scatter or foggy_height_d <= 0.006:
		return "Atmospheric haze/scattering failed to scale between clear and foggy weather"
	return ""


func test_lighting_matrix_across_times_and_weather_presets() -> String:
	var w_env: WorldEnvironment = WorldEnvironment.new()
	w_env.environment = Environment.new()
	LightingAndQualityManager.configure_environment(w_env.environment, GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH))
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	var ctrl: DayNightWeatherController = DayNightWeatherController.new()
	ctrl.time_scale_hours_per_sec = 0.0
	var env: Environment = w_env.environment
	var sky_mat: ShaderMaterial = env.sky.sky_material as ShaderMaterial

	var times: Array[float] = [0.0, 6.0, 12.0, 18.0]
	var weathers: Array[WeatherState.WeatherType] = [
		WeatherState.WeatherType.CLEAR,
		WeatherState.WeatherType.OVERCAST,
		WeatherState.WeatherType.LIGHT_RAIN,
		WeatherState.WeatherType.HEAVY_RAIN,
		WeatherState.WeatherType.SNOWFALL,
		WeatherState.WeatherType.DENSE_FOG,
	]

	var noon_clear_exp: float = 0.0
	var night_clear_exp: float = 0.0
	for h: float in times:
		for wt: WeatherState.WeatherType in weathers:
			ctrl.time_of_day_hours = h
			ctrl.current_weather = WeatherState.create_preset(wt)
			ctrl.target_weather = WeatherState.create_preset(wt)
			ctrl.step_simulation(0.016)
			ctrl.apply_to_scene(sun, w_env, [])

			if is_nan(sun.light_energy) or sun.light_energy <= 0.0:
				sun.free(); w_env.free(); ctrl.free()
				return "Invalid sun_energy at h=%.1f wt=%d" % [h, int(wt)]
			if is_nan(env.tonemap_exposure) or env.tonemap_exposure < 0.8 or env.tonemap_exposure > 1.6:
				sun.free(); w_env.free(); ctrl.free()
				return "Exposure out of calibrated bounds (%.2f) at h=%.1f wt=%d" % [env.tonemap_exposure, h, int(wt)]
			if not env.fog_enabled or is_nan(env.fog_density) or env.fog_density <= 0.0:
				sun.free(); w_env.free(); ctrl.free()
				return "Distance fog missing/invalid at h=%.1f wt=%d" % [h, int(wt)]
			if env.ambient_light_energy < 0.65:
				sun.free(); w_env.free(); ctrl.free()
				return "Ambient floor too dark (%.2f) at h=%.1f wt=%d" % [env.ambient_light_energy, h, int(wt)]
			if sky_mat != null:
				var sd: Vector3 = sky_mat.get_shader_parameter("sun_direction") as Vector3
				if absf(sd.length() - 1.0) > 0.02:
					sun.free(); w_env.free(); ctrl.free()
					return "Sky sun_direction not normalized at h=%.1f wt=%d" % [h, int(wt)]

			if h == 12.0 and wt == WeatherState.WeatherType.CLEAR:
				noon_clear_exp = env.tonemap_exposure
			if h == 0.0 and wt == WeatherState.WeatherType.CLEAR:
				night_clear_exp = env.tonemap_exposure

	sun.free()
	w_env.free()
	ctrl.free()

	if night_clear_exp <= noon_clear_exp:
		return "Expected auto-exposure to lift at night (night=%.2f, noon=%.2f)" % [night_clear_exp, noon_clear_exp]
	return ""


func test_dynamic_weather_dust_blend_and_auto_cycle() -> String:
	var ctrl: DayNightWeatherController = DayNightWeatherController.new()
	ctrl.time_scale_hours_per_sec = 0.0
	ctrl.set_target_weather(WeatherState.WeatherType.DUST_STORM)
	ctrl.step_simulation(1.0)
	var mid_dust: float = ctrl.current_weather.dust_intensity
	ctrl.step_simulation(10.0)
	var high_dust: float = ctrl.current_weather.dust_intensity

	# Auto-cycle advances target weather smoothly after interval elapses
	ctrl.dynamic_weather_enabled = true
	ctrl.weather_change_interval_s = 10.0
	ctrl.set_target_weather(WeatherState.WeatherType.CLEAR)
	var start_type: WeatherState.WeatherType = ctrl.current_weather.weather_type
	ctrl.step_simulation(11.0)
	var next_type: WeatherState.WeatherType = ctrl.current_weather.weather_type
	ctrl.free()

	if mid_dust <= 0.05 or high_dust <= mid_dust:
		return "dust_intensity failed to blend smoothly (mid=%.2f, high=%.2f)" % [mid_dust, high_dust]
	if next_type == start_type:
		return "Dynamic weather cycle failed to advance after interval elapsed"
	return ""


func test_night_indigo_sky_starfield_moon_and_ambient_floor() -> String:
	var shader_src: String = FileAccess.get_file_as_string("res://src/rendering/shaders/dynamic_rally_sky.gdshader")
	if shader_src.is_empty():
		return "Failed to read dynamic_rally_sky.gdshader"
	for token: String in ["indigo_zenith", "indigo_horizon", "moon_direction", "moon_disc", "lunar_halo", "twinkle", "mw_band"]:
		if not shader_src.contains(token):
			return "dynamic_rally_sky.gdshader missing S6.1.1 night sky feature: %s" % token

	var w_env: WorldEnvironment = WorldEnvironment.new()
	w_env.environment = Environment.new()
	LightingAndQualityManager.configure_environment(w_env.environment, GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH))
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	var ctrl: DayNightWeatherController = DayNightWeatherController.new()
	ctrl.time_scale_hours_per_sec = 0.0

	# Midnight clear
	ctrl.time_of_day_hours = 23.0
	ctrl.current_weather = WeatherState.create_preset(WeatherState.WeatherType.CLEAR)
	ctrl.target_weather = WeatherState.create_preset(WeatherState.WeatherType.CLEAR)
	ctrl.step_simulation(0.016)
	ctrl.apply_to_scene(sun, w_env, [], moon)

	var night_moon_vis: bool = moon.visible
	var night_moon_energy: float = moon.light_energy
	var eff_ambient_floor: float = w_env.environment.ambient_light_energy * (1.0 - w_env.environment.ambient_light_sky_contribution)
	var sky_mat: ShaderMaterial = w_env.environment.sky.sky_material as ShaderMaterial
	var md: Vector3 = sky_mat.get_shader_parameter("moon_direction") as Vector3 if sky_mat != null else Vector3.ZERO

	# Noon clear — moon rim light should disable
	ctrl.time_of_day_hours = 12.0
	ctrl.step_simulation(0.016)
	ctrl.apply_to_scene(sun, w_env, [], moon)
	var noon_moon_vis: bool = moon.visible

	sun.free()
	moon.free()
	w_env.free()
	ctrl.free()

	if not night_moon_vis or night_moon_energy < 0.25:
		return "Expected visible moonlight rim DirectionalLight3D at night (vis=%s energy=%.2f)" % [str(night_moon_vis), night_moon_energy]
	if noon_moon_vis:
		return "Expected moonlight rim DirectionalLight3D disabled at noon"
	if eff_ambient_floor < 0.22 or eff_ambient_floor > 0.32:
		return "Effective night ambient floor %.3f outside [0.22, 0.32]" % eff_ambient_floor
	if absf(md.length() - 1.0) > 0.02 or md.y <= 0.1:
		return "Invalid moon_direction uniform: %s" % str(md)
	return ""


func test_zone_aware_exposure_adaptation_tunnels_lamps_twilight() -> String:
	var ctrl: DayNightWeatherController = DayNightWeatherController.new()
	ctrl.time_scale_hours_per_sec = 0.0
	var w_env: WorldEnvironment = WorldEnvironment.new()
	w_env.environment = Environment.new()
	LightingAndQualityManager.configure_environment(w_env.environment, GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH))

	# 1. Daylight open road vs tunnel entry smooth adaptation
	ctrl.time_of_day_hours = 12.0
	ctrl.step_simulation(0.016)
	ctrl.reset_exposure_adaptation()
	ctrl.update_exposure_zone(false, 0.0)
	ctrl.apply_to_scene(null, w_env, [])
	var open_exp: float = w_env.environment.tonemap_exposure

	ctrl.update_exposure_zone(true, 0.0)
	var tunnel_zone: StringName = ctrl.get_active_exposure_zone()
	ctrl.step_simulation(0.25)
	var mid_off: float = ctrl.current_zone_exposure_offset
	for _i: int in range(15):
		ctrl.step_simulation(0.15)
		ctrl.apply_to_scene(null, w_env, [])
	var tunnel_exp: float = w_env.environment.tonemap_exposure

	# 2. Night open road vs streetlamp corridor (slightly pulls down exposure to prevent glare clipping)
	ctrl.time_of_day_hours = 23.0
	ctrl.step_simulation(0.016)
	ctrl.reset_exposure_adaptation()
	ctrl.update_exposure_zone(false, 0.0)
	ctrl.apply_to_scene(null, w_env, [])
	var night_open_exp: float = w_env.environment.tonemap_exposure
	ctrl.update_exposure_zone(false, 1.0)
	var lamp_zone: StringName = ctrl.get_active_exposure_zone()
	for _i: int in range(15):
		ctrl.step_simulation(0.15)
		ctrl.apply_to_scene(null, w_env, [])
	var night_lamp_exp: float = w_env.environment.tonemap_exposure

	# 3. Twilight golden/blue hour lift
	ctrl.time_of_day_hours = 6.2
	ctrl.step_simulation(0.016)
	ctrl.update_exposure_zone(false, 0.0)
	var twi_zone: StringName = ctrl.get_active_exposure_zone()
	var twi_target: float = ctrl.target_zone_exposure_offset

	# 4. Wrap-safe TrackLandmarkLibrary zone query
	var mock_plan: Array[Dictionary] = [
		{"id": "tunnel_alpine_concrete_01", "dist_m": 200.0},
		{"id": "util_street_lamp_01", "dist_m": 10.0},
	]
	var zones: Dictionary = TrackLandmarkLibrary.extract_exposure_zones(mock_plan)
	var hit_tunnel: Dictionary = TrackLandmarkLibrary.evaluate_exposure_zone_at(205.0, 1000.0, true, zones)
	var hit_lamp_wrap: Dictionary = TrackLandmarkLibrary.evaluate_exposure_zone_at(998.0, 1000.0, true, zones)

	w_env.free()
	ctrl.free()

	if tunnel_zone != &"tunnel" or mid_off <= 0.05 or tunnel_exp <= open_exp + 0.15:
		return "Tunnel exposure adaptation failed (zone=%s mid=%.3f open=%.3f tunnel=%.3f)" % [String(tunnel_zone), mid_off, open_exp, tunnel_exp]
	if lamp_zone != &"streetlamp" or night_lamp_exp >= night_open_exp - 0.05:
		return "Streetlamp exposure adaptation failed (zone=%s open=%.3f lamp=%.3f)" % [String(lamp_zone), night_open_exp, night_lamp_exp]
	if twi_zone != &"twilight" or twi_target <= 0.04:
		return "Twilight exposure boost missing (zone=%s target=%.3f)" % [String(twi_zone), twi_target]
	if not bool(hit_tunnel["in_tunnel"]) or float(hit_lamp_wrap["streetlamp_factor"]) <= 0.35:
		return "Wrap-safe zone lookup failed (tunnel=%s lamp=%.2f)" % [str(hit_tunnel), float(hit_lamp_wrap["streetlamp_factor"])]
	return ""


func test_weather_fx_wipers_puddle_ripples_headlight_drift_and_heat_shimmer() -> String:
	var terr_src: String = FileAccess.get_file_as_string("res://src/rendering/shaders/pbr_terrain.gdshader")
	if not terr_src.contains("ripple_ring") or terr_src.contains("hint_depth_texture"):
		return "pbr_terrain.gdshader missing S6.3.1 puddle ripple rings or contains hint_depth_texture"
	var shim_src: String = FileAccess.get_file_as_string("res://src/rendering/shaders/desert_heat_shimmer.gdshader")
	if shim_src.is_empty() or shim_src.contains("sampler2D") or shim_src.contains("hint_screen_texture"):
		return "desert_heat_shimmer.gdshader must exist with 0 samplers and no screen texture"

	var vfx: SurfaceVfxController = SurfaceVfxController.new()
	# 1. Snow + headlights activates blowing headlight drift
	var snow_w: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.SNOWFALL)
	vfx.update_weather_precipitation(snow_w, Vector3.ZERO, Vector3(0.0, 0.0, -1.0), true, RallyEnums.BiomeType.NORDIC_SNOW, 5.0)
	var drift_on_snow: bool = vfx.headlight_drift_emitter != null and vfx.headlight_drift_emitter.emitting
	var shimmer_off_snow: bool = vfx.heat_shimmer_plane != null and not vfx.heat_shimmer_plane.visible

	# 2. Sunny Desert activates compat heat shimmer
	var clear_w: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.CLEAR)
	vfx.update_weather_precipitation(clear_w, Vector3.ZERO, Vector3(0.0, 0.0, -1.0), false, RallyEnums.BiomeType.DESERT_CITY, 45.0)
	var drift_off_clear: bool = vfx.headlight_drift_emitter != null and not vfx.headlight_drift_emitter.emitting
	var shimmer_on_desert: bool = vfx.heat_shimmer_plane != null and vfx.heat_shimmer_plane.visible

	# 3. Moderate valley mist threshold
	var mist_w: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.CLEAR)
	mist_w.fog_density_mult = 1.6
	vfx.update_weather_precipitation(mist_w, Vector3.ZERO, Vector3(0.0, 0.0, -1.0), false, RallyEnums.BiomeType.ALPINE_PASS, 18.0)
	var valley_mist_on: bool = vfx.fog_mist_emitter != null and vfx.fog_mist_emitter.emitting
	vfx.free()

	# 4. Working wipers sweep during rain & snow
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	rig.update_from_telemetry(tel, InputState.new(), snow_w, null, true, 0.25)
	var wiper_angle_snow: float = absf(rig.wiper_left.rotation.z)
	rig.free()

	if not drift_on_snow or not drift_off_clear:
		return "Headlight drift emitter state invalid (snow=%s clear=%s)" % [str(drift_on_snow), str(drift_off_clear)]
	if not shimmer_on_desert or not shimmer_off_snow:
		return "Desert heat shimmer visibility invalid (desert=%s snow=%s)" % [str(shimmer_on_desert), str(shimmer_off_snow)]
	if not valley_mist_on:
		return "Valley mist should emit when fog_density_mult >= 1.35"
	if wiper_angle_snow <= 0.05:
		return "Cockpit wipers failed to sweep during snowfall (angle=%.3f)" % wiper_angle_snow
	return ""
