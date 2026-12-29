extends RefCounted


func _get_tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func test_all_18_bespoke_glb_landmarks_load_cleanly() -> String:
	var loaded: int = TrackLandmarkLibrary.get_available_asset_count()
	if loaded != TrackLandmarkLibrary.ASSET_PATHS.size() or loaded < 31:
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
