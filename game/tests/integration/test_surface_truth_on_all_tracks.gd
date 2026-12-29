extends RefCounted

## S2.2.2 — Per-Wheel Surface Truth & Coupled VFX Gating Across All 13 Tracks (EC-14 / QG-14).

var _tree: SceneTree


func set_scene_tree(tree: SceneTree) -> void:
	_tree = tree


func test_surface_truth_across_all_13_tracks_and_strict_vfx_gating() -> String:
	var tracks: Array[TrackConfig] = TrackConfig.get_all_tracks()
	if tracks.size() < 13:
		return "Expected >= 13 tracks in TrackConfig registry, got %d" % tracks.size()

	var urban_tarmac_ids: Array[StringName] = [&"new_york_city_gp", &"desert_city_mirage", &"russian_city_winter_gp"]

	for tc: TrackConfig in tracks:
		var spline: RoadSplineGenerator = RoadSplineGenerator.new(tc.world_seed, [BiomeDefinition.create_default(tc.biome)])
		if tc.event_id in urban_tarmac_ids:
			spline.configure_closed_loop(tc.world_seed, tc.length_m, [BiomeDefinition.create_default(tc.biome)])
		else:
			spline.ensure_generated_to(tc.length_m + 100.0)

		for frac: float in [0.05, 0.50, 0.90]:
			var d: float = tc.length_m * frac
			var sp: SplineSample = spline.sample_at_distance(d)
			var road_hit: SurfaceSample = TerrainChunkBuilder.query_surface_at_position(sp.position, spline, d, 0.0)
			if road_hit == null:
				return "Null SurfaceSample on track %s at frac=%.2f" % [String(tc.event_id), frac]
			if tc.event_id in urban_tarmac_ids:
				if road_hit.surface_type != RallyEnums.SurfaceType.TARMAC:
					return "Urban paved roadbed mislabeled on %s at frac=%.2f (got %d, expected TARMAC)" % [
						String(tc.event_id), frac, int(road_hit.surface_type)
					]
				# Sidewalk (within +4.6m) must also remain paved TARMAC (zero sand/snow leaking onto sidewalk)
				var sw_pos: Vector3 = sp.position + sp.right * (sp.road_half_width + 2.0)
				var sw_hit: SurfaceSample = TerrainChunkBuilder.query_surface_at_position(sw_pos, spline, d, 0.0)
				if sw_hit.surface_type != RallyEnums.SurfaceType.TARMAC:
					return "Urban sidewalk mislabeled on %s (got %d, expected TARMAC)" % [String(tc.event_id), int(sw_hit.surface_type)]

	# Verify strict per-wheel VFX gating in SurfaceVfxController
	var vfx: SurfaceVfxController = SurfaceVfxController.new()
	_tree.root.add_child(vfx)

	# 1. Clean rolling dry TARMAC -> zero dust, zero chips, zero spray, zero skids
	var tel_roll: VehicleTelemetry = VehicleTelemetry.new()
	tel_roll.speed_mps = 26.0
	for i: int in range(4):
		tel_roll.wheel_states[i].grounded = true
		tel_roll.wheel_states[i].surface_type = RallyEnums.SurfaceType.TARMAC
		tel_roll.wheel_states[i].slip_ratio = 0.02
		tel_roll.wheel_states[i].slip_angle_rad = 0.01
		tel_roll.wheel_states[i].contact_point = Vector3(float(i), 0.0, 0.0)
	vfx.update_from_telemetry(tel_roll, Vector3.FORWARD, 0.0)
	var tarmac_roll_clean: bool = (
		not vfx._wheel_emitters[0].emitting
		and not vfx._gravel_emitters[0].emitting
		and not vfx._spray_emitters[0].emitting
		and vfx.skid_pool.get_active_count() == 0
	)

	# 2. Hard drifting dry TARMAC -> tire smoke ON, chips OFF, skids > 0
	tel_roll.wheel_states[0].slip_ratio = 0.55
	tel_roll.wheel_states[0].contact_point = Vector3(0.0, 0.0, -2.0)
	vfx.update_from_telemetry(tel_roll, Vector3.FORWARD, 0.0)
	var tarmac_drift_ok: bool = (
		vfx._wheel_emitters[0].emitting
		and not vfx._gravel_emitters[0].emitting
		and vfx.skid_pool.get_active_count() > 0
	)

	# 3. SHALLOW_WATER -> spray ON, dry dust OFF, chips OFF, no new rubber skid
	var skids_before_water: int = vfx.skid_pool.get_active_count()
	tel_roll.wheel_states[1].surface_type = RallyEnums.SurfaceType.SHALLOW_WATER
	tel_roll.wheel_states[1].slip_ratio = 0.45
	tel_roll.wheel_states[1].contact_point = Vector3(1.0, 0.0, -5.0)
	vfx.update_from_telemetry(tel_roll, Vector3.FORWARD, 0.0)
	var water_ok: bool = (
		vfx._spray_emitters[1].emitting
		and not vfx._wheel_emitters[1].emitting
		and not vfx._gravel_emitters[1].emitting
		and vfx.skid_pool.get_active_count() == skids_before_water
	)

	# 4. SAND -> sand plume ON, chips ON, spray OFF
	tel_roll.wheel_states[2].surface_type = RallyEnums.SurfaceType.SAND
	tel_roll.wheel_states[2].slip_ratio = 0.10
	tel_roll.wheel_states[2].contact_point = Vector3(2.0, 0.0, -8.0)
	vfx.update_from_telemetry(tel_roll, Vector3.FORWARD, 0.0)
	var sand_ok: bool = (
		vfx._wheel_emitters[2].emitting
		and vfx._gravel_emitters[2].emitting
		and not vfx._spray_emitters[2].emitting
	)

	vfx.queue_free()
	await _tree.physics_frame

	if not tarmac_roll_clean:
		return "Clean rolling dry TARMAC emitted unwanted dust/chips/spray/skids"
	if not tarmac_drift_ok:
		return "Drifting TARMAC failed to emit tire smoke + skid marks without gravel chips"
	if not water_ok:
		return "SHALLOW_WATER failed strict spray-only VFX gating"
	if not sand_ok:
		return "SAND failed to emit sand plume + ballistic chips without water spray"
	return ""
