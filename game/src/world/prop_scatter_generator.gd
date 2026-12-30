class_name PropScatterGenerator
extends RefCounted

const MIN_OBSTACLE_CLEARANCE_EXTRA_M: float = 3.8
const MAX_SCATTER_LATERAL_M: float = 64.0
const MAX_FOREST_LATERAL_M: float = 118.0
const CORNER_MARKER_CURVATURE_THRESHOLD: float = 0.011


## Portable, platform-independent 64-bit SplitMix64 seed derivation for deterministic chunk scattering.
static func derive_chunk_seed(world_seed: int, chunk_index: int, salt: int = 9173) -> int:
	# Signed 64-bit two's-complement equivalents of SplitMix64 constants (avoids GDScript hex_to_int overflow)
	var z: int = world_seed + (-7046029254386353131) # 0x9E3779B97F4A7C15
	z = (z ^ ((z >> 30) & 0x3FFFFFFFF)) * (-4658895280553007687) # 0xBF58476D1CE4E5B9
	z = z ^ (chunk_index * (-7723592293110705685)) # 0x94D049BB133111EB
	z = (z ^ ((z >> 27) & 0x1FFFFFFFFF)) * (-7723592293110705685)
	z = z ^ (salt * 0x517CC1B727220A95)
	z = z ^ ((z >> 31) & 0x1FFFFFFFF)
	return z & 0x7FFFFFFFFFFFFFFF


static func generate_for_chunk(
	chunk_data: TerrainChunkData,
	spline: RoadSplineGenerator,
	world_seed: int
) -> PropScatterData:
	var out: PropScatterData = PropScatterData.new()
	out.chunk_index = chunk_data.chunk_index
	out.biome_id = chunk_data.biome_id

	if chunk_data.rows < 2 or chunk_data.cols < 2:
		return out

	var profile: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(chunk_data.biome_id)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = derive_chunk_seed(world_seed, chunk_data.chunk_index, 9173)

	# ADR-003: Exclude 100% of rural forest/canyon scatter (pines, dark boulders, cliffs, logs, ferns,
	# loose pebbles, white rally bollards) inside urban city biomes. Keep only outer-corner safety barriers.
	var is_city: bool = (
		chunk_data.biome_id == RallyEnums.BiomeType.NEW_YORK_CITY
		or chunk_data.biome_id == RallyEnums.BiomeType.DESERT_CITY
		or chunk_data.biome_id == RallyEnums.BiomeType.RUSSIAN_CITY
	)
	if is_city:
		var city_marker_d: float = chunk_data.start_dist_m + 8.0
		while city_marker_d < chunk_data.end_dist_m:
			var cs: SplineSample = spline.sample_at_distance(city_marker_d)
			if absf(cs.curvature) >= CORNER_MARKER_CURVATURE_THRESHOLD:
				var c_side: float = 1.0 if cs.curvature > 0.0 else -1.0
				var c_lat: float = c_side * (cs.road_half_width + 1.15)
				var c_pos: Vector3 = _sample_chunk_surface(chunk_data, city_marker_d, c_lat, cs)
				var c_basis: Basis = Basis.looking_at(-cs.forward, Vector3.UP)
				out.marker_transforms.append(Transform3D(c_basis, c_pos))
			city_marker_d += 14.0
		var city_guard_d: float = chunk_data.start_dist_m + 1.6
		while city_guard_d < chunk_data.end_dist_m:
			var csg: SplineSample = spline.sample_at_distance(city_guard_d)
			if absf(csg.curvature) >= CORNER_MARKER_CURVATURE_THRESHOLD:
				var cg_side: float = 1.0 if csg.curvature > 0.0 else -1.0
				var cg_lat: float = cg_side * (csg.road_half_width + 0.95)
				var cg_pos: Vector3 = _sample_chunk_surface(chunk_data, city_guard_d, cg_lat, csg)
				var cg_fwd: Vector3 = csg.forward if cg_side > 0.0 else -csg.forward
				out.guardrail_transforms.append(Transform3D(Basis.looking_at(cg_fwd, Vector3.UP), cg_pos))
			city_guard_d += 3.2
		return out

	# 1. Scatter trees in natural organic groves + solitary saplings (slope-aware, strict clearance corridor)
	var grove_count: int = 4 if chunk_data.biome_id == RallyEnums.BiomeType.FOREST_GRAVEL else (3 if chunk_data.biome_id != RallyEnums.BiomeType.DESERT_CANYON else 2)
	var grove_centers: Array[Vector2] = [] # x = dist_m, y = lateral_m
	for _g: int in range(grove_count):
		var gd: float = rng.randf_range(chunk_data.start_dist_m + 6.0, chunk_data.end_dist_m - 6.0)
		var gs: SplineSample = spline.sample_at_distance(gd)
		var g_side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var g_min_extra: float = 1.6 if chunk_data.biome_id == RallyEnums.BiomeType.TROPICAL_RAINFOREST else 5.0
		var g_min_lat: float = gs.road_half_width + MIN_OBSTACLE_CLEARANCE_EXTRA_M + g_min_extra
		var g_max_lat: float = 48.0 if chunk_data.biome_id == RallyEnums.BiomeType.TROPICAL_RAINFOREST else (MAX_FOREST_LATERAL_M - 16.0)
		var g_lat: float = g_side * rng.randf_range(g_min_lat, g_max_lat)
		grove_centers.append(Vector2(gd, g_lat))

	# Track spatial positions for minimum-distance overlap rejection across trees, rocks, and cliffs
	var placed_tree_xz: Array[Vector2] = []
	var placed_rock_xz: Array[Vector2] = []

	for _t: int in range(profile.tree_density_per_100m):
		var dist_m: float = 0.0
		var lat: float = 0.0
		var sample: SplineSample = null
		var pos: Vector3 = Vector3.ZERO
		var in_grove: bool = (not grove_centers.is_empty() and rng.randf() < 0.72)
		var radial_factor: float = 1.0
		var valid_spot: bool = false

		for _attempt: int in range(5):
			if in_grove:
				var gc: Vector2 = grove_centers[rng.randi_range(0, grove_centers.size() - 1)]
				var ang: float = rng.randf_range(0.0, TAU)
				var rad: float = sqrt(rng.randf()) * 16.0
				dist_m = clampf(gc.x + cos(ang) * rad, chunk_data.start_dist_m, chunk_data.end_dist_m)
				sample = spline.sample_at_distance(dist_m)
				var min_lat_g: float = sample.road_half_width + MIN_OBSTACLE_CLEARANCE_EXTRA_M + 1.2
				var raw_lat: float = gc.y + sin(ang) * rad
				var sign_g: float = -1.0 if raw_lat < 0.0 else 1.0
				lat = sign_g * clampf(absf(raw_lat), min_lat_g, MAX_FOREST_LATERAL_M)
				radial_factor = clampf(1.0 - (rad / 16.0), 0.0, 1.0)
			else:
				dist_m = rng.randf_range(chunk_data.start_dist_m, chunk_data.end_dist_m)
				sample = spline.sample_at_distance(dist_m)
				var min_lat: float = sample.road_half_width + MIN_OBSTACLE_CLEARANCE_EXTRA_M
				var side: float = -1.0 if rng.randf() < 0.5 else 1.0
				lat = side * rng.randf_range(min_lat + 1.2, MAX_FOREST_LATERAL_M)
				radial_factor = 0.45

			pos = _sample_chunk_surface(chunk_data, dist_m, lat, sample)
			var ny: float = _estimate_surface_normal_y(chunk_data, dist_m, lat)
			# Avoid planting trees on ultra-steep cliff faces or overlapping another tree trunk
			if ny >= 0.72 and _has_min_clearance(placed_tree_xz, Vector2(pos.x, pos.z), 3.4):
				valid_spot = true
				break

		if not valid_spot:
			continue
		placed_tree_xz.append(Vector2(pos.x, pos.z))

		# Mature taller trees cluster near grove interiors; saplings taper toward edges
		var base_sc: float = rng.randf_range(profile.tree_scale_range.x, profile.tree_scale_range.y)
		var height_bias: float = lerpf(0.86, 1.12, radial_factor) if in_grove else rng.randf_range(0.82, 1.04)
		var sc: float = clampf(base_sc * lerpf(0.92, 1.08, radial_factor), profile.tree_scale_range.x, profile.tree_scale_range.y)
		var yaw: float = rng.randf_range(0.0, TAU)
		var lean: Vector3 = Vector3(rng.randf_range(-0.04, 0.04), yaw, rng.randf_range(-0.04, 0.04))
		var xf: Transform3D = Transform3D(Basis.from_euler(lean).scaled(Vector3(sc, sc * height_bias, sc)), pos)
		out.tree_transforms.append(xf)

	# 2. Scatter sculpted angular boulders outside clearance corridor (embedded cleanly into slope, non-overlapping)
	for _r: int in range(profile.rock_density_per_100m):
		var dist_m: float = 0.0
		var lat: float = 0.0
		var sample: SplineSample = null
		var pos: Vector3 = Vector3.ZERO
		var rock_ok: bool = false
		for _ra: int in range(4):
			dist_m = rng.randf_range(chunk_data.start_dist_m, chunk_data.end_dist_m)
			sample = spline.sample_at_distance(dist_m)
			var min_lat: float = sample.road_half_width + MIN_OBSTACLE_CLEARANCE_EXTRA_M
			var side: float = -1.0 if rng.randf() < 0.5 else 1.0
			lat = side * rng.randf_range(min_lat, MAX_SCATTER_LATERAL_M)
			pos = _sample_chunk_surface(chunk_data, dist_m, lat, sample)
			if _has_min_clearance(placed_rock_xz, Vector2(pos.x, pos.z), 2.8) and _has_min_clearance(placed_tree_xz, Vector2(pos.x, pos.z), 2.2):
				rock_ok = true
				break
		if not rock_ok:
			continue
		placed_rock_xz.append(Vector2(pos.x, pos.z))
		var sc: float = rng.randf_range(profile.rock_scale_range.x, profile.rock_scale_range.y)
		var rock_ny: float = _estimate_surface_normal_y(chunk_data, dist_m, lat)
		var rock_sink: float = (0.14 + clampf(1.0 - rock_ny, 0.0, 0.55) * 0.85) * sc
		var rot: Vector3 = Vector3(rng.randf_range(-0.22, 0.22), rng.randf_range(0.0, TAU), rng.randf_range(-0.22, 0.22))
		var xf: Transform3D = Transform3D(Basis.from_euler(rot).scaled(Vector3(sc, sc * 0.85, sc)), pos - Vector3(0.0, rock_sink, 0.0))
		out.rock_transforms.append(xf)

	# 2b. Scatter large stratified cliff outcrops along upper ridged valley walls (40..124m)
	var cliff_count: int = 8 if chunk_data.biome_id == RallyEnums.BiomeType.ALPINE_PASS or chunk_data.biome_id == RallyEnums.BiomeType.DESERT_CANYON else 5
	for _cl: int in range(cliff_count):
		var dist_m: float = rng.randf_range(chunk_data.start_dist_m, chunk_data.end_dist_m)
		var sample: SplineSample = spline.sample_at_distance(dist_m)
		var side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var lat: float = side * rng.randf_range(40.0, 124.0)
		var pos: Vector3 = _sample_chunk_surface(chunk_data, dist_m, lat, sample)
		var sc_w: float = rng.randf_range(1.8, 3.6)
		var sc_h: float = rng.randf_range(1.5, 3.4)
		var rot: Vector3 = Vector3(rng.randf_range(-0.10, 0.10), rng.randf_range(0.0, TAU), rng.randf_range(-0.10, 0.10))
		out.cliff_transforms.append(Transform3D(Basis.from_euler(rot).scaled(Vector3(sc_w, sc_h, sc_w)), pos - Vector3(0.0, 0.8 * sc_h, 0.0)))

	# 3. Scatter lush roadside shrubs & undergrowth (clustered near tree groves + verge floor)
	# Exclude green shrubs on barren volcanic ash calderas (matching tree_density_per_100m = 0).
	var shrub_count: int = 0 if chunk_data.biome_id == RallyEnums.BiomeType.VOLCANIC_ASH else maxi(int(float(profile.tree_density_per_100m) * 1.4), 12)
	for _sh: int in range(shrub_count):
		var dist_m: float = 0.0
		var lat: float = 0.0
		var sample: SplineSample = null
		if not grove_centers.is_empty() and rng.randf() < 0.55:
			var gc_s: Vector2 = grove_centers[rng.randi_range(0, grove_centers.size() - 1)]
			var ang_s: float = rng.randf_range(0.0, TAU)
			var rad_s: float = sqrt(rng.randf()) * 14.0
			dist_m = clampf(gc_s.x + cos(ang_s) * rad_s, chunk_data.start_dist_m, chunk_data.end_dist_m)
			sample = spline.sample_at_distance(dist_m)
			var raw_s: float = gc_s.y + sin(ang_s) * rad_s
			var sign_s: float = -1.0 if raw_s < 0.0 else 1.0
			lat = sign_s * clampf(absf(raw_s), sample.road_half_width + 1.6, 56.0)
		else:
			dist_m = rng.randf_range(chunk_data.start_dist_m, chunk_data.end_dist_m)
			sample = spline.sample_at_distance(dist_m)
			var side: float = -1.0 if rng.randf() < 0.5 else 1.0
			lat = side * rng.randf_range(sample.road_half_width + 1.6, 38.0)
		var pos: Vector3 = _sample_chunk_surface(chunk_data, dist_m, lat, sample)
		var sc: float = rng.randf_range(0.65, 1.45)
		var sh_ny: float = _estimate_surface_normal_y(chunk_data, dist_m, lat)
		var sh_sink: float = clampf(1.0 - sh_ny, 0.0, 0.5) * 0.35 * sc
		var yaw: float = rng.randf_range(0.0, TAU)
		out.shrub_transforms.append(Transform3D(Basis.from_euler(Vector3(0.0, yaw, 0.0)).scaled(Vector3(sc, sc, sc)), pos - Vector3(0.0, sh_sink, 0.0)))

	# 4. Place rally corner chevron markers (curvature-scaled spacing) & W-beam guardrails on outside of sharp bends
	var marker_dist: float = chunk_data.start_dist_m + rng.randf_range(4.0, 12.0)
	while marker_dist < chunk_data.end_dist_m:
		var s: SplineSample = spline.sample_at_distance(marker_dist)
		var curv_abs: float = absf(s.curvature)
		if curv_abs >= CORNER_MARKER_CURVATURE_THRESHOLD:
			# Positive curvature turns left -> outside edge is right (+1), negative -> left (-1)
			var outside_side: float = 1.0 if s.curvature > 0.0 else -1.0
			var lat: float = outside_side * (s.road_half_width + 1.3)
			var pos: Vector3 = _sample_chunk_surface(chunk_data, marker_dist, lat, s)
			var basis: Basis = Basis.looking_at(-s.forward, Vector3.UP)
			out.marker_transforms.append(Transform3D(basis, pos))
			marker_dist += clampf(24.0 - curv_abs * 420.0, 11.0, 20.0)
		else:
			marker_dist += 14.0

	var guard_dist: float = chunk_data.start_dist_m + 1.6
	while guard_dist < chunk_data.end_dist_m:
		var sg: SplineSample = spline.sample_at_distance(guard_dist)
		if absf(sg.curvature) >= CORNER_MARKER_CURVATURE_THRESHOLD:
			var out_side: float = 1.0 if sg.curvature > 0.0 else -1.0
			var g_lat: float = out_side * (sg.road_half_width + 1.05)
			var g_pos: Vector3 = _sample_chunk_surface(chunk_data, guard_dist, g_lat, sg)
			var g_fwd: Vector3 = sg.forward if out_side > 0.0 else -sg.forward
			var g_basis: Basis = Basis.looking_at(g_fwd, Vector3.UP)
			out.guardrail_transforms.append(Transform3D(g_basis, g_pos))
		guard_dist += 3.2

	# 5. Place biome-appropriate roadside delineator bollards with jittered natural spacing
	var bol_min_step: float = 22.0
	var bol_max_step: float = 38.0
	match chunk_data.biome_id:
		RallyEnums.BiomeType.NORDIC_SNOW:
			bol_min_step = 18.0
			bol_max_step = 32.0
		RallyEnums.BiomeType.DESERT_CANYON:
			bol_min_step = 42.0
			bol_max_step = 76.0
		RallyEnums.BiomeType.ALPINE_PASS:
			bol_min_step = 20.0
			bol_max_step = 34.0
	var bol_dist: float = chunk_data.start_dist_m + rng.randf_range(6.0, bol_min_step)
	while bol_dist < chunk_data.end_dist_m:
		var sb: SplineSample = spline.sample_at_distance(bol_dist)
		for b_side: float in [-1.0, 1.0]:
			var b_lat: float = b_side * (sb.road_half_width + rng.randf_range(0.80, 1.05))
			var b_pos: Vector3 = _sample_chunk_surface(chunk_data, bol_dist, b_lat, sb)
			var b_tilt: Vector3 = Vector3(rng.randf_range(-0.03, 0.03), 0.0, rng.randf_range(-0.03, 0.03))
			var b_basis: Basis = Basis.looking_at(-sb.forward, Vector3.UP) * Basis.from_euler(b_tilt)
			out.bollard_transforms.append(Transform3D(b_basis, b_pos))
		bol_dist += rng.randf_range(bol_min_step, bol_max_step)

	# 6. Scatter close-range loose gravel/pebble clusters along road shoulders & berms
	var pebble_count: int = 44 if (chunk_data.biome_id == RallyEnums.BiomeType.FOREST_GRAVEL or chunk_data.biome_id == RallyEnums.BiomeType.DESERT_CANYON) else 24
	for _pb: int in range(pebble_count):
		var dist_m: float = rng.randf_range(chunk_data.start_dist_m, chunk_data.end_dist_m)
		var sp: SplineSample = spline.sample_at_distance(dist_m)
		var p_side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var p_lat: float = p_side * rng.randf_range(sp.road_half_width - 0.25, sp.road_half_width + 2.6)
		var p_pos: Vector3 = _sample_chunk_surface(chunk_data, dist_m, p_lat, sp)
		var p_sc: float = rng.randf_range(0.75, 1.85)
		var p_yaw: float = rng.randf_range(0.0, TAU)
		out.pebble_transforms.append(Transform3D(Basis.from_euler(Vector3(0.0, p_yaw, 0.0)).scaled(Vector3(p_sc, p_sc, p_sc)), p_pos))

	# 7. Scatter fallen timber/branch debris along drainage ditches and verge slopes
	var debris_count: int = 3 if chunk_data.biome_id == RallyEnums.BiomeType.DESERT_CANYON else 12
	for _db: int in range(debris_count):
		var d_m: float = rng.randf_range(chunk_data.start_dist_m, chunk_data.end_dist_m)
		var sd: SplineSample = spline.sample_at_distance(d_m)
		var d_side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var d_lat: float = d_side * rng.randf_range(sd.road_half_width + 2.4, 16.5)
		var d_pos: Vector3 = _sample_chunk_surface(chunk_data, d_m, d_lat, sd)
		var d_sc: float = rng.randf_range(0.75, 1.55)
		var d_rot: Vector3 = Vector3(rng.randf_range(-0.08, 0.08), rng.randf_range(0.0, TAU), rng.randf_range(-0.12, 0.12))
		out.debris_transforms.append(Transform3D(Basis.from_euler(d_rot).scaled(Vector3(d_sc, d_sc, d_sc)), d_pos))

	# 8. Scatter real CC0 photogrammetry fern clumps (fern_02_1k.gltf) along forest verges & understory
	var fern_count: int = 0
	match chunk_data.biome_id:
		RallyEnums.BiomeType.FOREST_GRAVEL:
			fern_count = 32
		RallyEnums.BiomeType.TROPICAL_RAINFOREST:
			fern_count = 48
		RallyEnums.BiomeType.ALPINE_PASS:
			fern_count = 10
		RallyEnums.BiomeType.NORDIC_SNOW:
			fern_count = 0
		_:
			fern_count = 0
	for _fn: int in range(fern_count):
		var f_m: float = rng.randf_range(chunk_data.start_dist_m, chunk_data.end_dist_m)
		var sf: SplineSample = spline.sample_at_distance(f_m)
		var f_side: float = -1.0 if rng.randf() < 0.5 else 1.0
		var f_lat: float = f_side * rng.randf_range(sf.road_half_width + 2.2, 34.0)
		var f_pos: Vector3 = _sample_chunk_surface(chunk_data, f_m, f_lat, sf)
		var f_sc: float = rng.randf_range(0.75, 1.45)
		var f_yaw: float = rng.randf_range(0.0, TAU)
		out.fern_transforms.append(Transform3D(Basis.from_euler(Vector3(0.0, f_yaw, 0.0)).scaled(Vector3(f_sc, f_sc, f_sc)), f_pos))

	# 9. Track-specific landmark arches: NEVER repeat on fixed chunk % 5 intervals.
	# Closed-loop circuits receive a unique Start/Finish gantry at chunk 0; otherwise stone portal
	# arches appear sparingly on biome-appropriate scenic stretches with deterministic non-periodic hashing.
	var place_arch: bool = false
	var arch_dist: float = chunk_data.start_dist_m + rng.randf_range(22.0, 78.0)
	if spline.closed_loop and chunk_data.chunk_index == 0:
		place_arch = true
		arch_dist = 2.0
	elif chunk_data.chunk_index >= 3:
		var biome_supports_stone_arch: bool = (
			chunk_data.biome_id == RallyEnums.BiomeType.ALPINE_PASS
			or chunk_data.biome_id == RallyEnums.BiomeType.FOREST_GRAVEL
			or chunk_data.biome_id == RallyEnums.BiomeType.COASTAL_CLIFF
			or chunk_data.biome_id == RallyEnums.BiomeType.AUTUMN_HIGHLAND
		)
		if biome_supports_stone_arch:
			var prev_hash: int = derive_chunk_seed(world_seed, chunk_data.chunk_index - 1, 4417) % 100
			var cur_hash: int = derive_chunk_seed(world_seed, chunk_data.chunk_index, 4417) % 100
			if cur_hash < 11 and prev_hash >= 11:
				place_arch = true

	if place_arch:
		var sa: SplineSample = spline.sample_at_distance(arch_dist)
		var flat_fwd: Vector3 = Vector3(sa.forward.x, 0.0, sa.forward.z)
		if flat_fwd.length_squared() < 0.001:
			flat_fwd = Vector3.FORWARD
		else:
			flat_fwd = flat_fwd.normalized()
		var arch_sc: float = rng.randf_range(0.95, 1.12) if chunk_data.chunk_index > 0 else 1.04
		var arch_basis: Basis = Basis.looking_at(flat_fwd, Vector3.UP).scaled(Vector3(arch_sc, rng.randf_range(0.94, 1.08), 1.0))
		out.arch_transforms.append(Transform3D(arch_basis, sa.position))

	return out


static func _has_min_clearance(existing: Array[Vector2], candidate: Vector2, min_dist_m: float) -> bool:
	var min_sq: float = min_dist_m * min_dist_m
	for p: Vector2 in existing:
		if p.distance_squared_to(candidate) < min_sq:
			return false
	return true


static func _sample_chunk_surface(
	chunk_data: TerrainChunkData,
	dist_m: float,
	lateral_m: float,
	fallback_sample: SplineSample
) -> Vector3:
	var row_f: float = clampf(
		(dist_m - chunk_data.start_dist_m) / maxf(chunk_data.end_dist_m - chunk_data.start_dist_m, 1.0) * float(chunk_data.rows - 1),
		0.0,
		float(chunk_data.rows - 1)
	)
	var r0: int = int(floor(row_f))
	var r1: int = mini(r0 + 1, chunk_data.rows - 1)
	var rt: float = row_f - float(r0)

	var offsets: Array[float] = TerrainChunkBuilder.LATERAL_OFFSETS_M
	var c0: int = 0
	var c1: int = offsets.size() - 1
	var ct: float = 0.0
	for c: int in range(offsets.size() - 1):
		if lateral_m >= offsets[c] and lateral_m <= offsets[c + 1]:
			c0 = c
			c1 = c + 1
			ct = (lateral_m - offsets[c0]) / maxf(offsets[c1] - offsets[c0], 0.01)
			break

	var cols: int = chunk_data.cols
	var v00: Vector3 = chunk_data.vertices[r0 * cols + c0]
	var v01: Vector3 = chunk_data.vertices[r0 * cols + c1]
	var v10: Vector3 = chunk_data.vertices[r1 * cols + c0]
	var v11: Vector3 = chunk_data.vertices[r1 * cols + c1]

	var top: Vector3 = v00.lerp(v01, ct)
	var bot: Vector3 = v10.lerp(v11, ct)
	var pos: Vector3 = top.lerp(bot, rt)
	if is_nan(pos.y):
		return fallback_sample.position + fallback_sample.right * lateral_m
	return pos


static func _estimate_surface_normal_y(
	chunk_data: TerrainChunkData,
	dist_m: float,
	lateral_m: float
) -> float:
	if chunk_data.normals.is_empty():
		return 1.0
	var row_f: float = clampf(
		(dist_m - chunk_data.start_dist_m) / maxf(chunk_data.end_dist_m - chunk_data.start_dist_m, 1.0) * float(chunk_data.rows - 1),
		0.0,
		float(chunk_data.rows - 1)
	)
	var r: int = clampi(int(round(row_f)), 0, chunk_data.rows - 1)
	var offsets: Array[float] = TerrainChunkBuilder.LATERAL_OFFSETS_M
	var best_c: int = 0
	var best_d: float = INF
	for c: int in range(offsets.size()):
		var d: float = absf(lateral_m - offsets[c])
		if d < best_d:
			best_d = d
			best_c = c
	var idx: int = r * chunk_data.cols + best_c
	if idx < 0 or idx >= chunk_data.normals.size():
		return 1.0
	return chunk_data.normals[idx].y
