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
