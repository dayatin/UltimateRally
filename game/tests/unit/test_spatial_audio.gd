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
