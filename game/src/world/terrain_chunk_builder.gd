class_name TerrainChunkBuilder
extends RefCounted

const CHUNK_LENGTH_M: float = 100.0
const STEP_M: float = RoadSplineGenerator.SAMPLE_STEP_M
const SHOULDER_WIDTH_M: float = 3.5
const BLEND_WIDTH_M: float = 18.0
const CLIFF_STRATA_MIN_ANGLE_DEG: float = 42.0
const CLIFF_STRATA_COS_THRESHOLD: float = 0.7431448 # cos(42 deg)
const ALPINE_SNOWLINE_BASE_M: float = 32.0

# Symmetric non-uniform lateral offsets (meters from centerline): dense on road/verge, expansive valley walls to ±140m
const LATERAL_OFFSETS_M: Array[float] = [
	-140.0, -104.0, -76.0, -52.0, -34.0, -22.0, -14.0, -9.0, -6.2, -4.6, -2.3, 0.0,
	2.3, 4.6, 6.2, 9.0, 14.0, 22.0, 34.0, 52.0, 76.0, 104.0, 140.0,
]

var _macro_noise: FastNoiseLite = FastNoiseLite.new()
var _meso_noise: FastNoiseLite = FastNoiseLite.new()
var _micro_noise: FastNoiseLite = FastNoiseLite.new()
var _warp_noise: FastNoiseLite = FastNoiseLite.new()
var _ridge_noise: FastNoiseLite = FastNoiseLite.new()
var _gully_noise: FastNoiseLite = FastNoiseLite.new()
var _biome_def_cache: Dictionary = {} # int -> BiomeDefinition


func _get_cached_biome_def(b_type: RallyEnums.BiomeType) -> BiomeDefinition:
	var k: int = int(b_type)
	if _biome_def_cache.has(k):
		return _biome_def_cache[k] as BiomeDefinition
	var bd: BiomeDefinition = BiomeDefinition.create_default(b_type)
	_biome_def_cache[k] = bd
	return bd


func _init(world_seed: int = 1337) -> void:
	_macro_noise.seed = world_seed
	_macro_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_macro_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_macro_noise.fractal_octaves = 3
	_macro_noise.frequency = 0.0042

	_meso_noise.seed = world_seed + 7919
	_meso_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_meso_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_meso_noise.fractal_octaves = 4
	_meso_noise.frequency = 0.015

	_micro_noise.seed = world_seed + 15401
	_micro_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_micro_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_micro_noise.fractal_octaves = 2
	_micro_noise.frequency = 0.052

	_warp_noise.seed = world_seed + 29173
	_warp_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_warp_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_warp_noise.fractal_octaves = 2
	_warp_noise.frequency = 0.0065

	_ridge_noise.seed = world_seed + 41081
	_ridge_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridge_noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge_noise.fractal_octaves = 4
	_ridge_noise.fractal_gain = 0.55
	_ridge_noise.fractal_lacunarity = 2.05
	_ridge_noise.frequency = 0.0085

	_gully_noise.seed = world_seed + 53299
	_gully_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_gully_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_gully_noise.fractal_octaves = 2
	_gully_noise.frequency = 0.032


func sample_terrain_height(
	world_pos: Vector3,
	lat: float,
	half_w: float,
	biome_def: BiomeDefinition,
	elevation_scale_override: float = -1.0
) -> float:
	var abs_lat: float = absf(lat)
	# Flat engineered urban ground plane for NYC, Desert City & Russian City (ADR-001)
	if (
		biome_def.biome_type == RallyEnums.BiomeType.NEW_YORK_CITY
		or biome_def.biome_type == RallyEnums.BiomeType.DESERT_CITY
		or biome_def.biome_type == RallyEnums.BiomeType.RUSSIAN_CITY
	):
		# Roadbed at -0.18 m, crisp raised concrete sidewalk curb (+0.16 m) outside road half-width
		var curb_t: float = clampf((abs_lat - (half_w + 0.35)) / 0.45, 0.0, 1.0)
		var curb_h: float = lerpf(-0.18, -0.02, curb_t * curb_t * (3.0 - 2.0 * curb_t))
		if abs_lat <= 96.0:
			return curb_h
		var outer_city_t: float = clampf((abs_lat - 96.0) / 44.0, 0.0, 1.0)
		var outer_smooth: float = outer_city_t * outer_city_t * (3.0 - 2.0 * outer_city_t)
		if biome_def.biome_type == RallyEnums.BiomeType.DESERT_CITY:
			var dune_n: float = _macro_noise.get_noise_2d(world_pos.x * 0.45, world_pos.z * 0.45)
			return lerpf(curb_h, (absf(dune_n) * 0.65 + 0.25) * 14.0, outer_smooth)
		return curb_h

	var blend_t: float = clampf((abs_lat - (half_w + SHOULDER_WIDTH_M)) / BLEND_WIDTH_M, 0.0, 1.0)
	if blend_t <= 0.0:
		return -0.18
	var smooth_t: float = blend_t * blend_t * (3.0 - 2.0 * blend_t)

	# Domain-warped fBM breaks up axis-aligned mounds into sweeping eroded geological contours (S3.1.1)
	var wx: float = _warp_noise.get_noise_2d(world_pos.x, world_pos.z) * 18.0
	var wz: float = _warp_noise.get_noise_2d(world_pos.x + 137.4, world_pos.z - 91.8) * 18.0
	var px: float = world_pos.x + wx
	var pz: float = world_pos.z + wz

	var macro_n: float = _macro_noise.get_noise_2d(px, pz)
	var meso_n: float = _meso_noise.get_noise_2d(px, pz)
	var micro_n: float = _micro_noise.get_noise_2d(world_pos.x, world_pos.z)

	# Finite-difference macro slope estimate for hydraulic erosion & >42 deg cliff strata benching
	var eps: float = 6.0
	var dx_n: float = _macro_noise.get_noise_2d(px + eps, pz) - macro_n
	var dz_n: float = _macro_noise.get_noise_2d(px, pz + eps) - macro_n
	var slope_est: float = sqrt(dx_n * dx_n + dz_n * dz_n) * (10.0 / eps)
	var erosion_damp: float = 1.0 / (1.0 + slope_est * 3.8)

	var scale_m: float = elevation_scale_override if elevation_scale_override > 0.0 else biome_def.elevation_scale_m
	# Broad U-shaped glacial valley envelope (replaces sharp spiky cones with sweeping cirque walls)
	var macro_u: float = clampf(macro_n * 0.5 + 0.5, 0.0, 1.0)
	var glacial_trough: float = macro_u * macro_u * (3.0 - 2.0 * macro_u)
	var macro_h: float = (glacial_trough * 0.84 + 0.08) * scale_m
	var meso_h: float = (meso_n * 0.5 + 0.25) * scale_m * 0.36 * erosion_damp * (0.60 + 0.55 * macro_u)
	var micro_h: float = micro_n * 0.85 * erosion_damp

	# Outer glacial valley wall rises smoothly beyond 24m with a concave U-profile
	var outer_t: float = clampf((abs_lat - 24.0) / 116.0, 0.0, 1.0)
	var glacial_u_gain: float = 1.0 + 1.04 * pow(outer_t, 1.45)

	# Eroded arête ridges (soft-capped ridge profile eliminates needle/cone spikes)
	var ridge_raw: float = clampf(_ridge_noise.get_noise_2d(px, pz) * 0.5 + 0.5, 0.0, 1.0)
	var eroded_ridge: float = ridge_raw * (1.24 - 0.38 * ridge_raw) * erosion_damp
	var ridge_weight: float = pow(outer_t, 1.38)
	# Stratified rocky cliff ledges appear on steep flanks (>42 deg slope proxy)
	var cliff_mask: float = smoothstep(0.48, 0.86, ridge_raw) * clampf((abs_lat - 38.0) / 42.0, 0.0, 1.0)
	var ridge_h: float = eroded_ridge * scale_m * 1.12 * ridge_weight + cliff_mask * scale_m * 0.28

	# Asymmetric glacial valley cross-slope (broad sunny bench opposite steeper shadowed escarpment)
	var side_sign: float = -1.0 if lat < 0.0 else 1.0
	var asym_bias: float = _macro_noise.get_noise_2d(world_pos.x * 0.35 + 41.0, world_pos.z * 0.35 - 23.0)
	var cross_slope: float = clampf(side_sign * asym_bias * 0.36, -0.25, 0.45) * outer_t * scale_m

	# Incised glacial meltwater gullies + concave talus/scree debris apron at cliff toes (18..46m)
	var gully_base: float = 1.0 - clampf(absf(_gully_noise.get_noise_2d(px * 1.05, pz * 1.05)), 0.0, 1.0)
	var gully_channel: float = gully_base * gully_base * gully_base
	var rill_base: float = 1.0 - clampf(absf(_gully_noise.get_noise_2d(px * 2.2 + 19.2, pz * 2.2 - 13.7)), 0.0, 1.0)
	var gully_rill: float = rill_base * rill_base * 0.28
	var gully_lat_mask: float = clampf((abs_lat - 20.0) / 32.0, 0.0, 1.0)
	var gully_slope_mask: float = clampf(slope_est * 2.1 + 0.25, 0.22, 1.0)
	var talus_apron: float = exp(-pow((abs_lat - 30.0) / 11.5, 2.0)) * clampf(slope_est * 1.9 + ridge_raw * 0.4, 0.0, 1.0) * 0.48
	var gully_cut: float = (gully_channel + gully_rill) * scale_m * 0.30 * gully_lat_mask * gully_slope_mask - talus_apron * scale_m * 0.10

	# Compute raw height using biome-specific geological shaping + rocky strata benching
	var base_raw: float = (macro_h + meso_h) * glacial_u_gain + ridge_h + cross_slope - gully_cut + micro_h * clampf(blend_t, 0.0, 1.0)
	# Subtle sedimentary/metamorphic bedding strata on steep mountain flanks (>42 deg cliff ledges)
	var strata_bench: float = sin(base_raw * 0.42) * 0.45 * cliff_mask
	base_raw += strata_bench
	var raw_relief: float = base_raw
	match biome_def.biome_type:
		RallyEnums.BiomeType.ALPINE_PASS:
			raw_relief = (macro_h + meso_h) * glacial_u_gain + ridge_h * 1.24 + cross_slope * 1.05 - gully_cut * 1.12 + micro_h * clampf(blend_t, 0.0, 1.0)
			raw_relief += sin(raw_relief * 0.46) * 0.50 * cliff_mask
		RallyEnums.BiomeType.DESERT_CANYON:
			var canyon_base: float = (macro_h * 0.85 + meso_h * 0.45) * glacial_u_gain + ridge_h * 1.08 + cross_slope - gully_cut * 0.82
			var step_h: float = 7.5
			var terrace_idx: float = floor(canyon_base / step_h)
			var terrace_frac: float = clampf((canyon_base - terrace_idx * step_h) / step_h, 0.0, 1.0)
			var terrace_s: float = terrace_frac * terrace_frac * (3.0 - 2.0 * terrace_frac)
			var terraced: float = (terrace_idx + lerpf(terrace_frac, terrace_s * terrace_s, 0.72)) * step_h
			raw_relief = lerpf(canyon_base, terraced, clampf(outer_t * 1.35, 0.0, 0.88)) + micro_h * 0.55 * clampf(blend_t, 0.0, 1.0)
		RallyEnums.BiomeType.NORDIC_SNOW:
			raw_relief = (macro_h * 0.84 + meso_h * 0.52) * glacial_u_gain + ridge_h * 0.58 + cross_slope * 0.72 - gully_cut * 0.38 + micro_h * 0.42 * clampf(blend_t, 0.0, 1.0)
	return lerpf(-0.18, raw_relief, smooth_t)


static func compute_alpine_snowline_weight(
	world_y: float,
	normal_y: float,
	biome_type: RallyEnums.BiomeType
) -> float:
	if biome_type == RallyEnums.BiomeType.NORDIC_SNOW or biome_type == RallyEnums.BiomeType.RUSSIAN_CITY:
		return clampf(smoothstep(0.55, 0.82, normal_y), 0.0, 1.0)
	if biome_type != RallyEnums.BiomeType.ALPINE_PASS and biome_type != RallyEnums.BiomeType.NIGHT_MOUNTAIN:
		return 0.0
	var alt_w: float = smoothstep(ALPINE_SNOWLINE_BASE_M, ALPINE_SNOWLINE_BASE_M + 22.0, world_y)
	# Steep cliffs (>42 deg) shed snow, exposing dark stratified rock faces
	var slope_hold: float = smoothstep(CLIFF_STRATA_COS_THRESHOLD - 0.08, CLIFF_STRATA_COS_THRESHOLD + 0.12, normal_y)
	return clampf(alt_w * slope_hold, 0.0, 1.0)


func sample_blended_terrain_height(
	world_pos: Vector3,
	lat: float,
	half_w: float,
	spline: RoadSplineGenerator,
	dist_m: float,
	elevation_scale_override: float = -1.0
) -> float:
	# Smoothly blend adjacent biome geological profiles over +-120m to prevent relief cliffs at biome borders.
	# Fast path: when all 5 lookahead samples share the same biome (95%+ of chunks & all single-biome tracks),
	# evaluate sample_terrain_height() ONCE instead of 5x — ~3x faster chunk generation on CPU & Android.
	var offsets: Array[float] = [-120.0, -60.0, 0.0, 60.0, 120.0]
	var weights: Array[float] = [0.12, 0.22, 0.32, 0.22, 0.12]
	var b0: RallyEnums.BiomeType = spline.sample_at_distance((dist_m + offsets[0]) if spline.closed_loop else maxf(dist_m + offsets[0], 0.0)).biome_id
	var all_same: bool = true
	var b_ids: Array[RallyEnums.BiomeType] = [b0]
	for i: int in range(1, offsets.size()):
		var sd: float = (dist_m + offsets[i]) if spline.closed_loop else maxf(dist_m + offsets[i], 0.0)
		var bi: RallyEnums.BiomeType = spline.sample_at_distance(sd).biome_id
		b_ids.append(bi)
		if bi != b0:
			all_same = false
	if all_same:
		return sample_terrain_height(world_pos, lat, half_w, _get_cached_biome_def(b0), elevation_scale_override)

	var h_sum: float = 0.0
	var w_sum: float = 0.0
	for i: int in range(offsets.size()):
		var b_def: BiomeDefinition = _get_cached_biome_def(b_ids[i])
		h_sum += sample_terrain_height(world_pos, lat, half_w, b_def, elevation_scale_override) * weights[i]
		w_sum += weights[i]
	return h_sum / maxf(w_sum, 0.001)


func build_chunk(chunk_index: int, spline: RoadSplineGenerator) -> TerrainChunkData:
	var data: TerrainChunkData = TerrainChunkData.new()
	data.chunk_index = chunk_index
	data.start_dist_m = float(chunk_index) * CHUNK_LENGTH_M
	data.end_dist_m = data.start_dist_m + CHUNK_LENGTH_M

	var samples: Array[SplineSample] = spline.get_samples_in_range(data.start_dist_m, data.end_dist_m)
	if samples.size() < 2:
		return data

	var mid_sample: SplineSample = samples[samples.size() / 2]
	data.biome_id = mid_sample.biome_id
	data.dominant_surface = mid_sample.surface_type

	var rows: int = samples.size()
	var cols: int = LATERAL_OFFSETS_M.size()
	data.rows = rows
	data.cols = cols

	var vert_count: int = rows * cols
	data.vertices.resize(vert_count)
	data.normals.resize(vert_count)
	data.tangents.resize(vert_count * 4)
	data.uvs.resize(vert_count)
	data.colors.resize(vert_count)

	var lookahead_offsets: Array[float] = [-120.0, -60.0, 0.0, 60.0, 120.0]
	var lookahead_weights: Array[float] = [0.12, 0.22, 0.32, 0.22, 0.12]
	for r: int in range(rows):
		var s: SplineSample = samples[r]
		var biome_def: BiomeDefinition = _get_cached_biome_def(s.biome_id)
		var blended_scale_m: float = get_blended_elevation_scale(spline, s.distance_m)
		# Hoist +-120m biome lookahead once per row (saves ~2,800 spline lookups per chunk)
		var row_b0: RallyEnums.BiomeType = spline.sample_at_distance((s.distance_m + lookahead_offsets[0]) if spline.closed_loop else maxf(s.distance_m + lookahead_offsets[0], 0.0)).biome_id
		var row_all_same: bool = true
		var row_b_defs: Array[BiomeDefinition] = [_get_cached_biome_def(row_b0)]
		for bi_i: int in range(1, lookahead_offsets.size()):
			var sd_r: float = (s.distance_m + lookahead_offsets[bi_i]) if spline.closed_loop else maxf(s.distance_m + lookahead_offsets[bi_i], 0.0)
			var bi_t: RallyEnums.BiomeType = spline.sample_at_distance(sd_r).biome_id
			row_b_defs.append(_get_cached_biome_def(bi_t))
			if bi_t != row_b0:
				row_all_same = false
		var half_w: float = s.road_half_width
		var valley_right: Vector3 = _compute_valley_right(spline, s.distance_m, s.right)

		for c: int in range(cols):
			var lat: float = LATERAL_OFFSETS_M[c]
			var abs_lat: float = absf(lat)
			# Blend from exact road right vector inside +-14m to smoothed valley right vector on outer hillsides
			# so tight corners never fold/self-intersect outer hillside collision triangles
			var rv_t: float = clampf((abs_lat - 14.0) / 36.0, 0.0, 1.0)
			var rv_smooth: float = rv_t * rv_t * (3.0 - 2.0 * rv_t)
			var eff_right: Vector3 = s.right.lerp(valley_right, rv_smooth).normalized()
			var base_pos: Vector3 = s.position + eff_right * lat

			# Compute carved roadbed, shoulder/ditch, and outer FBM terrain relief
			var y_offset: float = 0.0
			var road_w: float = 0.0
			var verge_w: float = 0.0
			var terrain_w: float = 0.0

			if abs_lat <= half_w:
				# Surface-aware rally road profile: crown, dual wheel ruts at +-1.15m, and subtle surface undulation
				var crown_t: float = 1.0 - (abs_lat / maxf(half_w, 0.5))
				var crown_h: float = 0.035
				var rut_amp: float = 0.015
				match s.surface_type:
					RallyEnums.SurfaceType.TARMAC:
						crown_h = 0.025
						rut_amp = 0.004
					RallyEnums.SurfaceType.GRAVEL:
						crown_h = 0.040
						rut_amp = 0.018
					RallyEnums.SurfaceType.SAND:
						crown_h = 0.032
						rut_amp = 0.024
					RallyEnums.SurfaceType.SNOW:
						crown_h = 0.050
						rut_amp = 0.026
					RallyEnums.SurfaceType.MUD:
						crown_h = 0.030
						rut_amp = 0.028
				var rut_depth: float = rut_amp * exp(-pow((abs_lat - 1.15) / 0.55, 2.0))
				var washboard: float = 0.0
				var wash_d: float = fposmod(s.distance_m, spline.loop_length_m) if spline.closed_loop else s.distance_m
				if wash_d > 30.0 and s.surface_type != RallyEnums.SurfaceType.TARMAC:
					washboard = sin(wash_d * 0.42 + abs_lat * 0.5) * 0.006
				y_offset = crown_h * crown_t * crown_t - rut_depth + washboard
				road_w = 1.0
			elif abs_lat <= half_w + SHOULDER_WIDTH_M:
				var sh_t: float = (abs_lat - half_w) / SHOULDER_WIDTH_M
				# Biome-specific outer catch berms (tall Nordic snowbanks, drifted sand berms, crisp alpine ditches)
				var is_outside: bool = (s.curvature > 0.004 and lat > 0.0) or (s.curvature < -0.004 and lat < 0.0)
				if is_outside:
					var curv_t: float = clampf((absf(s.curvature) - 0.004) / maxf(biome_def.max_curvature - 0.004, 0.005), 0.0, 1.0)
					var max_berm: float = 0.20
					match s.biome_id:
						RallyEnums.BiomeType.NORDIC_SNOW: max_berm = 0.38
						RallyEnums.BiomeType.DESERT_CANYON: max_berm = 0.26
						RallyEnums.BiomeType.ALPINE_PASS: max_berm = 0.12
					var berm_h: float = max_berm * curv_t
					y_offset = berm_h * sin(sh_t * PI) - 0.14 * sh_t * sh_t
				elif s.biome_id == RallyEnums.BiomeType.NORDIC_SNOW:
					y_offset = 0.16 * sin(sh_t * PI) - 0.08 * sh_t * sh_t
				else:
					var ditch_depth: float = 0.28 if s.biome_id == RallyEnums.BiomeType.ALPINE_PASS else 0.24
					y_offset = -ditch_depth * sin(sh_t * PI * 0.85)
				verge_w = 1.0
			else:
				var blend_t: float = clampf((abs_lat - (half_w + SHOULDER_WIDTH_M)) / BLEND_WIDTH_M, 0.0, 1.0)
				var smooth_t: float = blend_t * blend_t * (3.0 - 2.0 * blend_t)
				if row_all_same:
					y_offset = sample_terrain_height(base_pos, lat, half_w, row_b_defs[0], blended_scale_m)
				else:
					var rh_sum: float = 0.0
					for bi_j: int in range(lookahead_weights.size()):
						rh_sum += sample_terrain_height(base_pos, lat, half_w, row_b_defs[bi_j], blended_scale_m) * lookahead_weights[bi_j]
					y_offset = rh_sum
				# Level graded gravel service-park apron for rural start/finish precincts so
				# timing tower, service garage & grandstand sit cleanly without clipping valley cliffs.
				var is_city_b: bool = (
					s.biome_id == RallyEnums.BiomeType.NEW_YORK_CITY
					or s.biome_id == RallyEnums.BiomeType.DESERT_CITY
					or s.biome_id == RallyEnums.BiomeType.RUSSIAN_CITY
				)
				if not is_city_b and abs_lat <= 44.0:
					var dist_from_start: float = s.distance_m
					if spline.closed_loop and spline.loop_length_m > 0.0:
						var wd: float = fposmod(s.distance_m, spline.loop_length_m)
						dist_from_start = minf(wd, spline.loop_length_m - wd)
					if dist_from_start <= 72.0:
						var lon_pad: float = 1.0 - smoothstep(42.0, 72.0, dist_from_start)
						var lat_pad: float = 1.0 - smoothstep(24.0, 44.0, abs_lat)
						y_offset = lerpf(y_offset, -0.18, lon_pad * lat_pad)
				terrain_w = smooth_t
				verge_w = 1.0 - smooth_t

			var final_pos: Vector3 = base_pos + s.up * y_offset
			var idx: int = r * cols + c
			data.vertices[idx] = final_pos
			data.normals[idx] = s.up
			var t_ptr: int = idx * 4
			data.tangents[t_ptr] = s.right.x
			data.tangents[t_ptr + 1] = s.right.y
			data.tangents[t_ptr + 2] = s.right.z
			data.tangents[t_ptr + 3] = 1.0
			# UV in road-metric coordinates (x = lateral meters from centerline, y = longitudinal meters)
			data.uvs[idx] = Vector2(lat, s.distance_m)
			# Vertex color splat channels: R=roadbed, G=verge/shoulder, B=outer biome terrain, A=surface code normalized
			data.colors[idx] = Color(road_w, verge_w, terrain_w, float(int(s.surface_type)) / 10.0)

	# Build triangle indices & collision faces (Godot front-face winding is CW viewed from above)
	var quad_count: int = (rows - 1) * (cols - 1)
	data.indices.resize(quad_count * 6)
	data.collision_faces.resize(quad_count * 6)

	var ptr: int = 0
	for r: int in range(rows - 1):
		for c: int in range(cols - 1):
			var i00: int = r * cols + c
			var i10: int = (r + 1) * cols + c
			var i01: int = r * cols + (c + 1)
			var i11: int = (r + 1) * cols + (c + 1)

			data.indices[ptr] = i00
			data.indices[ptr + 1] = i10
			data.indices[ptr + 2] = i01
			data.indices[ptr + 3] = i01
			data.indices[ptr + 4] = i10
			data.indices[ptr + 5] = i11

			data.collision_faces[ptr] = data.vertices[i00]
			data.collision_faces[ptr + 1] = data.vertices[i10]
			data.collision_faces[ptr + 2] = data.vertices[i01]
			data.collision_faces[ptr + 3] = data.vertices[i01]
			data.collision_faces[ptr + 4] = data.vertices[i10]
			data.collision_faces[ptr + 5] = data.vertices[i11]
			ptr += 6

	_recompute_smooth_normals(data)
	return data


static func _compute_valley_right(spline: RoadSplineGenerator, dist_m: float, fallback_right: Vector3) -> Vector3:
	var accum: Vector3 = Vector3.ZERO
	for off_m: float in [-60.0, -40.0, -20.0, 0.0, 20.0, 40.0, 60.0]:
		var sd: float = (dist_m + off_m) if spline.closed_loop else maxf(dist_m + off_m, 0.0)
		var s_win: SplineSample = spline.sample_at_distance(sd)
		accum += Vector3(s_win.right.x, 0.0, s_win.right.z)
	if accum.length_squared() < 1e-6:
		return fallback_right
	return accum.normalized()


## Smoothly blends elevation_scale_m across biome boundaries over a symmetric longitudinal window
## so outer valley walls never exhibit abrupt height steps at biome transition seams.
static func get_blended_elevation_scale(spline: RoadSplineGenerator, dist_m: float) -> float:
	var offsets: Array[float] = [-120.0, -80.0, -40.0, 0.0, 40.0, 80.0, 120.0]
	var weights: Array[float] = [0.06, 0.12, 0.19, 0.26, 0.19, 0.12, 0.06]
	var total: float = 0.0
	for i: int in range(offsets.size()):
		var sd: float = (dist_m + offsets[i]) if spline.closed_loop else maxf(dist_m + offsets[i], 0.0)
		var s_win: SplineSample = spline.sample_at_distance(sd)
		var b_def: BiomeDefinition = BiomeDefinition.create_default(s_win.biome_id)
		total += b_def.elevation_scale_m * weights[i]
	return total


func _recompute_smooth_normals(data: TerrainChunkData) -> void:
	var v_count: int = data.vertices.size()
	var accum: Array[Vector3] = []
	accum.resize(v_count)
	for i: int in range(v_count):
		accum[i] = Vector3.ZERO

	var idx_count: int = data.indices.size()
	var k: int = 0
	while k + 2 < idx_count:
		var a: int = data.indices[k]
		var b: int = data.indices[k + 1]
		var c: int = data.indices[k + 2]
		var n: Vector3 = (data.vertices[b] - data.vertices[a]).cross(data.vertices[c] - data.vertices[a])
		if n.y < 0.0:
			n = -n
		accum[a] += n
		accum[b] += n
		accum[c] += n
		k += 3

	for i: int in range(v_count):
		var n_vec: Vector3 = accum[i]
		data.normals[i] = n_vec.normalized() if n_vec.length_squared() > 1e-6 else Vector3.UP


static func query_surface_at_position(
	world_pos: Vector3,
	spline: RoadSplineGenerator,
	hint_dist_m: float,
	wetness: float = 0.0
) -> SurfaceSample:
	var proj_d: float = spline.project_position_to_distance(world_pos, hint_dist_m)
	var s: SplineSample = spline.sample_at_distance(proj_d)
	var lat_dist: float = absf((world_pos - s.position).dot(s.right))
	var is_urban: bool = (
		s.biome_id == RallyEnums.BiomeType.NEW_YORK_CITY
		or s.biome_id == RallyEnums.BiomeType.DESERT_CITY
		or s.biome_id == RallyEnums.BiomeType.RUSSIAN_CITY
	)
	if lat_dist <= s.road_half_width:
		var road_st: RallyEnums.SurfaceType = RallyEnums.SurfaceType.TARMAC if is_urban else s.surface_type
		if road_st == RallyEnums.SurfaceType.TARMAC and wetness >= 0.35:
			road_st = RallyEnums.SurfaceType.WET_TARMAC
		elif road_st == RallyEnums.SurfaceType.SNOW and wetness >= 0.45:
			road_st = RallyEnums.SurfaceType.SLUSH
		return SurfacePhysicsTable.create_sample(road_st, wetness)
	if is_urban and lat_dist <= s.road_half_width + 4.6:
		# Paved concrete/stone urban sidewalk (zero raw dirt/sand touching urban curbs)
		return SurfacePhysicsTable.create_sample(
			RallyEnums.SurfaceType.WET_TARMAC if wetness >= 0.35 else RallyEnums.SurfaceType.TARMAC,
			wetness
		)
	if lat_dist <= s.road_half_width + SHOULDER_WIDTH_M:
		var verge_surface: RallyEnums.SurfaceType = RallyEnums.SurfaceType.GRAVEL
		match s.biome_id:
			RallyEnums.BiomeType.NORDIC_SNOW, RallyEnums.BiomeType.RUSSIAN_CITY:
				verge_surface = RallyEnums.SurfaceType.SNOW
			RallyEnums.BiomeType.DESERT_CANYON, RallyEnums.BiomeType.DESERT_CITY:
				verge_surface = RallyEnums.SurfaceType.SAND
			RallyEnums.BiomeType.VOLCANIC_ASH:
				verge_surface = RallyEnums.SurfaceType.VOLCANIC_ASH
			RallyEnums.BiomeType.SAVANNAH_DIRT:
				verge_surface = RallyEnums.SurfaceType.DIRT
			RallyEnums.BiomeType.TROPICAL_RAINFOREST:
				verge_surface = RallyEnums.SurfaceType.MUD
		return SurfacePhysicsTable.create_sample(verge_surface, wetness)
	var offroad_surface: RallyEnums.SurfaceType = RallyEnums.SurfaceType.GRASS
	match s.biome_id:
		RallyEnums.BiomeType.NORDIC_SNOW, RallyEnums.BiomeType.RUSSIAN_CITY:
			offroad_surface = RallyEnums.SurfaceType.SNOW
		RallyEnums.BiomeType.DESERT_CANYON, RallyEnums.BiomeType.DESERT_CITY:
			offroad_surface = RallyEnums.SurfaceType.SAND
		RallyEnums.BiomeType.VOLCANIC_ASH:
			offroad_surface = RallyEnums.SurfaceType.VOLCANIC_ASH
		RallyEnums.BiomeType.SAVANNAH_DIRT:
			offroad_surface = RallyEnums.SurfaceType.DIRT
		RallyEnums.BiomeType.TROPICAL_RAINFOREST:
			offroad_surface = RallyEnums.SurfaceType.MUD
	return SurfacePhysicsTable.create_sample(offroad_surface, wetness)
