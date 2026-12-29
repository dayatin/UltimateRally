class_name SurfacePhysicsTable
extends Object

# Per-surface Pacejka & resistance parameters:
# mu_long, mu_lat, B (stiffness), C (shape), E (curvature), rolling_res, wet_penalty, viscous_drag, hydroplane_sens
const SURFACE_PARAMS: Dictionary = {
	RallyEnums.SurfaceType.TARMAC: {
		"mu_long": 1.48,
		"mu_lat": 1.38,
		"b_long": 11.5,
		"b_lat": 9.5,
		"c_shape": 1.55,
		"e_curv": 0.45,
		"rolling_res": 0.010,
		"wet_penalty": 0.30,
		"viscous_drag": 0.0,
		"hydroplane_sens": 0.14,
	},
	RallyEnums.SurfaceType.GRAVEL: {
		"mu_long": 1.24,
		"mu_lat": 1.12,
		"b_long": 7.5,
		"b_lat": 6.0,
		"c_shape": 1.32,
		"e_curv": -0.35,
		"rolling_res": 0.012,
		"wet_penalty": 0.14,
		"viscous_drag": 0.0002,
		"hydroplane_sens": 0.04,
	},
	RallyEnums.SurfaceType.MUD: {
		"mu_long": 1.04,
		"mu_lat": 0.94,
		"b_long": 6.2,
		"b_lat": 5.0,
		"c_shape": 1.28,
		"e_curv": -0.45,
		"rolling_res": 0.016,
		"wet_penalty": 0.16,
		"viscous_drag": 0.0004,
		"hydroplane_sens": 0.05,
	},
	RallyEnums.SurfaceType.SNOW: {
		"mu_long": 1.00,
		"mu_lat": 0.90,
		"b_long": 7.0,
		"b_lat": 5.6,
		"c_shape": 1.30,
		"e_curv": -0.35,
		"rolling_res": 0.011,
		"wet_penalty": 0.10,
		"viscous_drag": 0.0002,
		"hydroplane_sens": 0.02,
	},
	RallyEnums.SurfaceType.ICE: {
		"mu_long": 0.56,
		"mu_lat": 0.50,
		"b_long": 6.0,
		"b_lat": 4.8,
		"c_shape": 1.32,
		"e_curv": -0.20,
		"rolling_res": 0.007,
		"wet_penalty": 0.10,
		"viscous_drag": 0.0,
		"hydroplane_sens": 0.03,
	},
	RallyEnums.SurfaceType.GRASS: {
		"mu_long": 1.02,
		"mu_lat": 0.92,
		"b_long": 6.2,
		"b_lat": 5.0,
		"c_shape": 1.30,
		"e_curv": -0.30,
		"rolling_res": 0.015,
		"wet_penalty": 0.22,
		"viscous_drag": 0.0003,
		"hydroplane_sens": 0.04,
	},
	RallyEnums.SurfaceType.SAND: {
		"mu_long": 1.12,
		"mu_lat": 1.00,
		"b_long": 6.6,
		"b_lat": 5.4,
		"c_shape": 1.28,
		"e_curv": -0.40,
		"rolling_res": 0.013,
		"wet_penalty": 0.08,
		"viscous_drag": 0.0002,
		"hydroplane_sens": 0.02,
	},
	RallyEnums.SurfaceType.VOLCANIC_ASH: {
		"mu_long": 1.10,
		"mu_lat": 0.98,
		"b_long": 6.4,
		"b_lat": 5.2,
		"c_shape": 1.28,
		"e_curv": -0.40,
		"rolling_res": 0.015,
		"wet_penalty": 0.18,
		"viscous_drag": 0.0003,
		"hydroplane_sens": 0.04,
	},
	RallyEnums.SurfaceType.WET_TARMAC: {
		"mu_long": 1.14,
		"mu_lat": 1.04,
		"b_long": 9.8,
		"b_lat": 8.2,
		"c_shape": 1.48,
		"e_curv": 0.30,
		"rolling_res": 0.011,
		"wet_penalty": 0.18,
		"viscous_drag": 0.00015,
		"hydroplane_sens": 0.22,
	},
	RallyEnums.SurfaceType.DIRT: {
		"mu_long": 1.18,
		"mu_lat": 1.06,
		"b_long": 7.0,
		"b_lat": 5.7,
		"c_shape": 1.30,
		"e_curv": -0.35,
		"rolling_res": 0.013,
		"wet_penalty": 0.20,
		"viscous_drag": 0.00025,
		"hydroplane_sens": 0.04,
	},
	RallyEnums.SurfaceType.SLUSH: {
		"mu_long": 0.84,
		"mu_lat": 0.74,
		"b_long": 6.4,
		"b_lat": 5.1,
		"c_shape": 1.28,
		"e_curv": -0.30,
		"rolling_res": 0.017,
		"wet_penalty": 0.12,
		"viscous_drag": 0.0005,
		"hydroplane_sens": 0.16,
	},
	RallyEnums.SurfaceType.WOOD_BRIDGE: {
		"mu_long": 1.22,
		"mu_lat": 1.10,
		"b_long": 9.2,
		"b_lat": 7.8,
		"c_shape": 1.42,
		"e_curv": 0.15,
		"rolling_res": 0.011,
		"wet_penalty": 0.36,
		"viscous_drag": 0.0,
		"hydroplane_sens": 0.12,
	},
	RallyEnums.SurfaceType.SHALLOW_WATER: {
		"mu_long": 0.88,
		"mu_lat": 0.78,
		"b_long": 6.0,
		"b_lat": 4.9,
		"c_shape": 1.26,
		"e_curv": -0.35,
		"rolling_res": 0.028,
		"wet_penalty": 0.10,
		"viscous_drag": 0.0022,
		"hydroplane_sens": 0.38,
	},
}


static func get_display_name(surface_type: RallyEnums.SurfaceType, wetness: float = 0.0) -> String:
	match surface_type:
		RallyEnums.SurfaceType.TARMAC:
			return "WET TARMAC" if wetness >= 0.35 else "TARMAC"
		RallyEnums.SurfaceType.WET_TARMAC:
			return "WET TARMAC"
		RallyEnums.SurfaceType.GRAVEL:
			return "GRAVEL"
		RallyEnums.SurfaceType.DIRT:
			return "DIRT"
		RallyEnums.SurfaceType.MUD:
			return "MUD"
		RallyEnums.SurfaceType.SAND:
			return "SAND"
		RallyEnums.SurfaceType.SNOW:
			return "SLUSH" if wetness >= 0.45 else "SNOW"
		RallyEnums.SurfaceType.SLUSH:
			return "SLUSH"
		RallyEnums.SurfaceType.ICE:
			return "ICE"
		RallyEnums.SurfaceType.GRASS:
			return "GRASS"
		RallyEnums.SurfaceType.VOLCANIC_ASH:
			return "VOLCANIC ASH"
		RallyEnums.SurfaceType.WOOD_BRIDGE:
			return "WOOD BRIDGE"
		RallyEnums.SurfaceType.SHALLOW_WATER:
			return "SHALLOW WATER"
		_:
			return "GRAVEL"


static func get_params(surface_type: RallyEnums.SurfaceType) -> Dictionary:
	if SURFACE_PARAMS.has(surface_type):
		return SURFACE_PARAMS[surface_type] as Dictionary
	return SURFACE_PARAMS[RallyEnums.SurfaceType.GRAVEL] as Dictionary


static func effective_grip(base_mu: float, wetness: float, wet_penalty: float, sample_mult: float) -> float:
	var wet_factor: float = 1.0 - clampf(wetness, 0.0, 1.0) * clampf(wet_penalty, 0.0, 0.8)
	return maxf(base_mu * wet_factor * maxf(sample_mult, 0.1), 0.08)


static func create_sample(surface_type: RallyEnums.SurfaceType, wetness: float = 0.0) -> SurfaceSample:
	var params: Dictionary = get_params(surface_type)
	var sample: SurfaceSample = SurfaceSample.new()
	sample.surface_type = surface_type
	sample.wetness = clampf(wetness, 0.0, 1.0)
	sample.grip_multiplier = 1.0
	sample.rolling_resistance = float(params["rolling_res"])
	return sample


static func apply_weather_effects(sample: SurfaceSample, weather: WeatherState) -> SurfaceSample:
	if sample == null or weather == null:
		return sample
	sample.wetness = maxf(sample.wetness, clampf(weather.surface_wetness, 0.0, 1.0))
	var grip_m: float = sample.grip_multiplier
	# Active snowfall adds slush/powder slip and drag on exposed tarmac/gravel/grass
	if weather.snow_intensity > 0.15 and sample.surface_type != RallyEnums.SurfaceType.ICE:
		var snow_t: float = clampf((weather.snow_intensity - 0.15) / 0.85, 0.0, 1.0)
		grip_m *= lerpf(1.0, 0.88, snow_t)
		sample.rolling_resistance += 0.005 * snow_t
	# Heavy dust storm coats roadbed with fine loose grit
	if weather.dust_intensity > 0.25 and sample.surface_type == RallyEnums.SurfaceType.TARMAC:
		var dust_t: float = clampf((weather.dust_intensity - 0.25) / 0.75, 0.0, 1.0)
		grip_m *= lerpf(1.0, 0.88, dust_t)
	sample.grip_multiplier = clampf(grip_m, 0.25, 1.2)
	return sample
