extends RefCounted


func _get_tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func test_all_18_bespoke_glb_landmarks_load_cleanly() -> String:
	var loaded: int = TrackLandmarkLibrary.get_available_asset_count()
	if loaded != TrackLandmarkLibrary.ASSET_PATHS.size() or loaded < 37:
		return "Expected all %d bespoke Blender GLBs to load, got %d" % [TrackLandmarkLibrary.ASSET_PATHS.size(), loaded]
	return ""


func test_russian_city_landmark_plan_has_clearance_and_unique_architecture() -> String:
	var ru_plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(RallyEnums.BiomeType.RUSSIAN_CITY, 2026, 4800.0)
	var ids: Dictionary = {}
	for e: Dictionary in ru_plan:
		var aid: String = str(e["id"])
		var lat: float = absf(float(e["lat_m"]))
		ids[aid] = true
		if aid.begins_with("bldg_russian_") and aid != "bldg_russian_avenue_gate_01" and lat < 22.0:
			return "Russian City building %s too close to road center (|lat|=%.1f m)" % [aid, lat]
		if aid == "util_street_lamp_01" and lat < 9.0:
			return "Russian City lamp placed inside 16.4m avenue (|lat|=%.1f m)" % lat
	if not ids.has("bldg_russian_avenue_gate_01"):
		return "Expected bldg_russian_avenue_gate_01 in RUSSIAN_CITY landmark plan"
	if not ids.has("bldg_russian_sister_tower_01") and not ids.has("bldg_russian_cathedral_01"):
		return "Expected Russian City landmarks in RUSSIAN_CITY landmark plan"
	if ids.has("bldg_nyc_artdeco_tower_01") or ids.has("bldg_desert_spire_01"):
		return "Foreign city landmark leaked into RUSSIAN_CITY landmark plan"
	return ""


func test_desert_city_landmark_plan_has_clearance_and_unique_architecture() -> String:
	var dc_plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(RallyEnums.BiomeType.DESERT_CITY, 2026, 4800.0)
	var ids: Dictionary = {}
	for e: Dictionary in dc_plan:
		var aid: String = str(e["id"])
		var lat: float = absf(float(e["lat_m"]))
		ids[aid] = true
		if aid.begins_with("bldg_desert_") and aid != "bldg_desert_arch_gate_01" and lat < 22.0:
			return "Desert City building %s too close to road center (|lat|=%.1f m)" % [aid, lat]
		if aid == "util_street_lamp_01" and lat < 9.0:
			return "Desert City lamp placed inside 16.0m boulevard (|lat|=%.1f m)" % lat
	if not ids.has("bldg_desert_arch_gate_01"):
		return "Expected bldg_desert_arch_gate_01 in DESERT_CITY landmark plan"
	if not ids.has("bldg_desert_spire_01") and not ids.has("bldg_desert_windtower_01"):
		return "Expected Desert City skyline assets in DESERT_CITY landmark plan"
	if ids.has("bldg_nyc_artdeco_tower_01"):
		return "NYC skyscraper leaked into DESERT_CITY landmark plan"
	return ""


func test_nyc_landmark_plan_has_clearance_and_unique_architecture() -> String:
	var nyc_plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(RallyEnums.BiomeType.NEW_YORK_CITY, 2026, 4800.0)
	var ids: Dictionary = {}
	for e: Dictionary in nyc_plan:
		var aid: String = str(e["id"])
		var lat: float = absf(float(e["lat_m"]))
		ids[aid] = true
		if aid.begins_with("bldg_nyc_") and lat < 22.0:
			return "NYC building %s placed too close to road center (|lat|=%.1f m)" % [aid, lat]
		if aid == "util_street_lamp_01" and lat < 9.0:
			return "NYC street lamp placed inside 16.8m avenue (|lat|=%.1f m)" % lat
	if not ids.has("bridge_nyc_suspension_01"):
		return "Expected bridge_nyc_suspension_01 in NEW_YORK_CITY landmark plan"
	if not ids.has("bldg_nyc_artdeco_tower_01") and not ids.has("bldg_nyc_glass_tower_01"):
		return "Expected NYC skyscraper assets in NEW_YORK_CITY landmark plan"
	return ""


func test_track_landmark_plans_are_biome_exclusive_and_non_repetitive() -> String:
	var alpine_plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(RallyEnums.BiomeType.ALPINE_PASS, 2026, 3500.0)
	var nordic_plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(RallyEnums.BiomeType.NORDIC_SNOW, 2026, 5500.0)
	var desert_plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(RallyEnums.BiomeType.DESERT_CANYON, 2026, 4500.0)

	var a_ids: Dictionary = {}
	for e: Dictionary in alpine_plan: a_ids[str(e["id"])] = true
	var n_ids: Dictionary = {}
	for e: Dictionary in nordic_plan: n_ids[str(e["id"])] = true
	var d_ids: Dictionary = {}
	for e: Dictionary in desert_plan: d_ids[str(e["id"])] = true

	if a_ids.has("bldg_nordic_cabin_01") or n_ids.has("bldg_alpine_chalet_01"):
		return "Track-exclusive buildings leaked across biomes"
	if d_ids.has("util_wood_pole_01") or d_ids.has("util_concrete_pole_01"):
		return "Desert canyon should not spawn repetitive utility pole runs"
	if not n_ids.has("util_sign_gantry_01") or not n_ids.has("bldg_service_garage_01"):
		return "Expected shared Start/Finish precinct landmarks on Nordic circuit"
	return ""


func test_glb_vehicle_adapter_handles_missing_path_safely() -> String:
	var adapter: GlbVehicleAdapter = GlbVehicleAdapter.new()
	_get_tree().root.add_child(adapter)
	var ok: bool = adapter.load_glb_vehicle("res://assets/models/vehicles/nonexistent.glb")
	var bound: int = adapter.get_bound_wheel_count()
	adapter.queue_free()
	if ok or bound != 0:
		return "Expected GlbVehicleAdapter to return false cleanly for missing GLB"
	return ""


func test_urban_cities_zero_rural_scatter_3_laps_and_solid_colliders() -> String:
	var city_events: Array[StringName] = [&"new_york_city_gp", &"desert_city_mirage", &"russian_city_winter_gp"]
	for eid: StringName in city_events:
		var tc: TrackConfig = TrackConfig.get_track_by_event_id(eid)
		if tc == null or tc.default_laps < 3:
			return "Expected urban track %s to default to >= 3 laps" % String(eid)
		var plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(tc.biome, tc.world_seed, tc.length_m)
		var has_urban_arch: bool = false
		var has_tree: bool = false
		var has_signal: bool = false
		for e: Dictionary in plan:
			var aid: String = str(e["id"])
			if aid == "bldg_service_garage_01" or aid == "bldg_grandstand_01":
				return "Rural start/finish building %s leaked into %s" % [aid, String(eid)]
			if aid == "prop_urban_race_arch_01":
				has_urban_arch = true
			if aid.begins_with("prop_tree_"):
				has_tree = true
			if aid == "prop_urban_traffic_light_01":
				has_signal = true
		if not (has_urban_arch and has_tree and has_signal):
			return "Urban track %s missing urban arch/tree/signal (%s/%s/%s)" % [String(eid), str(has_urban_arch), str(has_tree), str(has_signal)]

		var spline: RoadSplineGenerator = RoadSplineGenerator.new(tc.world_seed, [BiomeDefinition.create_default(tc.biome)])
		spline.configure_closed_loop(true, 1200.0)
		var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(tc.world_seed)
		var chunk: TerrainChunkData = builder.build_chunk(0, spline)
		var scatter: PropScatterData = PropScatterGenerator.generate_for_chunk(chunk, spline, tc.world_seed)
		if not scatter.tree_transforms.is_empty() or not scatter.rock_transforms.is_empty() or not scatter.cliff_transforms.is_empty() or not scatter.debris_transforms.is_empty() or not scatter.bollard_transforms.is_empty():
			return "Rural scatter leaked into urban biome %s" % String(eid)

		var holder: Node3D = Node3D.new()
		_get_tree().root.add_child(holder)
		var lm_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(holder, spline, tc.biome, tc.world_seed, 1200.0, 420.0)
		var bldg_colliders: int = 0
		var pier_colliders: int = 0
		for ch: Node in lm_root.get_children():
			if ch.get_node_or_null("SolidCollider") != null:
				bldg_colliders += 1
			if ch.get_node_or_null("PierColliders") != null:
				pier_colliders += 1
		var has_xwalk: bool = lm_root.get_node_or_null("UrbanCrosswalks") != null
		var has_xroad: bool = lm_root.get_node_or_null("UrbanCrossStreets") != null
		var has_peds: bool = lm_root.get_node_or_null("UrbanPedestrians") != null
		var active_near: int = TrackLandmarkLibrary.update_spatial_streaming(lm_root, Vector3.ZERO, 220.0)
		var total_nodes: int = lm_root.get_child_count()
		var sig_updated: int = TrackLandmarkLibrary.update_urban_animations(lm_root, 4.5)
		holder.queue_free()
		if bldg_colliders < 10 or pier_colliders < 1 or not (has_xwalk and has_xroad and has_peds):
			return "Urban track %s missing colliders/cross-streets/population (bldg=%d, pier=%d)" % [String(eid), bldg_colliders, pier_colliders]
		if active_near >= total_nodes:
			return "Spatial streaming failed to cull distant landmarks in %s (%d/%d)" % [String(eid), active_near, total_nodes]
		if sig_updated < 1:
			return "Expected traffic signal animation to update >= 1 signal in %s" % String(eid)

		var amb: UrbanAmbienceController = UrbanAmbienceController.new()
		_get_tree().root.add_child(amb)
		amb.setup_for_biome(tc.biome)
		var amb_ok: bool = amb.is_active()
		amb.queue_free()
		if not amb_ok:
			return "UrbanAmbienceController failed to activate for %s" % String(eid)
	return ""


func test_urban_ground_contact_zero_overlap_and_3_lap_progression() -> String:
	var city_events: Array[StringName] = [&"new_york_city_gp", &"desert_city_mirage", &"russian_city_winter_gp"]
	for eid: StringName in city_events:
		var tc: TrackConfig = TrackConfig.get_track_by_event_id(eid)
		var spline: RoadSplineGenerator = RoadSplineGenerator.new(tc.world_seed, [BiomeDefinition.create_default(tc.biome)])
		spline.configure_closed_loop(true, tc.length_m)
		var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(tc.world_seed)
		var plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(tc.biome, tc.world_seed, tc.length_m)
		var front_positions: Array[Vector2] = []
		for e: Dictionary in plan:
			var aid: String = str(e["id"])
			var lat_m: float = float(e["lat_m"])
			if aid.begins_with("bldg_") and absf(lat_m) > 12.0 and absf(lat_m) < 40.0:
				var d_m: float = float(e["dist_m"])
				var s: SplineSample = spline.sample_at_distance(d_m)
				var flat_fwd: Vector3 = Vector3(s.forward.x, 0.0, s.forward.z).normalized()
				var flat_right: Vector3 = flat_fwd.cross(Vector3.UP).normalized()
				var pos: Vector3 = s.position + flat_right * lat_m
				var p2: Vector2 = Vector2(pos.x, pos.z)
				for prev: Vector2 in front_positions:
					if prev.distance_to(p2) < 12.0:
						return "Front-row urban buildings overlap (<12m) in %s at d=%.1f" % [String(eid), d_m]
				front_positions.append(p2)
				var ground_y: float = builder.sample_blended_terrain_height(pos, lat_m, s.road_half_width, spline, d_m)
				if absf(ground_y - (-0.02)) > 0.25:
					return "Urban ground plane not flat under building in %s (y=%.3f)" % [String(eid), ground_y]

		# Verify full 3-lap circuit progression -> FINISHED
		var rc: RaceModeController = RaceModeController.new()
		rc.configure_circuit(tc.length_m, tc.default_laps, tc.event_id, RaceModeController.RaceMode.STAGE_RALLY)
		rc.start_countdown()
		rc.step_race(0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 3.5) # Complete countdown -> RACING
		var step_m: float = tc.length_m * 0.25
		var total_dist: float = 0.0
		for _step: int in range(tc.default_laps * 4 + 2):
			total_dist += step_m
			rc.step_race(total_dist, Vector3.ZERO, 0.0, 0.0, 40.0, 1.0)
			if rc.state == RallyEnums.RaceState.FINISHED:
				break
		var finished_ok: bool = (rc.state == RallyEnums.RaceState.FINISHED and rc.completed_laps >= tc.default_laps)
		rc.free()
		if not finished_ok:
			return "3-lap circuit progression failed to finish on %s (state=%d, completed=%d/%d)" % [String(eid), int(rc.state), rc.completed_laps, tc.default_laps]
	return ""


func test_urban_solid_collider_blocks_physics_raycast_and_leaves_road_clear() -> String:
	var tc: TrackConfig = TrackConfig.get_track_by_event_id(&"new_york_city_gp")
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(tc.world_seed, [BiomeDefinition.create_default(tc.biome)])
	spline.configure_closed_loop(true, 1200.0)
	var holder: Node3D = Node3D.new()
	_get_tree().root.add_child(holder)
	var lm_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(holder, spline, tc.biome, tc.world_seed, 1200.0, 420.0)
	await _get_tree().physics_frame
	await _get_tree().physics_frame

	var space: PhysicsDirectSpaceState3D = holder.get_world_3d().direct_space_state
	var solid_hits: int = 0
	for ch: Node in lm_root.get_children():
		var sb: StaticBody3D = ch.get_node_or_null("SolidCollider") as StaticBody3D
		if sb != null and ch is Node3D:
			var bpos: Vector3 = (ch as Node3D).global_position
			var from_p: Vector3 = bpos + Vector3(0.0, 3.0, -35.0)
			var to_p: Vector3 = bpos + Vector3(0.0, 3.0, 0.0)
			var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_p, to_p)
			var hit: Dictionary = space.intersect_ray(q)
			if not hit.is_empty():
				solid_hits += 1
				if solid_hits >= 3:
					break

	# Also verify active center racing lane at start arch is completely unobstructed
	var s0: SplineSample = spline.sample_at_distance(0.0)
	var s1: SplineSample = spline.sample_at_distance(20.0)
	var lane_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		s0.position + Vector3(0.0, 1.0, 0.0),
		s1.position + Vector3(0.0, 1.0, 0.0)
	)
	var lane_hit: Dictionary = space.intersect_ray(lane_q)
	holder.queue_free()

	if solid_hits < 3:
		return "Expected live PhysicsDirectSpaceState3D raycast to hit >= 3 urban building colliders (got %d)" % solid_hits
	if not lane_hit.is_empty():
		return "Active urban center racing lane obstructed by collider: %s" % str(lane_hit.get("collider"))
	return ""


func test_urban_facade_atlas_mipmaps_and_anisotropic_filtering_tiers() -> String:
	var atlas: ImageTexture = PbrMaterialFactory.get_urban_facade_atlas()
	if atlas == null or atlas.get_width() != 512 or atlas.get_height() != 512:
		return "Expected 512x512 consolidated urban facade atlas"
	var img: Image = atlas.get_image()
	if img == null or not img.has_mipmaps():
		return "Urban facade atlas missing generated mipmap chain"
	var vp: SubViewport = SubViewport.new()
	var lqm: LightingAndQualityManager = LightingAndQualityManager.new()
	lqm.apply_quality_tier(RallyEnums.QualityTier.LOW, null, null, vp)
	var low_aniso: Viewport.AnisotropicFiltering = vp.anisotropic_filtering_level
	lqm.apply_quality_tier(RallyEnums.QualityTier.HIGH, null, null, vp)
	var high_aniso: Viewport.AnisotropicFiltering = vp.anisotropic_filtering_level
	lqm.apply_quality_tier(RallyEnums.QualityTier.ULTRA, null, null, vp)
	var ultra_aniso: Viewport.AnisotropicFiltering = vp.anisotropic_filtering_level
	lqm.free()
	vp.free()
	if low_aniso != Viewport.ANISOTROPY_4X or high_aniso != Viewport.ANISOTROPY_8X or ultra_aniso != Viewport.ANISOTROPY_16X:
		return "Unexpected anisotropic filtering tiers (low=%d, high=%d, ultra=%d)" % [int(low_aniso), int(high_aniso), int(ultra_aniso)]
	return ""


func test_s311_urban_atlases_1024_desktop_512_mobile_and_normals() -> String:
	var a_mob: ImageTexture = PbrMaterialFactory.get_urban_facade_atlas(512)
	var a_dsk: ImageTexture = PbrMaterialFactory.get_urban_facade_atlas(1024)
	var n_dsk: ImageTexture = PbrMaterialFactory.get_urban_facade_normal_atlas(1024)
	var tar_d: ImageTexture = PbrMaterialFactory.get_urban_surface_detail_texture(&"tar_asphalt_cracks", 1024)
	var salt_d: ImageTexture = PbrMaterialFactory.get_urban_surface_detail_texture(&"salt_curb_slush", 512)
	var sand_d: ImageTexture = PbrMaterialFactory.get_urban_surface_detail_texture(&"sandstone_block", 1024)
	if a_mob.get_width() != 512 or a_dsk.get_width() != 1024 or n_dsk.get_width() != 1024:
		return "Unexpected urban atlas dimensions (mob=%d, dsk=%d, nrm=%d)" % [a_mob.get_width(), a_dsk.get_width(), n_dsk.get_width()]
	for tx: ImageTexture in [a_mob, a_dsk, n_dsk, tar_d, salt_d, sand_d]:
		if tx == null or not tx.get_image().has_mipmaps():
			return "One or more S3.1.1 urban detail textures missing mipmaps"
	# Check Russian salt curb slush stays strictly <= 0.78 linear
	var si: Image = salt_d.get_image()
	var max_lin: float = 0.0
	for py: int in range(0, si.get_height(), 32):
		for px: int in range(0, si.get_width(), 32):
			var lc: Color = si.get_pixel(px, py).srgb_to_linear()
			max_lin = maxf(max_lin, maxf(lc.r, maxf(lc.g, lc.b)))
	if max_lin > 0.785:
		return "salt_curb_slush exceeded 0.78 linear snow ceiling (got %.3f)" % max_lin
	return ""


func test_pcf_shadows_and_compat_hdri_reflection_shader() -> String:
	var refl_mat: ShaderMaterial = PbrMaterialFactory.create_hdri_reflection_material(Color(0.18, 0.24, 0.34), 0.55, 0.12, 0.70)
	if refl_mat == null or refl_mat.shader == null:
		return "Failed to compile compat_hdri_reflection.gdshader"
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	var prof: GraphicsQualityProfile = GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH)
	LightingAndQualityManager.configure_sun_light(sun, prof)
	var bias_ok: bool = is_equal_approx(sun.shadow_bias, 0.018) and is_equal_approx(sun.shadow_blur, 1.35)
	var split_ok: bool = is_equal_approx(sun.directional_shadow_split_1, 0.065)
	sun.free()
	if not bias_ok or not split_ok:
		return "Cascaded PCF shadow tuning mismatch"
	return ""


func test_wrap_safe_urban_population_continuity_across_full_lap() -> String:
	var city_ids: Array[StringName] = [&"new_york_city_gp", &"desert_city_mirage", &"russian_city_winter_gp"]
	for eid: StringName in city_ids:
		var tc: TrackConfig = TrackConfig.get_track_by_event_id(eid)
		var plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(tc.biome, tc.world_seed, tc.length_m)
		# Verify lamps, trees, benches & parked cars continue into the final 20% of the lap (80%-100%)
		var late_lamps: int = 0
		var late_trees: int = 0
		var late_benches: int = 0
		var late_parked: int = 0
		var thresh: float = tc.length_m * 0.80
		for e: Dictionary in plan:
			var d: float = float(e["dist_m"])
			if d < thresh:
				continue
			var aid: String = str(e["id"])
			if aid == "util_street_lamp_01":
				late_lamps += 1
			elif aid.begins_with("prop_tree_"):
				late_trees += 1
			elif aid == "prop_urban_bench_01":
				late_benches += 1
			elif aid.begins_with("prop_parked_"):
				late_parked += 1
		if late_lamps < 4 or late_trees < 6 or late_benches < 2 or late_parked < 2:
			return "Urban population dropped off in final 20%% of %s (lamps=%d, trees=%d, benches=%d, parked=%d)" % [
				String(eid), late_lamps, late_trees, late_benches, late_parked
			]
	return ""


func test_shader_prewarm_and_chunk_multimesh_pool_recycling() -> String:
	var prewarmed: int = PbrMaterialFactory.prewarm_shaders()
	if prewarmed < 5:
		return "Expected >= 5 prewarmed gl_compatibility shaders, got %d" % prewarmed
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(4242)
	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(4242)
	var chunk0: TerrainChunkData = builder.build_chunk(0, spline)
	var props0: PropScatterData = PropScatterGenerator.generate_for_chunk(chunk0, spline, 4242)
	var chunk1: TerrainChunkData = builder.build_chunk(1, spline)
	var props1: PropScatterData = PropScatterGenerator.generate_for_chunk(chunk1, spline, 4242)
	var node: TerrainChunkNode = TerrainChunkNode.new()
	node.apply_chunk_data(chunk0, props0, Vector3.ZERO, false)
	node.recycle_to_pool()
	node.apply_chunk_data(chunk1, props1, Vector3.ZERO, false)
	var reuses: int = node.mmi_pool_reuses
	node.free()
	if reuses <= 0:
		return "Expected TerrainChunkNode MultiMesh pool recycling (mmi_pool_reuses > 0), got %d" % reuses
	return ""


func test_continuous_spline_extruded_curb_and_sidewalk_ribbon() -> String:
	var tc: TrackConfig = TrackConfig.get_track_by_event_id(&"desert_city_mirage")
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(tc.world_seed, [BiomeDefinition.create_default(tc.biome)])
	spline.configure_closed_loop(tc.world_seed, 1200.0, [BiomeDefinition.create_default(tc.biome)])
	var holder: Node3D = Node3D.new()
	_get_tree().root.add_child(holder)
	var lm_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(holder, spline, tc.biome, tc.world_seed, 1200.0, 420.0)
	var old_bricks: Node = lm_root.get_node_or_null("UrbanCurbs")
	var ribbon: MeshInstance3D = lm_root.get_node_or_null("UrbanSidewalkRibbon") as MeshInstance3D
	var has_mesh: bool = ribbon != null and ribbon.mesh != null and ribbon.mesh.get_surface_count() > 0
	var vert_count: int = 0
	if has_mesh:
		var arr: Array = ribbon.mesh.surface_get_arrays(0)
		vert_count = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	holder.queue_free()
	if old_bricks != null:
		return "Legacy segmented UrbanCurbs bricks should be replaced by continuous UrbanSidewalkRibbon"
	if not has_mesh or vert_count < 1000:
		return "Continuous UrbanSidewalkRibbon missing or degenerate (verts=%d)" % vert_count
	return ""


func test_water_features_across_biomes_and_fordable_crossings() -> String:
	var biomes_to_check: Array[Dictionary] = [
		{"biome": RallyEnums.BiomeType.COASTAL_CLIFF, "prefix": "CoastalOceanSurf", "expect_ford": false},
		{"biome": RallyEnums.BiomeType.NEW_YORK_CITY, "prefix": "RiverChannel_river", "expect_ford": false},
		{"biome": RallyEnums.BiomeType.DESERT_CITY, "prefix": "DesertOasisLagoon", "expect_ford": false},
		{"biome": RallyEnums.BiomeType.RUSSIAN_CITY, "prefix": "RiverChannel_frozen_river", "expect_ford": false},
		{"biome": RallyEnums.BiomeType.FOREST_GRAVEL, "prefix": "ShallowWaterFord", "expect_ford": true},
	]
	for cfg: Dictionary in biomes_to_check:
		var b: RallyEnums.BiomeType = int(cfg["biome"]) as RallyEnums.BiomeType
		var spline: RoadSplineGenerator = RoadSplineGenerator.new(2026, [BiomeDefinition.create_default(b)])
		spline.ensure_generated_to(1400.0)
		var holder: Node3D = Node3D.new()
		_get_tree().root.add_child(holder)
		var wr: Node3D = WaterFeatureBuilder.spawn_water_features_for_stage(holder, spline, b, 1200.0)
		var found_prefix: bool = false
		var found_ford_pad: bool = false
		for ch: Node in wr.get_children():
			if ch.name.begins_with(str(cfg["prefix"])):
				found_prefix = true
			if ch is StaticBody3D and ch.has_meta(&"override_surface_type"):
				if int(ch.get_meta(&"override_surface_type")) == int(RallyEnums.SurfaceType.SHALLOW_WATER):
					found_ford_pad = true
		holder.queue_free()
		if not found_prefix:
			return "Missing water feature '%s' for biome %d" % [str(cfg["prefix"]), int(b)]
		if bool(cfg["expect_ford"]) and not found_ford_pad:
			return "Missing SHALLOW_WATER physics/splash surface pad for biome %d" % int(b)
	return ""


func test_city_building_archetypes_diversity_and_instance_tint() -> String:
	var city_prefixes: Dictionary = {
		&"new_york_city_gp": "bldg_nyc_",
		&"desert_city_mirage": "bldg_desert_",
		&"russian_city_winter_gp": "bldg_russian_",
	}
	for eid: StringName in city_prefixes.keys():
		var pref: String = str(city_prefixes[eid])
		var tc: TrackConfig = TrackConfig.get_track_by_event_id(eid)
		var plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(tc.biome, tc.world_seed, tc.length_m)
		var unique_ids: Dictionary = {}
		for e: Dictionary in plan:
			var aid: String = str(e["id"])
			if aid.begins_with(pref):
				unique_ids[aid] = true
		if unique_ids.size() < 8:
			return "Expected >= 8 distinct building archetypes for %s, got %d (%s)" % [String(eid), unique_ids.size(), str(unique_ids.keys())]
	return ""


func test_no_icosphere_trees_and_foliage_wind_cards() -> String:
	for aid: String in ["prop_tree_nyc_maple_01", "prop_tree_desert_palm_01", "prop_tree_russian_birch_01"]:
		var packed: PackedScene = TrackLandmarkLibrary.get_asset_scene(aid)
		if packed == null:
			return "Missing rebuilt foliage-card tree GLB: %s" % aid
		var inst: Node3D = packed.instantiate() as Node3D
		PbrMaterialFactory.upgrade_glb_materials(inst, aid)
		var found_wind_shader: bool = false
		var stack: Array[Node] = [inst]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			var mi: MeshInstance3D = cur as MeshInstance3D
			if mi != null and mi.mesh != null:
				for si: int in range(mi.mesh.get_surface_count()):
					var sm: ShaderMaterial = mi.get_active_material(si) as ShaderMaterial
					if sm != null and sm.shader != null and sm.shader.resource_path.ends_with("foliage_wind.gdshader"):
						found_wind_shader = true
			for ch: Node in cur.get_children():
				stack.append(ch)
		inst.free()
		if not found_wind_shader:
			return "Tree %s missing foliage_wind.gdshader alpha-scissor leaf cards" % aid
	return ""


func test_vertex_animated_crowd_pedestrians_and_safety_zones() -> String:
	var sh: Shader = load("res://src/rendering/shaders/crowd_pedestrian_anim.gdshader") as Shader
	if sh == null:
		return "Failed to load crowd_pedestrian_anim.gdshader"
	if sh.code.count("uniform sampler2D") > 0 or sh.code.find("arm_wave") < 0:
		return "crowd_pedestrian_anim.gdshader must have 0 texture samplers and vertex arm-wave animation"

	# Verify urban sidewalk pedestrians stand behind curbs w/ seasonal outfits & animated shader
	var tc_nyc: TrackConfig = TrackConfig.get_track_by_event_id(&"new_york_city_gp")
	var sp_nyc: RoadSplineGenerator = RoadSplineGenerator.new(tc_nyc.world_seed, [BiomeDefinition.create_default(tc_nyc.biome)])
	sp_nyc.configure_closed_loop(tc_nyc.world_seed, 1200.0, [BiomeDefinition.create_default(tc_nyc.biome)])
	var holder: Node3D = Node3D.new()
	_get_tree().root.add_child(holder)
	var nyc_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(holder, sp_nyc, tc_nyc.biome, tc_nyc.world_seed, 1200.0, 420.0)
	var peds: MultiMeshInstance3D = nyc_root.get_node_or_null("UrbanPedestrians") as MultiMeshInstance3D
	var ped_mat: ShaderMaterial = peds.material_override as ShaderMaterial if peds != null else null
	var ped_ok: bool = (
		peds != null
		and peds.multimesh != null
		and peds.multimesh.use_colors
		and peds.multimesh.instance_count >= 30
		and ped_mat != null
		and ped_mat.shader == sh
	)
	holder.queue_free()
	if not ped_ok:
		return "NYC UrbanPedestrians missing vertex-animated crowd shader or seasonal MultiMesh colors"

	# Verify rural rally tracks spawn cheering spectators safely behind marshal tape
	var tc_for: TrackConfig = TrackConfig.get_track_by_event_id(&"club_forest_rally")
	var sp_for: RoadSplineGenerator = RoadSplineGenerator.new(tc_for.world_seed, [BiomeDefinition.create_default(tc_for.biome)])
	sp_for.ensure_generated_to(1400.0)
	var holder2: Node3D = Node3D.new()
	_get_tree().root.add_child(holder2)
	var for_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(holder2, sp_for, tc_for.biome, tc_for.world_seed, 1200.0, 420.0)
	var specs: MultiMeshInstance3D = for_root.get_node_or_null("RallySpectatorsMMI") as MultiMeshInstance3D
	var spec_ok: bool = specs != null and specs.multimesh != null and specs.multimesh.use_colors and specs.multimesh.instance_count >= 16
	holder2.queue_free()
	if not spec_ok:
		return "Forest rally missing cheering RallySpectatorsMMI behind marshal zones"
	return ""


func test_s312_nyc_corridor_barriers_mailboxes_apron_and_trees() -> String:
	var tc_nyc: TrackConfig = TrackConfig.get_track_by_event_id(&"new_york_city_gp")
	var sp_nyc: RoadSplineGenerator = RoadSplineGenerator.new(tc_nyc.world_seed, [BiomeDefinition.create_default(tc_nyc.biome)])
	sp_nyc.configure_closed_loop(tc_nyc.world_seed, 1200.0, [BiomeDefinition.create_default(tc_nyc.biome)])
	var holder: Node3D = Node3D.new()
	_get_tree().root.add_child(holder)
	var nyc_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(holder, sp_nyc, tc_nyc.biome, tc_nyc.world_seed, 1200.0, 420.0)
	var bars: MultiMeshInstance3D = nyc_root.get_node_or_null("NycOrangeWhiteBarriersMMI") as MultiMeshInstance3D
	var hs: MultiMeshInstance3D = nyc_root.get_node_or_null("UrbanHydrantsAndSignsMMI") as MultiMeshInstance3D
	var ribbon: MeshInstance3D = nyc_root.get_node_or_null("UrbanSidewalkRibbon") as MeshInstance3D
	var plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(tc_nyc.biome, tc_nyc.world_seed, 1200.0)
	var maple_cnt: int = 0
	for p: Dictionary in plan:
		if str(p.get("id", "")) == "prop_tree_nyc_maple_01":
			maple_cnt += 1
	var bars_ok: bool = bars != null and bars.multimesh != null and bars.multimesh.use_colors and bars.multimesh.instance_count >= 40
	var hs_ok: bool = hs != null and hs.multimesh != null and hs.multimesh.mesh != null and hs.multimesh.mesh.get_aabb().size.x > 1.0
	var apron_w: float = ribbon.mesh.get_aabb().size.x if (ribbon != null and ribbon.mesh != null) else 0.0
	holder.queue_free()
	if not bars_ok:
		return "NYC missing NycOrangeWhiteBarriersMMI alternating jersey barriers"
	if not hs_ok:
		return "NYC UrbanHydrantsAndSignsMMI missing paired blue USPS mailbox geometry"
	if apron_w < 38.0:
		return "NYC widened concrete apron still leaves bare dirt gap (span_x=%.1f < 38m)" % apron_w
	if maple_cnt < 40:
		return "NYC maple tree canopy too sparse for 1200m loop (got %d)" % maple_cnt
	return ""


func test_s313_russian_winter_railings_catenary_overpass_and_birches() -> String:
	var tc_ru: TrackConfig = TrackConfig.get_track_by_event_id(&"russian_city_winter_gp")
	var sp_ru: RoadSplineGenerator = RoadSplineGenerator.new(tc_ru.world_seed, [BiomeDefinition.create_default(tc_ru.biome)])
	sp_ru.configure_closed_loop(tc_ru.world_seed, 1200.0, [BiomeDefinition.create_default(tc_ru.biome)])
	var holder: Node3D = Node3D.new()
	_get_tree().root.add_child(holder)
	var ru_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(holder, sp_ru, tc_ru.biome, tc_ru.world_seed, 1200.0, 420.0)
	var rails: MultiMeshInstance3D = ru_root.get_node_or_null("RussianPedestrianRailingsMMI") as MultiMeshInstance3D
	var cat: MultiMeshInstance3D = ru_root.get_node_or_null("RussianTrolleyCatenaryMMI") as MultiMeshInstance3D
	var ov: MultiMeshInstance3D = ru_root.get_node_or_null("RussianGirderOverpassesMMI") as MultiMeshInstance3D
	var cs: MultiMeshInstance3D = ru_root.get_node_or_null("RussianCyrillicSignsMMI") as MultiMeshInstance3D
	var plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(tc_ru.biome, tc_ru.world_seed, 1200.0)
	var birch_cnt: int = 0
	for p: Dictionary in plan:
		if str(p.get("id", "")) == "prop_tree_russian_birch_01":
			birch_cnt += 1
	var ok_all: bool = (
		rails != null and rails.multimesh != null and rails.multimesh.instance_count >= 60
		and cat != null and cat.multimesh != null and cat.multimesh.instance_count >= 8
		and ov != null and ov.multimesh != null and ov.multimesh.instance_count >= 3
		and cs != null and cs.multimesh != null and cs.multimesh.instance_count >= 8
		and birch_cnt >= 36
	)
	holder.queue_free()
	if not ok_all:
		return "Russian City missing railings/catenary/overpass/Cyrillic signs/dense birches (birches=%d)" % birch_cnt
	return ""


func test_s314_desert_canopies_lamps_reeds_and_apron() -> String:
	var tc_dc: TrackConfig = TrackConfig.get_track_by_event_id(&"desert_city_mirage")
	var sp_dc: RoadSplineGenerator = RoadSplineGenerator.new(tc_dc.world_seed, [BiomeDefinition.create_default(tc_dc.biome)])
	sp_dc.configure_closed_loop(tc_dc.world_seed, 1200.0, [BiomeDefinition.create_default(tc_dc.biome)])
	var holder: Node3D = Node3D.new()
	_get_tree().root.add_child(holder)
	var dc_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(holder, sp_dc, tc_dc.biome, tc_dc.world_seed, 1200.0, 420.0)
	var can: MultiMeshInstance3D = dc_root.get_node_or_null("DesertMarketCanopiesMMI") as MultiMeshInstance3D
	var lmp: MultiMeshInstance3D = dc_root.get_node_or_null("DesertOrnateLampsMMI") as MultiMeshInstance3D
	var drf: MultiMeshInstance3D = dc_root.get_node_or_null("DesertSandDriftsMMI") as MultiMeshInstance3D
	var rds: MultiMeshInstance3D = dc_root.get_node_or_null("DesertOasisReedsMMI") as MultiMeshInstance3D
	var plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(tc_dc.biome, tc_dc.world_seed, 1200.0)
	var palm_cnt: int = 0
	for p: Dictionary in plan:
		if str(p.get("id", "")) == "prop_tree_desert_palm_01":
			palm_cnt += 1
	var ok_all: bool = (
		can != null and can.multimesh != null and can.multimesh.use_colors and can.multimesh.instance_count >= 12
		and lmp != null and lmp.multimesh != null and lmp.multimesh.instance_count >= 40
		and drf != null and drf.multimesh != null and drf.multimesh.instance_count >= 20
		and rds != null and rds.multimesh != null and rds.multimesh.instance_count >= 20
		and palm_cnt >= 36
	)
	holder.queue_free()
	if not ok_all:
		return "Desert City missing canopies/lamps/sand drifts/oasis reeds/dense palms (palms=%d)" % palm_cnt
	return ""


func test_s411_shared_rural_service_park_apron() -> String:
	var tc_for: TrackConfig = TrackConfig.get_track_by_event_id(&"club_forest_rally")
	var sp_for: RoadSplineGenerator = RoadSplineGenerator.new(tc_for.world_seed, [BiomeDefinition.create_default(tc_for.biome)])
	sp_for.ensure_generated_to(800.0)
	var holder: Node3D = Node3D.new()
	_get_tree().root.add_child(holder)
	var root_n: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(holder, sp_for, tc_for.biome, tc_for.world_seed, 800.0, 420.0)
	var tents: MultiMeshInstance3D = root_n.get_node_or_null("ServiceParkTentsMMI") as MultiMeshInstance3D
	var props: MultiMeshInstance3D = root_n.get_node_or_null("ServiceParkPropsMMI") as MultiMeshInstance3D
	var bars: MultiMeshInstance3D = root_n.get_node_or_null("ServiceParkBarricadesMMI") as MultiMeshInstance3D
	var specs: MultiMeshInstance3D = root_n.get_node_or_null("ServiceParkSpectatorsMMI") as MultiMeshInstance3D
	var ok_sp: bool = (
		tents != null and tents.multimesh != null and tents.multimesh.instance_count >= 4
		and props != null and props.multimesh != null and props.multimesh.instance_count >= 4
		and bars != null and bars.multimesh != null and bars.multimesh.instance_count >= 20
		and specs != null and specs.multimesh != null and specs.multimesh.instance_count >= 20
		and specs.material_override is ShaderMaterial
	)
	holder.queue_free()
	if not ok_sp:
		return "Shared rural start-line service park missing tents/props/barricades/animated spectators"
	return ""


func test_s412_tropical_understory_puddles_and_coastal_scrub() -> String:
	var tc_tr: TrackConfig = TrackConfig.get_track_by_event_id(&"tropical_rainforest_rally")
	var sp_tr: RoadSplineGenerator = RoadSplineGenerator.new(tc_tr.world_seed, [BiomeDefinition.create_default(tc_tr.biome)])
	sp_tr.ensure_generated_to(900.0)
	var h1: Node3D = Node3D.new()
	_get_tree().root.add_child(h1)
	var tr_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(h1, sp_tr, tc_tr.biome, tc_tr.world_seed, 900.0, 420.0)
	var veg: MultiMeshInstance3D = tr_root.get_node_or_null("TropicalLushUnderstoryMMI") as MultiMeshInstance3D
	var pud: MultiMeshInstance3D = tr_root.get_node_or_null("TropicalLateritePuddlesMMI") as MultiMeshInstance3D
	var pud_mat: StandardMaterial3D = pud.material_override as StandardMaterial3D if pud != null else null
	var tr_ok: bool = (
		veg != null and veg.multimesh != null and veg.multimesh.instance_count >= 80
		and pud != null and pud.multimesh != null and pud.multimesh.instance_count >= 16
		and pud_mat != null and pud_mat.roughness <= 0.12
	)
	h1.queue_free()
	if not tr_ok:
		return "Tropical Rainforest missing dense understory clusters or glossy laterite puddles (roughness <= 0.12)"

	var tc_cc: TrackConfig = TrackConfig.get_track_by_event_id(&"coastal_cliff_rally")
	var sp_cc: RoadSplineGenerator = RoadSplineGenerator.new(tc_cc.world_seed, [BiomeDefinition.create_default(tc_cc.biome)])
	sp_cc.ensure_generated_to(900.0)
	var h2: Node3D = Node3D.new()
	_get_tree().root.add_child(h2)
	var cc_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(h2, sp_cc, tc_cc.biome, tc_cc.world_seed, 900.0, 420.0)
	var scr: MultiMeshInstance3D = cc_root.get_node_or_null("CoastalCliffScrubMMI") as MultiMeshInstance3D
	var cc_ok: bool = scr != null and scr.multimesh != null and scr.multimesh.instance_count >= 60
	h2.queue_free()
	if not cc_ok:
		return "Coastal Cliff missing layered roadside scrub/limestone outcrops"
	return ""


func test_s413_rural_four_biome_foliage_culverts_and_puddles() -> String:
	for ev_id: StringName in [&"club_forest_rally", &"autumn_highland_rally", &"alpine_tarmac_cup", &"savannah_dirt_rally"]:
		var tc: TrackConfig = TrackConfig.get_track_by_event_id(ev_id)
		var sp: RoadSplineGenerator = RoadSplineGenerator.new(tc.world_seed, [BiomeDefinition.create_default(tc.biome)])
		sp.ensure_generated_to(900.0)
		var holder: Node3D = Node3D.new()
		_get_tree().root.add_child(holder)
		var r_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(holder, sp, tc.biome, tc.world_seed, 900.0, 420.0)
		var fol: MultiMeshInstance3D = r_root.get_node_or_null("RuralShoulderFoliageMMI") as MultiMeshInstance3D
		var cul: MultiMeshInstance3D = r_root.get_node_or_null("RuralDrainageCulvertsMMI") as MultiMeshInstance3D
		var pud: MultiMeshInstance3D = r_root.get_node_or_null("RuralReflectivePuddlesMMI") as MultiMeshInstance3D
		var pud_mat: StandardMaterial3D = pud.material_override as StandardMaterial3D if pud != null else null
		var sav_rk: MultiMeshInstance3D = r_root.get_node_or_null("SavannahShoulderRocksMMI") as MultiMeshInstance3D
		var ok_b: bool = (
			fol != null and fol.multimesh != null and fol.multimesh.instance_count >= 80
			and cul != null and cul.multimesh != null and cul.multimesh.instance_count >= 6
			and (
				(ev_id == &"savannah_dirt_rally" and sav_rk != null and sav_rk.multimesh != null and sav_rk.multimesh.instance_count >= 12)
				or (ev_id != &"savannah_dirt_rally" and pud != null and pud.multimesh != null and pud.multimesh.mesh is PlaneMesh and pud_mat != null and pud_mat.albedo_texture != null and pud_mat.roughness <= 0.12 and pud.multimesh.instance_count >= 12)
			)
		)
		holder.queue_free()
		if not ok_b:
			return "Track %s missing S4.1.3 shoulder foliage, culverts, or reflective puddles" % String(ev_id)
	return ""


func test_s414_extreme_biomes_retroreflectors_and_snow_clamp() -> String:
	# 1. Nordic snow albedo strictly clamped <= 0.78 linear
	var nordic_prof: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.NORDIC_SNOW)
	var nordic_mat: ShaderMaterial = PbrMaterialFactory.create_terrain_material(nordic_prof)
	var n_terr: Color = nordic_mat.get_shader_parameter("terrain_tint") as Color
	var n_terr_lin: Color = n_terr.srgb_to_linear()
	if maxf(n_terr_lin.r, maxf(n_terr_lin.g, n_terr_lin.b)) > 0.785:
		return "NORDIC_SNOW terrain_tint exceeded 0.78 linear clamp (got %s)" % str(n_terr_lin)

	# 2. Volcanic Ash has zero tree density (no green vegetation on barren basalt)
	var volc_prof: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.VOLCANIC_ASH)
	if volc_prof.tree_density_per_100m != 0:
		return "VOLCANIC_ASH must keep tree_density_per_100m == 0, got %d" % volc_prof.tree_density_per_100m

	# 3. Verify all 4 extreme biome tracks spawn expected MultiMesh layers + 165-175m retroreflector return
	var specs: Array[Dictionary] = [
		{"id": &"desert_canyon_raid", "node": "CanyonRedRocksMMI", "min": 40},
		{"id": &"nordic_ice_masters", "node": "NordicReflectorStakesMMI", "min": 40},
		{"id": &"volcanic_ash_rally", "node": "VolcanicBasaltColumnsMMI", "min": 40},
		{"id": &"night_mountain_rally", "node": "NightRetroDelineatorsMMI", "min": 40},
	]
	for cfg: Dictionary in specs:
		var ev_id: StringName = cfg["id"] as StringName
		var tc: TrackConfig = TrackConfig.get_track_by_event_id(ev_id)
		var sp: RoadSplineGenerator = RoadSplineGenerator.new(tc.world_seed, [BiomeDefinition.create_default(tc.biome)])
		sp.ensure_generated_to(900.0)
		var holder: Node3D = Node3D.new()
		_get_tree().root.add_child(holder)
		var r_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(holder, sp, tc.biome, tc.world_seed, 900.0, 420.0)
		var mmi: MultiMeshInstance3D = r_root.get_node_or_null(str(cfg["node"])) as MultiMeshInstance3D
		var ok: bool = mmi != null and mmi.multimesh != null and mmi.multimesh.instance_count >= int(cfg["min"])
		if ok and ev_id == &"night_mountain_rally":
			var sm: ShaderMaterial = mmi.material_override as ShaderMaterial
			var dist_m: float = float(sm.get_shader_parameter("max_distance_m")) if sm != null else 0.0
			ok = sm != null and sm.shader != null and sm.shader.resource_path.ends_with("retroreflector.gdshader") and dist_m >= 165.0 and dist_m <= 175.0
		holder.queue_free()
		if not ok:
			return "Track %s missing/invalid S4.1.4 node '%s'" % [String(ev_id), str(cfg["node"])]

	# 4. Night ambient floor invariant check (0.22..0.32; baseline 0.272)
	if DayNightWeatherController.NIGHT_AMBIENT_FLOOR_MIN > 0.272 or DayNightWeatherController.NIGHT_AMBIENT_FLOOR_MAX < 0.272:
		return "Night ambient floor bounds no longer enclose 0.272"
	return ""
