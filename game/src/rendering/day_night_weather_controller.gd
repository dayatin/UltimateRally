class_name DayNightWeatherController
extends Node

signal weather_changed(state: WeatherState)
signal headlights_state_changed(recommended: bool)

@export_range(0.0, 24.0, 0.05) var time_of_day_hours: float = 10.5
@export var biome_fog_override: Color = Color(0.0, 0.0, 0.0, 0.0)
@export_range(0.0, 1.0, 0.05) var biome_fog_blend: float = 0.0
@export_range(-0.25, 0.25, 0.01) var biome_exposure_bias: float = 0.0
@export var exposure_adapt_rate_up: float = 2.6
@export var exposure_adapt_rate_down: float = 1.9
@export var time_scale_hours_per_sec: float = 0.008 # ~1 full 24h cycle per 50 min real time
@export var weather_transition_rate: float = 0.25
@export var wetness_accumulate_rate: float = 0.08
@export var wetness_evaporate_rate: float = 0.025
@export var dynamic_weather_enabled: bool = false
@export var weather_change_interval_s: float = 95.0

const NIGHT_AMBIENT_FLOOR_MIN: float = 0.22
const NIGHT_AMBIENT_FLOOR_MAX: float = 0.32
const HDRI_DAY_PATH: String = "res://assets/hdri/day_clear.hdr"
const HDRI_DUSK_PATH: String = "res://assets/hdri/dusk_mountain.hdr"
const HDRI_RAIN_PATH: String = "res://assets/hdri/overcast_rain.hdr"

var current_weather: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.CLEAR)
var target_weather: WeatherState = WeatherState.create_preset(WeatherState.WeatherType.CLEAR)
var headlights_recommended: bool = false
var sun_elevation_deg: float = 45.0
var current_zone_exposure_offset: float = 0.0
var target_zone_exposure_offset: float = 0.0
var _active_exposure_zone: StringName = &"open"
var _adapted_exposure: float = 0.96
var _has_adapted_exposure: bool = false

var _hdri_cache: Dictionary = {}
var _active_hdri_path: String = ""
var _target_hdri_path: String = ""
var _hdri_blend: float = 0.0
var _weather_timer_s: float = 0.0
var _weather_cycle_idx: int = 0
const WEATHER_CYCLE_ORDER: Array[WeatherState.WeatherType] = [
	WeatherState.WeatherType.CLEAR,
	WeatherState.WeatherType.OVERCAST,
	WeatherState.WeatherType.LIGHT_RAIN,
	WeatherState.WeatherType.HEAVY_RAIN,
	WeatherState.WeatherType.DENSE_FOG,
	WeatherState.WeatherType.OVERCAST,
]


func set_target_weather(w_type: WeatherState.WeatherType) -> void:
	target_weather = WeatherState.create_preset(w_type)
	current_weather.weather_type = w_type
	weather_changed.emit(current_weather)


func step_simulation(delta: float) -> void:
	var dt: float = maxf(delta, 0.0)

	# 1. Advance time of day
	time_of_day_hours = fposmod(time_of_day_hours + time_scale_hours_per_sec * dt, 24.0)
	# Solar elevation: sunrise ~6:00, zenith 12:00 (~72 deg), sunset ~18:00, nadir 0:00 (-72 deg)
	var day_phase: float = ((time_of_day_hours - 6.0) / 24.0) * TAU
	sun_elevation_deg = sin(day_phase) * 72.0

	# 2. Optional dynamic weather progression & smooth parameter blending
	if dynamic_weather_enabled and weather_change_interval_s > 1.0:
		_weather_timer_s += dt
		if _weather_timer_s >= weather_change_interval_s:
			_weather_timer_s = 0.0
			_weather_cycle_idx = (_weather_cycle_idx + 1) % WEATHER_CYCLE_ORDER.size()
			set_target_weather(WEATHER_CYCLE_ORDER[_weather_cycle_idx])

	var blend: float = clampf(weather_transition_rate * dt, 0.0, 1.0)
	current_weather.rain_intensity = lerpf(current_weather.rain_intensity, target_weather.rain_intensity, blend)
	current_weather.snow_intensity = lerpf(current_weather.snow_intensity, target_weather.snow_intensity, blend)
	current_weather.dust_intensity = lerpf(current_weather.dust_intensity, target_weather.dust_intensity, blend)
	current_weather.cloud_cover = lerpf(current_weather.cloud_cover, target_weather.cloud_cover, blend)
	current_weather.fog_density_mult = lerpf(current_weather.fog_density_mult, target_weather.fog_density_mult, blend)
	current_weather.wind_vector = current_weather.wind_vector.lerp(target_weather.wind_vector, blend)

	# 3. Surface wetness accumulation / evaporation
	var precip: float = maxf(current_weather.rain_intensity, current_weather.snow_intensity * 0.35)
	if precip > 0.05:
		current_weather.surface_wetness = clampf(
			current_weather.surface_wetness + precip * wetness_accumulate_rate * dt,
			0.0,
			1.0
		)
	else:
		var sun_dry_bonus: float = 1.0 + maxf(sun_elevation_deg / 60.0, 0.0)
		current_weather.surface_wetness = clampf(
			current_weather.surface_wetness - wetness_evaporate_rate * sun_dry_bonus * dt,
			0.0,
			1.0
		)

	# 3b. Smooth HDRI panorama crossfade advancement
	if _target_hdri_path != "" and _target_hdri_path != _active_hdri_path:
		_hdri_blend = clampf(_hdri_blend + 0.35 * dt, 0.0, 1.0)
		if _hdri_blend >= 1.0:
			_active_hdri_path = _target_hdri_path
			_hdri_blend = 0.0

	# 3c. Asymmetric smooth zone-aware exposure adaptation (pupil dilation vs bright portal)
	var adapt_rate: float = exposure_adapt_rate_up if target_zone_exposure_offset > current_zone_exposure_offset else exposure_adapt_rate_down
	var adapt_alpha: float = clampf(1.0 - exp(-adapt_rate * dt), 0.0, 1.0)
	current_zone_exposure_offset = lerpf(current_zone_exposure_offset, target_zone_exposure_offset, adapt_alpha)

	# 4. Headlights recommendation
	var should_use_lights: bool = (
		sun_elevation_deg < 8.0
		or current_weather.rain_intensity > 0.55
		or current_weather.fog_density_mult > 3.0
	)
	if should_use_lights != headlights_recommended:
		headlights_recommended = should_use_lights
		headlights_state_changed.emit(headlights_recommended)


func compute_sun_color() -> Color:
	var base_col: Color
	if sun_elevation_deg <= -4.0:
		base_col = Color(0.48, 0.60, 0.86) # Cool silver-blue moonlight
	else:
		var elev_t: float = clampf((sun_elevation_deg + 4.0) / 28.0, 0.0, 1.0)
		var warm_horizon: Color = Color(1.0, 0.52, 0.24)
		var crisp_day: Color = Color(1.0, 0.96, 0.89)
		base_col = warm_horizon.lerp(crisp_day, elev_t)
	# Overcast cloud cover cools and desaturates direct sunlight toward sky tint
	var overcast_cool: Color = Color(0.76, 0.82, 0.92)
	return base_col.lerp(overcast_cool, clampf(current_weather.cloud_cover * 0.65, 0.0, 0.65))


func compute_sun_energy() -> float:
	var cloud_atten: float = lerpf(1.0, 0.34, current_weather.cloud_cover)
	if sun_elevation_deg <= -2.0:
		# Soft moonlight at night keeps terrain & horizon silhouettes readable
		return 0.28 * cloud_atten
	var elev_t: float = clampf((sun_elevation_deg + 2.0) / 45.0, 0.0, 1.0)
	return lerpf(0.30, 1.92, elev_t) * cloud_atten


func compute_moon_direction() -> Vector3:
	# Position moon high in front-left/side arc during night hours so it reads cleanly in chase view
	var night_phase: float = ((time_of_day_hours + 12.0 - 6.0) / 24.0) * TAU
	var elev_rad: float = deg_to_rad(clampf(22.0 + sin(night_phase) * 24.0, 14.0, 48.0))
	var az_rad: float = deg_to_rad(-22.0 + cos(night_phase) * 18.0)
	return Vector3(sin(az_rad) * cos(elev_rad), sin(elev_rad), -cos(az_rad) * cos(elev_rad)).normalized()


func compute_moon_rim_energy() -> float:
	var day_factor: float = clampf((sun_elevation_deg + 8.0) / 34.0, 0.0, 1.0)
	var night_factor: float = 1.0 - smoothstep(0.0, 0.55, day_factor)
	var cloud_atten: float = lerpf(1.0, 0.42, current_weather.cloud_cover)
	return 0.42 * night_factor * cloud_atten


func get_active_exposure_zone() -> StringName:
	return _active_exposure_zone


func get_adapted_exposure() -> float:
	return _adapted_exposure


func reset_exposure_adaptation(immediate_val: float = -1.0) -> void:
	current_zone_exposure_offset = 0.0
	target_zone_exposure_offset = 0.0
	_active_exposure_zone = &"open"
	if immediate_val >= 0.0:
		_adapted_exposure = clampf(immediate_val, 0.80, 1.58)
		_has_adapted_exposure = true
	else:
		_has_adapted_exposure = false


func update_exposure_zone(in_tunnel: bool, near_streetlamp_factor: float = 0.0) -> void:
	var day_factor: float = clampf((sun_elevation_deg + 8.0) / 34.0, 0.0, 1.0)
	var night_weight: float = 1.0 - smoothstep(0.0, 0.65, day_factor)
	var lamp_f: float = clampf(near_streetlamp_factor, 0.0, 1.0)

	# Smooth twilight bell curve peaking around golden/blue hour (sun_elevation ~ +3 deg)
	var twilight_bell: float = exp(-pow((sun_elevation_deg - 3.0) / 9.0, 2.0))
	var twilight_boost: float = twilight_bell * 0.12

	var zone_off: float = twilight_boost
	var next_zone: StringName = &"twilight" if twilight_bell > 0.35 else &"open"

	if in_tunnel:
		# Bright daylight entering dark tunnel dilates exposure strongly; at night lift modestly
		zone_off = lerpf(0.16, 0.34, day_factor)
		next_zone = &"tunnel"
	elif lamp_f > 0.05 and night_weight > 0.10:
		# Under streetlamps at night, pull exposure slightly down to avoid lamp-pool white-clip
		zone_off = twilight_boost - 0.14 * lamp_f * night_weight
		next_zone = &"streetlamp"

	target_zone_exposure_offset = clampf(zone_off, -0.20, 0.38)
	_active_exposure_zone = next_zone


func compute_shadow_opacity() -> float:
	var day_t: float = clampf((sun_elevation_deg + 4.0) / 22.0, 0.0, 1.0)
	var base_op: float = lerpf(0.42, 0.90, day_t)
	return lerpf(base_op, base_op * 0.48, clampf(current_weather.cloud_cover, 0.0, 1.0))


func apply_to_scene(
	sun_light: DirectionalLight3D,
	world_env: WorldEnvironment,
	terrain_materials: Array[ShaderMaterial] = [],
	moon_light: DirectionalLight3D = null
) -> void:
	var moon_dir: Vector3 = compute_moon_direction()
	var moon_col: Color = Color(0.68, 0.80, 1.0)
	if moon_light != null:
		var rim_energy: float = compute_moon_rim_energy()
		moon_light.visible = rim_energy > 0.01
		moon_light.light_color = moon_col
		moon_light.light_energy = rim_energy
		moon_light.shadow_enabled = false
		moon_light.light_specular = 0.55
		# Aim rim light from the moon direction toward origin (forward = -Z in Godot)
		var look_target: Vector3 = Vector3.ZERO
		moon_light.look_at_from_position(moon_dir * 10.0, look_target, Vector3.UP)
	if sun_light != null:
		var day_t: float = clampf((sun_elevation_deg + 6.0) / 26.0, 0.0, 1.0)
		var pitch_deg: float = -maxf(sun_elevation_deg, 12.0) if sun_elevation_deg > -2.0 else -35.0
		var yaw_deg: float = (time_of_day_hours / 24.0) * 360.0 - 90.0
		sun_light.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)
		sun_light.light_color = compute_sun_color()
		sun_light.light_energy = compute_sun_energy()
		sun_light.shadow_opacity = compute_shadow_opacity()
		sun_light.light_angular_distance = lerpf(0.55, 4.5, clampf(current_weather.cloud_cover, 0.0, 1.0))
		sun_light.light_specular = lerpf(0.32, 0.95, day_t) * lerpf(1.0, 0.55, current_weather.cloud_cover)

	if world_env != null and world_env.environment != null:
		var env: Environment = world_env.environment
		var day_factor: float = clampf((sun_elevation_deg + 8.0) / 34.0, 0.0, 1.0)
		var base_fog: float = 0.00058 * current_weather.fog_density_mult
		var day_fog_col: Color = Color(0.62, 0.74, 0.90)
		var dusk_fog_col: Color = Color(0.50, 0.38, 0.36)
		var night_fog_col: Color = Color(0.14, 0.20, 0.34)
		var sky_fog_col: Color = night_fog_col.lerp(dusk_fog_col, clampf(day_factor * 2.0, 0.0, 1.0)) if day_factor < 0.5 else dusk_fog_col.lerp(day_fog_col, (day_factor - 0.5) * 2.0)
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		env.fog_light_color = sky_fog_col.lerp(Color(0.38, 0.43, 0.50) * lerpf(0.32, 1.0, day_factor), current_weather.cloud_cover * 0.62)
		if biome_fog_blend > 0.0:
			env.fog_light_color = env.fog_light_color.lerp(biome_fog_override, biome_fog_blend)
		env.fog_density = clampf(base_fog, 0.0005, 0.015)
		env.fog_aerial_perspective = lerpf(0.40, 0.58, day_factor)
		env.fog_sun_scatter = lerpf(0.12, 0.36, day_factor) * (1.0 - current_weather.cloud_cover * 0.65)
		env.fog_sky_affect = lerpf(0.08, 0.28, clampf(current_weather.fog_density_mult - 1.0, 0.0, 1.0))
		env.fog_height = -6.0
		env.fog_height_density = lerpf(0.004, 0.020, clampf(current_weather.rain_intensity + (1.0 - day_factor) * 0.35, 0.0, 1.0))
		if env.volumetric_fog_enabled:
			env.volumetric_fog_density = clampf(base_fog * 1.4, 0.001, 0.028)

		if env.sky != null and env.sky.sky_material is ShaderMaterial:
			var sky_mat: ShaderMaterial = env.sky.sky_material as ShaderMaterial
			var desired_path: String = HDRI_DAY_PATH
			if sun_elevation_deg < 16.0 and sun_elevation_deg > -18.0:
				desired_path = HDRI_DUSK_PATH
			elif current_weather.rain_intensity > 0.35 or current_weather.cloud_cover > 0.70:
				desired_path = HDRI_RAIN_PATH
			elif sun_elevation_deg <= -18.0:
				desired_path = HDRI_DUSK_PATH

			if _active_hdri_path == "" and ResourceLoader.exists(desired_path):
				var init_tex: Texture2D = _get_hdri(desired_path)
				if init_tex != null:
					sky_mat.set_shader_parameter("panorama_tex", init_tex)
					sky_mat.set_shader_parameter("panorama_tex_b", init_tex)
					sky_mat.set_shader_parameter("panorama_blend", 0.0)
					sky_mat.set_shader_parameter("use_panorama", 1.0)
					_active_hdri_path = desired_path
					_target_hdri_path = desired_path
					_hdri_blend = 0.0
			elif desired_path != _target_hdri_path and ResourceLoader.exists(desired_path):
				var tex_b: Texture2D = _get_hdri(desired_path)
				if tex_b != null:
					var tex_a: Texture2D = _get_hdri(_active_hdri_path)
					if tex_a != null:
						sky_mat.set_shader_parameter("panorama_tex", tex_a)
					sky_mat.set_shader_parameter("panorama_tex_b", tex_b)
					_target_hdri_path = desired_path
					_hdri_blend = 0.0
			elif _hdri_blend == 0.0 and _active_hdri_path != "":
				var cur_tex: Texture2D = _get_hdri(_active_hdri_path)
				if cur_tex != null:
					sky_mat.set_shader_parameter("panorama_tex", cur_tex)
			sky_mat.set_shader_parameter("panorama_blend", _hdri_blend)

			var cloud_dim: float = lerpf(1.0, 0.74, current_weather.cloud_cover)
			var sun_dir: Vector3 = Vector3(0.35, 0.55, -0.75)
			if sun_light != null:
				sun_dir = sun_light.transform.basis.z.normalized()
			var sun_yaw_rad: float = atan2(sun_dir.x, sun_dir.z)
			var zenith_col: Color = Color(0.05, 0.09, 0.22).lerp(Color(0.36, 0.56, 0.84), day_factor)
			sky_mat.set_shader_parameter("panorama_yaw_offset", -sun_yaw_rad)
			sky_mat.set_shader_parameter("energy_multiplier", lerpf(0.68, 1.24, day_factor) * cloud_dim)
			sky_mat.set_shader_parameter("cloud_cover", clampf(current_weather.cloud_cover, 0.0, 1.0))
			sky_mat.set_shader_parameter("day_factor", day_factor)
			sky_mat.set_shader_parameter("sun_direction", sun_dir)
			sky_mat.set_shader_parameter("sun_color", compute_sun_color())
			sky_mat.set_shader_parameter("moon_direction", moon_dir)
			sky_mat.set_shader_parameter("moon_color", moon_col)
			sky_mat.set_shader_parameter("horizon_haze_color", env.fog_light_color)
			sky_mat.set_shader_parameter("zenith_tint_color", zenith_col)
			sky_mat.set_shader_parameter("haze_strength", lerpf(0.24, 0.58, clampf(current_weather.cloud_cover, 0.0, 1.0)))
		elif env.sky != null and env.sky.sky_material is PanoramaSkyMaterial:
			var pano_mat: PanoramaSkyMaterial = env.sky.sky_material as PanoramaSkyMaterial
			var desired_path: String = HDRI_DAY_PATH
			if sun_elevation_deg < 16.0 and sun_elevation_deg > -18.0:
				desired_path = HDRI_DUSK_PATH
			elif current_weather.rain_intensity > 0.35 or current_weather.cloud_cover > 0.70:
				desired_path = HDRI_RAIN_PATH
			elif sun_elevation_deg <= -18.0:
				desired_path = HDRI_DUSK_PATH

			if desired_path != _active_hdri_path and ResourceLoader.exists(desired_path):
				var tex: Texture2D = _get_hdri(desired_path)
				if tex != null:
					pano_mat.panorama = tex
					_active_hdri_path = desired_path

			var cloud_dim: float = lerpf(1.0, 0.72, current_weather.cloud_cover)
			pano_mat.energy_multiplier = lerpf(0.58, 1.22, day_factor) * cloud_dim
		elif env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var sky_mat: ProceduralSkyMaterial = env.sky.sky_material as ProceduralSkyMaterial
			var overcast_gray: Color = Color(0.42, 0.46, 0.50) * lerpf(0.18, 1.0, day_factor)
			var clear_top: Color = Color(0.02, 0.04, 0.10).lerp(Color(0.16, 0.34, 0.62), day_factor)
			var clear_hor: Color = Color(0.06, 0.09, 0.16).lerp(Color(0.64, 0.75, 0.86), day_factor)
			sky_mat.sky_top_color = clear_top.lerp(overcast_gray, current_weather.cloud_cover * 0.85)
			sky_mat.sky_horizon_color = clear_hor.lerp(overcast_gray, current_weather.cloud_cover * 0.8)

		# Maintain luminous indigo sky-matched ambient floor at night:
		# effective non-sky ambient = 0.68 * (1.0 - 0.60) = 0.272 (within [0.22, 0.32])
		env.ambient_light_color = Color(0.34, 0.46, 0.72).lerp(Color(0.92, 0.95, 1.0), day_factor)
		env.ambient_light_energy = lerpf(0.68, 1.08, day_factor)
		env.ambient_light_sky_contribution = lerpf(0.60, 0.90, day_factor)

		# Dynamic ACES auto-exposure & cinematic color-temperature grading (S1.2.1 / S6.1.2: smooth zone-aware adaptation)
		var cloud_exp_boost: float = lerpf(0.0, 0.12, current_weather.cloud_cover)
		var target_exp: float = clampf(lerpf(1.30, 0.94, day_factor) + cloud_exp_boost + biome_exposure_bias + current_zone_exposure_offset, 0.80, 1.58)
		if not _has_adapted_exposure:
			_adapted_exposure = target_exp
			_has_adapted_exposure = true
		else:
			_adapted_exposure = lerpf(_adapted_exposure, target_exp, 0.22)
		env.tonemap_exposure = _adapted_exposure
		var target_bright: float = lerpf(1.03, 1.00, day_factor)
		var target_contrast: float = lerpf(1.07, 1.11, day_factor) * lerpf(1.0, 0.99, current_weather.cloud_cover)
		var target_sat: float = lerpf(1.04, 1.12, day_factor) * lerpf(1.0, 0.94, current_weather.cloud_cover)
		LightingAndQualityManager.apply_cinematic_color_grading(env, target_bright, target_contrast, target_sat)

	for mat: ShaderMaterial in terrain_materials:
		if mat != null:
			mat.set_shader_parameter("wetness", current_weather.surface_wetness)


func _get_hdri(path: String) -> Texture2D:
	if _hdri_cache.has(path):
		return _hdri_cache[path] as Texture2D
	var tex: Texture2D = load(path) as Texture2D
	_hdri_cache[path] = tex
	return tex
