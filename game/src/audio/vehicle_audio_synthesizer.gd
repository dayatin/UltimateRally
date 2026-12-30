class_name VehicleAudioSynthesizer
extends Node3D

enum EngineProfile {
	I4_TURBO,
	FLAT_4,
	V6,
	V8,
}

var engine_profile: EngineProfile = EngineProfile.I4_TURBO
var _reverb_effect: AudioEffectReverb = null
var _reverb_wet: float = 0.0
var _in_tunnel: bool = false
var _on_bridge: bool = false

var engine_player: AudioStreamPlayer3D
var surface_player: AudioStreamPlayer3D
var ambience_player: AudioStreamPlayer3D

var last_mix: Dictionary = {}
var _phase_engine: float = 0.0
var _phase_turbo: float = 0.0
var _phase_gear: float = 0.0
var _phase_bov: float = 0.0
var _phase_wind_lfo: float = 0.0
var _surf_lp_state: float = 0.0
var _amb_lp_state: float = 0.0
var _eng_lp_state: float = 0.0
var _interior_mix: float = 0.0
var _startup_env: float = 0.0
var _shift_env: float = 0.0
var _handbrake_env: float = 0.0
var _impact_env: float = 0.0
var _impact_cooldown_s: float = 0.0
var _prev_gear: int = 1
var _prev_handbrake: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	AudioBusBootstrap.ensure_buses()
	_rng.seed = 44100
	engine_player = _make_generator_player("EngineAudio3D", &"Engine", 22050.0)
	surface_player = _make_generator_player("SurfaceAudio3D", &"Surface", 22050.0)
	ambience_player = _make_generator_player("AmbienceAudio3D", &"Ambience", 22050.0)


func _ready() -> void:
	start_playback()


func _exit_tree() -> void:
	for p: AudioStreamPlayer3D in [engine_player, surface_player, ambience_player]:
		if p != null:
			p.stream_paused = true
			p.stop()
			p.stream = null
	engine_player = null
	surface_player = null
	ambience_player = null


func start_playback() -> void:
	if engine_player != null and not engine_player.playing:
		engine_player.play()
	if surface_player != null and not surface_player.playing:
		surface_player.play()
	if ambience_player != null and not ambience_player.playing:
		ambience_player.play()


func trigger_engine_startup() -> void:
	_startup_env = 1.0


func set_interior_mix(is_interior: bool) -> void:
	_interior_mix = 1.0 if is_interior else 0.0


func get_interior_mix() -> float:
	return _interior_mix


## S8.2.1 — Select distinct combustion voice (Flat-4 boxer rumble, I4 turbo, V6 howl, V8 burble).
func configure_engine_profile(profile: EngineProfile) -> void:
	engine_profile = profile


static func profile_from_body_style(body_style: StringName, peak_torque_nm: float = 500.0) -> EngineProfile:
	match body_style:
		&"raid_pickup":
			return EngineProfile.V8
		&"hyper_rally":
			return EngineProfile.V8 if peak_torque_nm >= 780.0 else EngineProfile.V6
		&"wedge_coupe", &"fastback_coupe":
			return EngineProfile.V6
		&"sedan_evo", &"group_b_box":
			return EngineProfile.FLAT_4
		_:
			return EngineProfile.I4_TURBO


## S8.2.1 — Tunnel / bridge acoustic reverb scaling (wet 0.34 in tunnels, 0.16 on bridges).
func set_acoustic_environment(in_tunnel: bool, on_bridge: bool = false) -> void:
	_in_tunnel = in_tunnel
	_on_bridge = on_bridge
	var target_wet: float = 0.34 if in_tunnel else (0.16 if on_bridge else 0.0)
	_reverb_wet = target_wet
	var eng_idx: int = AudioServer.get_bus_index(&"Engine")
	if eng_idx >= 0:
		if _reverb_effect == null:
			for ei: int in range(AudioServer.get_bus_effect_count(eng_idx)):
				if AudioServer.get_bus_effect(eng_idx, ei) is AudioEffectReverb:
					_reverb_effect = AudioServer.get_bus_effect(eng_idx, ei) as AudioEffectReverb
					break
			if _reverb_effect == null:
				_reverb_effect = AudioEffectReverb.new()
				_reverb_effect.damping = 0.45
				AudioServer.add_bus_effect(eng_idx, _reverb_effect)
		if _reverb_effect != null:
			_reverb_effect.room_size = 0.74 if in_tunnel else 0.46
			_reverb_effect.wet = target_wet


func get_reverb_wet() -> float:
	return _reverb_wet


static func compute_audio_mix(
	telemetry: VehicleTelemetry,
	weather: WeatherState = null,
	profile: EngineProfile = EngineProfile.I4_TURBO
) -> Dictionary:
	var rpm: float = clampf(telemetry.rpm, 800.0, 9000.0)
	# Profile-specific firing order multiplier
	var ign_per_rev: float = 2.0
	match profile:
		EngineProfile.FLAT_4:
			ign_per_rev = 1.92
		EngineProfile.V6:
			ign_per_rev = 3.0
		EngineProfile.V8:
			ign_per_rev = 4.0
		_:
			ign_per_rev = 2.0
	var engine_hz: float = (rpm / 60.0) * ign_per_rev
	var engine_gain: float = clampf(0.28 + telemetry.throttle_load * 0.55 + (rpm / 8500.0) * 0.25, 0.1, 1.0)

	var turbo_norm: float = clampf(telemetry.boost_bar / 1.8, 0.0, 1.0)
	var turbo_hz: float = lerpf(900.0, 3400.0, turbo_norm)
	var turbo_gain: float = clampf(turbo_norm * 0.45, 0.0, 0.6)

	# Straight-cut sequential rally gearbox whine (scales with speed and lower gear ratio)
	var abs_gear: int = maxi(absi(telemetry.gear), 1)
	var gear_speed_norm: float = clampf(telemetry.speed_mps / 45.0, 0.0, 1.0)
	var gear_whine_hz: float = lerpf(320.0, 1650.0, gear_speed_norm) * (1.25 if telemetry.gear < 0 else (1.12 - float(mini(abs_gear, 6)) * 0.06))
	var gear_whine_gain: float = clampf(gear_speed_norm * (0.14 + telemetry.throttle_load * 0.16), 0.0, 0.35) if telemetry.gear != 0 else 0.0

	# Lift-off wastegate / blow-off valve flutter when dropping throttle on boost
	var bov_gain: float = clampf(turbo_norm * 0.55, 0.0, 0.55) if (telemetry.throttle_load < 0.15 and telemetry.boost_bar > 0.30 and rpm > 3200.0) else 0.0
	# Active Nitrous jet hiss (S8.2.1)
	var nitrous_hiss_gain: float = 0.72 if telemetry.nitrous_active else 0.0

	var max_tarmac_slip: float = 0.0
	var max_loose_intensity: float = 0.0
	var max_water_splash: float = 0.0
	var max_snow_crunch: float = 0.0
	var speed_norm: float = clampf(telemetry.speed_mps / 40.0, 0.0, 1.0)
	for wt: WheelTelemetry in telemetry.wheel_states:
		if not wt.grounded:
			continue
		var slip: float = maxf(absf(wt.slip_ratio), absf(sin(wt.slip_angle_rad)))
		if wt.surface_type == RallyEnums.SurfaceType.SHALLOW_WATER:
			max_water_splash = maxf(max_water_splash, clampf(speed_norm * 1.15, 0.0, 1.0))
		elif wt.surface_type == RallyEnums.SurfaceType.WET_TARMAC:
			max_water_splash = maxf(max_water_splash, clampf(speed_norm * 0.45, 0.0, 0.65))
			max_tarmac_slip = maxf(max_tarmac_slip, slip * speed_norm * 0.85)
		elif wt.surface_type == RallyEnums.SurfaceType.SNOW or wt.surface_type == RallyEnums.SurfaceType.SLUSH:
			max_snow_crunch = maxf(max_snow_crunch, clampf(speed_norm * 0.65 + slip * 0.45, 0.0, 1.0))
			max_loose_intensity = maxf(max_loose_intensity, clampf(speed_norm * 0.55 + slip * 0.65, 0.0, 1.0))
		elif wt.surface_type == RallyEnums.SurfaceType.TARMAC or wt.surface_type == RallyEnums.SurfaceType.ICE:
			max_tarmac_slip = maxf(max_tarmac_slip, slip * speed_norm)
		else:
			max_loose_intensity = maxf(max_loose_intensity, clampf(speed_norm * 0.55 + slip * 0.65, 0.0, 1.0))

	var barrier_scrape_gain: float = clampf(telemetry.impact_impulse / 6500.0, 0.0, 0.85) if (telemetry.impact_impulse > 500.0 and telemetry.speed_mps > 4.0) else 0.0

	var rain: float = weather.rain_intensity if weather != null else 0.0
	var snow: float = weather.snow_intensity if weather != null else 0.0
	var dust: float = weather.dust_intensity if weather != null else 0.0
	var wind_speed_mps: float = weather.wind_vector.length() if weather != null else 0.0
	var wind_norm: float = clampf(wind_speed_mps / 18.0, 0.0, 1.0)

	var rain_patter_gain: float = clampf(rain * 0.85, 0.0, 1.0)
	var snow_hush_gain: float = clampf(snow * 0.38, 0.0, 0.6)
	var dust_hiss_gain: float = clampf(dust * 0.72, 0.0, 0.9)
	var wind_gust_gain: float = clampf(speed_norm * 0.40 + wind_norm * 0.60, 0.02, 1.0)
	var wind_rain_gain: float = clampf(maxf(wind_gust_gain, maxf(rain_patter_gain, maxf(dust_hiss_gain, snow_hush_gain))), 0.02, 1.0)
	var impact_gain: float = clampf((telemetry.impact_impulse - 1200.0) / 14000.0, 0.0, 1.0)

	return {
		"engine_hz": engine_hz,
		"engine_gain": engine_gain,
		"turbo_hz": turbo_hz,
		"turbo_gain": turbo_gain,
		"gear_whine_hz": gear_whine_hz,
		"gear_whine_gain": gear_whine_gain,
		"bov_gain": bov_gain,
		"nitrous_hiss_gain": nitrous_hiss_gain,
		"water_splash_gain": clampf(max_water_splash, 0.0, 1.0),
		"snow_crunch_gain": clampf(max_snow_crunch, 0.0, 1.0),
		"barrier_scrape_gain": barrier_scrape_gain,
		"skid_gain": clampf(max_tarmac_slip, 0.0, 1.0),
		"gravel_gain": clampf(max_loose_intensity, 0.0, 1.0),
		"wind_gust_gain": wind_gust_gain,
		"rain_patter_gain": rain_patter_gain,
		"snow_hush_gain": snow_hush_gain,
		"dust_hiss_gain": dust_hiss_gain,
		"wind_rain_gain": wind_rain_gain,
		"impact_gain": impact_gain,
	}


func update_from_telemetry(
	telemetry: VehicleTelemetry,
	weather: WeatherState = null,
	handbrake_input: float = 0.0,
	delta: float = 0.016
) -> Dictionary:
	var dt: float = maxf(delta, 0.0)
	last_mix = compute_audio_mix(telemetry, weather, engine_profile)

	# Detect gear shift mechanical clunk + brief clutch cut
	if telemetry.gear != _prev_gear and _prev_gear != 0:
		_shift_env = 1.0
	_prev_gear = telemetry.gear

	# Detect handbrake pull-up ratchet click
	if handbrake_input > 0.55 and _prev_handbrake <= 0.55:
		_handbrake_env = 1.0
	_prev_handbrake = handbrake_input

	# Trigger collision/suspension impact thud with cooldown to avoid clipping/spam
	_impact_cooldown_s = maxf(_impact_cooldown_s - dt, 0.0)
	var imp_gain: float = float(last_mix["impact_gain"])
	if imp_gain > 0.08 and _impact_cooldown_s <= 0.0:
		_impact_env = maxf(_impact_env, imp_gain)
		_impact_cooldown_s = 0.14

	# Smoothly decay one-shot envelopes
	_startup_env = maxf(_startup_env - dt * 1.15, 0.0)
	_shift_env = maxf(_shift_env - dt * 8.5, 0.0)
	_handbrake_env = maxf(_handbrake_env - dt * 7.0, 0.0)
	_impact_env = maxf(_impact_env - dt * 4.5, 0.0)

	last_mix["startup_env"] = _startup_env
	last_mix["shift_clunk_gain"] = _shift_env
	last_mix["handbrake_gain"] = _handbrake_env
	last_mix["impact_env"] = _impact_env
	last_mix["interior_mix"] = _interior_mix
	last_mix["reverb_wet"] = _reverb_wet

	var ext_atten: float = lerpf(1.0, 0.62, _interior_mix)
	var eng_atten: float = lerpf(1.0, 0.80, _interior_mix)
	engine_player.volume_db = linear_to_db(maxf(float(last_mix["engine_gain"]) * eng_atten, 0.001))
	var surf_gain: float = maxf(float(last_mix["skid_gain"]), maxf(float(last_mix["gravel_gain"]), maxf(float(last_mix["water_splash_gain"]), float(last_mix["barrier_scrape_gain"]))))
	surface_player.volume_db = linear_to_db(maxf(surf_gain * ext_atten, 0.001))
	ambience_player.volume_db = linear_to_db(maxf(float(last_mix["wind_rain_gain"]) * ext_atten, 0.001))

	_fill_engine_buffer(
		float(last_mix["engine_hz"]),
		float(last_mix["turbo_hz"]),
		float(last_mix["turbo_gain"]),
		float(last_mix["gear_whine_hz"]),
		float(last_mix["gear_whine_gain"]),
		float(last_mix["bov_gain"]),
		clampf(telemetry.throttle_load, 0.0, 1.0),
		float(last_mix["nitrous_hiss_gain"])
	)
	_fill_surface_buffer(float(last_mix["skid_gain"]), float(last_mix["gravel_gain"]), float(last_mix["water_splash_gain"]), float(last_mix["snow_crunch_gain"]), float(last_mix["barrier_scrape_gain"]))
	_fill_ambience_buffer(
		float(last_mix["wind_gust_gain"]),
		float(last_mix["rain_patter_gain"]),
		float(last_mix["snow_hush_gain"]),
		float(last_mix["dust_hiss_gain"])
	)
	return last_mix


func _fill_engine_buffer(
	engine_hz: float,
	turbo_hz: float,
	turbo_gain: float,
	gear_hz: float = 0.0,
	gear_gain: float = 0.0,
	bov_gain: float = 0.0,
	throttle_load: float = 0.5,
	nitrous_gain: float = 0.0
) -> void:
	if not engine_player.playing:
		return
	var pb: AudioStreamGeneratorPlayback = engine_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var sr: float = 22050.0
	var frames: int = mini(pb.get_frames_available(), 512)
	var drive: float = 1.0 + throttle_load * 0.95
	for _i: int in range(frames):
		_phase_engine = fposmod(_phase_engine + engine_hz / sr, 1.0)
		_phase_turbo = fposmod(_phase_turbo + turbo_hz / sr, 1.0)
		_phase_gear = fposmod(_phase_gear + gear_hz / sr, 1.0)
		_phase_bov = fposmod(_phase_bov + 14.0 / sr, 1.0)
		# Rich rally inline-4/boxer combustion harmonics + sub-octave exhaust rumble
		var raw_eng: float = (
			0.22 * sin(_phase_engine * TAU * 0.5)
			+ 0.48 * sin(_phase_engine * TAU)
			+ 0.28 * sin(_phase_engine * TAU * 2.0)
			+ 0.14 * sin(_phase_engine * TAU * 3.0)
			+ 0.08 * sin(_phase_engine * TAU * 4.0)
		)
		# Soft-clipped exhaust saturation driven by throttle load + brief clutch cut during gear shifts
		var clutch_cut: float = 1.0 - _shift_env * 0.42
		var eng_sat: float = tanh(raw_eng * drive) * clutch_cut
		# Startup crank modulation, gear-shift clunk, handbrake ratchet, and impact thud
		var startup_sig: float = _startup_env * 0.28 * sin(_phase_engine * TAU * 0.25) * (0.5 + 0.5 * sin(_phase_bov * TAU * 0.6))
		var shift_sig: float = _shift_env * 0.34 * _rng.randf_range(-0.6, 0.6)
		var hb_sig: float = _handbrake_env * 0.26 * _rng.randf_range(-0.7, 0.7)
		var imp_sig: float = _impact_env * 0.52 * (sin(_phase_engine * TAU * 0.35) * 0.6 + _rng.randf_range(-0.5, 0.5) * 0.4)
		# Lift-off turbo blow-off valve flutter (stu-tu-tu) + sparse exhaust crackle pops
		var bov_env: float = maxf(0.0, sin(_phase_bov * TAU))
		var bov_sig: float = bov_gain * bov_env * 0.32 * sin(_phase_turbo * TAU * 0.85)
		var pop: float = 0.0
		if bov_gain > 0.05 and _rng.randf() < 0.0028:
			pop = _rng.randf_range(-0.65, 0.65) * bov_gain
		# Distinct boxer unequal-length sub-harmonic rumble & pressurized N2O jet roar
		var profile_flavor: float = 0.16 * sin(_phase_engine * TAU * 1.5) if engine_profile == EngineProfile.FLAT_4 else (0.14 * sin(_phase_engine * TAU * 0.25) if engine_profile == EngineProfile.V8 else 0.0)
		var n2o_sig: float = nitrous_gain * _rng.randf_range(-0.42, 0.42) if nitrous_gain > 0.05 else 0.0
		var sig: float = (
			(eng_sat + profile_flavor) * 0.72
			+ turbo_gain * 0.24 * sin(_phase_turbo * TAU)
			+ gear_gain * 0.18 * sin(_phase_gear * TAU)
			+ bov_sig
			+ pop
			+ n2o_sig
			+ startup_sig
			+ shift_sig
			+ hb_sig
			+ imp_sig
		)
		# Cabin low-pass muffling when in interior cockpit view
		if _interior_mix > 0.01:
			_eng_lp_state = lerpf(_eng_lp_state, sig, 0.32)
			sig = lerpf(sig, _eng_lp_state, _interior_mix * 0.72)
		var s: float = clampf(sig * 0.46, -0.95, 0.95)
		pb.push_frame(Vector2(s, s))


func _fill_surface_buffer(skid_gain: float, gravel_gain: float, splash_gain: float = 0.0, snow_crunch_gain: float = 0.0, scrape_gain: float = 0.0) -> void:
	if not surface_player.playing:
		return
	var pb: AudioStreamGeneratorPlayback = surface_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var frames: int = mini(pb.get_frames_available(), 512)
	for _i: int in range(frames):
		var raw: float = _rng.randf_range(-1.0, 1.0)
		# Low-passed rolling earth bed + occasional wheel-well stone ping impulses
		_surf_lp_state = lerpf(_surf_lp_state, raw, 0.14)
		var pebble: float = _rng.randf_range(-0.9, 0.9) if (gravel_gain > 0.12 and _rng.randf() < 0.0065) else 0.0
		var loose_sig: float = (_surf_lp_state * 0.55 + pebble * 0.45) * gravel_gain
		# High-frequency tarmac/ice slip scrub + water splash roar + snow crunch + metallic barrier scrape
		var scrub_sig: float = (raw - _surf_lp_state) * 0.42 * skid_gain
		var splash_sig: float = (raw * 0.65 + _surf_lp_state * 0.35) * 0.38 * splash_gain
		var crunch_sig: float = _surf_lp_state * 0.32 * snow_crunch_gain
		var scrape_sig: float = (raw - _surf_lp_state) * 0.52 * scrape_gain
		var s: float = clampf((loose_sig + scrub_sig + splash_sig + crunch_sig + scrape_sig) * 0.45, -0.95, 0.95)
		pb.push_frame(Vector2(s, s))


func _fill_ambience_buffer(wind_gain: float, rain_gain: float, snow_gain: float, dust_gain: float) -> void:
	if not ambience_player.playing:
		return
	var pb: AudioStreamGeneratorPlayback = ambience_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var sr: float = 22050.0
	var frames: int = mini(pb.get_frames_available(), 512)
	for _i: int in range(frames):
		_phase_wind_lfo = fposmod(_phase_wind_lfo + 0.35 / sr, 1.0)
		var raw: float = _rng.randf_range(-1.0, 1.0)
		# Smooth low-passed wind & snow rush with gentle gust LFO
		_amb_lp_state = lerpf(_amb_lp_state, raw, 0.06)
		var gust: float = 0.72 + 0.28 * sin(_phase_wind_lfo * TAU)
		var wind_sig: float = _amb_lp_state * wind_gain * gust * 0.55
		var snow_sig: float = _amb_lp_state * snow_gain * 0.35
		# Crisp high-frequency rain droplet patter & fine dust hiss
		var drop: float = _rng.randf_range(-0.85, 0.85) if (rain_gain > 0.10 and _rng.randf() < 0.012 * rain_gain) else 0.0
		var rain_sig: float = ((raw - _amb_lp_state) * 0.30 + drop * 0.50) * rain_gain
		var dust_sig: float = (raw - _amb_lp_state) * 0.22 * dust_gain
		var s: float = clampf((wind_sig + snow_sig + rain_sig + dust_sig) * 0.35, -0.95, 0.95)
		pb.push_frame(Vector2(s, s))


func _fill_noise_buffer(player: AudioStreamPlayer3D, gain: float) -> void:
	if not player.playing:
		return
	var pb: AudioStreamGeneratorPlayback = player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var frames: int = mini(pb.get_frames_available(), 512)
	for _i: int in range(frames):
		var n: float = _rng.randf_range(-1.0, 1.0) * gain * 0.35
		pb.push_frame(Vector2(n, n))


func _make_generator_player(node_name: String, bus_name: StringName, mix_rate: float) -> AudioStreamPlayer3D:
	var p: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	p.name = node_name
	p.bus = bus_name
	p.max_distance = 85.0
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = mix_rate
	gen.buffer_length = 0.08
	p.stream = gen
	add_child(p)
	return p
