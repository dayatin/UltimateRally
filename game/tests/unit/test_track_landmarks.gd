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
		var has_cars: bool = lm_root.get_node_or_null("UrbanParkedTraffic") != null
		var active_near: int = TrackLandmarkLibrary.update_spatial_streaming(lm_root, Vector3.ZERO, 220.0)
		var total_nodes: int = lm_root.get_child_count()
		holder.queue_free()
		if bldg_colliders < 10 or pier_colliders < 1 or not (has_xwalk and has_xroad and has_peds and has_cars):
			return "Urban track %s missing colliders/cross-streets/population (bldg=%d, pier=%d)" % [String(eid), bldg_colliders, pier_colliders]
		if active_near >= total_nodes:
			return "Spatial streaming failed to cull distant landmarks in %s (%d/%d)" % [String(eid), active_near, total_nodes]

		var amb: UrbanAmbienceController = UrbanAmbienceController.new()
		_get_tree().root.add_child(amb)
		amb.setup_for_biome(tc.biome)
		var amb_ok: bool = amb.is_active()
		amb.queue_free()
		if not amb_ok:
			return "UrbanAmbienceController failed to activate for %s" % String(eid)
	return ""
