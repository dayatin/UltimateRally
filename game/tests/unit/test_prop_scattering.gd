extends RefCounted


func test_prop_roadbed_clearance_guarantee() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(4040)
	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(4040)

	for chunk_idx: int in range(6):
		var chunk: TerrainChunkData = builder.build_chunk(chunk_idx, spline)
		var props: PropScatterData = PropScatterGenerator.generate_for_chunk(chunk, spline, 4040)
		var all_obstacles: Array[Transform3D] = []
		all_obstacles.append_array(props.tree_transforms)
		all_obstacles.append_array(props.rock_transforms)

		for xf: Transform3D in all_obstacles:
			var proj_d: float = spline.project_position_to_distance(xf.origin, chunk.start_dist_m + 50.0, 90.0)
			var s: SplineSample = spline.sample_at_distance(proj_d)
			var lat_dist: float = absf((xf.origin - s.position).dot(s.right))
			if lat_dist < s.road_half_width + 3.0:
				return "Obstacle violated road clearance (lat=%.2fm < %.2fm) in chunk %d" % [lat_dist, s.road_half_width + 3.0, chunk_idx]
	return ""


func test_prop_scatter_determinism_and_multimesh_batching() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(9001)
	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(9001)
	var chunk: TerrainChunkData = builder.build_chunk(1, spline)

	var p_a: PropScatterData = PropScatterGenerator.generate_for_chunk(chunk, spline, 9001)
	var p_b: PropScatterData = PropScatterGenerator.generate_for_chunk(chunk, spline, 9001)
	if p_a.total_instance_count() == 0:
		return "Expected non-zero props in chunk"
	if p_a.tree_transforms.size() != p_b.tree_transforms.size() or not p_a.tree_transforms[0].origin.is_equal_approx(p_b.tree_transforms[0].origin):
		return "Prop scattering is not deterministic for identical seed"

	var profile: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(chunk.biome_id)
	var mmis: Array[MultiMeshInstance3D] = p_a.build_multimesh_instances(profile)
	var count: int = mmis.size()
	for node: MultiMeshInstance3D in mmis:
		node.free()
	if count == 0 or count > 10:
		return "Expected 1..10 batched MultiMeshInstance3D nodes per chunk, got %d" % count
	return ""


func test_biome_visual_profiles_are_distinct() -> String:
	var forest: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.FOREST_GRAVEL)
	var snow: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.NORDIC_SNOW)
	var desert: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.DESERT_CANYON)
	if forest.terrain_color.is_equal_approx(snow.terrain_color) or desert.tree_density_per_100m >= forest.tree_density_per_100m:
		return "Biome visual profiles lack expected visual/density differentiation"
	return ""


func test_object_placement_scale_and_density_across_biomes() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(2026)
	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(2026)

	# Forest (chunk 0), Alpine (chunk 15), Desert (chunk 30), Nordic Snow (chunk 45)
	var counts: Dictionary = {}
	for cid: int in [0, 15, 30, 45]:
		var chunk: TerrainChunkData = builder.build_chunk(cid, spline)
		var props: PropScatterData = PropScatterGenerator.generate_for_chunk(chunk, spline, 2026)
		counts[chunk.biome_id] = props

		for xf: Transform3D in props.tree_transforms:
			var sc: float = xf.basis.get_scale().x
			if sc < 0.70 or sc > 2.0:
				return "Tree scale out of bounds (%.2f) in chunk %d" % [sc, cid]
			if not is_finite(xf.origin.y):
				return "Non-finite tree origin in chunk %d" % cid

		for xf: Transform3D in props.rock_transforms:
			var sc: float = xf.basis.get_scale().x
			if sc < 0.40 or sc > 2.8:
				return "Rock scale out of bounds (%.2f) in chunk %d" % [sc, cid]

		for xf: Transform3D in props.cliff_transforms:
			var sc: float = xf.basis.get_scale().x
			if sc < 1.4 or sc > 4.0:
				return "Cliff scale out of bounds (%.2f) in chunk %d" % [sc, cid]
			var d_c: float = spline.project_position_to_distance(xf.origin, chunk.start_dist_m + 50.0, 90.0)
			var sc_s: SplineSample = spline.sample_at_distance(d_c)
			var lat_c: float = absf((xf.origin - sc_s.position).dot(sc_s.right))
			if lat_c < 20.0:
				return "Cliff outcrop encroached near roadbed (lat=%.1fm) in chunk %d" % [lat_c, cid]

		for xf: Transform3D in props.bollard_transforms:
			var d_b: float = spline.project_position_to_distance(xf.origin, chunk.start_dist_m + 50.0, 90.0)
			var sb: SplineSample = spline.sample_at_distance(d_b)
			var lat_b: float = absf((xf.origin - sb.position).dot(sb.right))
			if lat_b < sb.road_half_width + 0.4 or lat_b > sb.road_half_width + 2.2:
				return "Roadside bollard misaligned (lat=%.2fm, half_w=%.2fm) in chunk %d" % [lat_b, sb.road_half_width, cid]

	var forest_p: PropScatterData = counts[RallyEnums.BiomeType.FOREST_GRAVEL] as PropScatterData
	var alpine_p: PropScatterData = counts[RallyEnums.BiomeType.ALPINE_PASS] as PropScatterData
	var desert_p: PropScatterData = counts[RallyEnums.BiomeType.DESERT_CANYON] as PropScatterData
	if not (forest_p.tree_transforms.size() > alpine_p.tree_transforms.size() and alpine_p.tree_transforms.size() > desert_p.tree_transforms.size()):
		return "Tree density ordering invalid (forest=%d, alpine=%d, desert=%d)" % [
			forest_p.tree_transforms.size(), alpine_p.tree_transforms.size(), desert_p.tree_transforms.size()
		]
	if desert_p.cliff_transforms.size() <= forest_p.cliff_transforms.size():
		return "Expected more cliff outcrops in Desert Canyon (%d) than Forest Gravel (%d)" % [
			desert_p.cliff_transforms.size(), forest_p.cliff_transforms.size()
		]
	return ""


func test_vegetation_wind_sway_shader_material() -> String:
	var forest: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.FOREST_GRAVEL)
	var tree_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_tree_mesh(forest)
	var fern_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_fern_mesh(forest)
	var tree_mat: ShaderMaterial = tree_mesh.surface_get_material(1) as ShaderMaterial
	var fern_mat: ShaderMaterial = fern_mesh.surface_get_material(0) as ShaderMaterial if fern_mesh != null else null
	if tree_mat == null or tree_mat.shader == null:
		return "Expected foliage_wind ShaderMaterial on conifer canopy surface"
	if float(tree_mat.get_shader_parameter("wind_strength")) <= 0.0:
		return "Tree wind_strength must be positive"
	if fern_mat != null and float(fern_mat.get_shader_parameter("wind_strength")) <= 0.0:
		return "Fern wind_strength must be positive"
	return ""


func test_foliage_weather_wind_and_vehicle_wake_interaction() -> String:
	var forest: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.FOREST_GRAVEL)
	var tree_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_tree_mesh(forest)
	var mat: ShaderMaterial = tree_mesh.surface_get_material(1) as ShaderMaterial
	if mat == null:
		return "Expected foliage_wind ShaderMaterial"

	EnvironmentPropMeshBuilder.update_foliage_interactions(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 0.0), 0.0)
	var calm_ws: float = float(mat.get_shader_parameter("wind_strength"))
	var idle_wake: float = float(mat.get_shader_parameter("wake_strength"))

	EnvironmentPropMeshBuilder.update_foliage_interactions(Vector3(11.0, 0.0, 5.0), Vector3(12.0, 1.0, -34.0), 28.0)
	var storm_ws: float = float(mat.get_shader_parameter("wind_strength"))
	var fast_wake: float = float(mat.get_shader_parameter("wake_strength"))
	var wake_pos: Vector3 = mat.get_shader_parameter("wake_origin") as Vector3

	if storm_ws <= calm_ws or fast_wake <= idle_wake or not wake_pos.is_equal_approx(Vector3(12.0, 1.0, -34.0)):
		return "Foliage weather/wake uniforms failed to update (ws=%.3f->%.3f, wake=%.2f->%.2f)" % [calm_ws, storm_ws, idle_wake, fast_wake]
	return ""


func test_biome_specific_vegetation_meshes_and_ferns() -> String:
	var forest: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.FOREST_GRAVEL)
	var desert: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.DESERT_CANYON)
	var snow: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.NORDIC_SNOW)

	var forest_tree: ArrayMesh = EnvironmentPropMeshBuilder.get_tree_mesh(forest)
	var desert_tree: ArrayMesh = EnvironmentPropMeshBuilder.get_tree_mesh(desert)
	if forest_tree.get_surface_count() != 2:
		return "Expected 2-surface conifer mesh in FOREST_GRAVEL"
	if desert_tree.get_surface_count() != 1:
		return "Expected 1-surface desert cactus mesh in DESERT_CANYON, got %d" % desert_tree.get_surface_count()

	var snow_shrub: ArrayMesh = EnvironmentPropMeshBuilder.get_shrub_mesh(snow)
	var snow_shrub_mat: ShaderMaterial = snow_shrub.surface_get_material(0) as ShaderMaterial
	if snow_shrub_mat == null or snow_shrub_mat.shader == null or not snow_shrub_mat.shader.resource_path.ends_with("foliage_wind.gdshader"):
		return "Expected foliage_wind.gdshader alpha-scissor ground vegetation cards in NORDIC_SNOW"
	var snow_tint: Color = snow_shrub_mat.get_shader_parameter("albedo_tint") as Color
	if snow_tint.b < 0.75:
		return "Expected frost-tinted shrub card albedo_tint in NORDIC_SNOW"
	var snow_verts: int = (snow_shrub.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	if snow_verts > 48:
		return "Expected lightweight alpha-scissor grass/scrub cards (<=48 verts, zero moss pillow blobs), got %d" % snow_verts

	var spline: RoadSplineGenerator = RoadSplineGenerator.new(2026)
	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(2026)
	var snow_chunk: TerrainChunkData = builder.build_chunk(45, spline)
	var snow_props: PropScatterData = PropScatterGenerator.generate_for_chunk(snow_chunk, spline, 2026)
	if not snow_props.fern_transforms.is_empty():
		return "Expected 0 ferns in NORDIC_SNOW, got %d" % snow_props.fern_transforms.size()
	return ""


func test_no_fixed_interval_portal_arches_and_min_prop_spacing() -> String:
	var snow_b: BiomeDefinition = BiomeDefinition.create_default(RallyEnums.BiomeType.NORDIC_SNOW)
	var sp_snow: RoadSplineGenerator = RoadSplineGenerator.new(2026, [snow_b])
	var tb_snow: TerrainChunkBuilder = TerrainChunkBuilder.new(2026)
	var snow_arches: int = 0
	for cid: int in range(1, 20):
		var c: TerrainChunkData = tb_snow.build_chunk(cid, sp_snow)
		var p: PropScatterData = PropScatterGenerator.generate_for_chunk(c, sp_snow, 2026)
		snow_arches += p.arch_transforms.size()
	if snow_arches != 0:
		return "Expected 0 generic stone portal arches on NORDIC_SNOW open chunks, got %d" % snow_arches

	var forest_b: BiomeDefinition = BiomeDefinition.create_default(RallyEnums.BiomeType.FOREST_GRAVEL)
	var sp_loop: RoadSplineGenerator = RoadSplineGenerator.new(2026, [forest_b])
	sp_loop.configure_closed_loop(2026, 2500.0, [forest_b])
	var c0: TerrainChunkData = tb_snow.build_chunk(0, sp_loop)
	var p0: PropScatterData = PropScatterGenerator.generate_for_chunk(c0, sp_loop, 2026)
	if p0.arch_transforms.size() != 1:
		return "Expected 1 Start/Finish gantry arch on closed-loop chunk 0, got %d" % p0.arch_transforms.size()

	# Check pairwise minimum-distance separation on trees & rocks in chunk 1
	var c1: TerrainChunkData = tb_snow.build_chunk(1, sp_loop)
	var p1: PropScatterData = PropScatterGenerator.generate_for_chunk(c1, sp_loop, 2026)
	for i: int in range(p1.tree_transforms.size()):
		var pi: Vector2 = Vector2(p1.tree_transforms[i].origin.x, p1.tree_transforms[i].origin.z)
		for j: int in range(i + 1, p1.tree_transforms.size()):
			var pj: Vector2 = Vector2(p1.tree_transforms[j].origin.x, p1.tree_transforms[j].origin.z)
			if pi.distance_to(pj) < 3.3:
				return "Overlapping trees detected (dist=%.2fm < 3.3m)" % pi.distance_to(pj)
	return ""


func test_drivetrain_throttle_adaptive_shift_and_early_turbo_spool() -> String:
	var cfg: VehicleConfig = VehicleConfig.new()
	var dt_model: DrivetrainModel = DrivetrainModel.new()
	dt_model.reset(cfg)

	var cruise_in: InputState = InputState.new()
	cruise_in.throttle = 0.35
	# At 16.0 m/s (~58 km/h), 1st gear road RPM exceeds the adaptive cruise shift threshold -> should upshift naturally
	var omegas: Array[float] = [48.5, 48.5, 48.5, 48.5]
	for _s: int in range(20):
		dt_model.step(cruise_in, omegas, 16.0, 0.01, cfg)
	if dt_model.gear < 2:
		return "Expected throttle-adaptive upshift to gear >= 2 at 58 km/h cruise, stayed in gear %d" % dt_model.gear

	# Early turbo spool check at full throttle from 2000+ RPM
	var wot: InputState = InputState.new()
	wot.throttle = 1.0
	for _s: int in range(25):
		dt_model.step(wot, omegas, 16.0, 0.01, cfg)
	if dt_model.boost_bar <= 0.25:
		return "Expected responsive turbo boost > 0.25 bar at WOT, got %.2f bar" % dt_model.boost_bar
	return ""
