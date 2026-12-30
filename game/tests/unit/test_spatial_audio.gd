extends RefCounted


func test_audio_buses_and_master_limiter_configured() -> String:
	AudioBusBootstrap.ensure_buses()
	for bus_name: StringName in AudioBusBootstrap.REQUIRED_BUSES:
		if AudioServer.get_bus_index(bus_name) == -1:
			return "Missing required audio bus: %s" % String(bus_name)

	var master_idx: int = AudioServer.get_bus_index(&"Master")
	var has_lim: bool = false
	for i: int in range(AudioServer.get_bus_effect_count(master_idx)):
		if AudioServer.get_bus_effect(master_idx, i) is AudioEffectLimiter:
			has_lim = true
	if not has_lim:
		return "Master bus missing AudioEffectLimiter"
	return ""


func test_vehicle_audio_mix_scales_with_telemetry_and_weather() -> String:
	var tel_low: VehicleTelemetry = VehicleTelemetry.new()
	tel_low.rpm = 1200.0
	tel_low.boost_bar = 0.0
	tel_low.speed_mps = 5.0

	var tel_high: VehicleTelemetry = VehicleTelemetry.new()
	tel_high.rpm = 7200.0
	tel_high.boost_bar = 1.6
	tel_high.throttle_load = 1.0
	tel_high.speed_mps = 35.0
	tel_high.wheel_states[0].grounded = true
	tel_high.wheel_states[0].surface_type = RallyEnums.SurfaceType.GRAVEL
	tel_high.wheel_states[0].slip_ratio = 0.6

	var rain: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.HEAVY_RAIN)
	var mix_low: Dictionary = VehicleAudioSynthesizer.compute_audio_mix(tel_low, null)
	var mix_high: Dictionary = VehicleAudioSynthesizer.compute_audio_mix(tel_high, rain)

	if float(mix_high["engine_hz"]) <= float(mix_low["engine_hz"]) * 3.0:
		return "Engine frequency did not scale cleanly with RPM"
	if float(mix_high["turbo_gain"]) <= float(mix_low["turbo_gain"]):
		return "Turbo gain did not increase with boost"
	if float(mix_high["gravel_gain"]) < 0.5:
		return "Expected strong gravel surface audio gain"
	if float(mix_high["wind_rain_gain"]) <= float(mix_low["wind_rain_gain"]):
		return "Expected wind/rain ambience to increase in storm"
	return ""


func test_drivetrain_gear_whine_and_turbo_bov_mix() -> String:
	var tel_neutral: VehicleTelemetry = VehicleTelemetry.new()
	tel_neutral.gear = 0
	tel_neutral.speed_mps = 0.0
	tel_neutral.rpm = 1200.0

	var tel_liftoff: VehicleTelemetry = VehicleTelemetry.new()
	tel_liftoff.gear = 3
	tel_liftoff.speed_mps = 32.0
	tel_liftoff.rpm = 6200.0
	tel_liftoff.boost_bar = 1.25
	tel_liftoff.throttle_load = 0.05

	var mix_n: Dictionary = VehicleAudioSynthesizer.compute_audio_mix(tel_neutral)
	var mix_l: Dictionary = VehicleAudioSynthesizer.compute_audio_mix(tel_liftoff)
	if float(mix_n["gear_whine_gain"]) > 0.0:
		return "Neutral gear should have zero gearbox whine"
	if float(mix_l["gear_whine_gain"]) <= 0.05 or float(mix_l["bov_gain"]) <= 0.2:
		return "Expected straight-cut gear whine and turbo BOV flutter on high-RPM lift-off (whine=%.2f, bov=%.2f)" % [
			float(mix_l["gear_whine_gain"]), float(mix_l["bov_gain"])
		]
	return ""


func test_environmental_and_weather_audio_channels() -> String:
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 12.0

	var clear_w: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.CLEAR)
	var snow_w: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.SNOWFALL)
	var dust_w: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.DUST_STORM)
	var rain_w: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.HEAVY_RAIN)

	var m_clear: Dictionary = VehicleAudioSynthesizer.compute_audio_mix(tel, clear_w)
	var m_snow: Dictionary = VehicleAudioSynthesizer.compute_audio_mix(tel, snow_w)
	var m_dust: Dictionary = VehicleAudioSynthesizer.compute_audio_mix(tel, dust_w)
	var m_rain: Dictionary = VehicleAudioSynthesizer.compute_audio_mix(tel, rain_w)

	if float(m_snow["snow_hush_gain"]) <= float(m_clear["snow_hush_gain"]):
		return "Snowfall did not raise snow_hush_gain"
	if float(m_dust["dust_hiss_gain"]) <= float(m_clear["dust_hiss_gain"]) or float(m_dust["wind_gust_gain"]) <= float(m_clear["wind_gust_gain"]):
		return "Dust storm did not raise dust_hiss_gain and wind_gust_gain"
	if float(m_rain["rain_patter_gain"]) <= float(m_clear["rain_patter_gain"]):
		return "Heavy rain did not raise rain_patter_gain"
	return ""


func test_audio_transients_and_interior_cabin_mix() -> String:
	var synth: VehicleAudioSynthesizer = VehicleAudioSynthesizer.new()
	synth.trigger_engine_startup()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.gear = 1
	tel.rpm = 3500.0
	tel.speed_mps = 18.0
	var m_start: Dictionary = synth.update_from_telemetry(tel, null, 0.0, 0.016)
	if float(m_start.get("startup_env", 0.0)) <= 0.5:
		synth.free()
		return "Engine startup transient did not trigger"

	# Gear shift clunk + handbrake ratchet + impact thud
	tel.gear = 2
	tel.impact_impulse = 12000.0
	var m_evt: Dictionary = synth.update_from_telemetry(tel, null, 0.9, 0.016)
	if float(m_evt.get("shift_clunk_gain", 0.0)) <= 0.5:
		synth.free()
		return "Gear shift clunk did not fire on gear change"
	if float(m_evt.get("handbrake_gain", 0.0)) <= 0.5:
		synth.free()
		return "Handbrake ratchet did not fire on pull-up"
	if float(m_evt.get("impact_env", 0.0)) <= 0.2:
		synth.free()
		return "Collision impact thud did not trigger"

	# Interior cockpit mix vs exterior mix
	synth.set_interior_mix(true)
	var m_int: Dictionary = synth.update_from_telemetry(tel, null, 0.0, 0.016)
	var eng_int_db: float = synth.engine_player.volume_db
	synth.set_interior_mix(false)
	var _m_ext: Dictionary = synth.update_from_telemetry(tel, null, 0.0, 0.016)
	var eng_ext_db: float = synth.engine_player.volume_db
	synth.free()

	if float(m_int.get("interior_mix", 0.0)) < 0.9 or eng_int_db >= eng_ext_db:
		return "Interior cockpit mix should attenuate engine volume (int=%.2f dB, ext=%.2f dB)" % [eng_int_db, eng_ext_db]
	return ""


func test_engine_profiles_nitrous_splash_crunch_reverb_scrape_and_crowd() -> String:
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.rpm = 4800.0
	tel.speed_mps = 30.0
	tel.nitrous_active = true
	tel.impact_impulse = 4200.0
	tel.wheel_states[0].grounded = true
	tel.wheel_states[0].surface_type = RallyEnums.SurfaceType.SHALLOW_WATER
	tel.wheel_states[1].grounded = true
	tel.wheel_states[1].surface_type = RallyEnums.SurfaceType.SNOW

	var m_flat: Dictionary = VehicleAudioSynthesizer.compute_audio_mix(tel, null, VehicleAudioSynthesizer.EngineProfile.FLAT_4)
	var m_v6: Dictionary = VehicleAudioSynthesizer.compute_audio_mix(tel, null, VehicleAudioSynthesizer.EngineProfile.V6)
	var m_v8: Dictionary = VehicleAudioSynthesizer.compute_audio_mix(tel, null, VehicleAudioSynthesizer.EngineProfile.V8)
	if float(m_v8["engine_hz"]) <= float(m_v6["engine_hz"]) or float(m_v6["engine_hz"]) <= float(m_flat["engine_hz"]):
		return "Engine firing frequencies failed to separate (F4=%.1f V6=%.1f V8=%.1f)" % [float(m_flat["engine_hz"]), float(m_v6["engine_hz"]), float(m_v8["engine_hz"])]
	if float(m_flat["nitrous_hiss_gain"]) <= 0.4 or float(m_flat["water_splash_gain"]) <= 0.4 or float(m_flat["snow_crunch_gain"]) <= 0.3 or float(m_flat["barrier_scrape_gain"]) <= 0.2:
		return "Missing nitrous/splash/snow/scrape audio channels: %s" % str(m_flat)

	var synth: VehicleAudioSynthesizer = VehicleAudioSynthesizer.new()
	synth.set_acoustic_environment(true, false)
	var wet_tunnel: float = synth.get_reverb_wet()
	synth.set_acoustic_environment(false, true)
	var wet_bridge: float = synth.get_reverb_wet()
	synth.set_acoustic_environment(false, false)
	var wet_open: float = synth.get_reverb_wet()
	synth.free()
	if wet_tunnel <= wet_bridge or wet_bridge <= wet_open or wet_open != 0.0:
		return "Acoustic reverb wet scaling invalid (tunnel=%.2f bridge=%.2f open=%.2f)" % [wet_tunnel, wet_bridge, wet_open]

	var amb: UrbanAmbienceController = UrbanAmbienceController.new()
	amb.set_crowd_proximity(0.85)
	var c_prox: float = amb.get_crowd_proximity()
	amb.free()
	if not is_equal_approx(c_prox, 0.85):
		return "UrbanAmbienceController crowd proximity failed"
	return ""
