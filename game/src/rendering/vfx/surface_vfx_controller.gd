class_name SurfaceVfxController
extends Node3D

const SLIP_SKID_THRESHOLD: float = 0.22
const MIN_SKID_MARK_SPACING_M: float = 0.28
const DUST_PUFF_TEX_PATH: String = "res://assets/textures/vfx/dust_puff.png"
const RAIN_STREAK_TEX_PATH: String = "res://assets/textures/vfx/rain_streak.png"

var skid_pool: SkidMarkPool
var quality_budget_scale: float = 1.0
var active_wind_vector: Vector3 = Vector3(2.0, 0.0, 1.0)
var rain_emitter: GPUParticles3D
var snow_emitter: GPUParticles3D
var dust_storm_emitter: GPUParticles3D
var fog_mist_emitter: GPUParticles3D
var headlight_drift_emitter: GPUParticles3D
var heat_shimmer_plane: MeshInstance3D
var _heat_shimmer_mat: ShaderMaterial
var engine_smoke_emitter: GPUParticles3D
var exhaust_smoke_emitter: GPUParticles3D
var dust_fog_volume: FogVolume
var _wheel_emitters: Array[GPUParticles3D] = []
var _gravel_emitters: Array[GPUParticles3D] = []
var _spray_emitters: Array[GPUParticles3D] = []
var _last_emission_intensities: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _last_skid_positions: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _has_last_skid: Array[bool] = [false, false, false, false]


func _init() -> void:
	skid_pool = SkidMarkPool.new(1200)
	add_child(skid_pool)
	_build_wheel_emitters()
	_build_gravel_chip_emitters()
	_build_spray_emitters()
	_build_vehicle_smoke_emitters()
	_build_weather_emitters()


func apply_quality_profile(profile: GraphicsQualityProfile) -> void:
	quality_budget_scale = clampf(profile.particle_budget_scale, 0.2, 1.5)
	var dist_scale: float = clampf(0.60 + quality_budget_scale * 0.45, 0.65, 1.25)
	var base_amount: int = int(round(48.0 * quality_budget_scale))
	for emitter: GPUParticles3D in _wheel_emitters:
		emitter.amount = maxi(base_amount, 10)
		emitter.visibility_range_end = 120.0 * dist_scale
		emitter.visibility_range_end_margin = 12.0
	for g_em: GPUParticles3D in _gravel_emitters:
		g_em.amount = maxi(int(round(28.0 * quality_budget_scale)), 6)
		g_em.visibility_range_end = 55.0 * dist_scale
		g_em.visibility_range_end_margin = 8.0
	for s_em: GPUParticles3D in _spray_emitters:
		s_em.amount = maxi(int(round(36.0 * quality_budget_scale)), 8)
		s_em.visibility_range_end = 85.0 * dist_scale
		s_em.visibility_range_end_margin = 10.0
	if engine_smoke_emitter != null:
		engine_smoke_emitter.amount = maxi(int(round(40.0 * quality_budget_scale)), 8)
		engine_smoke_emitter.visibility_range_end = 140.0 * dist_scale
		engine_smoke_emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if exhaust_smoke_emitter != null:
		exhaust_smoke_emitter.amount = maxi(int(round(28.0 * quality_budget_scale)), 6)
		exhaust_smoke_emitter.visibility_range_end = 100.0 * dist_scale
		exhaust_smoke_emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if rain_emitter != null:
		rain_emitter.amount = maxi(int(round(360.0 * quality_budget_scale)), 60)
		rain_emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if snow_emitter != null:
		snow_emitter.amount = maxi(int(round(220.0 * quality_budget_scale)), 40)
		snow_emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if dust_storm_emitter != null:
		dust_storm_emitter.amount = maxi(int(round(120.0 * quality_budget_scale)), 24)
		dust_storm_emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if fog_mist_emitter != null:
		fog_mist_emitter.amount = maxi(int(round(64.0 * quality_budget_scale)), 12)
		fog_mist_emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if headlight_drift_emitter != null:
		headlight_drift_emitter.amount = maxi(int(round(48.0 * quality_budget_scale)), 10)
		headlight_drift_emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if skid_pool != null and skid_pool._mmi != null:
		skid_pool._mmi.visibility_range_end = 160.0 * clampf(0.55 + quality_budget_scale * 0.45, 0.55, 1.15)


static func get_surface_vfx_profile(surface_type: RallyEnums.SurfaceType) -> Dictionary:
	match surface_type:
		RallyEnums.SurfaceType.TARMAC:
			return {"color": Color(0.86, 0.87, 0.90, 0.44), "scale": 1.05, "kickup": 2.4, "dust_base": 0.0, "is_paved": true}
		RallyEnums.SurfaceType.WET_TARMAC:
			return {"color": Color(0.82, 0.88, 0.95, 0.36), "scale": 1.10, "kickup": 2.8, "dust_base": 0.0, "is_paved": true}
		RallyEnums.SurfaceType.WOOD_BRIDGE:
			return {"color": Color(0.76, 0.72, 0.66, 0.34), "scale": 0.95, "kickup": 2.0, "dust_base": 0.0, "is_paved": true}
		RallyEnums.SurfaceType.GRAVEL:
			return {"color": Color(0.72, 0.62, 0.48, 0.58), "scale": 1.65, "kickup": 4.8, "dust_base": 0.35, "is_paved": false}
		RallyEnums.SurfaceType.DIRT:
			return {"color": Color(0.62, 0.44, 0.30, 0.60), "scale": 1.70, "kickup": 4.6, "dust_base": 0.38, "is_paved": false}
		RallyEnums.SurfaceType.MUD:
			return {"color": Color(0.36, 0.26, 0.17, 0.68), "scale": 1.35, "kickup": 4.2, "dust_base": 0.28, "is_paved": false}
		RallyEnums.SurfaceType.SNOW:
			return {"color": Color(0.93, 0.96, 1.0, 0.55), "scale": 1.75, "kickup": 5.2, "dust_base": 0.38, "is_paved": false}
		RallyEnums.SurfaceType.SLUSH:
			return {"color": Color(0.78, 0.83, 0.90, 0.58), "scale": 1.45, "kickup": 4.6, "dust_base": 0.18, "is_paved": false}
		RallyEnums.SurfaceType.ICE:
			return {"color": Color(0.85, 0.92, 0.98, 0.30), "scale": 0.95, "kickup": 2.2, "dust_base": 0.08, "is_paved": false}
		RallyEnums.SurfaceType.SAND:
			return {"color": Color(0.86, 0.68, 0.44, 0.66), "scale": 1.85, "kickup": 5.4, "dust_base": 0.48, "is_paved": false}
		RallyEnums.SurfaceType.VOLCANIC_ASH:
			return {"color": Color(0.26, 0.25, 0.27, 0.68), "scale": 1.80, "kickup": 4.9, "dust_base": 0.46, "is_paved": false}
		RallyEnums.SurfaceType.SHALLOW_WATER:
			return {"color": Color(0.84, 0.92, 0.98, 0.55), "scale": 1.50, "kickup": 5.8, "dust_base": 0.0, "is_paved": true}
		_:
			return {"color": Color(0.48, 0.46, 0.30, 0.48), "scale": 1.25, "kickup": 3.4, "dust_base": 0.22, "is_paved": false}


func update_from_telemetry(telemetry: VehicleTelemetry, vehicle_forward: Vector3, surface_wetness: float = 0.0) -> void:
	var speed_factor: float = clampf(telemetry.speed_mps / 35.0, 0.0, 1.0)
	var wet_clamped: float = clampf(surface_wetness, 0.0, 1.0)
	var back_dir: Vector3 = (-vehicle_forward).normalized() if vehicle_forward.length_squared() > 1e-4 else Vector3.BACK
	var kick_dir: Vector3 = (back_dir + Vector3(0.0, 0.55, 0.0)).normalized()
	for i: int in range(mini(telemetry.wheel_states.size(), _wheel_emitters.size())):
		var wt: WheelTelemetry = telemetry.wheel_states[i]
		var emitter: GPUParticles3D = _wheel_emitters[i]
		var chip_em: GPUParticles3D = _gravel_emitters[i] if i < _gravel_emitters.size() else null
		var spray_em: GPUParticles3D = _spray_emitters[i] if i < _spray_emitters.size() else null

		if not wt.grounded or telemetry.is_airborne:
			emitter.emitting = false
			if chip_em != null:
				chip_em.emitting = false
			if spray_em != null:
				spray_em.emitting = false
			_last_emission_intensities[i] = 0.0
			_has_last_skid[i] = false
			continue

		var slip_mag: float = maxf(absf(wt.slip_ratio), absf(sin(wt.slip_angle_rad)))
		var prof: Dictionary = get_surface_vfx_profile(wt.surface_type)
		var is_paved: bool = bool(prof.get("is_paved", false))
		var is_water: bool = wt.surface_type == RallyEnums.SurfaceType.SHALLOW_WATER
		var is_wet_tarmac: bool = wt.surface_type == RallyEnums.SurfaceType.WET_TARMAC
		var is_slush: bool = wt.surface_type == RallyEnums.SurfaceType.SLUSH
		var is_mud: bool = wt.surface_type == RallyEnums.SurfaceType.MUD

		# S2.2.2: Strict per-wheel contact gating — dry tarmac/bridges only emit tire smoke under slip (>= 0.22),
		# shallow water & wet tarmac suppress dry dust in favor of water spray roost.
		var raw_intensity: float = (
			(slip_mag * 0.90 if slip_mag >= SLIP_SKID_THRESHOLD else 0.0)
			if is_paved
			else (float(prof["dust_base"]) * speed_factor + slip_mag * 0.85)
		)
		var intensity: float = clampf(raw_intensity * quality_budget_scale, 0.0, 1.0)
		_last_emission_intensities[i] = intensity

		var dust_damp: float = 0.0 if (is_water or is_wet_tarmac) else (lerpf(1.0, 0.35, wet_clamped) if not is_mud else 0.55)
		emitter.position = wt.contact_point + Vector3(0.0, 0.16, 0.0)
		emitter.emitting = (intensity * dust_damp) > 0.10
		if emitter.process_material is ParticleProcessMaterial:
			var pm: ParticleProcessMaterial = emitter.process_material as ParticleProcessMaterial
			pm.direction = kick_dir
			pm.gravity = Vector3(active_wind_vector.x * 0.42, -1.8, active_wind_vector.z * 0.42)
			pm.color = prof["color"] as Color
			var sc: float = float(prof["scale"])
			pm.scale_min = 0.45 * sc
			pm.scale_max = 1.45 * sc
			pm.initial_velocity_min = float(prof["kickup"]) * 0.45 * maxf(intensity, 0.2)
			pm.initial_velocity_max = float(prof["kickup"]) * maxf(intensity, 0.2)

		# Water spray roost (shallow water, wet tarmac, slush) & heavy mud splashes
		if spray_em != null:
			var spray_active: bool = (
				(is_water and telemetry.speed_mps > 2.0)
				or (is_mud and telemetry.speed_mps > 3.5)
				or (is_slush and telemetry.speed_mps > 3.5)
				or ((is_wet_tarmac or wet_clamped > 0.25) and telemetry.speed_mps > 5.0)
			)
			spray_em.position = wt.contact_point + Vector3(0.0, 0.14, 0.0)
			spray_em.emitting = spray_active
			if spray_em.process_material is ParticleProcessMaterial:
				var spm: ParticleProcessMaterial = spray_em.process_material as ParticleProcessMaterial
				spm.direction = (back_dir + Vector3(0.0, 0.48 if is_water else (0.38 if is_mud else 0.28), 0.0)).normalized()
				spm.gravity = Vector3(active_wind_vector.x * 0.25, -7.8, active_wind_vector.z * 0.25)
				spm.color = (
					Color(0.32, 0.21, 0.13, 0.78) if is_mud
					else (Color(0.74, 0.80, 0.88, 0.68) if is_slush else Color(0.84, 0.90, 0.96, clampf(0.42 + (0.45 if is_water else wet_clamped * 0.45), 0.0, 0.82)))
				)
				spm.initial_velocity_min = (6.0 if is_water else (3.8 if is_mud else 5.2)) * maxf(speed_factor, 0.25)
				spm.initial_velocity_max = (12.8 if is_water else (8.8 if is_mud else 11.5)) * maxf(speed_factor, 0.30)

		# Ballistic gravel/dirt/mud/snow/sand/ash chips gated strictly to loose surfaces (never tarmac/water/bridge)
		if chip_em != null:
			var is_loose: bool = wt.surface_type in [
				RallyEnums.SurfaceType.GRAVEL,
				RallyEnums.SurfaceType.DIRT,
				RallyEnums.SurfaceType.MUD,
				RallyEnums.SurfaceType.SNOW,
				RallyEnums.SurfaceType.SLUSH,
				RallyEnums.SurfaceType.SAND,
				RallyEnums.SurfaceType.VOLCANIC_ASH,
				RallyEnums.SurfaceType.GRASS,
			]
			chip_em.position = wt.contact_point + Vector3(0.0, 0.10, 0.0)
			chip_em.emitting = is_loose and intensity > 0.14
			if chip_em.process_material is ParticleProcessMaterial:
				var cpm: ParticleProcessMaterial = chip_em.process_material as ParticleProcessMaterial
				cpm.direction = (back_dir + Vector3(0.0, 0.42, 0.0)).normalized()
				cpm.gravity = Vector3(active_wind_vector.x * 0.14, -11.8, active_wind_vector.z * 0.14)
				cpm.color = (prof["color"] as Color) * Color(0.82, 0.80, 0.78, 1.0)
				cpm.initial_velocity_min = 4.5 * maxf(intensity, 0.25)
				cpm.initial_velocity_max = 10.5 * maxf(intensity, 0.30)

		if (not is_water) and slip_mag >= SLIP_SKID_THRESHOLD and telemetry.speed_mps > 1.2:
			if (not _has_last_skid[i]) or wt.contact_point.distance_to(_last_skid_positions[i]) >= MIN_SKID_MARK_SPACING_M:
				skid_pool.emit_mark(wt.contact_point, Vector3.UP, vehicle_forward, slip_mag, wt.surface_type)
				_last_skid_positions[i] = wt.contact_point
				_has_last_skid[i] = true
		else:
			_has_last_skid[i] = false


func update_vehicle_smoke(
	vehicle_pos: Vector3,
	vehicle_forward: Vector3,
	telemetry: VehicleTelemetry,
	damage: DamageState
) -> void:
	var fwd: Vector3 = vehicle_forward.normalized() if vehicle_forward.length_squared() > 1e-4 else Vector3.FORWARD
	var back: Vector3 = -fwd
	if engine_smoke_emitter != null:
		var eng_hp: float = damage.engine if damage != null else 1.0
		var show_eng_smoke: bool = eng_hp < 0.72
		engine_smoke_emitter.position = vehicle_pos + fwd * 1.45 + Vector3(0.0, 0.78, 0.0)
		engine_smoke_emitter.emitting = show_eng_smoke
		if show_eng_smoke and engine_smoke_emitter.process_material is ParticleProcessMaterial:
			var pm_e: ParticleProcessMaterial = engine_smoke_emitter.process_material as ParticleProcessMaterial
			var sev: float = clampf((0.72 - eng_hp) / 0.72, 0.0, 1.0)
			# White radiator steam transitioning to dark charcoal oil smoke under severe damage
			var steam: Color = Color(0.86, 0.88, 0.90, 0.42)
			var oil_smoke: Color = Color(0.14, 0.14, 0.16, 0.78)
			pm_e.color = steam.lerp(oil_smoke, sev)
			pm_e.direction = (Vector3.UP * 0.85 + back * 0.45).normalized()
			pm_e.gravity = Vector3(active_wind_vector.x * 0.38, 1.2, active_wind_vector.z * 0.38)

	if exhaust_smoke_emitter != null:
		var load_t: float = clampf(telemetry.throttle_load, 0.0, 1.0) if telemetry != null else 0.0
		exhaust_smoke_emitter.position = vehicle_pos + back * 2.18 + Vector3(0.0, 0.28, 0.0)
		exhaust_smoke_emitter.emitting = load_t > 0.18
		if exhaust_smoke_emitter.process_material is ParticleProcessMaterial:
			var pm_x: ParticleProcessMaterial = exhaust_smoke_emitter.process_material as ParticleProcessMaterial
			pm_x.direction = (back + Vector3(0.0, 0.22, 0.0)).normalized()
			pm_x.gravity = Vector3(active_wind_vector.x * 0.30, 0.6, active_wind_vector.z * 0.30)
			pm_x.color = Color(0.76, 0.78, 0.82, clampf(0.14 + load_t * 0.28, 0.0, 0.45))

	if dust_fog_volume != null and dust_fog_volume.visible and dust_fog_volume.material is FogMaterial:
		var fm: FogMaterial = dust_fog_volume.material as FogMaterial
		var max_em: float = 0.0
		for em_v: float in _last_emission_intensities:
			max_em = maxf(max_em, em_v)
		dust_fog_volume.position = vehicle_pos + back * 4.4 + Vector3(0.0, 1.15, 0.0) + active_wind_vector * 0.25
		fm.density = clampf(max_em * 0.85 * quality_budget_scale, 0.0, 0.95)


func update_weather_precipitation(
	weather: WeatherState,
	focus_pos: Vector3,
	vehicle_forward: Vector3 = Vector3(0.0, 0.0, -1.0),
	headlights_on: bool = false,
	active_biome: RallyEnums.BiomeType = RallyEnums.BiomeType.FOREST_GRAVEL,
	sun_elevation_deg: float = 40.0
) -> void:
	if weather == null:
		return
	active_wind_vector = weather.wind_vector
	var fwd: Vector3 = vehicle_forward.normalized() if vehicle_forward.length_squared() > 0.001 else Vector3(0.0, 0.0, -1.0)
	if rain_emitter != null:
		rain_emitter.position = focus_pos + Vector3(0.0, 9.0, 0.0)
		rain_emitter.emitting = weather.rain_intensity > 0.08
		if rain_emitter.process_material is ParticleProcessMaterial:
			var pm: ParticleProcessMaterial = rain_emitter.process_material as ParticleProcessMaterial
			pm.color = Color(0.76, 0.84, 0.94, clampf(0.28 + weather.rain_intensity * 0.52, 0.0, 0.82))
			pm.gravity = Vector3(weather.wind_vector.x * 0.6, -24.0, weather.wind_vector.z * 0.6)
			pm.direction = Vector3(weather.wind_vector.x * 0.04, -1.0, weather.wind_vector.z * 0.04).normalized()
	if snow_emitter != null:
		snow_emitter.position = focus_pos + Vector3(0.0, 9.0, 0.0)
		snow_emitter.emitting = weather.snow_intensity > 0.08
		if snow_emitter.process_material is ParticleProcessMaterial:
			var pm_s: ParticleProcessMaterial = snow_emitter.process_material as ParticleProcessMaterial
			pm_s.color = Color(0.95, 0.97, 1.0, clampf(0.35 + weather.snow_intensity * 0.55, 0.0, 0.90))
			pm_s.gravity = Vector3(weather.wind_vector.x * 0.5, -3.2, weather.wind_vector.z * 0.5)
	if dust_storm_emitter != null:
		dust_storm_emitter.position = focus_pos + Vector3(0.0, 2.5, 0.0)
		dust_storm_emitter.emitting = weather.dust_intensity > 0.08
		if dust_storm_emitter.process_material is ParticleProcessMaterial:
			var pm_d: ParticleProcessMaterial = dust_storm_emitter.process_material as ParticleProcessMaterial
			pm_d.color = Color(0.76, 0.60, 0.40, clampf(0.18 + weather.dust_intensity * 0.36, 0.0, 0.58))
			pm_d.gravity = Vector3(weather.wind_vector.x * 0.85, -0.35, weather.wind_vector.z * 0.85)
	if fog_mist_emitter != null:
		fog_mist_emitter.position = focus_pos + fwd * 12.0 + Vector3(0.0, 1.4, 0.0)
		var show_mist: bool = weather.fog_density_mult >= 1.35 and weather.dust_intensity <= 0.1
		fog_mist_emitter.emitting = show_mist
		if fog_mist_emitter.process_material is ParticleProcessMaterial:
			var pm_f: ParticleProcessMaterial = fog_mist_emitter.process_material as ParticleProcessMaterial
			var fog_a: float = clampf(0.06 + (weather.fog_density_mult - 1.35) * 0.065, 0.06, 0.28)
			pm_f.color = Color(0.80, 0.85, 0.90, fog_a)
			pm_f.gravity = Vector3(weather.wind_vector.x * 0.22, 0.05, weather.wind_vector.z * 0.22)

	# S6.3.1: Blowing snow / sand / rain drift streaking across active headlight beams
	if headlight_drift_emitter != null:
		var drift_strength: float = maxf(weather.snow_intensity, maxf(weather.dust_intensity, weather.rain_intensity * 0.85))
		var drift_on: bool = headlights_on and drift_strength > 0.10
		headlight_drift_emitter.position = focus_pos + fwd * 10.5 + Vector3(0.0, 1.45, 0.0)
		headlight_drift_emitter.emitting = drift_on
		if drift_on and headlight_drift_emitter.process_material is ParticleProcessMaterial:
			var pm_h: ParticleProcessMaterial = headlight_drift_emitter.process_material as ParticleProcessMaterial
			var drift_col: Color = Color(0.95, 0.97, 1.0, 0.58) if weather.snow_intensity >= weather.dust_intensity else Color(0.88, 0.72, 0.48, 0.48)
			if weather.rain_intensity > weather.snow_intensity and weather.rain_intensity > weather.dust_intensity:
				drift_col = Color(0.84, 0.90, 0.98, 0.52)
			pm_h.color = drift_col
			pm_h.gravity = Vector3(weather.wind_vector.x * 1.4, -1.6 if weather.snow_intensity > 0.1 else (-5.5 if weather.rain_intensity > 0.1 else -0.2), weather.wind_vector.z * 1.4)

	# S6.3.1: Compat-safe desert heat shimmer hovering over hot sunny asphalt/sand
	if heat_shimmer_plane != null:
		var is_hot_biome: bool = (
			active_biome == RallyEnums.BiomeType.DESERT_CITY
			or active_biome == RallyEnums.BiomeType.DESERT_CANYON
			or active_biome == RallyEnums.BiomeType.SAVANNAH_DIRT
		)
		var show_shimmer: bool = is_hot_biome and sun_elevation_deg > 18.0 and weather.rain_intensity < 0.05 and weather.snow_intensity < 0.05
		heat_shimmer_plane.visible = show_shimmer
		if show_shimmer:
			heat_shimmer_plane.position = focus_pos + fwd * 28.0 + Vector3(0.0, 0.72, 0.0)
			if heat_shimmer_plane.is_inside_tree():
				heat_shimmer_plane.look_at(focus_pos + Vector3(0.0, 0.72, 0.0), Vector3.UP)
			else:
				heat_shimmer_plane.rotation.y = atan2(fwd.x, fwd.z)
			if _heat_shimmer_mat != null:
				var sun_t: float = clampf((sun_elevation_deg - 18.0) / 40.0, 0.0, 1.0)
				_heat_shimmer_mat.set_shader_parameter("shimmer_strength", 0.18 + 0.22 * sun_t)


func get_last_wheel_emission(wheel_index: int) -> float:
	if wheel_index < 0 or wheel_index >= _last_emission_intensities.size():
		return 0.0
	return _last_emission_intensities[wheel_index]


func _build_wheel_emitters() -> void:
	var dust_mat: StandardMaterial3D = StandardMaterial3D.new()
	dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dust_mat.billboard_keep_scale = true
	dust_mat.vertex_color_use_as_albedo = true
	dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	dust_mat.roughness = 0.95
	if ResourceLoader.exists(DUST_PUFF_TEX_PATH):
		dust_mat.albedo_texture = load(DUST_PUFF_TEX_PATH) as Texture2D

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.90, 0.90)
	quad.material = dust_mat

	# Multi-stop fade-in / linger / fade-out alpha ramp for soft billowing plumes
	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.12, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.88),
		Color(1.0, 1.0, 1.0, 0.58),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var grad_tex: GradientTexture1D = GradientTexture1D.new()
	grad_tex.gradient = grad

	# Natural puff expansion curve (compact at tyre contact patch -> wide dissipating wake)
	var sc_curve: Curve = Curve.new()
	sc_curve.add_point(Vector2(0.0, 0.45))
	sc_curve.add_point(Vector2(0.35, 1.18))
	sc_curve.add_point(Vector2(1.0, 1.85))
	var sc_tex: CurveTexture = CurveTexture.new()
	sc_tex.curve = sc_curve

	for i: int in range(4):
		var p: GPUParticles3D = GPUParticles3D.new()
		p.name = "WheelVfx_%d" % i
		p.amount = 48
		p.lifetime = 1.05
		p.emitting = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
		pm.direction = Vector3(0.0, 0.65, 1.0)
		pm.spread = 36.0
		pm.gravity = Vector3(0.0, -1.6, 0.0)
		pm.damping_min = 1.6
		pm.damping_max = 2.8
		pm.angle_min = -180.0
		pm.angle_max = 180.0
		pm.angular_velocity_min = -35.0
		pm.angular_velocity_max = 35.0
		pm.scale_min = 0.55
		pm.scale_max = 1.65
		pm.scale_curve = sc_tex
		pm.color_ramp = grad_tex
		p.process_material = pm
		p.draw_pass_1 = quad
		add_child(p)
		_wheel_emitters.append(p)


func _build_gravel_chip_emitters() -> void:
	var chip_mesh: ArrayMesh = _build_stone_chip_mesh()

	for i: int in range(4):
		var p: GPUParticles3D = GPUParticles3D.new()
		p.name = "GravelChips_%d" % i
		p.amount = 28
		p.lifetime = 0.52
		p.emitting = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
		pm.direction = Vector3(0.0, 0.42, 1.0)
		pm.spread = 30.0
		pm.gravity = Vector3(0.0, -11.8, 0.0)
		pm.angular_velocity_min = -180.0
		pm.angular_velocity_max = 180.0
		pm.scale_min = 0.55
		pm.scale_max = 1.25
		p.process_material = pm
		p.draw_pass_1 = chip_mesh
		add_child(p)
		_gravel_emitters.append(p)


static func _build_stone_chip_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: Vector3 = Vector3(0.004, 0.017, -0.003)
	var bot: Vector3 = Vector3(-0.003, -0.014, 0.002)
	var ring: Array[Vector3] = [
		Vector3( 0.022,  0.002,  0.004),
		Vector3( 0.008, -0.003,  0.019),
		Vector3(-0.016,  0.004,  0.014),
		Vector3(-0.021, -0.002, -0.007),
		Vector3(-0.004,  0.003, -0.018),
		Vector3( 0.016, -0.002, -0.012),
	]
	var n: int = ring.size()
	for i: int in range(n):
		var p0: Vector3 = ring[i]
		var p1: Vector3 = ring[(i + 1) % n]
		st.add_vertex(p0); st.add_vertex(p1); st.add_vertex(top)
		st.add_vertex(p1); st.add_vertex(p0); st.add_vertex(bot)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	var chip_mat: StandardMaterial3D = StandardMaterial3D.new()
	chip_mat.vertex_color_use_as_albedo = true
	chip_mat.roughness = 0.92
	mesh.surface_set_material(0, chip_mat)
	return mesh


func _build_spray_emitters() -> void:
	var spray_mat: StandardMaterial3D = StandardMaterial3D.new()
	spray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spray_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	spray_mat.vertex_color_use_as_albedo = true
	spray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	if ResourceLoader.exists(DUST_PUFF_TEX_PATH):
		spray_mat.albedo_texture = load(DUST_PUFF_TEX_PATH) as Texture2D

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	quad.material = spray_mat

	for i: int in range(4):
		var p: GPUParticles3D = GPUParticles3D.new()
		p.name = "SpraySplash_%d" % i
		p.amount = 36
		p.lifetime = 0.62
		p.emitting = false
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
		pm.direction = Vector3(0.0, 0.30, 1.0)
		pm.spread = 24.0
		pm.gravity = Vector3(0.0, -7.8, 0.0)
		pm.scale_min = 0.5
		pm.scale_max = 1.4
		p.process_material = pm
		p.draw_pass_1 = quad
		add_child(p)
		_spray_emitters.append(p)


func _build_vehicle_smoke_emitters() -> void:
	var smoke_mat: StandardMaterial3D = StandardMaterial3D.new()
	smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	smoke_mat.billboard_keep_scale = true
	smoke_mat.vertex_color_use_as_albedo = true
	smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	smoke_mat.roughness = 0.96
	if ResourceLoader.exists(DUST_PUFF_TEX_PATH):
		smoke_mat.albedo_texture = load(DUST_PUFF_TEX_PATH) as Texture2D

	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.80, 0.80)
	quad.material = smoke_mat

	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.14, 0.58, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.84),
		Color(1.0, 1.0, 1.0, 0.52),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var grad_tex: GradientTexture1D = GradientTexture1D.new()
	grad_tex.gradient = grad

	var sc_curve: Curve = Curve.new()
	sc_curve.add_point(Vector2(0.0, 0.38))
	sc_curve.add_point(Vector2(0.42, 1.25))
	sc_curve.add_point(Vector2(1.0, 2.15))
	var sc_tex: CurveTexture = CurveTexture.new()
	sc_tex.curve = sc_curve

	engine_smoke_emitter = GPUParticles3D.new()
	engine_smoke_emitter.name = "EngineDamageSmoke"
	engine_smoke_emitter.amount = 40
	engine_smoke_emitter.lifetime = 1.35
	engine_smoke_emitter.emitting = false
	var pm_e: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm_e.direction = Vector3(0.0, 0.9, 0.3)
	pm_e.spread = 24.0
	pm_e.initial_velocity_min = 1.4
	pm_e.initial_velocity_max = 3.2
	pm_e.gravity = Vector3(0.0, 1.25, 0.0)
	pm_e.angle_min = -180.0
	pm_e.angle_max = 180.0
	pm_e.angular_velocity_min = -40.0
	pm_e.angular_velocity_max = 40.0
	pm_e.scale_min = 0.55
	pm_e.scale_max = 1.75
	pm_e.scale_curve = sc_tex
	pm_e.color_ramp = grad_tex
	engine_smoke_emitter.process_material = pm_e
	engine_smoke_emitter.draw_pass_1 = quad
	add_child(engine_smoke_emitter)

	# True 3D volumetric dust/smoke wake for Forward+ GPUs (auto-skipped on Compatibility/mobile)
	var r_method: String = RenderingServer.get_current_rendering_method()
	if r_method == "forward_plus":
		dust_fog_volume = FogVolume.new()
		dust_fog_volume.name = "VolumetricDustWake"
		dust_fog_volume.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		dust_fog_volume.size = Vector3(4.8, 2.2, 7.2)
		var fog_mat: FogMaterial = FogMaterial.new()
		fog_mat.density = 0.0
		fog_mat.albedo = Color(0.76, 0.68, 0.56)
		fog_mat.edge_fade = 0.72
		dust_fog_volume.material = fog_mat
		dust_fog_volume.visible = true
		add_child(dust_fog_volume)

	exhaust_smoke_emitter = GPUParticles3D.new()
	exhaust_smoke_emitter.name = "ExhaustVapour"
	exhaust_smoke_emitter.amount = 28
	exhaust_smoke_emitter.lifetime = 0.55
	exhaust_smoke_emitter.emitting = false
	var pm_x: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm_x.direction = Vector3(0.0, 0.2, 1.0)
	pm_x.spread = 16.0
	pm_x.initial_velocity_min = 2.0
	pm_x.initial_velocity_max = 4.2
	pm_x.gravity = Vector3(0.0, 0.6, 0.0)
	pm_x.scale_min = 0.25
	pm_x.scale_max = 0.72
	pm_x.color_ramp = grad_tex
	exhaust_smoke_emitter.process_material = pm_x
	exhaust_smoke_emitter.draw_pass_1 = quad
	add_child(exhaust_smoke_emitter)


func _build_weather_emitters() -> void:
	# 1. Rain streak precipitation box around player camera
	var rain_mat: StandardMaterial3D = StandardMaterial3D.new()
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	rain_mat.vertex_color_use_as_albedo = true
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if ResourceLoader.exists(RAIN_STREAK_TEX_PATH):
		rain_mat.albedo_texture = load(RAIN_STREAK_TEX_PATH) as Texture2D

	var rain_quad: QuadMesh = QuadMesh.new()
	rain_quad.size = Vector2(0.045, 1.05)
	rain_quad.material = rain_mat

	rain_emitter = GPUParticles3D.new()
	rain_emitter.name = "RainPrecipitation"
	rain_emitter.amount = 360
	rain_emitter.lifetime = 0.65
	rain_emitter.emitting = false
	var pm_r: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm_r.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm_r.emission_box_extents = Vector3(14.0, 2.5, 18.0)
	pm_r.direction = Vector3(0.0, -1.0, 0.0)
	pm_r.spread = 5.0
	pm_r.initial_velocity_min = 16.0
	pm_r.initial_velocity_max = 22.0
	pm_r.gravity = Vector3(0.0, -24.0, 0.0)
	rain_emitter.process_material = pm_r
	rain_emitter.draw_pass_1 = rain_quad
	add_child(rain_emitter)

	# 2. Snowflakes precipitation box
	var snow_mat: StandardMaterial3D = StandardMaterial3D.new()
	snow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	snow_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	snow_mat.vertex_color_use_as_albedo = true
	snow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if ResourceLoader.exists(DUST_PUFF_TEX_PATH):
		snow_mat.albedo_texture = load(DUST_PUFF_TEX_PATH) as Texture2D

	var snow_quad: QuadMesh = QuadMesh.new()
	snow_quad.size = Vector2(0.14, 0.14)
	snow_quad.material = snow_mat

	snow_emitter = GPUParticles3D.new()
	snow_emitter.name = "SnowPrecipitation"
	snow_emitter.amount = 220
	snow_emitter.lifetime = 2.6
	snow_emitter.emitting = false
	var pm_s: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm_s.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm_s.emission_box_extents = Vector3(16.0, 3.0, 20.0)
	pm_s.direction = Vector3(0.0, -1.0, 0.0)
	pm_s.spread = 22.0
	pm_s.initial_velocity_min = 1.5
	pm_s.initial_velocity_max = 3.0
	var weather_grad: Gradient = Gradient.new()
	weather_grad.offsets = PackedFloat32Array([0.0, 0.18, 0.82, 1.0])
	weather_grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.90),
		Color(1.0, 1.0, 1.0, 0.72),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var weather_grad_tex: GradientTexture1D = GradientTexture1D.new()
	weather_grad_tex.gradient = weather_grad

	pm_s.gravity = Vector3(0.0, -2.5, 0.0)
	pm_s.turbulence_enabled = true
	pm_s.turbulence_noise_strength = 0.35
	pm_s.turbulence_noise_scale = 2.8
	pm_s.color_ramp = weather_grad_tex
	snow_emitter.process_material = pm_s
	snow_emitter.draw_pass_1 = snow_quad
	add_child(snow_emitter)

	# 3. Wind-driven dust storm sheets (desert / high-wind storms)
	var dust_s_quad: QuadMesh = QuadMesh.new()
	dust_s_quad.size = Vector2(2.6, 1.4)
	dust_s_quad.material = snow_mat
	dust_storm_emitter = GPUParticles3D.new()
	dust_storm_emitter.name = "DustStorm"
	dust_storm_emitter.amount = 120
	dust_storm_emitter.lifetime = 1.9
	dust_storm_emitter.emitting = false
	var pm_d: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm_d.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm_d.emission_box_extents = Vector3(18.0, 3.0, 22.0)
	pm_d.direction = Vector3(1.0, 0.0, 0.35)
	pm_d.spread = 18.0
	pm_d.initial_velocity_min = 6.0
	pm_d.initial_velocity_max = 12.0
	pm_d.gravity = Vector3(8.0, -0.35, 3.0)
	pm_d.color_ramp = weather_grad_tex
	dust_storm_emitter.process_material = pm_d
	dust_storm_emitter.draw_pass_1 = dust_s_quad
	add_child(dust_storm_emitter)

	# 4. Low drifting valley fog mist wisps
	var fog_quad: QuadMesh = QuadMesh.new()
	fog_quad.size = Vector2(4.5, 2.2)
	fog_quad.material = snow_mat
	fog_mist_emitter = GPUParticles3D.new()
	fog_mist_emitter.name = "FogMist"
	fog_mist_emitter.amount = 64
	fog_mist_emitter.lifetime = 3.2
	fog_mist_emitter.emitting = false
	var pm_f: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm_f.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm_f.emission_box_extents = Vector3(20.0, 2.0, 26.0)
	pm_f.direction = Vector3(0.8, 0.05, 0.2)
	pm_f.spread = 25.0
	pm_f.initial_velocity_min = 0.8
	pm_f.initial_velocity_max = 2.0
	pm_f.gravity = Vector3(0.4, 0.05, 0.1)
	pm_f.color_ramp = weather_grad_tex
	fog_mist_emitter.process_material = pm_f
	fog_mist_emitter.draw_pass_1 = fog_quad
	add_child(fog_mist_emitter)

	# 5. Blowing snow / sand / rain drift streaking diagonally across active headlights (S6.3.1)
	var drift_quad: QuadMesh = QuadMesh.new()
	drift_quad.size = Vector2(0.16, 0.52)
	drift_quad.material = snow_mat
	headlight_drift_emitter = GPUParticles3D.new()
	headlight_drift_emitter.name = "HeadlightDrift"
	headlight_drift_emitter.amount = 48
	headlight_drift_emitter.lifetime = 0.65
	headlight_drift_emitter.emitting = false
	headlight_drift_emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm_h: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm_h.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm_h.emission_box_extents = Vector3(4.2, 1.8, 5.5)
	pm_h.direction = Vector3(0.85, -0.25, 0.45)
	pm_h.spread = 20.0
	pm_h.initial_velocity_min = 6.5
	pm_h.initial_velocity_max = 12.0
	pm_h.gravity = Vector3(3.0, -1.6, 1.2)
	pm_h.color_ramp = weather_grad_tex
	headlight_drift_emitter.process_material = pm_h
	headlight_drift_emitter.draw_pass_1 = drift_quad
	add_child(headlight_drift_emitter)

	# 6. Compat-safe desert heat shimmer plane hovering over sunlit tarmac/sand (S6.3.1)
	heat_shimmer_plane = MeshInstance3D.new()
	heat_shimmer_plane.name = "DesertHeatShimmer"
	var shim_mesh: QuadMesh = QuadMesh.new()
	shim_mesh.size = Vector2(18.0, 2.2)
	var shim_sh: Shader = load("res://src/rendering/shaders/desert_heat_shimmer.gdshader") as Shader
	if shim_sh != null:
		_heat_shimmer_mat = ShaderMaterial.new()
		_heat_shimmer_mat.shader = shim_sh
		shim_mesh.material = _heat_shimmer_mat
	heat_shimmer_plane.mesh = shim_mesh
	heat_shimmer_plane.visible = false
	heat_shimmer_plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(heat_shimmer_plane)
