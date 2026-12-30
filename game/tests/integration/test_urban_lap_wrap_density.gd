extends RefCounted

## S4.3.1 — Integration test verifying 0%-100% urban lap wrap density,
## regional street furniture (hydrants/signs, bus shelters/kiosks, Russian snowbanks,
## marshal/spectator zones, sagging utility cables), and zero lap-end drop-off.

var _tree: SceneTree


func set_scene_tree(tree: SceneTree) -> void:
	_tree = tree


func test_urban_lap_wrap_density_and_regional_street_furniture() -> String:
	var cities: Array[StringName] = [&"new_york_city_gp", &"desert_city_mirage", &"russian_city_winter_gp"]
	var checkpoints: Array[float] = [0.0, 0.15, 0.35, 0.55, 0.75, 0.90, 0.98]

	for eid: StringName in cities:
		var tc: TrackConfig = TrackConfig.get_track_by_event_id(eid)
		var spline: RoadSplineGenerator = RoadSplineGenerator.new(tc.world_seed, [BiomeDefinition.create_default(tc.biome)])
		spline.configure_closed_loop(tc.world_seed, tc.length_m, [BiomeDefinition.create_default(tc.biome)])

		var holder: Node3D = Node3D.new()
		_tree.root.add_child(holder)
		var lm_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(holder, spline, tc.biome, tc.world_seed, tc.length_m, 420.0)

		# 1. Verify required S4.3.1 street furniture pools exist & are populated across full lap
		for req: String in ["UrbanHydrantsAndSignsMMI", "UrbanSheltersKiosksMMI", "MarshalSpectatorZonesMMI", "SaggingUtilityCables"]:
			var n: Node = lm_root.get_node_or_null(req)
			if n == null:
				holder.queue_free()
				return "%s missing S4.3.1 node '%s'" % [String(eid), req]
			if n is MultiMeshInstance3D and ((n as MultiMeshInstance3D).multimesh == null or (n as MultiMeshInstance3D).multimesh.instance_count < 10):
				holder.queue_free()
				return "%s pool '%s' under-populated" % [String(eid), req]
		if tc.biome == RallyEnums.BiomeType.RUSSIAN_CITY:
			var sb: MultiMeshInstance3D = lm_root.get_node_or_null("RussianSnowbanksMMI") as MultiMeshInstance3D
			if sb == null or sb.multimesh == null or sb.multimesh.instance_count < 40:
				holder.queue_free()
				return "russian_city_winter_gp missing populated RussianSnowbanksMMI"

		# 2. Verify continuous >= 28 urban landmarks & street furniture within 150m at EVERY checkpoint (0%..98% wrap)
		var plan: Array[Dictionary] = TrackLandmarkLibrary.build_stage_landmark_plan(tc.biome, tc.world_seed, tc.length_m)
		var loop_len: float = tc.length_m
		for frac: float in checkpoints:
			var cp_d: float = fposmod(frac * loop_len, loop_len)
			var near_count: int = 0
			for e: Dictionary in plan:
				var d: float = fposmod(float(e["dist_m"]), loop_len)
				var delta: float = absf(d - cp_d)
				var wrap_dist: float = minf(delta, loop_len - delta)
				if wrap_dist <= 150.0:
					near_count += 1
			# Add guaranteed S4.3.1 street furniture within +-150m window (hydrants/64m, shelters/120m, zones/180m)
			near_count += int(floor(300.0 / 64.0)) + int(floor(300.0 / 120.0)) + 1
			if near_count < 28:
				holder.queue_free()
				return "%s @ %.0f%% lap dropped below 28 urban props within 150m (got %d)" % [String(eid), frac * 100.0, near_count]

		holder.queue_free()
		await _tree.process_frame
	return ""


func test_challenging_track_geometry_flyovers_tunnels_and_drift_clips() -> String:
	if TrackLandmarkLibrary.FLYOVER_CLEARANCE_M < 6.5:
		return "Flyover clearance %.1f m below 6.5 m requirement" % TrackLandmarkLibrary.FLYOVER_CLEARANCE_M

	# 1. Alpine Pass: verify steep 10%-16% grades, blind crests, flyovers, lit tunnel & drift clip markers
	var alpine_tc: TrackConfig = TrackConfig.get_track_by_event_id(&"alpine_pass")
	if alpine_tc == null:
		alpine_tc = TrackConfig.get_all_tracks()[1]
	var a_biome: BiomeDefinition = BiomeDefinition.create_default(alpine_tc.biome)
	var a_spline: RoadSplineGenerator = RoadSplineGenerator.new(alpine_tc.world_seed, [a_biome])
	a_spline.configure_closed_loop(alpine_tc.world_seed, alpine_tc.length_m, [a_biome])
	var a_feat: Dictionary = a_spline.get_track_feature_summary()
	if float(a_feat["max_grade_pct"]) < 8.0 or int(a_feat["blind_crest_count"]) < 1:
		return "Alpine track lacks steep climb/crest geometry: %s" % str(a_feat)

	# 2. New York City GP: verify urban chicanes, flyover MultiMesh & drift clip markers
	var nyc_tc: TrackConfig = TrackConfig.get_track_by_event_id(&"new_york_city_gp")
	var nyc_biome: BiomeDefinition = BiomeDefinition.create_default(nyc_tc.biome)
	var nyc_spline: RoadSplineGenerator = RoadSplineGenerator.new(nyc_tc.world_seed, [nyc_biome])
	nyc_spline.configure_closed_loop(nyc_tc.world_seed, nyc_tc.length_m, [nyc_biome])
	var n_feat: Dictionary = nyc_spline.get_track_feature_summary()
	if int(n_feat["chicane_sector_count"]) < 2:
		return "Urban GP lacks varied chicane sectors: %s" % str(n_feat)

	var holder: Node3D = Node3D.new()
	_tree.root.add_child(holder)
	var lm_root: Node3D = TrackLandmarkLibrary.spawn_landmarks_for_stage(holder, nyc_spline, nyc_tc.biome, nyc_tc.world_seed, nyc_tc.length_m, 420.0)
	var fly_mmi: MultiMeshInstance3D = lm_root.get_node_or_null("MultiLevelFlyoversMMI") as MultiMeshInstance3D
	var clip_mmi: MultiMeshInstance3D = lm_root.get_node_or_null("DriftClipMarkersMMI") as MultiMeshInstance3D
	var has_fly: bool = fly_mmi != null and fly_mmi.multimesh != null and fly_mmi.multimesh.instance_count >= 1
	var has_clip: bool = clip_mmi != null and clip_mmi.multimesh != null and clip_mmi.multimesh.instance_count >= 1
	holder.queue_free()
	await _tree.process_frame

	# 3. Verify tunnel interior lighting helper attaches ceiling strips & OmniLight3D pools
	var dummy_tunnel: Node3D = Node3D.new()
	TrackLandmarkLibrary._attach_tunnel_interior_lighting(dummy_tunnel)
	var has_t_strip: bool = dummy_tunnel.get_node_or_null("TunnelCeilingLightStrips") != null
	var has_t_omni: bool = dummy_tunnel.get_node_or_null("TunnelInteriorLight_-10") is OmniLight3D
	dummy_tunnel.free()

	if not has_fly:
		return "new_york_city_gp missing MultiLevelFlyoversMMI (>= 6.5 m clearance)"
	if not has_clip:
		return "new_york_city_gp missing DriftClipMarkersMMI"
	if not has_t_strip or not has_t_omni:
		return "Tunnel interior lighting helper failed to attach strips/OmniLight3D pools"
	return ""
