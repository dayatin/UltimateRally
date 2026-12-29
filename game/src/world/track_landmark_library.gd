class_name TrackLandmarkLibrary
extends RefCounted

## Modular loader and deterministic, non-repetitive track-exclusive placer for all
## 18 bespoke Blender GLB assets (bridges, tunnels, buildings, utility infrastructure).
## Attaches instances cleanly under WorldStreamer's active chunks or stage root so
## floating-origin shifts keep every landmark locked to the road without leaks.

const ASSET_PATHS: Dictionary = {
	# Bridges (4)
	"bridge_alpine_truss_01": "res://assets/models/bridges/bridge_alpine_truss_01/bridge_alpine_truss_01.glb",
	"bridge_forest_timber_01": "res://assets/models/bridges/bridge_forest_timber_01/bridge_forest_timber_01.glb",
	"bridge_coastal_viaduct_01": "res://assets/models/bridges/bridge_coastal_viaduct_01/bridge_coastal_viaduct_01.glb",
	"bridge_nordic_concrete_01": "res://assets/models/bridges/bridge_nordic_concrete_01/bridge_nordic_concrete_01.glb",
	# Tunnels (3)
	"tunnel_alpine_concrete_01": "res://assets/models/tunnels/tunnel_alpine_concrete_01/tunnel_alpine_concrete_01.glb",
	"tunnel_nordic_snowshed_01": "res://assets/models/tunnels/tunnel_nordic_snowshed_01/tunnel_nordic_snowshed_01.glb",
	"tunnel_rockcut_01": "res://assets/models/tunnels/tunnel_rockcut_01/tunnel_rockcut_01.glb",
	# Buildings (6 rural + 4 NYC)
	"bldg_service_garage_01": "res://assets/models/buildings/bldg_service_garage_01/bldg_service_garage_01.glb",
	"bldg_timing_tower_01": "res://assets/models/buildings/bldg_timing_tower_01/bldg_timing_tower_01.glb",
	"bldg_grandstand_01": "res://assets/models/buildings/bldg_grandstand_01/bldg_grandstand_01.glb",
	"bldg_alpine_chalet_01": "res://assets/models/buildings/bldg_alpine_chalet_01/bldg_alpine_chalet_01.glb",
	"bldg_desert_outpost_01": "res://assets/models/buildings/bldg_desert_outpost_01/bldg_desert_outpost_01.glb",
	"bldg_nordic_cabin_01": "res://assets/models/buildings/bldg_nordic_cabin_01/bldg_nordic_cabin_01.glb",
	"bldg_nyc_artdeco_tower_01": "res://assets/models/buildings_nyc/bldg_nyc_artdeco_tower_01/bldg_nyc_artdeco_tower_01.glb",
	"bldg_nyc_glass_tower_01": "res://assets/models/buildings_nyc/bldg_nyc_glass_tower_01/bldg_nyc_glass_tower_01.glb",
	"bldg_nyc_brownstone_block_01": "res://assets/models/buildings_nyc/bldg_nyc_brownstone_block_01/bldg_nyc_brownstone_block_01.glb",
	"bldg_nyc_corner_plaza_01": "res://assets/models/buildings_nyc/bldg_nyc_corner_plaza_01/bldg_nyc_corner_plaza_01.glb",
	# Buildings (4 Desert City)
	"bldg_desert_spire_01": "res://assets/models/buildings_desert_city/bldg_desert_spire_01/bldg_desert_spire_01.glb",
	"bldg_desert_windtower_01": "res://assets/models/buildings_desert_city/bldg_desert_windtower_01/bldg_desert_windtower_01.glb",
	"bldg_desert_souk_arcade_01": "res://assets/models/buildings_desert_city/bldg_desert_souk_arcade_01/bldg_desert_souk_arcade_01.glb",
	"bldg_desert_arch_gate_01": "res://assets/models/buildings_desert_city/bldg_desert_arch_gate_01/bldg_desert_arch_gate_01.glb",
	# Buildings (4 Russian City)
	"bldg_russian_sister_tower_01": "res://assets/models/buildings_russian_city/bldg_russian_sister_tower_01/bldg_russian_sister_tower_01.glb",
	"bldg_russian_neoclassical_01": "res://assets/models/buildings_russian_city/bldg_russian_neoclassical_01/bldg_russian_neoclassical_01.glb",
	"bldg_russian_cathedral_01": "res://assets/models/buildings_russian_city/bldg_russian_cathedral_01/bldg_russian_cathedral_01.glb",
	"bldg_russian_avenue_gate_01": "res://assets/models/buildings_russian_city/bldg_russian_avenue_gate_01/bldg_russian_avenue_gate_01.glb",
	# Bridges (5)
	"bridge_nyc_suspension_01": "res://assets/models/bridges/bridge_nyc_suspension_01/bridge_nyc_suspension_01.glb",
	# Utilities (5)
	"util_wood_pole_01": "res://assets/models/utilities/util_wood_pole_01/util_wood_pole_01.glb",
	"util_concrete_pole_01": "res://assets/models/utilities/util_concrete_pole_01/util_concrete_pole_01.glb",
	"util_street_lamp_01": "res://assets/models/utilities/util_street_lamp_01/util_street_lamp_01.glb",
	"util_catenary_cable_01": "res://assets/models/utilities/util_catenary_cable_01/util_catenary_cable_01.glb",
	"util_sign_gantry_01": "res://assets/models/utilities/util_sign_gantry_01/util_sign_gantry_01.glb",
}

static var _scene_cache: Dictionary = {} # String -> PackedScene


static func get_asset_scene(asset_id: String) -> PackedScene:
	if _scene_cache.has(asset_id):
		return _scene_cache[asset_id] as PackedScene
	if not ASSET_PATHS.has(asset_id):
		return null
	var path: String = str(ASSET_PATHS[asset_id])
	if not ResourceLoader.exists(path):
		return null
	var packed: PackedScene = load(path) as PackedScene
	if packed != null:
		_scene_cache[asset_id] = packed
	return packed


static func get_available_asset_count() -> int:
	var count: int = 0
	for asset_id: String in ASSET_PATHS.keys():
		if get_asset_scene(asset_id) != null:
			count += 1
	return count


## Releases cached PackedScenes when switching tracks so unused city GLB libraries don't accumulate in RAM.
static func clear_scene_cache() -> void:
	_scene_cache.clear()


## Builds a deterministic, biome-exclusive composition plan for a stage (shared start/finish
## precinct + non-periodic landmark bridges, tunnels, buildings, and utility lines).
static func build_stage_landmark_plan(
	biome: RallyEnums.BiomeType,
	world_seed: int,
	stage_length_m: float
) -> Array[Dictionary]:
	var plan: Array[Dictionary] = []

	# 1. Start / Finish precinct (d = 0..35m) — safely offset outside roadbed clearance
	var is_city: bool = (
		biome == RallyEnums.BiomeType.NEW_YORK_CITY
		or biome == RallyEnums.BiomeType.DESERT_CITY
		or biome == RallyEnums.BiomeType.RUSSIAN_CITY
	)
	var lamp_lat: float = 9.6 if is_city else 7.6
	var sf_off: float = 5.0 if is_city else 0.0
	plan.append({"id": "util_sign_gantry_01", "dist_m": 2.0, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.05})
	plan.append({"id": "bldg_timing_tower_01", "dist_m": 6.0, "lat_m": 13.5 + sf_off, "yaw_off": -PI * 0.5, "y_off": -0.15})
	plan.append({"id": "bldg_service_garage_01", "dist_m": 22.0, "lat_m": 15.0 + sf_off, "yaw_off": -PI * 0.5, "y_off": -0.15})
	plan.append({"id": "bldg_grandstand_01", "dist_m": 14.0, "lat_m": -(14.8 + sf_off), "yaw_off": PI * 0.5, "y_off": -0.15})
	plan.append({"id": "util_street_lamp_01", "dist_m": 10.0, "lat_m": lamp_lat, "yaw_off": -PI * 0.5, "y_off": -0.05})
	plan.append({"id": "util_street_lamp_01", "dist_m": 10.0, "lat_m": -lamp_lat, "yaw_off": PI * 0.5, "y_off": -0.05})

	# 1b. Dedicated expansive New York City skyline, avenue lamps & suspension bridge layout
	if biome == RallyEnums.BiomeType.NEW_YORK_CITY:
		var nyc_bldgs: Array[String] = [
			"bldg_nyc_artdeco_tower_01",
			"bldg_nyc_glass_tower_01",
			"bldg_nyc_brownstone_block_01",
			"bldg_nyc_corner_plaza_01",
		]
		var nyc_max_d: float = maxf(stage_length_m - 60.0, 600.0)
		var bridge_d: float = nyc_max_d * 0.34
		plan.append({"id": "bridge_nyc_suspension_01", "dist_m": bridge_d, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.10})
		var city_d: float = 72.0
		var b_idx: int = 0
		while city_d < nyc_max_d:
			var ch: int = PropScatterGenerator.derive_chunk_seed(world_seed, b_idx, 9413)
			# Skip building right behind the bridge towers
			if absf(city_d - bridge_d) > 36.0:
				var left_id: String = nyc_bldgs[ch % nyc_bldgs.size()]
				var right_id: String = nyc_bldgs[(ch >> 4) % nyc_bldgs.size()]
				var left_lat: float = -(23.0 + float((ch >> 8) % 5))
				var right_lat: float = 23.0 + float((ch >> 12) % 5)
				plan.append({"id": left_id, "dist_m": city_d, "lat_m": left_lat, "yaw_off": PI * 0.5, "y_off": -0.20})
				plan.append({"id": right_id, "dist_m": city_d, "lat_m": right_lat, "yaw_off": -PI * 0.5, "y_off": -0.20})
			# Symmetric Manhattan street lamps along both sidewalks (budget-capped)
			if b_idx < 18 and (b_idx % 2 == 0):
				plan.append({"id": "util_street_lamp_01", "dist_m": city_d, "lat_m": -9.6, "yaw_off": PI * 0.5, "y_off": -0.05})
				plan.append({"id": "util_street_lamp_01", "dist_m": city_d, "lat_m": 9.6, "yaw_off": -PI * 0.5, "y_off": -0.05})
			city_d += 46.0 + float((ch >> 16) % 14)
			b_idx += 1
		return plan

	# 1c. Dedicated Desert City oasis skyline, monumental arch gates & boulevard lamps
	if biome == RallyEnums.BiomeType.DESERT_CITY:
		var dc_bldgs: Array[String] = [
			"bldg_desert_spire_01",
			"bldg_desert_windtower_01",
			"bldg_desert_souk_arcade_01",
		]
		var dc_max_d: float = maxf(stage_length_m - 60.0, 600.0)
		var gate_1_d: float = dc_max_d * 0.28
		var gate_2_d: float = dc_max_d * 0.68
		plan.append({"id": "bldg_desert_arch_gate_01", "dist_m": gate_1_d, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.10})
		plan.append({"id": "bldg_desert_arch_gate_01", "dist_m": gate_2_d, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.10})
		var dc_d: float = 82.0
		var dc_idx: int = 0
		while dc_d < dc_max_d:
			var dh: int = PropScatterGenerator.derive_chunk_seed(world_seed, dc_idx, 9721)
			if absf(dc_d - gate_1_d) > 36.0 and absf(dc_d - gate_2_d) > 36.0:
				var left_dc: String = dc_bldgs[dh % dc_bldgs.size()]
				var right_dc: String = dc_bldgs[(dh >> 4) % dc_bldgs.size()]
				var l_lat: float = -(23.5 + float((dh >> 8) % 6))
				var r_lat: float = 23.5 + float((dh >> 12) % 6)
				plan.append({"id": left_dc, "dist_m": dc_d, "lat_m": l_lat, "yaw_off": PI * 0.5, "y_off": -0.20})
				if (dh & 3) != 0: # Leave occasional open dune vistas
					plan.append({"id": right_dc, "dist_m": dc_d, "lat_m": r_lat, "yaw_off": -PI * 0.5, "y_off": -0.20})
			if dc_idx < 16 and (dc_idx % 2 == 0):
				plan.append({"id": "util_street_lamp_01", "dist_m": dc_d, "lat_m": -9.4, "yaw_off": PI * 0.5, "y_off": -0.05})
				plan.append({"id": "util_street_lamp_01", "dist_m": dc_d, "lat_m": 9.4, "yaw_off": -PI * 0.5, "y_off": -0.05})
			dc_d += 54.0 + float((dh >> 16) % 18)
			dc_idx += 1
		return plan

	# 1d. Dedicated Russian City winter avenue, cathedral cupolas & grand red-brick gates
	if biome == RallyEnums.BiomeType.RUSSIAN_CITY:
		var ru_bldgs: Array[String] = [
			"bldg_russian_sister_tower_01",
			"bldg_russian_neoclassical_01",
			"bldg_russian_cathedral_01",
		]
		var ru_max_d: float = maxf(stage_length_m - 60.0, 600.0)
		var ru_gate_1_d: float = ru_max_d * 0.32
		var ru_gate_2_d: float = ru_max_d * 0.72
		plan.append({"id": "bldg_russian_avenue_gate_01", "dist_m": ru_gate_1_d, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.10})
		plan.append({"id": "bldg_russian_avenue_gate_01", "dist_m": ru_gate_2_d, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.10})
		var ru_d: float = 78.0
		var ru_idx: int = 0
		while ru_d < ru_max_d:
			var rh: int = PropScatterGenerator.derive_chunk_seed(world_seed, ru_idx, 9857)
			if absf(ru_d - ru_gate_1_d) > 36.0 and absf(ru_d - ru_gate_2_d) > 36.0:
				var left_ru: String = ru_bldgs[rh % ru_bldgs.size()]
				var right_ru: String = ru_bldgs[(rh >> 4) % ru_bldgs.size()]
				var rl_lat: float = -(23.5 + float((rh >> 8) % 5))
				var rr_lat: float = 23.5 + float((rh >> 12) % 5)
				plan.append({"id": left_ru, "dist_m": ru_d, "lat_m": rl_lat, "yaw_off": PI * 0.5, "y_off": -0.20})
				plan.append({"id": right_ru, "dist_m": ru_d, "lat_m": rr_lat, "yaw_off": -PI * 0.5, "y_off": -0.20})
			if ru_idx < 16 and (ru_idx % 2 == 0):
				plan.append({"id": "util_street_lamp_01", "dist_m": ru_d, "lat_m": -9.6, "yaw_off": PI * 0.5, "y_off": -0.05})
				plan.append({"id": "util_street_lamp_01", "dist_m": ru_d, "lat_m": 9.6, "yaw_off": -PI * 0.5, "y_off": -0.05})
			ru_d += 50.0 + float((rh >> 16) % 16)
			ru_idx += 1
		return plan

	# 2. Biome-exclusive landmark palette (no duplicated composition across tracks)
	var bridge_id: String = ""
	var tunnel_id: String = ""
	var bldg_id: String = ""
	var pole_id: String = ""
	var has_cables: bool = false

	match biome:
		RallyEnums.BiomeType.ALPINE_PASS, RallyEnums.BiomeType.NIGHT_MOUNTAIN:
			bridge_id = "bridge_alpine_truss_01"
			tunnel_id = "tunnel_alpine_concrete_01"
			bldg_id = "bldg_alpine_chalet_01"
			pole_id = "util_concrete_pole_01"
			has_cables = true
		RallyEnums.BiomeType.FOREST_GRAVEL, RallyEnums.BiomeType.AUTUMN_HIGHLAND, RallyEnums.BiomeType.TROPICAL_RAINFOREST:
			bridge_id = "bridge_forest_timber_01"
			tunnel_id = ""
			bldg_id = ""
			pole_id = "util_wood_pole_01"
			has_cables = true
		RallyEnums.BiomeType.COASTAL_CLIFF, RallyEnums.BiomeType.SAVANNAH_DIRT:
			bridge_id = "bridge_coastal_viaduct_01"
			tunnel_id = "tunnel_rockcut_01"
			bldg_id = ""
			pole_id = "util_concrete_pole_01"
			has_cables = (biome == RallyEnums.BiomeType.COASTAL_CLIFF)
		RallyEnums.BiomeType.NORDIC_SNOW:
			bridge_id = "bridge_nordic_concrete_01"
			tunnel_id = "tunnel_nordic_snowshed_01"
			bldg_id = "bldg_nordic_cabin_01"
			pole_id = "util_wood_pole_01"
			has_cables = true
		RallyEnums.BiomeType.DESERT_CANYON:
			bridge_id = ""
			tunnel_id = "tunnel_rockcut_01"
			bldg_id = "bldg_desert_outpost_01"
			pole_id = ""
			has_cables = false
		RallyEnums.BiomeType.VOLCANIC_ASH:
			bridge_id = "bridge_nordic_concrete_01"
			tunnel_id = "tunnel_rockcut_01"
			bldg_id = ""
			pole_id = ""
			has_cables = false

	# 3. Non-periodic deterministic landmark scattering with wide spacing & strict cooldown.
	# NOTE: Road-crossing bridges are intentionally omitted over un-excavated flat terrain so
	# cars never clip through solid piers/decks; all 4 bridge GLBs remain validated in ASSET_PATHS.
	var max_d: float = maxf(stage_length_m - 120.0, 600.0)
	var cursor_d: float = 340.0
	var placed_tunnel: bool = false
	var idx: int = 0
	while cursor_d < max_d:
		var h: int = PropScatterGenerator.derive_chunk_seed(world_seed, idx, 8821)
		var slot: int = h % 100
		var side: float = -1.0 if ((h >> 8) & 1) == 0 else 1.0
		if tunnel_id != "" and not placed_tunnel and slot >= 28 and slot < 74:
			plan.append({"id": tunnel_id, "dist_m": cursor_d, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.05})
			placed_tunnel = true
			cursor_d += 480.0 + float((h >> 12) % 240)
		elif bldg_id != "":
			plan.append({"id": bldg_id, "dist_m": cursor_d, "lat_m": side * (16.5 + float((h >> 10) % 7)), "yaw_off": -side * PI * 0.5, "y_off": -0.18})
			cursor_d += 420.0 + float((h >> 14) % 260)
		else:
			cursor_d += 380.0 + float((h >> 14) % 220)
		idx += 1

	# 4. Track-appropriate utility pole & catenary cable runs (only along select scenic segments)
	if pole_id != "":
		var run_start: float = 160.0 + float(PropScatterGenerator.derive_chunk_seed(world_seed, 1, 5503) % 120)
		var pole_side: float = 1.0 if (world_seed & 1) == 0 else -1.0
		var pole_count: int = mini(int((max_d - run_start) / 280.0), 8)
		for p_i: int in range(pole_count):
			var pd: float = run_start + float(p_i) * 28.0
			if pd >= max_d:
				break
			plan.append({"id": pole_id, "dist_m": pd, "lat_m": pole_side * 9.8, "yaw_off": 0.0, "y_off": -0.12})
			if has_cables and p_i < pole_count - 1:
				plan.append({"id": "util_catenary_cable_01", "dist_m": pd + 14.0, "lat_m": pole_side * 9.8, "yaw_off": 0.0, "y_off": -0.12})

	return plan


## Instantiates a landmark plan into a dedicated Node3D container aligned to the spline.
static func spawn_landmarks_for_stage(
	parent: Node3D,
	spline: RoadSplineGenerator,
	biome: RallyEnums.BiomeType,
	world_seed: int,
	stage_length_m: float,
	vis_range_end: float = 420.0
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "TrackLandmarks"
	parent.add_child(root)
	if spline == null:
		return root

	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(world_seed)
	var plan: Array[Dictionary] = build_stage_landmark_plan(biome, world_seed, stage_length_m)
	for entry: Dictionary in plan:
		var aid: String = str(entry["id"])
		var packed: PackedScene = get_asset_scene(aid)
		if packed == null:
			continue
		var inst: Node3D = packed.instantiate() as Node3D
		if inst == null:
			continue
		var d_m: float = float(entry["dist_m"])
		var lat_m: float = float(entry["lat_m"])
		var yaw_off: float = float(entry["yaw_off"])
		var y_off: float = float(entry["y_off"])
		var s: SplineSample = spline.sample_at_distance(d_m)
		var flat_fwd: Vector3 = Vector3(s.forward.x, 0.0, s.forward.z)
		flat_fwd = flat_fwd.normalized() if flat_fwd.length_squared() > 0.001 else Vector3.FORWARD
		var flat_right: Vector3 = flat_fwd.cross(Vector3.UP).normalized()
		var target_pos: Vector3 = s.position + flat_right * lat_m
		# Seat off-roadside buildings & structures on actual blended terrain height (slight -0.25m foundation embed)
		if absf(lat_m) > 8.0 and not aid.begins_with("util_catenary"):
			target_pos.y = builder.sample_blended_terrain_height(target_pos, lat_m, s.road_half_width, spline, d_m) - 0.25
		inst.position = target_pos + Vector3(0.0, y_off, 0.0)
		inst.basis = Basis.looking_at(flat_fwd, Vector3.UP) * Basis(Vector3.UP, yaw_off)
		PbrMaterialFactory.upgrade_glb_materials(inst)
		var asset_vis_end: float = vis_range_end
		if aid.begins_with("util_street_lamp") or aid.begins_with("util_wood_pole") or aid.begins_with("util_concrete_pole") or aid.begins_with("util_catenary"):
			asset_vis_end = minf(vis_range_end, 220.0)
		elif aid.begins_with("bldg_nyc_") or aid.begins_with("bldg_desert_") or aid.begins_with("bldg_russian_") or aid.begins_with("bridge_nyc_"):
			asset_vis_end = maxf(vis_range_end, 520.0)
		_apply_visibility_range(inst, asset_vis_end)
		root.add_child(inst)
	return root


static func _apply_visibility_range(node: Node, vis_end: float) -> void:
	var g: GeometryInstance3D = node as GeometryInstance3D
	if g != null:
		g.visibility_range_end = vis_end
		g.visibility_range_end_margin = 28.0
	for child: Node in node.get_children():
		_apply_visibility_range(child, vis_end)
