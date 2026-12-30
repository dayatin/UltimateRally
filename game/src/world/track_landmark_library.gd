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
	# Buildings (8 New York City)
	"bldg_nyc_artdeco_tower_01": "res://assets/models/buildings_nyc/bldg_nyc_artdeco_tower_01/bldg_nyc_artdeco_tower_01.glb",
	"bldg_nyc_glass_tower_01": "res://assets/models/buildings_nyc/bldg_nyc_glass_tower_01/bldg_nyc_glass_tower_01.glb",
	"bldg_nyc_brownstone_block_01": "res://assets/models/buildings_nyc/bldg_nyc_brownstone_block_01/bldg_nyc_brownstone_block_01.glb",
	"bldg_nyc_corner_plaza_01": "res://assets/models/buildings_nyc/bldg_nyc_corner_plaza_01/bldg_nyc_corner_plaza_01.glb",
	"bldg_nyc_soho_loft_01": "res://assets/models/buildings_nyc/bldg_nyc_soho_loft_01/bldg_nyc_soho_loft_01.glb",
	"bldg_nyc_tenement_01": "res://assets/models/buildings_nyc/bldg_nyc_tenement_01/bldg_nyc_tenement_01.glb",
	"bldg_nyc_flatiron_01": "res://assets/models/buildings_nyc/bldg_nyc_flatiron_01/bldg_nyc_flatiron_01.glb",
	"bldg_nyc_financial_01": "res://assets/models/buildings_nyc/bldg_nyc_financial_01/bldg_nyc_financial_01.glb",
	# Buildings (8 Desert City)
	"bldg_desert_spire_01": "res://assets/models/buildings_desert_city/bldg_desert_spire_01/bldg_desert_spire_01.glb",
	"bldg_desert_windtower_01": "res://assets/models/buildings_desert_city/bldg_desert_windtower_01/bldg_desert_windtower_01.glb",
	"bldg_desert_souk_arcade_01": "res://assets/models/buildings_desert_city/bldg_desert_souk_arcade_01/bldg_desert_souk_arcade_01.glb",
	"bldg_desert_arch_gate_01": "res://assets/models/buildings_desert_city/bldg_desert_arch_gate_01/bldg_desert_arch_gate_01.glb",
	"bldg_desert_mashrabiya_01": "res://assets/models/buildings_desert_city/bldg_desert_mashrabiya_01/bldg_desert_mashrabiya_01.glb",
	"bldg_desert_courtyard_villa_01": "res://assets/models/buildings_desert_city/bldg_desert_courtyard_villa_01/bldg_desert_courtyard_villa_01.glb",
	"bldg_desert_hotel_01": "res://assets/models/buildings_desert_city/bldg_desert_hotel_01/bldg_desert_hotel_01.glb",
	"bldg_desert_emirate_tower_01": "res://assets/models/buildings_desert_city/bldg_desert_emirate_tower_01/bldg_desert_emirate_tower_01.glb",
	# Buildings (8 Russian City)
	"bldg_russian_sister_tower_01": "res://assets/models/buildings_russian_city/bldg_russian_sister_tower_01/bldg_russian_sister_tower_01.glb",
	"bldg_russian_neoclassical_01": "res://assets/models/buildings_russian_city/bldg_russian_neoclassical_01/bldg_russian_neoclassical_01.glb",
	"bldg_russian_cathedral_01": "res://assets/models/buildings_russian_city/bldg_russian_cathedral_01/bldg_russian_cathedral_01.glb",
	"bldg_russian_avenue_gate_01": "res://assets/models/buildings_russian_city/bldg_russian_avenue_gate_01/bldg_russian_avenue_gate_01.glb",
	"bldg_russian_winter_palace_01": "res://assets/models/buildings_russian_city/bldg_russian_winter_palace_01/bldg_russian_winter_palace_01.glb",
	"bldg_russian_imperial_arcade_01": "res://assets/models/buildings_russian_city/bldg_russian_imperial_arcade_01/bldg_russian_imperial_arcade_01.glb",
	"bldg_russian_constructivist_01": "res://assets/models/buildings_russian_city/bldg_russian_constructivist_01/bldg_russian_constructivist_01.glb",
	"bldg_russian_moscow_tower_01": "res://assets/models/buildings_russian_city/bldg_russian_moscow_tower_01/bldg_russian_moscow_tower_01.glb",
	# Bridges (5)
	"bridge_nyc_suspension_01": "res://assets/models/bridges/bridge_nyc_suspension_01/bridge_nyc_suspension_01.glb",
	# Utilities (5)
	"util_wood_pole_01": "res://assets/models/utilities/util_wood_pole_01/util_wood_pole_01.glb",
	"util_concrete_pole_01": "res://assets/models/utilities/util_concrete_pole_01/util_concrete_pole_01.glb",
	"util_street_lamp_01": "res://assets/models/utilities/util_street_lamp_01/util_street_lamp_01.glb",
	"util_catenary_cable_01": "res://assets/models/utilities/util_catenary_cable_01/util_catenary_cable_01.glb",
	"util_sign_gantry_01": "res://assets/models/utilities/util_sign_gantry_01/util_sign_gantry_01.glb",
	# Urban Trees & Street Furniture (6)
	"prop_tree_nyc_maple_01": "res://assets/models/urban_props/prop_tree_nyc_maple_01/prop_tree_nyc_maple_01.glb",
	"prop_tree_desert_palm_01": "res://assets/models/urban_props/prop_tree_desert_palm_01/prop_tree_desert_palm_01.glb",
	"prop_tree_russian_birch_01": "res://assets/models/urban_props/prop_tree_russian_birch_01/prop_tree_russian_birch_01.glb",
	"prop_urban_traffic_light_01": "res://assets/models/urban_props/prop_urban_traffic_light_01/prop_urban_traffic_light_01.glb",
	"prop_urban_bench_01": "res://assets/models/urban_props/prop_urban_bench_01/prop_urban_bench_01.glb",
	"prop_urban_race_arch_01": "res://assets/models/urban_props/prop_urban_race_arch_01/prop_urban_race_arch_01.glb",
	# Parked Urban Traffic (reusing verified CC0 Kenney vehicles)
	"prop_parked_sedan_01": "res://assets/models/vehicles/car_ext_kenney_sedan_sports/car_ext_kenney_sedan_sports.glb",
	"prop_parked_suv_01": "res://assets/models/vehicles/car_ext_kenney_suv/car_ext_kenney_suv.glb",
}

static var _scene_cache: Dictionary = {} # String -> PackedScene
static var _mesh_parts_cache: Dictionary = {} # String -> Array[Dictionary]
static var _asset_bounds_cache: Dictionary = {} # String -> AABB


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


## Releases cached PackedScenes & extracted MultiMesh parts when switching tracks.
static func clear_scene_cache() -> void:
	_scene_cache.clear()
	_mesh_parts_cache.clear()
	_asset_bounds_cache.clear()


static func _is_multimesh_batchable(aid: String) -> bool:
	if aid == "prop_urban_traffic_light_01" or aid == "prop_urban_race_arch_01":
		return false
	if aid == "bridge_nyc_suspension_01" or aid == "bldg_desert_arch_gate_01" or aid == "bldg_russian_avenue_gate_01":
		return false
	if aid.begins_with("bldg_nyc_") or aid.begins_with("bldg_desert_") or aid.begins_with("bldg_russian_"):
		return true
	if aid.begins_with("prop_tree_") or aid.begins_with("prop_urban_bench") or aid.begins_with("prop_parked_"):
		return true
	if aid.begins_with("util_street_lamp") or aid.begins_with("util_wood_pole") or aid.begins_with("util_concrete_pole") or aid.begins_with("util_catenary"):
		return true
	return false


static func _extract_mesh_parts_recursive(
	node: Node,
	parent_xf: Transform3D,
	out_parts: Array[Dictionary],
	bounds_box: Array
) -> void:
	var cur_xf: Transform3D = parent_xf
	var n3: Node3D = node as Node3D
	if n3 != null:
		cur_xf = parent_xf * n3.transform
	var mi: MeshInstance3D = node as MeshInstance3D
	if mi != null and mi.mesh != null:
		var mesh_copy: Mesh = mi.mesh.duplicate() as Mesh
		if mesh_copy != null:
			var sc: int = mesh_copy.get_surface_count()
			for si: int in range(sc):
				var mat: Material = mi.get_active_material(si)
				if mat != null:
					mesh_copy.surface_set_material(si, mat)
			out_parts.append({"mesh": mesh_copy, "rel_xf": cur_xf})
			var aabb: AABB = cur_xf * mi.mesh.get_aabb()
			if not bool(bounds_box[0]):
				bounds_box[0] = true
				bounds_box[1] = aabb
			else:
				bounds_box[1] = (bounds_box[1] as AABB).merge(aabb)
	for child: Node in node.get_children():
		_extract_mesh_parts_recursive(child, cur_xf, out_parts, bounds_box)


static func _get_glb_mesh_parts(asset_id: String) -> Array[Dictionary]:
	if _mesh_parts_cache.has(asset_id):
		return _mesh_parts_cache[asset_id] as Array[Dictionary]
	var raw_parts: Array[Dictionary] = []
	var packed: PackedScene = get_asset_scene(asset_id)
	if packed == null:
		_mesh_parts_cache[asset_id] = raw_parts
		return raw_parts
	var tmp: Node3D = packed.instantiate() as Node3D
	if tmp == null:
		_mesh_parts_cache[asset_id] = raw_parts
		return raw_parts
	PbrMaterialFactory.upgrade_glb_materials(tmp, asset_id)
	var bounds_box: Array = [false, AABB()]
	for child: Node in tmp.get_children():
		_extract_mesh_parts_recursive(child, Transform3D.IDENTITY, raw_parts, bounds_box)
	if raw_parts.is_empty() and tmp is MeshInstance3D:
		_extract_mesh_parts_recursive(tmp, Transform3D.IDENTITY, raw_parts, bounds_box)
	tmp.free()
	if bool(bounds_box[0]):
		_asset_bounds_cache[asset_id] = bounds_box[1] as AABB

	# Merge all child mesh surfaces sharing the same Material into ONE consolidated ArrayMesh
	# so each batched GLB asset renders as 1 MultiMeshInstance3D (collapsing 10-20x draw calls).
	var mat_groups: Dictionary = {} # Material -> Array[Dictionary {mesh, surf_idx, xf}]
	for rp: Dictionary in raw_parts:
		var m: Mesh = rp["mesh"] as Mesh
		var rxf: Transform3D = rp["rel_xf"] as Transform3D
		for si: int in range(m.get_surface_count()):
			var mat: Material = m.surface_get_material(si)
			if not mat_groups.has(mat):
				mat_groups[mat] = []
			(mat_groups[mat] as Array).append({"mesh": m, "si": si, "xf": rxf})

	var merged_mesh: ArrayMesh = ArrayMesh.new()
	for mat_key: Variant in mat_groups.keys():
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var items: Array = mat_groups[mat_key] as Array
		for it: Dictionary in items:
			st.append_from(it["mesh"] as Mesh, int(it["si"]), it["xf"] as Transform3D)
		var mat_obj: Material = mat_key as Material
		if mat_obj != null:
			st.set_material(mat_obj)
		st.commit(merged_mesh)

	var parts: Array[Dictionary] = []
	if merged_mesh.get_surface_count() > 0:
		parts.append({"mesh": merged_mesh, "rel_xf": Transform3D.IDENTITY})
	_mesh_parts_cache[asset_id] = parts
	return parts


static func _get_glb_bounds(asset_id: String) -> AABB:
	if not _mesh_parts_cache.has(asset_id):
		_get_glb_mesh_parts(asset_id)
	if _asset_bounds_cache.has(asset_id):
		return _asset_bounds_cache[asset_id] as AABB
	return AABB(Vector3(-4.0, 0.0, -4.0), Vector3(8.0, 12.0, 8.0))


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
	if is_city:
		# Modern wide-span urban Grand Prix Start/Finish arch (NO rural rally garage/grandstand inside cities!)
		plan.append({"id": "prop_urban_race_arch_01", "dist_m": 4.0, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.05})
		plan.append({"id": "prop_urban_traffic_light_01", "dist_m": 32.0, "lat_m": lamp_lat + 0.5, "yaw_off": PI, "y_off": -0.02})
		plan.append({"id": "prop_urban_bench_01", "dist_m": 18.0, "lat_m": -(lamp_lat + 1.4), "yaw_off": PI * 0.5, "y_off": -0.02})
		plan.append({"id": "prop_urban_bench_01", "dist_m": 18.0, "lat_m": lamp_lat + 1.4, "yaw_off": -PI * 0.5, "y_off": -0.02})
	else:
		plan.append({"id": "util_sign_gantry_01", "dist_m": 2.0, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.05})
		plan.append({"id": "bldg_timing_tower_01", "dist_m": 6.0, "lat_m": 13.5, "yaw_off": -PI * 0.5, "y_off": -0.15})
		plan.append({"id": "bldg_service_garage_01", "dist_m": 22.0, "lat_m": 15.0, "yaw_off": -PI * 0.5, "y_off": -0.15})
		plan.append({"id": "bldg_grandstand_01", "dist_m": 14.0, "lat_m": -14.8, "yaw_off": PI * 0.5, "y_off": -0.15})
	plan.append({"id": "util_street_lamp_01", "dist_m": 10.0, "lat_m": lamp_lat, "yaw_off": -PI * 0.5, "y_off": -0.05})
	plan.append({"id": "util_street_lamp_01", "dist_m": 10.0, "lat_m": -lamp_lat, "yaw_off": PI * 0.5, "y_off": -0.05})

	# 1b. Dedicated expansive New York City skyline (3 depth rows), avenue lamps & suspension bridge layout
	if biome == RallyEnums.BiomeType.NEW_YORK_CITY:
		var nyc_bldgs: Array[String] = [
			"bldg_nyc_artdeco_tower_01",
			"bldg_nyc_glass_tower_01",
			"bldg_nyc_brownstone_block_01",
			"bldg_nyc_corner_plaza_01",
			"bldg_nyc_soho_loft_01",
			"bldg_nyc_tenement_01",
			"bldg_nyc_flatiron_01",
			"bldg_nyc_financial_01",
		]
		var nyc_skyline: Array[String] = [
			"bldg_nyc_artdeco_tower_01",
			"bldg_nyc_glass_tower_01",
			"bldg_nyc_flatiron_01",
			"bldg_nyc_financial_01",
		]
		var nyc_max_d: float = maxf(stage_length_m - 12.0, 600.0)
		var bridge_d: float = nyc_max_d * 0.34
		plan.append({"id": "bridge_nyc_suspension_01", "dist_m": bridge_d, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.10})
		var city_d: float = 54.0
		var b_idx: int = 0
		var nyc_midtown: Array[String] = ["bldg_nyc_glass_tower_01", "bldg_nyc_artdeco_tower_01", "bldg_nyc_flatiron_01", "bldg_nyc_financial_01"]
		var nyc_historic: Array[String] = ["bldg_nyc_brownstone_block_01", "bldg_nyc_soho_loft_01", "bldg_nyc_tenement_01", "bldg_nyc_corner_plaza_01"]
		while city_d < nyc_max_d:
			var ch: int = PropScatterGenerator.derive_chunk_seed(world_seed, b_idx, 9413)
			var zone_t: float = city_d / nyc_max_d
			# Distinct Manhattan districts: 0..33% Midtown Glass/Art Deco, 33..66% Historic Brownstone/Plaza, 66..100% Downtown Towers
			var zone_bldgs: Array[String] = nyc_midtown if zone_t < 0.33 else (nyc_historic if zone_t < 0.66 else nyc_bldgs)
			# Skip front row right behind the bridge towers
			if absf(city_d - bridge_d) > 36.0:
				var left_id: String = zone_bldgs[ch % zone_bldgs.size()]
				var right_id: String = zone_bldgs[(ch >> 4) % zone_bldgs.size()]
				var left_lat: float = -(24.0 + float((ch >> 8) % 5))
				var right_lat: float = 24.0 + float((ch >> 12) % 5)
				plan.append({"id": left_id, "dist_m": city_d, "lat_m": left_lat, "yaw_off": PI * 0.5, "y_off": -0.25})
				plan.append({"id": right_id, "dist_m": city_d, "lat_m": right_lat, "yaw_off": -PI * 0.5, "y_off": -0.25})
			# Mid-district second row (|lat| = 52..62 m) for deep Manhattan blocks
			if b_idx % 2 == 0:
				var m_left: String = nyc_bldgs[(ch >> 3) % nyc_bldgs.size()]
				var m_right: String = nyc_bldgs[(ch >> 7) % nyc_bldgs.size()]
				plan.append({"id": m_left, "dist_m": city_d + 14.0, "lat_m": -(52.0 + float((ch >> 9) % 10)), "yaw_off": PI * 0.5, "y_off": -0.25})
				plan.append({"id": m_right, "dist_m": city_d + 14.0, "lat_m": 52.0 + float((ch >> 11) % 10), "yaw_off": -PI * 0.5, "y_off": -0.25})
			# Outer skyline third row (|lat| = 84..96 m)
			if b_idx % 3 == 0:
				var s_left: String = nyc_skyline[(ch >> 5) % nyc_skyline.size()]
				var s_right: String = nyc_skyline[(ch >> 13) % nyc_skyline.size()]
				plan.append({"id": s_left, "dist_m": city_d + 22.0, "lat_m": -(84.0 + float((ch >> 6) % 12)), "yaw_off": 0.0, "y_off": -0.35})
				plan.append({"id": s_right, "dist_m": city_d + 22.0, "lat_m": 84.0 + float((ch >> 10) % 12), "yaw_off": PI, "y_off": -0.35})
			# S1.3.1: Continuous 0%-100% Manhattan street lamps, maple trees, traffic lights, benches & parked cars
			if b_idx % 2 == 0:
				plan.append({"id": "util_street_lamp_01", "dist_m": city_d, "lat_m": -9.8, "yaw_off": PI * 0.5, "y_off": -0.02})
				plan.append({"id": "util_street_lamp_01", "dist_m": city_d, "lat_m": 9.8, "yaw_off": -PI * 0.5, "y_off": -0.02})
			plan.append({"id": "prop_tree_nyc_maple_01", "dist_m": city_d + 16.0, "lat_m": -11.4, "yaw_off": float(ch % 6), "y_off": 0.16})
			plan.append({"id": "prop_tree_nyc_maple_01", "dist_m": city_d + 16.0, "lat_m": 11.4, "yaw_off": float((ch >> 3) % 6), "y_off": 0.16})
			# S3.1.2: Denser Manhattan maple avenue canopy (zero extra DC — MultiMesh-batched!)
			plan.append({"id": "prop_tree_nyc_maple_01", "dist_m": city_d + 36.0, "lat_m": -11.6 if (b_idx % 2 == 0) else 11.6, "yaw_off": float((ch >> 7) % 6), "y_off": 0.16})
			if b_idx % 6 == 1:
				plan.append({"id": "prop_urban_traffic_light_01", "dist_m": city_d + 8.0, "lat_m": 10.2, "yaw_off": PI, "y_off": 0.16})
			if b_idx % 3 == 1:
				plan.append({"id": "prop_urban_bench_01", "dist_m": city_d + 6.0, "lat_m": -11.2, "yaw_off": PI * 0.5, "y_off": 0.16})
			if b_idx % 2 == 0:
				var pk_id: String = "prop_parked_sedan_01" if (ch & 1) == 0 else "prop_parked_suv_01"
				var pk_side: float = -1.0 if ((ch >> 2) & 1) == 0 else 1.0
				plan.append({"id": pk_id, "dist_m": city_d + 22.0, "lat_m": pk_side * 15.4, "yaw_off": 0.0 if pk_side > 0.0 else PI, "y_off": 0.16})
			city_d += 40.0 + float((ch >> 16) % 12)
			b_idx += 1
		return plan

	# 1c. Dedicated Desert City oasis skyline (3 depth rows), monumental arch gates & boulevard lamps
	if biome == RallyEnums.BiomeType.DESERT_CITY:
		var dc_bldgs: Array[String] = [
			"bldg_desert_spire_01",
			"bldg_desert_windtower_01",
			"bldg_desert_souk_arcade_01",
			"bldg_desert_mashrabiya_01",
			"bldg_desert_courtyard_villa_01",
			"bldg_desert_hotel_01",
			"bldg_desert_emirate_tower_01",
		]
		var dc_max_d: float = maxf(stage_length_m - 12.0, 600.0)
		var gate_1_d: float = dc_max_d * 0.28
		var gate_2_d: float = dc_max_d * 0.68
		plan.append({"id": "bldg_desert_arch_gate_01", "dist_m": gate_1_d, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.10})
		plan.append({"id": "bldg_desert_arch_gate_01", "dist_m": gate_2_d, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.10})
		var dc_d: float = 64.0
		var dc_idx: int = 0
		var dc_downtown: Array[String] = ["bldg_desert_spire_01", "bldg_desert_emirate_tower_01", "bldg_desert_hotel_01", "bldg_desert_mashrabiya_01"]
		var dc_souk: Array[String] = ["bldg_desert_souk_arcade_01", "bldg_desert_windtower_01", "bldg_desert_courtyard_villa_01", "bldg_desert_mashrabiya_01"]
		while dc_d < dc_max_d:
			var dh: int = PropScatterGenerator.derive_chunk_seed(world_seed, dc_idx, 9721)
			var dc_zone_t: float = dc_d / dc_max_d
			# Distinct Desert districts: 0..33% Glass Spires Downtown, 33..66% Souk & Windtower Old Quarter, 66..100% Oasis Boulevard
			var dc_zone: Array[String] = dc_downtown if dc_zone_t < 0.33 else (dc_souk if dc_zone_t < 0.66 else dc_bldgs)
			if absf(dc_d - gate_1_d) > 36.0 and absf(dc_d - gate_2_d) > 36.0:
				var left_dc: String = dc_zone[dh % dc_zone.size()]
				var right_dc: String = dc_zone[(dh >> 4) % dc_zone.size()]
				var l_lat: float = -(24.0 + float((dh >> 8) % 6))
				var r_lat: float = 24.0 + float((dh >> 12) % 6)
				plan.append({"id": left_dc, "dist_m": dc_d, "lat_m": l_lat, "yaw_off": PI * 0.5, "y_off": -0.25})
				if (dh & 3) != 0: # Leave occasional open dune vistas
					plan.append({"id": right_dc, "dist_m": dc_d, "lat_m": r_lat, "yaw_off": -PI * 0.5, "y_off": -0.25})
			if dc_idx % 2 == 0:
				var md_left: String = dc_bldgs[(dh >> 2) % dc_bldgs.size()]
				var md_right: String = dc_bldgs[(dh >> 6) % dc_bldgs.size()]
				plan.append({"id": md_left, "dist_m": dc_d + 16.0, "lat_m": -(54.0 + float((dh >> 9) % 12)), "yaw_off": PI * 0.5, "y_off": -0.30})
				if (dh & 7) != 0:
					plan.append({"id": md_right, "dist_m": dc_d + 16.0, "lat_m": 54.0 + float((dh >> 11) % 12), "yaw_off": -PI * 0.5, "y_off": -0.30})
			if dc_idx % 3 == 0:
				plan.append({"id": "bldg_desert_spire_01", "dist_m": dc_d + 24.0, "lat_m": -(86.0 + float((dh >> 5) % 10)), "yaw_off": 0.0, "y_off": -0.35})
				plan.append({"id": "bldg_desert_spire_01", "dist_m": dc_d + 24.0, "lat_m": 86.0 + float((dh >> 13) % 10), "yaw_off": PI, "y_off": -0.35})
			if dc_idx % 2 == 0:
				plan.append({"id": "util_street_lamp_01", "dist_m": dc_d, "lat_m": -9.4, "yaw_off": PI * 0.5, "y_off": -0.02})
				plan.append({"id": "util_street_lamp_01", "dist_m": dc_d, "lat_m": 9.4, "yaw_off": -PI * 0.5, "y_off": -0.02})
			plan.append({"id": "prop_tree_desert_palm_01", "dist_m": dc_d + 18.0, "lat_m": -11.4, "yaw_off": float(dh % 6), "y_off": 0.16})
			plan.append({"id": "prop_tree_desert_palm_01", "dist_m": dc_d + 18.0, "lat_m": 11.4, "yaw_off": float((dh >> 3) % 6), "y_off": 0.16})
			# S3.1.4: Denser desert oasis palm boulevard canopy (MultiMesh-batched!)
			plan.append({"id": "prop_tree_desert_palm_01", "dist_m": dc_d + 38.0, "lat_m": -11.8 if (dc_idx % 2 == 0) else 11.8, "yaw_off": float((dh >> 7) % 6), "y_off": 0.16})
			if dc_idx % 6 == 1:
				plan.append({"id": "prop_urban_traffic_light_01", "dist_m": dc_d + 8.0, "lat_m": 9.8, "yaw_off": PI, "y_off": 0.16})
			if dc_idx % 3 == 1:
				plan.append({"id": "prop_urban_bench_01", "dist_m": dc_d + 6.0, "lat_m": -10.8, "yaw_off": PI * 0.5, "y_off": 0.16})
			if dc_idx % 2 == 0:
				var pk_dc: String = "prop_parked_suv_01" if (dh & 1) == 0 else "prop_parked_sedan_01"
				var pk_dc_side: float = -1.0 if ((dh >> 2) & 1) == 0 else 1.0
				plan.append({"id": pk_dc, "dist_m": dc_d + 24.0, "lat_m": pk_dc_side * 15.2, "yaw_off": 0.0 if pk_dc_side > 0.0 else PI, "y_off": 0.16})
			dc_d += 46.0 + float((dh >> 16) % 14)
			dc_idx += 1
		return plan

	# 1d. Dedicated Russian City winter avenue (3 depth rows), cathedral cupolas & grand red-brick gates
	if biome == RallyEnums.BiomeType.RUSSIAN_CITY:
		var ru_bldgs: Array[String] = [
			"bldg_russian_sister_tower_01",
			"bldg_russian_neoclassical_01",
			"bldg_russian_cathedral_01",
			"bldg_russian_winter_palace_01",
			"bldg_russian_imperial_arcade_01",
			"bldg_russian_constructivist_01",
			"bldg_russian_moscow_tower_01",
		]
		var ru_max_d: float = maxf(stage_length_m - 12.0, 600.0)
		var ru_gate_1_d: float = ru_max_d * 0.32
		var ru_gate_2_d: float = ru_max_d * 0.72
		plan.append({"id": "bldg_russian_avenue_gate_01", "dist_m": ru_gate_1_d, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.10})
		plan.append({"id": "bldg_russian_avenue_gate_01", "dist_m": ru_gate_2_d, "lat_m": 0.0, "yaw_off": 0.0, "y_off": -0.10})
		var ru_d: float = 60.0
		var ru_idx: int = 0
		var ru_square: Array[String] = ["bldg_russian_cathedral_01", "bldg_russian_winter_palace_01", "bldg_russian_imperial_arcade_01", "bldg_russian_neoclassical_01"]
		var ru_boulevard: Array[String] = ["bldg_russian_sister_tower_01", "bldg_russian_moscow_tower_01", "bldg_russian_constructivist_01", "bldg_russian_neoclassical_01"]
		while ru_d < ru_max_d:
			var rh: int = PropScatterGenerator.derive_chunk_seed(world_seed, ru_idx, 9857)
			var ru_zone_t: float = ru_d / ru_max_d
			# Distinct Russian districts: 0..33% Cathedral & Neoclassical Square, 33..66% Seven-Sisters Boulevard, 66..100% Imperial Avenue
			var ru_zone: Array[String] = ru_square if ru_zone_t < 0.33 else (ru_boulevard if ru_zone_t < 0.66 else ru_bldgs)
			if absf(ru_d - ru_gate_1_d) > 36.0 and absf(ru_d - ru_gate_2_d) > 36.0:
				var left_ru: String = ru_zone[rh % ru_zone.size()]
				var right_ru: String = ru_zone[(rh >> 4) % ru_zone.size()]
				var rl_lat: float = -(24.0 + float((rh >> 8) % 5))
				var rr_lat: float = 24.0 + float((rh >> 12) % 5)
				plan.append({"id": left_ru, "dist_m": ru_d, "lat_m": rl_lat, "yaw_off": PI * 0.5, "y_off": -0.25})
				plan.append({"id": right_ru, "dist_m": ru_d, "lat_m": rr_lat, "yaw_off": -PI * 0.5, "y_off": -0.25})
			if ru_idx % 2 == 0:
				var mr_left: String = ru_bldgs[(rh >> 2) % ru_bldgs.size()]
				var mr_right: String = ru_bldgs[(rh >> 6) % ru_bldgs.size()]
				plan.append({"id": mr_left, "dist_m": ru_d + 16.0, "lat_m": -(54.0 + float((rh >> 9) % 10)), "yaw_off": PI * 0.5, "y_off": -0.25})
				plan.append({"id": mr_right, "dist_m": ru_d + 16.0, "lat_m": 54.0 + float((rh >> 11) % 10), "yaw_off": -PI * 0.5, "y_off": -0.25})
			if ru_idx % 3 == 0:
				plan.append({"id": "bldg_russian_sister_tower_01", "dist_m": ru_d + 22.0, "lat_m": -(86.0 + float((rh >> 5) % 10)), "yaw_off": 0.0, "y_off": -0.35})
				plan.append({"id": "bldg_russian_cathedral_01", "dist_m": ru_d + 22.0, "lat_m": 86.0 + float((rh >> 13) % 10), "yaw_off": PI, "y_off": -0.35})
			if ru_idx % 2 == 0:
				plan.append({"id": "util_street_lamp_01", "dist_m": ru_d, "lat_m": -9.6, "yaw_off": PI * 0.5, "y_off": -0.02})
				plan.append({"id": "util_street_lamp_01", "dist_m": ru_d, "lat_m": 9.6, "yaw_off": -PI * 0.5, "y_off": -0.02})
			plan.append({"id": "prop_tree_russian_birch_01", "dist_m": ru_d + 16.0, "lat_m": -11.4, "yaw_off": float(rh % 6), "y_off": 0.16})
			plan.append({"id": "prop_tree_russian_birch_01", "dist_m": ru_d + 16.0, "lat_m": 11.4, "yaw_off": float((rh >> 3) % 6), "y_off": 0.16})
			# S3.1.3: Denser frosted Russian birch avenue canopy (MultiMesh-batched!)
			plan.append({"id": "prop_tree_russian_birch_01", "dist_m": ru_d + 36.0, "lat_m": -11.6 if (ru_idx % 2 == 0) else 11.6, "yaw_off": float((rh >> 7) % 6), "y_off": 0.16})
			if ru_idx % 6 == 1:
				plan.append({"id": "prop_urban_traffic_light_01", "dist_m": ru_d + 8.0, "lat_m": 10.0, "yaw_off": PI, "y_off": 0.16})
			if ru_idx % 3 == 1:
				plan.append({"id": "prop_urban_bench_01", "dist_m": ru_d + 6.0, "lat_m": -11.0, "yaw_off": PI * 0.5, "y_off": 0.16})
			if ru_idx % 2 == 0:
				var pk_ru: String = "prop_parked_sedan_01" if (rh & 1) == 0 else "prop_parked_suv_01"
				var pk_ru_side: float = -1.0 if ((rh >> 2) & 1) == 0 else 1.0
				plan.append({"id": pk_ru, "dist_m": ru_d + 22.0, "lat_m": pk_ru_side * 15.4, "yaw_off": 0.0 if pk_ru_side > 0.0 else PI, "y_off": 0.16})
			ru_d += 44.0 + float((rh >> 16) % 14)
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
	# Batch repeatable props & urban buildings into MultiMeshInstance3D pools (S1.1.1 / EC-12)
	# Key: "<asset_id>|<shadow_0_or_1>" -> Array[Transform3D]
	var batch_buckets: Dictionary = {}
	var plinth_xfs: Array[Transform3D] = []
	var bldg_col_idx: int = 0

	for entry: Dictionary in plan:
		var aid: String = str(entry["id"])
		var raw_d_m: float = float(entry["dist_m"])
		var d_m: float = fposmod(raw_d_m, stage_length_m) if (spline.closed_loop and stage_length_m > 0.0) else raw_d_m
		var lat_m: float = float(entry["lat_m"])
		var yaw_off: float = float(entry["yaw_off"])
		var y_off: float = float(entry["y_off"])
		var s: SplineSample = spline.sample_at_distance(d_m)
		var flat_fwd: Vector3 = Vector3(s.forward.x, 0.0, s.forward.z)
		flat_fwd = flat_fwd.normalized() if flat_fwd.length_squared() > 0.001 else Vector3.FORWARD
		var flat_right: Vector3 = flat_fwd.cross(Vector3.UP).normalized()
		var target_pos: Vector3 = s.position + flat_right * lat_m
		# ADR-002: 5-point footprint seating (minimum terrain height across center + 4 corners)
		# so NO building can ever float on curved/sloped road transitions.
		if absf(lat_m) > 8.0 and not aid.begins_with("util_catenary"):
			var is_rural_start_bldg: bool = (
				aid.begins_with("bldg_")
				and d_m <= 36.0
				and s.biome_id != RallyEnums.BiomeType.NEW_YORK_CITY
				and s.biome_id != RallyEnums.BiomeType.DESERT_CITY
				and s.biome_id != RallyEnums.BiomeType.RUSSIAN_CITY
			)
			if is_rural_start_bldg:
				target_pos.y = s.position.y - 0.16
			else:
				var min_y: float = builder.sample_blended_terrain_height(target_pos, lat_m, s.road_half_width, spline, d_m)
				var half_fp: float = 8.0 if aid.begins_with("bldg_") else 1.5
				for dx: float in [-half_fp, half_fp]:
					for dz: float in [-half_fp, half_fp]:
						var fp_p: Vector3 = target_pos + flat_right * dx + flat_fwd * dz
						min_y = minf(min_y, builder.sample_blended_terrain_height(fp_p, lat_m + dx, s.road_half_width, spline, d_m + dz))
				# Only heavy multi-story buildings need deep anti-float burial; small street props &
				# ground-validated parked vehicles seat flush without sinking 30cm into sidewalks.
				if aid.begins_with("bldg_"):
					target_pos.y = min_y - 0.30
				elif aid.begins_with("prop_tree_"):
					target_pos.y = min_y - 0.06
				else:
					target_pos.y = min_y
		var world_basis: Basis = Basis.looking_at(flat_fwd, Vector3.UP) * Basis(Vector3.UP, yaw_off)
		if aid.begins_with("prop_parked_"):
			world_basis = world_basis.scaled(Vector3.ONE * 1.35)
		var world_xf: Transform3D = Transform3D(world_basis, target_pos + Vector3(0.0, y_off, 0.0))
		var cast_shadows: bool = not (absf(lat_m) >= 44.0 or aid.begins_with("prop_urban_bench") or aid.begins_with("util_") or aid.begins_with("prop_parked_") or aid.begins_with("prop_tree_") or aid == "prop_urban_race_arch_01")

		if _is_multimesh_batchable(aid):
			var parts: Array[Dictionary] = _get_glb_mesh_parts(aid)
			if not parts.is_empty():
				# Merge all rows of each building archetype into ONE MultiMesh bucket (halving draw calls)
				var bkey: String = ("%s|1" % aid) if aid.begins_with("bldg_") else ("%s|%d" % [aid, 1 if cast_shadows else 0])
				if not batch_buckets.has(bkey):
					batch_buckets[bkey] = []
				(batch_buckets[bkey] as Array).append(world_xf)
				if aid.begins_with("bldg_") and absf(lat_m) > 12.0:
					var b_aabb: AABB = _get_glb_bounds(aid)
					var fp_x: float = maxf(b_aabb.size.x, 4.0)
					var fp_z: float = maxf(b_aabb.size.z, 4.0)
					var fp_y: float = maxf(b_aabb.size.y, 4.0)
					var b_center: Vector3 = b_aabb.position + b_aabb.size * 0.5
					var plinth_local: Transform3D = Transform3D(
						Basis.from_scale(Vector3(fp_x * 1.02, 6.0, fp_z * 1.02)),
						Vector3(b_center.x, -3.0 + b_aabb.position.y + 0.15, b_center.z)
					)
					plinth_xfs.append(world_xf * plinth_local)
					# Attach lightweight meshless solid collider for roadside & mid-row buildings (0 draw calls)
					if absf(lat_m) < 70.0:
						var col_anchor: Node3D = Node3D.new()
						col_anchor.name = "BldgCol_%d" % bldg_col_idx
						bldg_col_idx += 1
						col_anchor.transform = world_xf
						var body: StaticBody3D = StaticBody3D.new()
						body.name = "SolidCollider"
						var col: CollisionShape3D = CollisionShape3D.new()
						var shape: BoxShape3D = BoxShape3D.new()
						shape.size = Vector3(fp_x * 0.96, fp_y, fp_z * 0.96)
						col.shape = shape
						col.position = Vector3(b_center.x, b_aabb.position.y + fp_y * 0.5, b_center.z)
						body.add_child(col)
						col_anchor.add_child(body)
						root.add_child(col_anchor)
				continue

		# Hero spans, animated traffic signals & rural unique landmarks stay as individual scenes
		var packed: PackedScene = get_asset_scene(aid)
		if packed == null:
			continue
		var inst: Node3D = packed.instantiate() as Node3D
		if inst == null:
			continue
		inst.transform = world_xf
		if aid == "prop_urban_traffic_light_01":
			inst.set_meta("is_traffic_signal", true)
		PbrMaterialFactory.upgrade_glb_materials(inst, aid)
		if aid.begins_with("bldg_") and absf(lat_m) > 12.0:
			_attach_foundation_and_collider(inst, aid)
			if aid == "bldg_service_garage_01":
				_attach_service_garage_lighting(inst)
		elif aid.begins_with("tunnel_"):
			_attach_tunnel_interior_lighting(inst)
		elif aid == "prop_urban_race_arch_01" or aid == "bridge_nyc_suspension_01" or aid == "bldg_desert_arch_gate_01" or aid == "bldg_russian_avenue_gate_01":
			_attach_span_pier_colliders(inst, 10.6 if aid == "prop_urban_race_arch_01" else 12.2)
		var asset_vis_end: float = vis_range_end
		if aid == "prop_urban_traffic_light_01":
			asset_vis_end = minf(vis_range_end, 150.0)
		elif aid == "bridge_nyc_suspension_01" or aid == "bldg_desert_arch_gate_01" or aid == "bldg_russian_avenue_gate_01":
			asset_vis_end = maxf(vis_range_end, 680.0)
		_apply_visibility_range(inst, asset_vis_end, cast_shadows)
		root.add_child(inst)

	# Emit consolidated MultiMeshInstance3D pools (1 draw call per unique mesh surface across entire stage)
	for bkey_var: Variant in batch_buckets.keys():
		var bkey: String = str(bkey_var)
		var split_k: PackedStringArray = bkey.split("|")
		var aid: String = split_k[0]
		var do_shadow: bool = (split_k.size() > 1 and split_k[1] == "1")
		var inst_xfs: Array = batch_buckets[bkey] as Array
		var parts: Array[Dictionary] = _get_glb_mesh_parts(aid)
		for pi: int in range(parts.size()):
			var part: Dictionary = parts[pi]
			var part_mesh: Mesh = part["mesh"] as Mesh
			var rel_xf: Transform3D = part["rel_xf"] as Transform3D
			var part_xfs: Array[Transform3D] = []
			part_xfs.resize(inst_xfs.size())
			for ii: int in range(inst_xfs.size()):
				part_xfs[ii] = (inst_xfs[ii] as Transform3D) * rel_xf
			# Only main structural body (pi == 0) casts directional shadows on tall hero buildings;
			# flush window panes, trim strips & mid-rise infill skip shadow cascades to stay <= 650 DC.
			var is_midrise_infill: bool = (
				aid == "bldg_nyc_tenement_01"
				or aid == "bldg_nyc_soho_loft_01"
				or aid == "bldg_nyc_corner_plaza_01"
				or aid == "bldg_nyc_brownstone_block_01"
				or aid == "bldg_desert_courtyard_villa_01"
				or aid == "bldg_desert_souk_arcade_01"
				or aid == "bldg_russian_neoclassical_01"
				or aid == "bldg_russian_constructivist_01"
				or aid == "bldg_russian_imperial_arcade_01"
			)
			var part_shadow: bool = do_shadow and (not aid.begins_with("bldg_") or (pi == 0 and not is_midrise_infill))
			var mm_node_name: String = "Batch_%s_%d_%s" % [aid, pi, "sh" if part_shadow else "nosh"]
			_add_multimesh(root, mm_node_name, part_mesh, null, part_xfs, 0.0, part_shadow)

	if not plinth_xfs.is_empty():
		var p_box: BoxMesh = BoxMesh.new()
		p_box.size = Vector3.ONE
		var p_mat: StandardMaterial3D = StandardMaterial3D.new()
		p_mat.albedo_color = Color(0.28, 0.29, 0.31) if biome == RallyEnums.BiomeType.NEW_YORK_CITY else (Color(0.62, 0.54, 0.42) if biome == RallyEnums.BiomeType.DESERT_CITY else Color(0.46, 0.48, 0.52))
		p_mat.roughness = 0.90
		_add_multimesh(root, "FoundationPlinthsMMI", p_box, p_mat, plinth_xfs, 0.0, false)

	# Spawn lightweight MultiMesh urban avenue dressing (curbs, lane markings, crosswalks, regional trees)
	var half_w_ref: float = spline.sample_at_distance(0.0).road_half_width
	var is_city_biome: bool = (
		biome == RallyEnums.BiomeType.NEW_YORK_CITY
		or biome == RallyEnums.BiomeType.DESERT_CITY
		or biome == RallyEnums.BiomeType.RUSSIAN_CITY
	)
	if is_city_biome:
		_spawn_urban_avenue_details(root, spline, biome, stage_length_m, vis_range_end)
	else:
		_spawn_rural_service_park_apron(root, spline, biome, half_w_ref)
	if biome == RallyEnums.BiomeType.TROPICAL_RAINFOREST or biome == RallyEnums.BiomeType.COASTAL_CLIFF:
		_spawn_tropical_coastal_corridor(root, spline, biome, stage_length_m, half_w_ref)
	elif (
		biome == RallyEnums.BiomeType.FOREST_GRAVEL
		or biome == RallyEnums.BiomeType.AUTUMN_HIGHLAND
		or biome == RallyEnums.BiomeType.ALPINE_PASS
		or biome == RallyEnums.BiomeType.SAVANNAH_DIRT
	):
		_spawn_rural_four_biome_corridor(root, spline, biome, stage_length_m, half_w_ref)
	elif (
		biome == RallyEnums.BiomeType.DESERT_CANYON
		or biome == RallyEnums.BiomeType.NORDIC_SNOW
		or biome == RallyEnums.BiomeType.VOLCANIC_ASH
		or biome == RallyEnums.BiomeType.NIGHT_MOUNTAIN
	):
		_spawn_extreme_four_biome_corridor(root, spline, biome, stage_length_m, half_w_ref)
	_spawn_regional_street_furniture_and_zones(root, spline, biome, stage_length_m)
	_spawn_multi_level_flyovers(root, spline, biome, stage_length_m)
	_spawn_drift_zone_clip_markers(root, spline, stage_length_m)
	WaterFeatureBuilder.spawn_water_features_for_stage(root, spline, biome, stage_length_m)
	return root


static func _attach_foundation_and_collider(inst: Node3D, aid: String) -> void:
	var has_bounds: bool = false
	var bounds: AABB = AABB()
	var stack: Array[Node] = [inst]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		var mi: MeshInstance3D = cur as MeshInstance3D
		if mi != null and mi.mesh != null:
			var a: AABB = mi.mesh.get_aabb()
			bounds = a if not has_bounds else bounds.merge(a)
			has_bounds = true
		for ch: Node in cur.get_children():
			stack.append(ch)
	if not has_bounds:
		return
	var fp_x: float = maxf(bounds.size.x, 4.0)
	var fp_z: float = maxf(bounds.size.z, 4.0)
	var fp_y: float = maxf(bounds.size.y, 4.0)
	var center: Vector3 = bounds.position + bounds.size * 0.5

	# Subterranean concrete foundation plinth (6 m deep) guarantees zero floating edges
	if aid.begins_with("bldg_nyc_") or aid.begins_with("bldg_desert_") or aid.begins_with("bldg_russian_"):
		var plinth: MeshInstance3D = MeshInstance3D.new()
		plinth.name = "FoundationPlinth"
		var p_box: BoxMesh = BoxMesh.new()
		p_box.size = Vector3(fp_x * 1.02, 6.0, fp_z * 1.02)
		plinth.mesh = p_box
		var p_mat: StandardMaterial3D = StandardMaterial3D.new()
		p_mat.albedo_color = Color(0.28, 0.29, 0.31) if aid.begins_with("bldg_nyc_") else (Color(0.62, 0.54, 0.42) if aid.begins_with("bldg_desert_") else Color(0.46, 0.48, 0.52))
		p_mat.roughness = 0.90
		plinth.material_override = p_mat
		plinth.position = Vector3(center.x, -3.0 + bounds.position.y + 0.15, center.z)
		plinth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.add_child(plinth)

	# Solid StaticBody3D collider so vehicles physically block against buildings
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "SolidCollider"
	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(fp_x * 0.96, fp_y, fp_z * 0.96)
	col.shape = shape
	col.position = Vector3(center.x, bounds.position.y + fp_y * 0.5, center.z)
	body.add_child(col)
	inst.add_child(body)


static func _attach_span_pier_colliders(inst: Node3D, pier_offset_x: float) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "PierColliders"
	for side_x: float in [-pier_offset_x, pier_offset_x]:
		var col: CollisionShape3D = CollisionShape3D.new()
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = Vector3(2.2, 10.0, 2.8)
		col.shape = shape
		col.position = Vector3(side_x, 5.0, 0.0)
		body.add_child(col)
	inst.add_child(body)


static func _spawn_urban_avenue_details(
	parent: Node3D,
	spline: RoadSplineGenerator,
	biome: RallyEnums.BiomeType,
	stage_length_m: float,
	vis_range_end: float
) -> void:
	var max_d: float = maxf(stage_length_m, 600.0)
	var sample0: SplineSample = spline.sample_at_distance(0.0)
	var half_w: float = sample0.road_half_width

	# 1. Crisp center dashed lane markings + edge lines (single MultiMesh draw call)
	var dash_mesh: BoxMesh = BoxMesh.new()
	dash_mesh.size = Vector3(0.22, 0.04, 4.2)
	var dash_mat: StandardMaterial3D = StandardMaterial3D.new()
	dash_mat.albedo_color = Color(0.92, 0.74, 0.18) if biome == RallyEnums.BiomeType.NEW_YORK_CITY else Color(0.92, 0.92, 0.90)
	dash_mat.roughness = 0.65
	var dash_xfs: Array[Transform3D] = []
	var d_line: float = 4.0
	while d_line < max_d:
		var sd: SplineSample = spline.sample_at_distance(d_line)
		var fwd: Vector3 = Vector3(sd.forward.x, 0.0, sd.forward.z).normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		var b_line: Basis = Basis.looking_at(fwd, Vector3.UP)
		# Double yellow center in NYC, crisp white lane dashes in Desert & Russian City
		if biome == RallyEnums.BiomeType.NEW_YORK_CITY:
			dash_xfs.append(Transform3D(b_line, sd.position + right * -0.22 + Vector3(0.0, 0.03, 0.0)))
			dash_xfs.append(Transform3D(b_line, sd.position + right * 0.22 + Vector3(0.0, 0.03, 0.0)))
		else:
			dash_xfs.append(Transform3D(b_line, sd.position + Vector3(0.0, 0.03, 0.0)))
		d_line += 10.0
	_add_multimesh(parent, "UrbanLaneMarkings", dash_mesh, dash_mat, dash_xfs, minf(vis_range_end, 260.0), false)

	# 2. Continuous spline-extruded gutter -> bevelled curb (with crosswalk curb cuts) -> 4.2m paved sidewalk (S2.1.1)
	_build_continuous_curb_and_sidewalk_ribbon(parent, spline, biome, max_d, half_w)

	# 3. Crisp zebra crosswalk stripes at regular urban avenue intersections (single MultiMesh)
	var xwalk_mesh: BoxMesh = BoxMesh.new()
	xwalk_mesh.size = Vector3(0.55, 0.04, 3.4)
	var xwalk_mat: StandardMaterial3D = StandardMaterial3D.new()
	xwalk_mat.albedo_color = Color(0.92, 0.92, 0.90)
	xwalk_mat.roughness = 0.65
	var xwalk_xfs: Array[Transform3D] = []
	var d_xw: float = 34.0
	while d_xw < max_d:
		var sxw: SplineSample = spline.sample_at_distance(d_xw)
		var fwdx: Vector3 = Vector3(sxw.forward.x, 0.0, sxw.forward.z).normalized()
		var rightx: Vector3 = fwdx.cross(Vector3.UP).normalized()
		var bx: Basis = Basis.looking_at(fwdx, Vector3.UP)
		var stripe_lat: float = -(half_w - 1.2)
		while stripe_lat <= (half_w - 1.2):
			xwalk_xfs.append(Transform3D(bx, sxw.position + rightx * stripe_lat + Vector3(0.0, 0.03, 0.0)))
			stripe_lat += 1.45
		d_xw += 140.0
	_add_multimesh(parent, "UrbanCrosswalks", xwalk_mesh, xwalk_mat, xwalk_xfs, 0.0, false)

	# 4. Perpendicular cross-street asphalt stubs at each crosswalk intersection (140m intervals)
	var xroad_mesh: BoxMesh = BoxMesh.new()
	xroad_mesh.size = Vector3(42.0, 0.05, 11.0)
	var xroad_mat: StandardMaterial3D = StandardMaterial3D.new()
	xroad_mat.albedo_color = Color(0.16, 0.17, 0.19) if biome == RallyEnums.BiomeType.NEW_YORK_CITY else (Color(0.22, 0.21, 0.20) if biome == RallyEnums.BiomeType.DESERT_CITY else Color(0.20, 0.21, 0.24))
	xroad_mat.roughness = 0.84
	var xroad_xfs: Array[Transform3D] = []
	var d_xr: float = 34.0
	while d_xr < max_d:
		var sxr: SplineSample = spline.sample_at_distance(d_xr)
		var fwdr: Vector3 = Vector3(sxr.forward.x, 0.0, sxr.forward.z).normalized()
		var rightr: Vector3 = fwdr.cross(Vector3.UP).normalized()
		var br: Basis = Basis.looking_at(fwdr, Vector3.UP)
		xroad_xfs.append(Transform3D(br, sxr.position - rightr * (half_w + 21.5) + Vector3(0.0, -0.01, 0.0)))
		xroad_xfs.append(Transform3D(br, sxr.position + rightr * (half_w + 21.5) + Vector3(0.0, -0.01, 0.0)))
		d_xr += 140.0
	_add_multimesh(parent, "UrbanCrossStreets", xroad_mesh, xroad_mat, xroad_xfs, 0.0, false)

	# 5. Vertex-animated sidewalk pedestrians & cheering spectators (safe behind curbs, seasonal outfits)
	var ped_mesh: ArrayMesh = _build_stylized_person_mesh()
	var ped_mat: ShaderMaterial = PbrMaterialFactory.create_crowd_material(0.55)
	var ped_palette: Array[Color] = _get_crowd_outfit_palette(biome)
	var ped_xfs: Array[Transform3D] = []
	var ped_cols: Array[Color] = []
	var d_ped: float = 22.0
	var p_i: int = 0
	while d_ped < max_d:
		var sp: SplineSample = spline.sample_at_distance(fposmod(d_ped, max_d))
		var fwdp: Vector3 = Vector3(sp.forward.x, 0.0, sp.forward.z).normalized()
		var rightp: Vector3 = fwdp.cross(Vector3.UP).normalized()
		var side_p: float = -1.0 if (p_i % 2 == 0) else 1.0
		var lat_p: float = side_p * (half_w + 2.55 + float(p_i % 3) * 0.55)
		var b_p: Basis = Basis.looking_at(-rightp * side_p, Vector3.UP)
		ped_xfs.append(Transform3D(b_p, sp.position + rightp * lat_p + Vector3(0.0, 0.18, 0.0)))
		ped_cols.append(ped_palette[p_i % ped_palette.size()])
		d_ped += 30.0
		p_i += 1
	_add_multimesh(parent, "UrbanPedestrians", ped_mesh, ped_mat, ped_xfs, 0.0, false, ped_cols)


## S4.1.1: Shared start-line service-park apron upgrade across all 10 natural/rural rally stages
## (pop-up team tents, tire stacks, red tool chests, generator trailer, sponsor flags, steel crowd
## barricades + rally tape, cheering vertex-animated spectators, and start utility poles — 4 DC total!).
static func _spawn_rural_service_park_apron(
	parent: Node3D,
	spline: RoadSplineGenerator,
	biome: RallyEnums.BiomeType,
	half_w: float
) -> void:
	var vcol_mat: StandardMaterial3D = StandardMaterial3D.new()
	vcol_mat.vertex_color_use_as_albedo = true
	vcol_mat.roughness = 0.72
	vcol_mat.metallic = 0.16

	# 1. Pop-up team paddock tents (left past grandstand & right past service garage)
	var tent_mesh: ArrayMesh = _build_service_park_tent_mesh()
	var tent_xfs: Array[Transform3D] = []
	var tent_cols: Array[Color] = []
	var tent_spots: Array[Array] = [
		[34.0, -(half_w + 6.4), Color(0.86, 0.87, 0.89)],
		[48.0, -(half_w + 6.8), Color(0.16, 0.38, 0.72)],
		[38.0,  (half_w + 6.6), Color(0.86, 0.87, 0.89)],
		[52.0,  (half_w + 6.8), Color(0.78, 0.16, 0.14)],
	]
	for ts: Array in tent_spots:
		var st_s: SplineSample = spline.sample_at_distance(float(ts[0]))
		var fwdt: Vector3 = Vector3(st_s.forward.x, 0.0, st_s.forward.z).normalized()
		var rightt: Vector3 = fwdt.cross(Vector3.UP).normalized()
		var bt: Basis = Basis.looking_at(fwdt, Vector3.UP)
		tent_xfs.append(Transform3D(bt, st_s.position + rightt * float(ts[1]) + Vector3(0.0, -0.06, 0.0)))
		tent_cols.append(ts[2] as Color)
	var tent_mat: StandardMaterial3D = StandardMaterial3D.new()
	tent_mat.vertex_color_use_as_albedo = true
	tent_mat.roughness = 0.86
	_add_multimesh(parent, "ServiceParkTentsMMI", tent_mesh, tent_mat, tent_xfs, 0.0, false, tent_cols)

	# 2. Paddock prop clusters (tire stacks, red mechanic tool chests, generator trailer & sponsor flags)
	var prop_mesh: ArrayMesh = _build_service_park_props_mesh()
	var prop_xfs: Array[Transform3D] = []
	var prop_spots: Array[Array] = [
		[14.0,  (half_w + 3.8),  PI * 0.5],
		[28.0,  (half_w + 4.1),  PI * 0.5],
		[42.0,  (half_w + 4.0),  PI * 0.5],
		[26.0, -(half_w + 4.2), -PI * 0.5],
		[40.0, -(half_w + 4.1), -PI * 0.5],
	]
	for ps: Array in prop_spots:
		var sp_s: SplineSample = spline.sample_at_distance(float(ps[0]))
		var fwdp: Vector3 = Vector3(sp_s.forward.x, 0.0, sp_s.forward.z).normalized()
		var rightp: Vector3 = fwdp.cross(Vector3.UP).normalized()
		var bp: Basis = Basis.looking_at(fwdp, Vector3.UP).rotated(Vector3.UP, float(ps[2]))
		prop_xfs.append(Transform3D(bp, sp_s.position + rightp * float(ps[1]) + Vector3(0.0, -0.06, 0.0)))
	_add_multimesh(parent, "ServiceParkPropsMMI", prop_mesh, vcol_mat, prop_xfs, 0.0, false)

	# 3. Galvanized steel crowd barricades + red/white rally tape lining BOTH sides of start apron
	var bar_mesh: ArrayMesh = _build_service_barricade_tape_mesh()
	var bar_xfs: Array[Transform3D] = []
	var d_b: float = 8.0
	while d_b <= 54.0:
		var sb: SplineSample = spline.sample_at_distance(d_b)
		var fwdb: Vector3 = Vector3(sb.forward.x, 0.0, sb.forward.z).normalized()
		var rightb: Vector3 = fwdb.cross(Vector3.UP).normalized()
		var bb: Basis = Basis.looking_at(fwdb, Vector3.UP)
		for side_b: float in [-1.0, 1.0]:
			bar_xfs.append(Transform3D(bb, sb.position + rightb * (side_b * (half_w + 2.25)) + Vector3(0.0, -0.04, 0.0)))
		d_b += 3.2
	_add_multimesh(parent, "ServiceParkBarricadesMMI", bar_mesh, vcol_mat, bar_xfs, 0.0, false)

	# 4. Cheering vertex-animated rally spectators behind barricades & on grandstand apron
	var spec_mesh: ArrayMesh = _build_stylized_person_mesh()
	var spec_mat: ShaderMaterial = PbrMaterialFactory.create_crowd_material(1.25)
	var pal: Array[Color] = _get_crowd_outfit_palette(biome)
	var spec_xfs: Array[Transform3D] = []
	var spec_cols: Array[Color] = []
	var si: int = 0
	var d_sp: float = 9.0
	while d_sp <= 51.0:
		var ss: SplineSample = spline.sample_at_distance(d_sp)
		var fwds: Vector3 = Vector3(ss.forward.x, 0.0, ss.forward.z).normalized()
		var rights: Vector3 = fwds.cross(Vector3.UP).normalized()
		for side_s: float in [-1.0, 1.0]:
			var b_face: Basis = Basis.looking_at(-rights * side_s, Vector3.UP)
			var lat_s: float = side_s * (half_w + 3.05 + float((si % 3)) * 0.28)
			spec_xfs.append(Transform3D(b_face, ss.position + rights * lat_s + Vector3(0.0, -0.05, 0.0)))
			spec_cols.append(pal[si % pal.size()])
			si += 1
		d_sp += 3.2
	_add_multimesh(parent, "ServiceParkSpectatorsMMI", spec_mesh, spec_mat, spec_xfs, 0.0, false, spec_cols)


static func _build_service_park_tent_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# White/tinted pop-up canopy valance + pitched roof + dark steel legs
	_append_uv_box(st, Vector3(0.0, 2.75, 0.0), Vector3(4.2, 0.36, 4.2), Vector2(0.5, 0.5))
	_append_uv_box(st, Vector3(0.0, 3.05, 0.0), Vector3(3.2, 0.32, 3.2), Vector2(0.5, 0.5))
	_append_uv_box(st, Vector3(0.0, 3.30, 0.0), Vector3(1.6, 0.26, 1.6), Vector2(0.5, 0.5))
	for px: float in [-1.96, 1.96]:
		for pz: float in [-1.96, 1.96]:
			_append_uv_box(st, Vector3(px, 1.35, pz), Vector3(0.09, 2.70, 0.09), Vector2(0.5, 0.5))
	st.generate_normals()
	return st.commit()


static func _build_service_park_props_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 1. Stacked rubber rally tire pile (4 tires)
	var tyre_c: Color = Color(0.08, 0.08, 0.09)
	for ti: int in range(4):
		_append_vcol_box(st, Vector3(-1.35, 0.14 + float(ti) * 0.27, 0.0), Vector3(0.68, 0.25, 0.68), tyre_c)
	# 2. Red rolling mechanic tool chest + silver drawer trims
	_append_vcol_box(st, Vector3(-0.35, 0.52, 0.0), Vector3(0.95, 1.04, 0.56), Color(0.76, 0.12, 0.10))
	for dy: float in [0.28, 0.50, 0.72, 0.90]:
		_append_vcol_box(st, Vector3(-0.35, dy, 0.29), Vector3(0.82, 0.04, 0.03), Color(0.80, 0.82, 0.85))
	# 3. Yellow/black portable generator trailer
	_append_vcol_box(st, Vector3(0.85, 0.48, 0.0), Vector3(1.10, 0.76, 0.74), Color(0.90, 0.68, 0.10))
	_append_vcol_box(st, Vector3(0.85, 0.14, 0.0), Vector3(1.18, 0.18, 0.82), Color(0.14, 0.15, 0.17))
	_append_vcol_box(st, Vector3(1.22, 1.02, -0.22), Vector3(0.09, 0.36, 0.09), Color(0.24, 0.25, 0.27))
	# 4. Tall motorsport sponsor feather flag
	_append_vcol_box(st, Vector3(1.85, 1.95, 0.2), Vector3(0.06, 3.90, 0.06), Color(0.22, 0.24, 0.26))
	_append_vcol_box(st, Vector3(2.22, 2.75, 0.2), Vector3(0.72, 2.15, 0.05), Color(0.92, 0.34, 0.08))
	_append_vcol_box(st, Vector3(2.22, 3.15, 0.2), Vector3(0.74, 0.42, 0.06), Color(0.90, 0.90, 0.88))
	st.generate_normals()
	return st.commit()


static func _build_service_barricade_tape_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steel_c: Color = Color(0.56, 0.59, 0.63)
	for pz: float in [-1.42, 0.0, 1.42]:
		_append_vcol_box(st, Vector3(0.0, 0.54, pz), Vector3(0.05, 1.08, 0.05), steel_c)
	_append_vcol_box(st, Vector3(0.0, 1.06, 0.0), Vector3(0.05, 0.06, 2.95), steel_c)
	_append_vcol_box(st, Vector3(0.0, 0.24, 0.0), Vector3(0.05, 0.05, 2.95), steel_c)
	for bz: float in [-0.72, 0.72]:
		_append_vcol_box(st, Vector3(0.0, 0.64, bz), Vector3(0.035, 0.78, 0.035), steel_c)
	# Red/white striped rally hazard tape strung cleanly across the top rail
	_append_vcol_box(st, Vector3(0.03, 0.88, -0.72), Vector3(0.02, 0.11, 1.42), Color(0.88, 0.14, 0.10))
	_append_vcol_box(st, Vector3(0.03, 0.88,  0.72), Vector3(0.02, 0.11, 1.42), Color(0.90, 0.90, 0.88))
	st.generate_normals()
	return st.commit()


## S4.1.2: Lush layered rainforest understory (banana trees, ferns, elephant grass) & wet laterite
## puddles (roughness <= 0.12) on TROPICAL_RAINFOREST; coastal scrub & limestone outcrops on COASTAL_CLIFF.
static func _spawn_tropical_coastal_corridor(
	parent: Node3D,
	spline: RoadSplineGenerator,
	biome: RallyEnums.BiomeType,
	stage_length_m: float,
	half_w: float
) -> void:
	var max_d: float = maxf(stage_length_m, 600.0)
	var vcol_mat: StandardMaterial3D = StandardMaterial3D.new()
	vcol_mat.vertex_color_use_as_albedo = true
	vcol_mat.roughness = 0.84
	vcol_mat.metallic = 0.04

	if biome == RallyEnums.BiomeType.TROPICAL_RAINFOREST:
		# 1. Real alpha-scissor banana/fern/elephant-grass understory (reuses botanical card meshes — zero boxy umbrellas!)
		var t_prof: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(biome)
		var fern_mesh: Mesh = EnvironmentPropMeshBuilder.get_shrub_mesh(t_prof)
		var palm_sap_mesh: Mesh = EnvironmentPropMeshBuilder.get_tree_mesh(t_prof)
		var veg_xfs: Array[Transform3D] = []
		var sap_xfs: Array[Transform3D] = []
		var d_v: float = 56.0
		var vi: int = 0
		while d_v < max_d:
			var sv: SplineSample = spline.sample_at_distance(fposmod(d_v, max_d))
			var fwdv: Vector3 = Vector3(sv.forward.x, 0.0, sv.forward.z).normalized()
			var rightv: Vector3 = fwdv.cross(Vector3.UP).normalized()
			for side_v: float in [-1.0, 1.0]:
				var lat_off: float = half_w + 1.65 + float((vi + int(side_v > 0.0)) % 3) * 1.45
				var sc: float = 1.15 + float((vi * 7 + int(side_v > 0.0) * 3) % 5) * 0.22
				var bv: Basis = Basis.looking_at(fwdv, Vector3.UP).rotated(Vector3.UP, float(vi * 1.7 + side_v)).scaled(Vector3.ONE * sc)
				var bank_y: float = (lat_off - half_w) * 0.16 - 0.18
				veg_xfs.append(Transform3D(bv, sv.position + rightv * (side_v * lat_off) + Vector3(0.0, bank_y, 0.0)))
				if vi % 2 == 0:
					var lat_s: float = half_w + 4.4 + float((vi + int(side_v > 0.0)) % 4) * 1.55
					var sc_s: float = 0.36 + float(vi % 3) * 0.12
					var bs: Basis = Basis.looking_at(fwdv, Vector3.UP).rotated(Vector3.UP, float(vi * 2.3)).scaled(Vector3.ONE * sc_s)
					sap_xfs.append(Transform3D(bs, sv.position + rightv * (side_v * lat_s) + Vector3(0.0, (lat_s - half_w) * 0.18 - 0.28, 0.0)))
			d_v += 12.0
			vi += 1
		if not veg_xfs.is_empty():
			_add_multimesh(parent, "TropicalLushUnderstoryMMI", fern_mesh, null, veg_xfs, 0.0, false)
		if not sap_xfs.is_empty():
			_add_multimesh(parent, "TropicalYoungPalmsMMI", palm_sap_mesh, null, sap_xfs, 0.0, false)

		# 2. Wet sky-reflecting reddish-brown laterite mud puddles (roughness <= 0.12!)
		var pud_mesh: BoxMesh = BoxMesh.new()
		pud_mesh.size = Vector3(2.4, 0.025, 4.8)
		var pud_mat: StandardMaterial3D = StandardMaterial3D.new()
		pud_mat.albedo_color = Color(0.28, 0.15, 0.10, 0.82)
		pud_mat.roughness = 0.08
		pud_mat.metallic = 0.14
		pud_mat.metallic_specular = 0.92
		pud_mat.clearcoat_enabled = true
		pud_mat.clearcoat = 1.0
		pud_mat.clearcoat_roughness = 0.04
		pud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var pud_xfs: Array[Transform3D] = []
		var d_p: float = 68.0
		var pi_p: int = 0
		while d_p < max_d:
			var sp_p: SplineSample = spline.sample_at_distance(fposmod(d_p, max_d))
			var fwdp: Vector3 = Vector3(sp_p.forward.x, 0.0, sp_p.forward.z).normalized()
			var rightp: Vector3 = fwdp.cross(Vector3.UP).normalized()
			var lat_p: float = (-2.05 if (pi_p % 2 == 0) else 2.05) + float((pi_p % 3) - 1) * 0.45
			var sc_x: float = 0.85 + float(pi_p % 3) * 0.28
			var sc_z: float = 0.90 + float((pi_p + 1) % 3) * 0.35
			var bp: Basis = Basis.looking_at(fwdp, Vector3.UP).scaled(Vector3(sc_x, 1.0, sc_z))
			pud_xfs.append(Transform3D(bp, sp_p.position + rightp * lat_p + Vector3(0.0, 0.025, 0.0)))
			d_p += 38.0
			pi_p += 1
		if not pud_xfs.is_empty():
			_add_multimesh(parent, "TropicalLateritePuddlesMMI", pud_mesh, pud_mat, pud_xfs, 0.0, false)
	elif biome == RallyEnums.BiomeType.COASTAL_CLIFF:
		var c_prof: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(biome)
		var scrub_mesh: Mesh = EnvironmentPropMeshBuilder.get_shrub_mesh(c_prof)
		var rock_mesh: Mesh = EnvironmentPropMeshBuilder.get_rock_mesh(c_prof)
		var scrub_xfs: Array[Transform3D] = []
		var rock_xfs: Array[Transform3D] = []
		var d_c: float = 58.0
		var ci_c: int = 0
		while d_c < max_d:
			var sc_s: SplineSample = spline.sample_at_distance(fposmod(d_c, max_d))
			var fwdc: Vector3 = Vector3(sc_s.forward.x, 0.0, sc_s.forward.z).normalized()
			var rightc: Vector3 = fwdc.cross(Vector3.UP).normalized()
			for side_c: float in [-1.0, 1.0]:
				var lat_c: float = half_w + 1.85 + float((ci_c + int(side_c > 0.0)) % 3) * 1.15
				var sc_f: float = 0.95 + float((ci_c * 5) % 4) * 0.24
				var bc: Basis = Basis.looking_at(fwdc, Vector3.UP).rotated(Vector3.UP, float(ci_c * 1.9)).scaled(Vector3.ONE * sc_f)
				var bank_cy: float = (lat_c - half_w) * 0.26 - 0.14
				scrub_xfs.append(Transform3D(bc, sc_s.position + rightc * (side_c * lat_c) + Vector3(0.0, bank_cy, 0.0)))
				if ci_c % 2 == 1:
					var lat_rk: float = half_w + 2.8 + float(ci_c % 3) * 1.25
					var sc_rk: float = 0.85 + float(ci_c % 3) * 0.35
					var brk: Basis = Basis.looking_at(fwdc, Vector3.UP).rotated(Vector3.UP, float(ci_c * 2.1)).scaled(Vector3.ONE * sc_rk)
					rock_xfs.append(Transform3D(brk, sc_s.position + rightc * (side_c * lat_rk) + Vector3(0.0, (lat_rk - half_w) * 0.26 - 0.45, 0.0)))
			d_c += 14.0
			ci_c += 1
		if not scrub_xfs.is_empty():
			_add_multimesh(parent, "CoastalCliffScrubMMI", scrub_mesh, null, scrub_xfs, 0.0, false)
		if not rock_xfs.is_empty():
			_add_multimesh(parent, "CoastalCliffRocksMMI", rock_mesh, null, rock_xfs, 0.0, false)


## S4.1.3: Deepened shoulder foliage (alpha-scissor botanical cards), drainage culvert headwalls &
## feathered, road-normal-aligned reflective rainwater puddles for FOREST_GRAVEL, AUTUMN_HIGHLAND,
## ALPINE_PASS & SAVANNAH_DIRT.
static func _spawn_rural_four_biome_corridor(
	parent: Node3D,
	spline: RoadSplineGenerator,
	biome: RallyEnums.BiomeType,
	stage_length_m: float,
	half_w: float
) -> void:
	var max_d: float = maxf(stage_length_m, 600.0)
	var prof: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(biome)
	var shrub_mesh: Mesh = EnvironmentPropMeshBuilder.get_shrub_mesh(prof)
	var shrub_xfs: Array[Transform3D] = []
	var d_s: float = 58.0
	var s_step: float = 11.5 if biome == RallyEnums.BiomeType.SAVANNAH_DIRT else 15.0
	var si: int = 0
	while d_s < max_d:
		var ss: SplineSample = spline.sample_at_distance(fposmod(d_s, max_d))
		var fwds: Vector3 = Vector3(ss.forward.x, 0.0, ss.forward.z).normalized()
		var rights: Vector3 = fwds.cross(Vector3.UP).normalized()
		for side_s: float in [-1.0, 1.0]:
			var lat_s: float = half_w + 1.85 + float((si + int(side_s > 0.0)) % 4) * 1.15
			var sc: float = (1.05 if biome == RallyEnums.BiomeType.SAVANNAH_DIRT else 0.95) + float((si * 3) % 4) * 0.22
			var bs: Basis = Basis.looking_at(fwds, Vector3.UP).rotated(Vector3.UP, float(si * 1.6)).scaled(Vector3.ONE * sc)
			shrub_xfs.append(Transform3D(bs, ss.position + rights * (side_s * lat_s) + Vector3(0.0, (lat_s - half_w) * 0.14 - 0.14, 0.0)))
		d_s += s_step
		si += 1
	if not shrub_xfs.is_empty():
		_add_multimesh(parent, "RuralShoulderFoliageMMI", shrub_mesh, null, shrub_xfs, 0.0, false)

	# Concrete roadside drainage culvert headwalls tucked into shoulder swales (1 DC)
	var cul_mesh: ArrayMesh = _build_drainage_culvert_mesh()
	var cul_mat: StandardMaterial3D = StandardMaterial3D.new()
	cul_mat.vertex_color_use_as_albedo = true
	cul_mat.roughness = 0.96
	cul_mat.metallic_specular = 0.12
	var cul_xfs: Array[Transform3D] = []
	var d_c: float = 82.0
	var ci: int = 0
	while d_c < max_d:
		var sc_s: SplineSample = spline.sample_at_distance(fposmod(d_c, max_d))
		var fwdc: Vector3 = Vector3(sc_s.forward.x, 0.0, sc_s.forward.z).normalized()
		var rightc: Vector3 = fwdc.cross(Vector3.UP).normalized()
		var side_c: float = -1.0 if (ci % 2 == 0) else 1.0
		# +Z holds the dark culvert opening & wingwalls; looking_at(+right*side) aims +Z toward road.
		var bc: Basis = Basis.looking_at(rightc * side_c, Vector3.UP)
		cul_xfs.append(Transform3D(bc, sc_s.position + rightc * (side_c * (half_w + 1.75)) + Vector3(0.0, -0.10, 0.0)))
		d_c += 72.0
		ci += 1
	if not cul_xfs.is_empty():
		_add_multimesh(parent, "RuralDrainageCulvertsMMI", cul_mesh, cul_mat, cul_xfs, 0.0, false)

	# Savannah weathered rock outcrops to break up dry dirt banks (1 DC; replaces puddle budget)
	if biome == RallyEnums.BiomeType.SAVANNAH_DIRT:
		var rk_mesh: Mesh = EnvironmentPropMeshBuilder.get_rock_mesh(prof)
		var rk_xfs: Array[Transform3D] = []
		var d_r: float = 64.0
		var ri: int = 0
		while d_r < max_d:
			var sr: SplineSample = spline.sample_at_distance(fposmod(d_r, max_d))
			var fwdr: Vector3 = Vector3(sr.forward.x, 0.0, sr.forward.z).normalized()
			var rightr: Vector3 = fwdr.cross(Vector3.UP).normalized()
			var side_r: float = -1.0 if (ri % 2 == 0) else 1.0
			var lat_r: float = half_w + 2.8 + float(ri % 3) * 1.4
			var scr: float = 0.75 + float((ri * 3) % 4) * 0.25
			var br: Basis = Basis.looking_at(fwdr, Vector3.UP).rotated(Vector3.UP, float(ri * 2.1)).scaled(Vector3.ONE * scr)
			rk_xfs.append(Transform3D(br, sr.position + rightr * (side_r * lat_r) + Vector3(0.0, (lat_r - half_w) * 0.16 - 0.35, 0.0)))
			d_r += 34.0
			ri += 1
		if not rk_xfs.is_empty():
			_add_multimesh(parent, "SavannahShoulderRocksMMI", rk_mesh, null, rk_xfs, 0.0, false)
	else:
		# Feathered, road-normal-aligned reflective rainwater puddles along wheel ruts (roughness <= 0.12)
		var pud_mesh: PlaneMesh = PlaneMesh.new()
		pud_mesh.size = Vector2(2.3, 4.4)
		var pud_mat: StandardMaterial3D = StandardMaterial3D.new()
		var pud_tex: ImageTexture = _get_feathered_puddle_texture(biome == RallyEnums.BiomeType.ALPINE_PASS)
		pud_mat.albedo_texture = pud_tex
		pud_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.88)
		pud_mat.roughness = 0.08
		pud_mat.metallic = 0.22
		pud_mat.metallic_specular = 0.90
		pud_mat.clearcoat_enabled = true
		pud_mat.clearcoat = 1.0
		pud_mat.clearcoat_roughness = 0.03
		pud_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pud_mat.cull_mode = BaseMaterial3D.CULL_BACK
		var pud_xfs: Array[Transform3D] = []
		var d_p: float = 76.0
		var pi_p: int = 0
		while d_p < max_d:
			var sp_p: SplineSample = spline.sample_at_distance(fposmod(d_p, max_d))
			var up_p: Vector3 = sp_p.up.normalized()
			var fwd_p: Vector3 = (sp_p.forward - up_p * sp_p.forward.dot(up_p)).normalized()
			var right_p: Vector3 = fwd_p.cross(up_p).normalized()
			var lat_p: float = -1.75 if (pi_p % 2 == 0) else 1.75
			var sc_x: float = 0.85 + float(pi_p % 3) * 0.20
			var sc_z: float = 0.90 + float((pi_p + 1) % 3) * 0.28
			var bp: Basis = Basis(right_p * sc_x, up_p, -fwd_p * sc_z)
			pud_xfs.append(Transform3D(bp, sp_p.position + right_p * lat_p + up_p * 0.032))
			d_p += 52.0
			pi_p += 1
		if not pud_xfs.is_empty():
			_add_multimesh(parent, "RuralReflectivePuddlesMMI", pud_mesh, pud_mat, pud_xfs, 0.0, false)


static var _puddle_tex_cache: Dictionary = {}


static func _get_feathered_puddle_texture(is_asphalt: bool) -> ImageTexture:
	var key: String = "asphalt" if is_asphalt else "gravel"
	if _puddle_tex_cache.has(key):
		return _puddle_tex_cache[key] as ImageTexture
	var sz: int = 96
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var base_col: Color = Color(0.14, 0.17, 0.21) if is_asphalt else Color(0.22, 0.17, 0.12)
	var rim_col: Color = Color(0.08, 0.10, 0.13) if is_asphalt else Color(0.16, 0.12, 0.08)
	for py: int in range(sz):
		var v: float = (float(py) / float(sz - 1)) * 2.0 - 1.0
		for px: int in range(sz):
			var u: float = (float(px) / float(sz - 1)) * 2.0 - 1.0
			var ang: float = atan2(v, u)
			var wobble: float = 0.14 * sin(ang * 3.0 + 0.7) + 0.09 * cos(ang * 5.0 - 1.1) + 0.05 * sin(ang * 7.0 + 2.3)
			var r: float = sqrt(u * u * 1.12 + v * v * 0.94) + wobble
			var edge_t: float = clampf((0.86 - r) / 0.42, 0.0, 1.0)
			var alpha: float = edge_t * edge_t * (3.0 - 2.0 * edge_t) * 0.78
			var tint: Color = rim_col.lerp(base_col, clampf(edge_t * 1.2, 0.0, 1.0))
			img.set_pixel(px, py, Color(tint.r, tint.g, tint.b, alpha))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_puddle_tex_cache[key] = tex
	return tex


static func _build_drainage_culvert_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var conc: Color = Color(0.32, 0.31, 0.28)
	var wing: Color = Color(0.28, 0.27, 0.24)
	var hole: Color = Color(0.06, 0.06, 0.07)
	_append_vcol_box(st, Vector3(0.0, 0.28, 0.0), Vector3(1.55, 0.56, 0.40), conc)
	_append_vcol_box(st, Vector3(-0.74, 0.22, 0.30), Vector3(0.18, 0.46, 0.44), wing)
	_append_vcol_box(st, Vector3( 0.74, 0.22, 0.30), Vector3(0.18, 0.46, 0.44), wing)
	_append_vcol_box(st, Vector3(0.0, 0.20, 0.21), Vector3(0.66, 0.38, 0.08), hole)
	return st.commit()


## S4.1.4: Desert Canyon outcrops/scrub, Nordic Snow boulders & WRC snow stakes, Volcanic Ash
## barren basalt outcrops (zero green foliage), and Night Mountain 172m prismatic retroreflectors.
static func _spawn_extreme_four_biome_corridor(
	parent: Node3D,
	spline: RoadSplineGenerator,
	biome: RallyEnums.BiomeType,
	stage_length_m: float,
	half_w: float
) -> void:
	var max_d: float = maxf(stage_length_m, 600.0)
	var prof: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(biome)
	if biome == RallyEnums.BiomeType.DESERT_CANYON:
		var rk_mesh: Mesh = EnvironmentPropMeshBuilder.get_rock_mesh(prof)
		var sc_mesh: Mesh = EnvironmentPropMeshBuilder.get_shrub_mesh(prof)
		var rk_xfs: Array[Transform3D] = []
		var sc_xfs: Array[Transform3D] = []
		var d_r: float = 54.0
		var ri: int = 0
		while d_r < max_d:
			var sr: SplineSample = spline.sample_at_distance(fposmod(d_r, max_d))
			var fwdr: Vector3 = Vector3(sr.forward.x, 0.0, sr.forward.z).normalized()
			var rightr: Vector3 = fwdr.cross(Vector3.UP).normalized()
			for side_r: float in [-1.0, 1.0]:
				var lat_r: float = half_w + 2.4 + float((ri + int(side_r > 0.0)) % 4) * 1.45
				var scr: float = 0.85 + float((ri * 3) % 4) * 0.28
				var br: Basis = Basis.looking_at(fwdr, Vector3.UP).rotated(Vector3.UP, float(ri * 1.9 + side_r)).scaled(Vector3.ONE * scr)
				rk_xfs.append(Transform3D(br, sr.position + rightr * (side_r * lat_r) + Vector3(0.0, (lat_r - half_w) * 0.16 - 0.36, 0.0)))
				if ri % 2 == 0:
					var lat_s: float = half_w + 1.85 + float(ri % 3) * 0.95
					var bs: Basis = Basis.looking_at(fwdr, Vector3.UP).rotated(Vector3.UP, float(ri * 2.3)).scaled(Vector3.ONE * (0.85 + float(ri % 3) * 0.18))
					sc_xfs.append(Transform3D(bs, sr.position + rightr * (side_r * lat_s) + Vector3(0.0, (lat_s - half_w) * 0.14 - 0.14, 0.0)))
			d_r += 24.0
			ri += 1
		if not rk_xfs.is_empty():
			_add_multimesh(parent, "CanyonRedRocksMMI", rk_mesh, null, rk_xfs, 0.0, false)
		if not sc_xfs.is_empty():
			_add_multimesh(parent, "CanyonScrubMMI", sc_mesh, null, sc_xfs, 0.0, false)
	elif biome == RallyEnums.BiomeType.NORDIC_SNOW:
		var n_rk_mesh: Mesh = EnvironmentPropMeshBuilder.get_rock_mesh(prof)
		var n_rk_xfs: Array[Transform3D] = []
		var d_n: float = 58.0
		var ni: int = 0
		while d_n < max_d:
			var sn: SplineSample = spline.sample_at_distance(fposmod(d_n, max_d))
			var fwdn: Vector3 = Vector3(sn.forward.x, 0.0, sn.forward.z).normalized()
			var rightn: Vector3 = fwdn.cross(Vector3.UP).normalized()
			var side_n: float = -1.0 if (ni % 2 == 0) else 1.0
			var lat_n: float = half_w + 2.6 + float(ni % 3) * 1.25
			var scn: float = 0.80 + float((ni * 5) % 4) * 0.24
			var bn: Basis = Basis.looking_at(fwdn, Vector3.UP).rotated(Vector3.UP, float(ni * 1.7)).scaled(Vector3.ONE * scn)
			n_rk_xfs.append(Transform3D(bn, sn.position + rightn * (side_n * lat_n) + Vector3(0.0, (lat_n - half_w) * 0.15 - 0.34, 0.0)))
			d_n += 28.0
			ni += 1
		if not n_rk_xfs.is_empty():
			_add_multimesh(parent, "NordicFrostedBouldersMMI", n_rk_mesh, null, n_rk_xfs, 0.0, false)
		# High-visibility WRC orange/amber retroreflective snow poles lining both shoulders
		var pole_mesh: BoxMesh = BoxMesh.new()
		pole_mesh.size = Vector3(0.075, 1.45, 0.075)
		var pole_mat: Material = PbrMaterialFactory.create_retroreflector_material(Color(1.0, 0.44, 0.08), 1.55, 170.0)
		var pole_xfs: Array[Transform3D] = []
		var d_p: float = 52.0
		while d_p < max_d:
			var sp_n: SplineSample = spline.sample_at_distance(fposmod(d_p, max_d))
			var fwdp: Vector3 = Vector3(sp_n.forward.x, 0.0, sp_n.forward.z).normalized()
			var rightp: Vector3 = fwdp.cross(Vector3.UP).normalized()
			for side_p: float in [-1.0, 1.0]:
				var bp: Basis = Basis.looking_at(fwdp, Vector3.UP)
				pole_xfs.append(Transform3D(bp, sp_n.position + rightp * (side_p * (half_w + 1.05)) + Vector3(0.0, 0.66, 0.0)))
			d_p += 24.0
		if not pole_xfs.is_empty():
			_add_multimesh(parent, "NordicReflectorStakesMMI", pole_mesh, pole_mat, pole_xfs, 0.0, false)
	elif biome == RallyEnums.BiomeType.VOLCANIC_ASH:
		# Barren basaltic outcrops only — zero green shrubs/trees on volcanic ash
		var v_rk_mesh: Mesh = EnvironmentPropMeshBuilder.get_rock_mesh(prof)
		var v_rk_xfs: Array[Transform3D] = []
		var d_v: float = 54.0
		var vi: int = 0
		while d_v < max_d:
			var sv: SplineSample = spline.sample_at_distance(fposmod(d_v, max_d))
			var fwdv: Vector3 = Vector3(sv.forward.x, 0.0, sv.forward.z).normalized()
			var rightv: Vector3 = fwdv.cross(Vector3.UP).normalized()
			for side_v: float in [-1.0, 1.0]:
				var lat_v: float = half_w + 2.25 + float((vi + int(side_v > 0.0)) % 4) * 1.45
				var scv: float = 0.85 + float((vi * 3) % 4) * 0.30
				var bv: Basis = Basis.looking_at(fwdv, Vector3.UP).rotated(Vector3.UP, float(vi * 2.1 + side_v)).scaled(Vector3(scv, scv * 1.18, scv))
				v_rk_xfs.append(Transform3D(bv, sv.position + rightv * (side_v * lat_v) + Vector3(0.0, (lat_v - half_w) * 0.16 - 0.36, 0.0)))
			d_v += 22.0
			vi += 1
		if not v_rk_xfs.is_empty():
			_add_multimesh(parent, "VolcanicBasaltColumnsMMI", v_rk_mesh, null, v_rk_xfs, 0.0, false)
	elif biome == RallyEnums.BiomeType.NIGHT_MOUNTAIN:
		# Prismatic retroreflective mountain delineator posts tuned to 172m headlight return (165-175m)
		var del_mesh: BoxMesh = BoxMesh.new()
		del_mesh.size = Vector3(0.11, 1.05, 0.08)
		var del_mat: Material = PbrMaterialFactory.create_retroreflector_material(Color(1.0, 0.82, 0.18), 1.85, 172.0)
		var del_xfs: Array[Transform3D] = []
		var d_nm: float = 48.0
		while d_nm < max_d:
			var snm: SplineSample = spline.sample_at_distance(fposmod(d_nm, max_d))
			var fwdm: Vector3 = Vector3(snm.forward.x, 0.0, snm.forward.z).normalized()
			var rightm: Vector3 = fwdm.cross(Vector3.UP).normalized()
			for side_m: float in [-1.0, 1.0]:
				var bm: Basis = Basis.looking_at(fwdm, Vector3.UP)
				del_xfs.append(Transform3D(bm, snm.position + rightm * (side_m * (half_w + 0.92)) + Vector3(0.0, 0.46, 0.0)))
			d_nm += 22.0
		if not del_xfs.is_empty():
			_add_multimesh(parent, "NightRetroDelineatorsMMI", del_mesh, del_mat, del_xfs, 0.0, false)


## S4.3.1: Populates 0%-100% of urban & rural laps with hydrants + street signs, bus shelters /
## newsstands, Russian/Nordic snowbanks, marshal/spectator zones & sagging utility cables
## using consolidated MultiMesh / merged-mesh draw calls (<= 5 draw calls total).
static func _spawn_regional_street_furniture_and_zones(
	parent: Node3D,
	spline: RoadSplineGenerator,
	biome: RallyEnums.BiomeType,
	stage_length_m: float
) -> void:
	var max_d: float = maxf(stage_length_m, 600.0)
	var sample0: SplineSample = spline.sample_at_distance(0.0)
	var half_w: float = sample0.road_half_width
	var is_city: bool = (
		biome == RallyEnums.BiomeType.NEW_YORK_CITY
		or biome == RallyEnums.BiomeType.DESERT_CITY
		or biome == RallyEnums.BiomeType.RUSSIAN_CITY
	)

	var vcol_mat: StandardMaterial3D = StandardMaterial3D.new()
	vcol_mat.vertex_color_use_as_albedo = true
	vcol_mat.roughness = 0.72
	vcol_mat.metallic = 0.12

	if is_city:
		# 1. Fire hydrants & dual-blade street signs every 64m (0%-100%)
		var hs_mesh: ArrayMesh = _build_hydrant_and_sign_mesh(biome)
		var hs_xfs: Array[Transform3D] = []
		var d_hs: float = 18.0
		var hs_i: int = 0
		while d_hs < max_d:
			var s: SplineSample = spline.sample_at_distance(fposmod(d_hs, max_d))
			var fwd: Vector3 = Vector3(s.forward.x, 0.0, s.forward.z).normalized()
			var right: Vector3 = fwd.cross(Vector3.UP).normalized()
			var side: float = -1.0 if (hs_i % 2 == 0) else 1.0
			var b: Basis = Basis.looking_at(fwd if side > 0.0 else -fwd, Vector3.UP)
			hs_xfs.append(Transform3D(b, s.position + right * (side * (half_w + 1.05)) + Vector3(0.0, 0.16, 0.0)))
			d_hs += 64.0
			hs_i += 1
		_add_multimesh(parent, "UrbanHydrantsAndSignsMMI", hs_mesh, vcol_mat, hs_xfs, 0.0, false)

		# 2. Bus shelters & newsstand kiosks every 120m (0%-100%)
		var sh_mesh: ArrayMesh = _build_bus_shelter_kiosk_mesh(biome)
		var sh_xfs: Array[Transform3D] = []
		var d_sh: float = 48.0
		var sh_i: int = 0
		while d_sh < max_d:
			var s2: SplineSample = spline.sample_at_distance(fposmod(d_sh, max_d))
			var fwd2: Vector3 = Vector3(s2.forward.x, 0.0, s2.forward.z).normalized()
			var right2: Vector3 = fwd2.cross(Vector3.UP).normalized()
			var side2: float = 1.0 if (sh_i % 2 == 0) else -1.0
			var b2: Basis = Basis.looking_at(-right2 * side2, Vector3.UP)
			sh_xfs.append(Transform3D(b2, s2.position + right2 * (side2 * (half_w + 3.15)) + Vector3(0.0, 0.18, 0.0)))
			d_sh += 120.0
			sh_i += 1
		_add_multimesh(parent, "UrbanSheltersKiosksMMI", sh_mesh, vcol_mat, sh_xfs, 0.0, false)

		# S3.1.2: NYC alternating orange/white plastic jersey rally barriers along curb edges (1 draw call!)
		if biome == RallyEnums.BiomeType.NEW_YORK_CITY:
			var bar_mesh: ArrayMesh = _build_nyc_rally_barrier_mesh()
			var bar_xfs: Array[Transform3D] = []
			var bar_cols: Array[Color] = []
			var d_bar: float = 28.0
			var bi: int = 0
			while d_bar < max_d:
				var xw_p: float = absf(fposmod(d_bar - 34.0 + 70.0, 140.0) - 70.0)
				if xw_p > 11.0:
					var sb: SplineSample = spline.sample_at_distance(fposmod(d_bar, max_d))
					var fwdb: Vector3 = Vector3(sb.forward.x, 0.0, sb.forward.z).normalized()
					var rightb: Vector3 = fwdb.cross(Vector3.UP).normalized()
					var bb: Basis = Basis.looking_at(fwdb, Vector3.UP)
					for side_b: float in [-1.0, 1.0]:
						bar_xfs.append(Transform3D(bb, sb.position + rightb * (side_b * (half_w + 0.56)) + Vector3(0.0, 0.18, 0.0)))
						bar_cols.append(Color(0.92, 0.34, 0.08) if ((bi + int(side_b > 0.0)) % 2 == 0) else Color(0.84, 0.85, 0.86))
				d_bar += 18.0
				bi += 1
			if not bar_xfs.is_empty():
				var bar_mat: StandardMaterial3D = StandardMaterial3D.new()
				bar_mat.vertex_color_use_as_albedo = true
				bar_mat.roughness = 0.54
				bar_mat.metallic = 0.05
				_add_multimesh(parent, "NycOrangeWhiteBarriersMMI", bar_mesh, bar_mat, bar_xfs, 0.0, false, bar_cols)

		# S3.1.3: Russian winter boulevard railings, trolleybus catenary portals & riveted girder overpasses (3 DC total!)
		if biome == RallyEnums.BiomeType.RUSSIAN_CITY:
			var rail_mesh: ArrayMesh = _build_russian_pedestrian_railing_mesh()
			var rail_xfs: Array[Transform3D] = []
			var d_rl: float = 28.0
			while d_rl < max_d:
				var xw_r: float = absf(fposmod(d_rl - 34.0 + 70.0, 140.0) - 70.0)
				if xw_r > 10.0:
					var sr: SplineSample = spline.sample_at_distance(fposmod(d_rl, max_d))
					var fwdr: Vector3 = Vector3(sr.forward.x, 0.0, sr.forward.z).normalized()
					var rightr: Vector3 = fwdr.cross(Vector3.UP).normalized()
					var br: Basis = Basis.looking_at(fwdr, Vector3.UP)
					for side_r: float in [-1.0, 1.0]:
						rail_xfs.append(Transform3D(br, sr.position + rightr * (side_r * (half_w + 0.52)) + Vector3(0.0, 0.18, 0.0)))
				d_rl += 10.0
			if not rail_xfs.is_empty():
				var rail_mat: StandardMaterial3D = StandardMaterial3D.new()
				rail_mat.albedo_color = Color(0.24, 0.27, 0.31)
				rail_mat.metallic = 0.68
				rail_mat.roughness = 0.44
				_add_multimesh(parent, "RussianPedestrianRailingsMMI", rail_mesh, rail_mat, rail_xfs, 0.0, false)

			var cat_mesh: ArrayMesh = _build_russian_trolley_catenary_mesh(half_w * 2.0 + 5.6)
			var cat_xfs: Array[Transform3D] = []
			var d_ct: float = 55.0
			while d_ct < max_d:
				var sc: SplineSample = spline.sample_at_distance(fposmod(d_ct, max_d))
				var fwdc: Vector3 = Vector3(sc.forward.x, 0.0, sc.forward.z).normalized()
				var bc: Basis = Basis.looking_at(fwdc, Vector3.UP)
				cat_xfs.append(Transform3D(bc, sc.position + Vector3(0.0, 0.0, 0.0)))
				d_ct += 96.0
			if not cat_xfs.is_empty():
				_add_multimesh(parent, "RussianTrolleyCatenaryMMI", cat_mesh, vcol_mat, cat_xfs, 0.0, false)

			var ov_mesh: ArrayMesh = _build_russian_girder_overpass_mesh(half_w * 2.0 + 13.0)
			var ov_xfs: Array[Transform3D] = []
			for frac_ov: float in [0.18, 0.52, 0.84]:
				var so: SplineSample = spline.sample_at_distance(fposmod(max_d * frac_ov, max_d))
				var fwdo: Vector3 = Vector3(so.forward.x, 0.0, so.forward.z).normalized()
				ov_xfs.append(Transform3D(Basis.looking_at(fwdo, Vector3.UP), so.position))
			_add_multimesh(parent, "RussianGirderOverpassesMMI", ov_mesh, vcol_mat, ov_xfs, 0.0, false)

			# Iconic Cyrillic storefront fascia signs along boulevard (1 DC total, zero external font deps!)
			var cs_mesh: QuadMesh = QuadMesh.new()
			cs_mesh.size = Vector2(5.2, 1.1)
			var cs_mat: StandardMaterial3D = StandardMaterial3D.new()
			cs_mat.albedo_texture = _get_russian_cyrillic_sign_texture()
			cs_mat.emission_enabled = true
			cs_mat.emission_texture = cs_mat.albedo_texture
			cs_mat.emission_energy_multiplier = 0.35
			cs_mat.roughness = 0.42
			cs_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			var cs_xfs: Array[Transform3D] = []
			var d_cs: float = 42.0
			var cs_i: int = 0
			while d_cs < max_d:
				var scs: SplineSample = spline.sample_at_distance(fposmod(d_cs, max_d))
				var fwdcs: Vector3 = Vector3(scs.forward.x, 0.0, scs.forward.z).normalized()
				var rightcs: Vector3 = fwdcs.cross(Vector3.UP).normalized()
				var side_cs: float = -1.0 if (cs_i % 2 == 0) else 1.0
				var bcs: Basis = Basis.looking_at(rightcs * side_cs, Vector3.UP)
				cs_xfs.append(Transform3D(bcs, scs.position + rightcs * (side_cs * (half_w + 13.8)) + Vector3(0.0, 4.35, 0.0)))
				d_cs += 72.0
				cs_i += 1
			if not cs_xfs.is_empty():
				_add_multimesh(parent, "RussianCyrillicSignsMMI", cs_mesh, cs_mat, cs_xfs, 0.0, false)

		# S3.1.4: Desert Mirage fabric souk canopies, ornate bronze street lamps, dune drifts & oasis reeds (4 DC total!)
		if biome == RallyEnums.BiomeType.DESERT_CITY:
			var canopy_mesh: ArrayMesh = _build_desert_market_canopy_mesh()
			var canopy_xfs: Array[Transform3D] = []
			var canopy_cols: Array[Color] = []
			var canopy_pal: Array[Color] = [
				Color(0.84, 0.58, 0.18), # Saffron gold
				Color(0.74, 0.30, 0.20), # Terracotta
				Color(0.18, 0.48, 0.50), # Oasis teal
				Color(0.82, 0.74, 0.58), # Woven linen
			]
			var d_cn: float = 36.0
			var cni: int = 0
			while d_cn < max_d:
				var xw_c: float = absf(fposmod(d_cn - 34.0 + 70.0, 140.0) - 70.0)
				if xw_c > 12.0:
					var scn: SplineSample = spline.sample_at_distance(fposmod(d_cn, max_d))
					var fwdcn: Vector3 = Vector3(scn.forward.x, 0.0, scn.forward.z).normalized()
					var rightcn: Vector3 = fwdcn.cross(Vector3.UP).normalized()
					var side_cn: float = -1.0 if (cni % 2 == 0) else 1.0
					var bcn: Basis = Basis.looking_at(fwdcn, Vector3.UP)
					canopy_xfs.append(Transform3D(bcn, scn.position + rightcn * (side_cn * (half_w + 5.8)) + Vector3(0.0, 0.18, 0.0)))
					canopy_cols.append(canopy_pal[cni % canopy_pal.size()])
				d_cn += 58.0
				cni += 1
			if not canopy_xfs.is_empty():
				var cn_mat: StandardMaterial3D = StandardMaterial3D.new()
				cn_mat.vertex_color_use_as_albedo = true
				cn_mat.roughness = 0.88
				_add_multimesh(parent, "DesertMarketCanopiesMMI", canopy_mesh, cn_mat, canopy_xfs, 0.0, false, canopy_cols)

			var dl_mesh: ArrayMesh = _build_desert_ornate_lamp_mesh()
			var dl_xfs: Array[Transform3D] = []
			var d_dl: float = 24.0
			while d_dl < max_d:
				var sdl: SplineSample = spline.sample_at_distance(fposmod(d_dl, max_d))
				var fwddl: Vector3 = Vector3(sdl.forward.x, 0.0, sdl.forward.z).normalized()
				var rightdl: Vector3 = fwddl.cross(Vector3.UP).normalized()
				var bdl: Basis = Basis.looking_at(fwddl, Vector3.UP)
				for side_dl: float in [-1.0, 1.0]:
					dl_xfs.append(Transform3D(bdl, sdl.position + rightdl * (side_dl * (half_w + 1.45)) + Vector3(0.0, 0.18, 0.0)))
				d_dl += 36.0
			if not dl_xfs.is_empty():
				_add_multimesh(parent, "DesertOrnateLampsMMI", dl_mesh, vcol_mat, dl_xfs, 0.0, false)

			var dr_mesh: BoxMesh = BoxMesh.new()
			dr_mesh.size = Vector3(1.65, 0.24, 5.4)
			var dr_mat: StandardMaterial3D = StandardMaterial3D.new()
			dr_mat.albedo_color = Color(0.78, 0.62, 0.42)
			dr_mat.roughness = 0.94
			var dr_xfs: Array[Transform3D] = []
			var d_dr: float = 20.0
			var dri: int = 0
			while d_dr < max_d:
				var sdr: SplineSample = spline.sample_at_distance(fposmod(d_dr, max_d))
				var fwddr: Vector3 = Vector3(sdr.forward.x, 0.0, sdr.forward.z).normalized()
				var rightdr: Vector3 = fwddr.cross(Vector3.UP).normalized()
				var side_dr: float = 1.0 if (dri % 2 == 0) else -1.0
				var bdr: Basis = Basis.looking_at(fwddr, Vector3.UP)
				dr_xfs.append(Transform3D(bdr, sdr.position + rightdr * (side_dr * (half_w + 0.95)) + Vector3(0.0, 0.10, 0.0)))
				d_dr += 42.0
				dri += 1
			if not dr_xfs.is_empty():
				_add_multimesh(parent, "DesertSandDriftsMMI", dr_mesh, dr_mat, dr_xfs, 0.0, false)

			var rd_mesh: ArrayMesh = _build_desert_oasis_reeds_mesh()
			var rd_xfs: Array[Transform3D] = []
			var d_rd: float = 30.0
			var rdi: int = 0
			while d_rd < max_d:
				var srd: SplineSample = spline.sample_at_distance(fposmod(d_rd, max_d))
				var fwdrd: Vector3 = Vector3(srd.forward.x, 0.0, srd.forward.z).normalized()
				var rightrd: Vector3 = fwdrd.cross(Vector3.UP).normalized()
				var side_rd: float = -1.0 if (rdi % 2 == 0) else 1.0
				var brd: Basis = Basis.looking_at(fwdrd, Vector3.UP)
				rd_xfs.append(Transform3D(brd, srd.position + rightrd * (side_rd * (half_w + 4.45)) + Vector3(0.0, 0.18, 0.0)))
				d_rd += 34.0
				rdi += 1
			if not rd_xfs.is_empty():
				_add_multimesh(parent, "DesertOasisReedsMMI", rd_mesh, vcol_mat, rd_xfs, 0.0, false)

	# 3. Ploughed winter snowbanks (Russian City & Nordic Snow, albedo clamped <= 0.78 linear)
	if biome == RallyEnums.BiomeType.RUSSIAN_CITY or biome == RallyEnums.BiomeType.NORDIC_SNOW:
		var sb_mesh: BoxMesh = BoxMesh.new()
		sb_mesh.size = Vector3(1.4, 0.65, 6.2)
		var sb_mat: StandardMaterial3D = StandardMaterial3D.new()
		sb_mat.albedo_color = PbrMaterialFactory.clamp_snow_albedo(Color(0.75, 0.80, 0.86))
		sb_mat.roughness = 0.88
		var sb_xfs: Array[Transform3D] = []
		var d_sb: float = 20.0
		var sb_i: int = 0
		while d_sb < max_d:
			var ss: SplineSample = spline.sample_at_distance(fposmod(d_sb, max_d))
			var fwds: Vector3 = Vector3(ss.forward.x, 0.0, ss.forward.z).normalized()
			var rights: Vector3 = fwds.cross(Vector3.UP).normalized()
			var side_s: float = -1.0 if (sb_i % 2 == 0) else 1.0
			var bs: Basis = Basis.looking_at(fwds, Vector3.UP)
			sb_xfs.append(Transform3D(bs, ss.position + rights * (side_s * (half_w + 5.25)) + Vector3(0.0, 0.25, 0.0)))
			d_sb += 44.0
			sb_i += 1
		_add_multimesh(parent, "RussianSnowbanksMMI", sb_mesh, sb_mat, sb_xfs, 0.0, false)

	# 4. Marshal & spectator safety zones (tape fence + marshal flag posts every 180m across 0%-100%)
	var mz_mesh: ArrayMesh = _build_marshal_spectator_zone_mesh()
	var mz_xfs: Array[Transform3D] = []
	var spec_xfs: Array[Transform3D] = []
	var spec_cols: Array[Color] = []
	var spec_palette: Array[Color] = _get_crowd_outfit_palette(biome)
	var d_mz: float = 95.0
	var mz_i: int = 0
	while d_mz < max_d:
		var sm: SplineSample = spline.sample_at_distance(fposmod(d_mz, max_d))
		var fwdm: Vector3 = Vector3(sm.forward.x, 0.0, sm.forward.z).normalized()
		var rightm: Vector3 = fwdm.cross(Vector3.UP).normalized()
		var side_m: float = 1.0 if (mz_i % 2 == 0) else -1.0
		var bm: Basis = Basis.looking_at(fwdm, Vector3.UP)
		var lat_m: float = side_m * (half_w + (4.2 if is_city else 5.4))
		mz_xfs.append(Transform3D(bm, sm.position + rightm * lat_m + Vector3(0.0, 0.14 if is_city else -0.05, 0.0)))
		# S4.4.2: Cluster cheering rally spectators safely behind safety tape on rural stages
		if not is_city:
			var b_face: Basis = Basis.looking_at(-rightm * side_m, Vector3.UP)
			for si: int in range(4):
				var off_d: float = -3.0 + float(si) * 2.0
				var lat_s: float = side_m * (half_w + 6.15 + float(si % 2) * 0.55)
				spec_xfs.append(Transform3D(b_face, sm.position + fwdm * off_d + rightm * lat_s + Vector3(0.0, -0.06, 0.0)))
				spec_cols.append(spec_palette[(mz_i * 4 + si) % spec_palette.size()])
		d_mz += 180.0
		mz_i += 1
	_add_multimesh(parent, "MarshalSpectatorZonesMMI", mz_mesh, vcol_mat, mz_xfs, 0.0, false)
	if not is_city and not spec_xfs.is_empty():
		var spec_mesh: ArrayMesh = _build_stylized_person_mesh()
		var spec_mat: ShaderMaterial = PbrMaterialFactory.create_crowd_material(1.15)
		_add_multimesh(parent, "RallySpectatorsMMI", spec_mesh, spec_mat, spec_xfs, 0.0, false, spec_cols)

	# 5. Sagging overhead utility cables spanning pole-to-pole along 0%-100% (1 merged draw call)
	_build_sagging_utility_cables(parent, spline, max_d, half_w + (4.0 if is_city else 6.8))


static func _append_vcol_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var c000: Vector3 = center + Vector3(-hx, -hy, -hz)
	var c100: Vector3 = center + Vector3(hx, -hy, -hz)
	var c110: Vector3 = center + Vector3(hx, hy, -hz)
	var c010: Vector3 = center + Vector3(-hx, hy, -hz)
	var c001: Vector3 = center + Vector3(-hx, -hy, hz)
	var c101: Vector3 = center + Vector3(hx, -hy, hz)
	var c111: Vector3 = center + Vector3(hx, hy, hz)
	var c011: Vector3 = center + Vector3(-hx, hy, hz)
	var quads: Array[Array] = [
		[c001, c101, c111, c011, Vector3.BACK],
		[c100, c000, c010, c110, Vector3.FORWARD],
		[c000, c001, c011, c010, Vector3.LEFT],
		[c101, c100, c110, c111, Vector3.RIGHT],
		[c011, c111, c110, c010, Vector3.UP],
		[c000, c100, c101, c001, Vector3.DOWN],
	]
	for q: Array in quads:
		var n: Vector3 = q[4] as Vector3
		st.set_normal(n); st.set_color(col); st.add_vertex(q[0] as Vector3)
		st.set_normal(n); st.set_color(col); st.add_vertex(q[2] as Vector3)
		st.set_normal(n); st.set_color(col); st.add_vertex(q[1] as Vector3)
		st.set_normal(n); st.set_color(col); st.add_vertex(q[0] as Vector3)
		st.set_normal(n); st.set_color(col); st.add_vertex(q[3] as Vector3)
		st.set_normal(n); st.set_color(col); st.add_vertex(q[2] as Vector3)


static func _append_uv_box(st: SurfaceTool, center: Vector3, size: Vector3, uv_val: Vector2) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var c000: Vector3 = center + Vector3(-hx, -hy, -hz)
	var c100: Vector3 = center + Vector3(hx, -hy, -hz)
	var c110: Vector3 = center + Vector3(hx, hy, -hz)
	var c010: Vector3 = center + Vector3(-hx, hy, -hz)
	var c001: Vector3 = center + Vector3(-hx, -hy, hz)
	var c101: Vector3 = center + Vector3(hx, -hy, hz)
	var c111: Vector3 = center + Vector3(hx, hy, hz)
	var c011: Vector3 = center + Vector3(-hx, hy, hz)
	var quads: Array[Array] = [
		[c001, c101, c111, c011], [c100, c000, c010, c110],
		[c000, c001, c011, c010], [c101, c100, c110, c111],
		[c011, c111, c110, c010], [c000, c100, c101, c001],
	]
	for q: Array in quads:
		st.set_uv(uv_val); st.add_vertex(q[0] as Vector3)
		st.set_uv(uv_val); st.add_vertex(q[1] as Vector3)
		st.set_uv(uv_val); st.add_vertex(q[2] as Vector3)
		st.set_uv(uv_val); st.add_vertex(q[0] as Vector3)
		st.set_uv(uv_val); st.add_vertex(q[2] as Vector3)
		st.set_uv(uv_val); st.add_vertex(q[3] as Vector3)


## Articulated humanoid mesh rooted at y=0.0 for vertex-animated crowds & pedestrians (S4.4.2).
## UV.x=1 marks seasonal outfit jacket/sleeves (tinted via MultiMesh instance color);
## UV.y=1 marks cheering forearms driven by crowd_pedestrian_anim.gdshader.
static func _build_stylized_person_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Planted legs/trousers (y = 0.0 -> 0.78, static base)
	_append_uv_box(st, Vector3(-0.11, 0.39, 0.0), Vector3(0.14, 0.78, 0.16), Vector2(0.0, 0.0))
	_append_uv_box(st, Vector3( 0.11, 0.39, 0.0), Vector3(0.14, 0.78, 0.16), Vector2(0.0, 0.0))
	# Seasonal jacket torso (y = 0.78 -> 1.38)
	_append_uv_box(st, Vector3(0.0, 1.08, 0.0), Vector3(0.42, 0.60, 0.24), Vector2(1.0, 0.0))
	# Cheering/waving left & right arms (shoulder + forearm animated via UV.y)
	_append_uv_box(st, Vector3(-0.29, 1.16, 0.0), Vector3(0.13, 0.36, 0.13), Vector2(1.0, 0.45))
	_append_uv_box(st, Vector3( 0.29, 1.16, 0.0), Vector3(0.13, 0.36, 0.13), Vector2(1.0, 0.45))
	_append_uv_box(st, Vector3(-0.31, 1.44, 0.0), Vector3(0.11, 0.28, 0.11), Vector2(1.0, 1.0))
	_append_uv_box(st, Vector3( 0.31, 1.44, 0.0), Vector3(0.11, 0.28, 0.11), Vector2(1.0, 1.0))
	# Head + subtle cap/beanie
	_append_uv_box(st, Vector3(0.0, 1.54, 0.0), Vector3(0.24, 0.26, 0.24), Vector2(0.0, 0.0))
	_append_uv_box(st, Vector3(0.0, 1.69, 0.0), Vector3(0.26, 0.09, 0.26), Vector2(1.0, 0.0))
	st.generate_normals()
	return st.commit()


static func _get_crowd_outfit_palette(biome: RallyEnums.BiomeType) -> Array[Color]:
	match biome:
		RallyEnums.BiomeType.NEW_YORK_CITY:
			return [
				Color(0.18, 0.24, 0.36), # Navy commuter coat
				Color(0.68, 0.16, 0.16), # Crimson jacket
				Color(0.84, 0.62, 0.14), # Mustard windbreaker
				Color(0.16, 0.44, 0.40), # Teal hoodie
				Color(0.28, 0.30, 0.34), # Charcoal trench
			]
		RallyEnums.BiomeType.DESERT_CITY, RallyEnums.BiomeType.DESERT_CANYON:
			return [
				Color(0.84, 0.80, 0.72), # Linen cream
				Color(0.76, 0.64, 0.48), # Warm sand
				Color(0.68, 0.32, 0.20), # Terracotta
				Color(0.18, 0.46, 0.48), # Oasis teal
				Color(0.22, 0.28, 0.46), # Desert indigo
			]
		RallyEnums.BiomeType.RUSSIAN_CITY, RallyEnums.BiomeType.NORDIC_SNOW:
			return [
				Color(0.58, 0.16, 0.18), # Burgundy parka
				Color(0.16, 0.34, 0.26), # Winter pine coat
				Color(0.24, 0.34, 0.48), # Slate puffer
				Color(0.78, 0.56, 0.18), # Ochre winter jacket
				Color(0.70, 0.74, 0.78), # Frost gray anorak
			]
		_:
			return [
				Color(0.92, 0.42, 0.08), # High-vis marshal orange
				Color(0.90, 0.76, 0.10), # Rally caution yellow
				Color(0.14, 0.42, 0.76), # Motorsport blue
				Color(0.76, 0.16, 0.16), # Team red
				Color(0.18, 0.52, 0.28), # Racing green
			]


static func _build_desert_market_canopy_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Pitched fabric souk awning roof + 4 slender corner poles (inherits vibrant instance color!)
	_append_uv_box(st, Vector3(0.0, 3.05, 0.0), Vector3(3.6, 0.16, 4.8), Vector2(0.5, 0.5))
	_append_uv_box(st, Vector3(0.0, 2.86, -2.35), Vector3(3.6, 0.36, 0.08), Vector2(0.5, 0.5))
	_append_uv_box(st, Vector3(0.0, 2.86,  2.35), Vector3(3.6, 0.36, 0.08), Vector2(0.5, 0.5))
	for px: float in [-1.62, 1.62]:
		for pz: float in [-2.22, 2.22]:
			_append_uv_box(st, Vector3(px, 1.50, pz), Vector3(0.11, 3.00, 0.11), Vector2(0.5, 0.5))
	st.generate_normals()
	return st.commit()


static func _build_desert_ornate_lamp_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bronze: Color = Color(0.26, 0.22, 0.16)
	var gold: Color = Color(0.72, 0.58, 0.26)
	var globe: Color = Color(0.95, 0.88, 0.68)
	_append_vcol_box(st, Vector3(0.0, 0.45, 0.0), Vector3(0.32, 0.90, 0.32), bronze)
	_append_vcol_box(st, Vector3(0.0, 3.10, 0.0), Vector3(0.14, 4.60, 0.14), bronze)
	_append_vcol_box(st, Vector3(0.0, 5.25, 0.0), Vector3(1.15, 0.10, 0.12), gold)
	_append_vcol_box(st, Vector3(-0.52, 5.48, 0.0), Vector3(0.28, 0.36, 0.28), globe)
	_append_vcol_box(st, Vector3( 0.52, 5.48, 0.0), Vector3(0.28, 0.36, 0.28), globe)
	_append_vcol_box(st, Vector3(0.0, 5.72, 0.0), Vector3(0.22, 0.34, 0.22), gold)
	st.generate_normals()
	return st.commit()


static func _build_desert_oasis_reeds_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var planter: Color = Color(0.68, 0.56, 0.40)
	var reed_a: Color = Color(0.26, 0.48, 0.24)
	var reed_b: Color = Color(0.38, 0.58, 0.26)
	_append_vcol_box(st, Vector3(0.0, 0.22, 0.0), Vector3(1.25, 0.44, 1.85), planter)
	for i: int in range(6):
		var z: float = -0.65 + float(i) * 0.26
		var h: float = 0.78 + float(i % 3) * 0.24
		_append_vcol_box(st, Vector3(-0.22 + float(i % 2) * 0.44, 0.44 + h * 0.5, z), Vector3(0.11, h, 0.11), reed_a if (i % 2 == 0) else reed_b)
	st.generate_normals()
	return st.commit()


static func _build_russian_pedestrian_railing_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Twin steel fence posts + top & mid horizontal bars + diagonal lattice cross-bar (2.4 m modular span)
	for pz: float in [-1.15, 0.0, 1.15]:
		_append_uv_box(st, Vector3(0.0, 0.48, pz), Vector3(0.06, 0.96, 0.06), Vector2(0.5, 0.5))
	_append_uv_box(st, Vector3(0.0, 0.92, 0.0), Vector3(0.055, 0.06, 2.40), Vector2(0.5, 0.5))
	_append_uv_box(st, Vector3(0.0, 0.24, 0.0), Vector3(0.05, 0.05, 2.40), Vector2(0.5, 0.5))
	_append_uv_box(st, Vector3(0.0, 0.58, 0.0), Vector3(0.04, 0.04, 2.38), Vector2(0.5, 0.5))
	st.generate_normals()
	return st.commit()


static func _build_russian_trolley_catenary_mesh(span_w: float) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pole_c: Color = Color(0.28, 0.31, 0.35)
	var wire_c: Color = Color(0.10, 0.11, 0.13)
	var hx: float = span_w * 0.5
	# Twin steel catenary masts flanking avenue (clearance >= 6.9 m)
	_append_vcol_box(st, Vector3(-hx, 3.85, 0.0), Vector3(0.28, 7.70, 0.28), pole_c)
	_append_vcol_box(st, Vector3( hx, 3.85, 0.0), Vector3(0.28, 7.70, 0.28), pole_c)
	_append_vcol_box(st, Vector3(0.0, 7.20, 0.0), Vector3(span_w, 0.08, 0.08), wire_c)
	_append_vcol_box(st, Vector3(0.0, 6.85, 0.0), Vector3(span_w, 0.06, 0.06), wire_c)
	# Twin longitudinal contact wire hangers over both lanes
	for wx: float in [-3.4, -2.5, 2.5, 3.4]:
		_append_vcol_box(st, Vector3(wx, 7.02, 0.0), Vector3(0.12, 0.42, 0.12), pole_c)
		_append_vcol_box(st, Vector3(wx, 6.82, 0.0), Vector3(0.05, 0.05, 96.5), wire_c)
	st.generate_normals()
	return st.commit()


static func _build_russian_girder_overpass_mesh(span_w: float) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var conc_c: Color = Color(0.46, 0.48, 0.52)
	var steel_c: Color = Color(0.26, 0.29, 0.33)
	var snow_c: Color = PbrMaterialFactory.clamp_snow_albedo(Color(0.75, 0.80, 0.86))
	var hx: float = span_w * 0.5
	# Chamfered concrete piers & footing plinths sitting safely outside avenue sidewalks
	for sx: float in [-1.0, 1.0]:
		_append_vcol_box(st, Vector3(sx * hx, 0.55, 0.0), Vector3(3.4, 1.1, 7.8), conc_c)
		_append_vcol_box(st, Vector3(sx * hx, 4.10, 0.0), Vector3(2.4, 6.4, 6.4), conc_c)
		_append_vcol_box(st, Vector3(sx * hx, 7.45, 0.0), Vector3(3.0, 0.7, 7.4), conc_c)
	# Deep riveted steel I-beam girder web, vertical stiffener ribs, deck & snow-dusted parapet
	_append_vcol_box(st, Vector3(0.0, 8.75, 0.0), Vector3(span_w + 6.0, 1.95, 7.0), steel_c)
	_append_vcol_box(st, Vector3(0.0, 9.85, 0.0), Vector3(span_w + 6.4, 0.45, 7.6), conc_c)
	_append_vcol_box(st, Vector3(0.0, 10.65, -3.55), Vector3(span_w + 6.4, 1.15, 0.34), steel_c)
	_append_vcol_box(st, Vector3(0.0, 10.65,  3.55), Vector3(span_w + 6.4, 1.15, 0.34), steel_c)
	_append_vcol_box(st, Vector3(0.0, 10.15, 0.0), Vector3(span_w + 6.0, 0.16, 6.6), snow_c)
	var rib_n: int = 10
	for ri: int in range(rib_n):
		var rx: float = lerpf(-hx + 1.2, hx - 1.2, float(ri) / float(rib_n - 1))
		_append_vcol_box(st, Vector3(rx, 8.75, -3.58), Vector3(0.24, 1.95, 0.22), Color(0.18, 0.20, 0.24))
		_append_vcol_box(st, Vector3(rx, 8.75,  3.58), Vector3(0.24, 1.95, 0.22), Color(0.18, 0.20, 0.24))
	# Expansion joint strips across underside
	for jx: float in [-hx * 0.55, hx * 0.55]:
		_append_vcol_box(st, Vector3(jx, 7.72, 0.0), Vector3(0.32, 0.18, 7.2), Color(0.14, 0.15, 0.17))
	st.generate_normals()
	return st.commit()


static var _russian_sign_tex: ImageTexture = null


static func _get_russian_cyrillic_sign_texture() -> ImageTexture:
	if _russian_sign_tex != null:
		return _russian_sign_tex
	var w: int = 256
	var h: int = 64
	var img: Image = Image.create(w, h, true, Image.FORMAT_RGB8)
	# Deep crimson Soviet/modern Russian grocery fascia with crisp gold frame & bold block Cyrillic glyphs ("КАФЕ / ПРОД")
	img.fill(Color(0.56, 0.12, 0.10))
	var gold: Color = Color(0.92, 0.78, 0.28)
	var white: Color = Color(0.94, 0.93, 0.90)
	for x: int in range(w):
		for t: int in range(4):
			img.set_pixel(x, t, gold)
			img.set_pixel(x, h - 1 - t, gold)
	for y: int in range(h):
		for t: int in range(4):
			img.set_pixel(t, y, gold)
			img.set_pixel(w - 1 - t, y, gold)
	# Bold bitmap glyphs spelling "ПРОДУКТЫ" (simplified high-legibility 5x7 blocks)
	var glyphs: Array[Array] = [
		["11111","10001","10001","10001","10001","10001","10001"], # П
		["11110","10001","10001","11110","10000","10000","10000"], # Р
		["01110","10001","10001","10001","10001","10001","01110"], # О
		["01110","01010","01010","01010","01010","11111","10001"], # Д
		["10001","10001","01010","00100","00100","01000","10000"], # У
		["10001","10010","10100","11000","10100","10010","10001"], # К
		["11111","00100","00100","00100","00100","00100","00100"], # Т
		["10001","10001","11101","10011","10011","10011","11101"], # Ы
	]
	var ox: int = 16
	var oy: int = 14
	for gi: int in range(glyphs.size()):
		var g: Array = glyphs[gi]
		for row: int in range(g.size()):
			var line: String = str(g[row])
			for col_i: int in range(line.length()):
				if line[col_i] == "1":
					for sy: int in range(5):
						for sx: int in range(4):
							img.set_pixel(ox + gi * 28 + col_i * 4 + sx, oy + row * 5 + sy, white)
	img.generate_mipmaps()
	_russian_sign_tex = ImageTexture.create_from_image(img)
	return _russian_sign_tex


static func _build_nyc_rally_barrier_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Molded water-filled plastic jersey barrier (wide base tapering to narrow top rail)
	_append_uv_box(st, Vector3(0.0, 0.18, 0.0), Vector3(0.56, 0.36, 2.25), Vector2(0.5, 0.5))
	_append_uv_box(st, Vector3(0.0, 0.56, 0.0), Vector3(0.32, 0.48, 2.20), Vector2(0.5, 0.5))
	_append_uv_box(st, Vector3(0.0, 0.85, 0.0), Vector3(0.24, 0.12, 2.18), Vector2(0.5, 0.5))
	st.generate_normals()
	return st.commit()


static func _build_hydrant_and_sign_mesh(biome: RallyEnums.BiomeType) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hyd_col: Color = Color(0.76, 0.14, 0.12) if biome == RallyEnums.BiomeType.NEW_YORK_CITY else (Color(0.78, 0.62, 0.24) if biome == RallyEnums.BiomeType.DESERT_CITY else Color(0.74, 0.24, 0.16))
	var sign_col: Color = Color(0.10, 0.44, 0.22) if biome == RallyEnums.BiomeType.NEW_YORK_CITY else (Color(0.14, 0.34, 0.56) if biome == RallyEnums.BiomeType.RUSSIAN_CITY else Color(0.16, 0.38, 0.34))
	# Hydrant body + bonnet + side nozzles
	_append_vcol_box(st, Vector3(0.0, 0.42, 0.0), Vector3(0.32, 0.84, 0.32), hyd_col)
	_append_vcol_box(st, Vector3(0.0, 0.88, 0.0), Vector3(0.38, 0.14, 0.38), Color(0.22, 0.24, 0.26))
	_append_vcol_box(st, Vector3(0.0, 0.62, 0.0), Vector3(0.48, 0.14, 0.16), Color(0.68, 0.70, 0.72))
	# S3.1.2: Iconic blue curved-top USPS mailbox paired beside NYC hydrants (0 extra draw calls!)
	if biome == RallyEnums.BiomeType.NEW_YORK_CITY:
		var mb_blue: Color = Color(0.10, 0.26, 0.62)
		_append_vcol_box(st, Vector3(0.95, 0.52, -0.45), Vector3(0.54, 1.04, 0.54), mb_blue)
		_append_vcol_box(st, Vector3(0.95, 1.12, -0.45), Vector3(0.54, 0.22, 0.50), Color(0.12, 0.30, 0.68))
		_append_vcol_box(st, Vector3(0.95, 0.88, -0.17), Vector3(0.38, 0.08, 0.05), Color(0.06, 0.08, 0.12))
	# Adjacent street-sign pole + twin crossed street-name blades
	_append_vcol_box(st, Vector3(0.0, 1.65, 1.4), Vector3(0.09, 3.30, 0.09), Color(0.30, 0.32, 0.36))
	_append_vcol_box(st, Vector3(0.0, 3.15, 1.4), Vector3(0.95, 0.24, 0.05), sign_col)
	_append_vcol_box(st, Vector3(0.0, 2.86, 1.4), Vector3(0.05, 0.24, 0.95), sign_col)
	st.generate_normals()
	return st.commit()


static func _build_bus_shelter_kiosk_mesh(biome: RallyEnums.BiomeType) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frame_col: Color = Color(0.16, 0.18, 0.22) if biome == RallyEnums.BiomeType.NEW_YORK_CITY else (Color(0.64, 0.54, 0.40) if biome == RallyEnums.BiomeType.DESERT_CITY else Color(0.22, 0.30, 0.38))
	var roof_col: Color = PbrMaterialFactory.clamp_snow_albedo(Color(0.76, 0.80, 0.86)) if biome == RallyEnums.BiomeType.RUSSIAN_CITY else frame_col
	# Roof canopy + 3 vertical stanchions + glass back screen + illuminated ad-panel + bench
	_append_vcol_box(st, Vector3(0.0, 2.65, 0.0), Vector3(4.2, 0.18, 1.65), roof_col)
	for sx: float in [-1.95, 0.0, 1.95]:
		_append_vcol_box(st, Vector3(sx, 1.32, -0.68), Vector3(0.14, 2.64, 0.14), frame_col)
	_append_vcol_box(st, Vector3(0.0, 1.45, -0.72), Vector3(3.85, 2.15, 0.06), Color(0.32, 0.44, 0.56))
	_append_vcol_box(st, Vector3(1.98, 1.35, 0.0), Vector3(0.18, 2.10, 1.35), Color(0.78, 0.66, 0.24))
	_append_vcol_box(st, Vector3(-0.35, 0.48, -0.25), Vector3(2.4, 0.12, 0.52), Color(0.42, 0.32, 0.22))
	st.generate_normals()
	return st.commit()


static func _build_marshal_spectator_zone_mesh() -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Safety tape fence posts + high-vis orange/white rally tape + marshal flag pole
	for sz: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		_append_vcol_box(st, Vector3(0.0, 0.58, sz), Vector3(0.09, 1.16, 0.09), Color(0.24, 0.26, 0.28))
	_append_vcol_box(st, Vector3(0.0, 0.96, 0.0), Vector3(0.04, 0.14, 8.1), Color(0.92, 0.36, 0.08))
	_append_vcol_box(st, Vector3(0.0, 0.62, 0.0), Vector3(0.04, 0.12, 8.1), Color(0.84, 0.84, 0.82))
	# Marshal flag post + yellow caution pennant
	_append_vcol_box(st, Vector3(0.35, 1.35, -3.6), Vector3(0.07, 2.70, 0.07), Color(0.82, 0.82, 0.80))
	_append_vcol_box(st, Vector3(0.35, 2.42, -3.15), Vector3(0.04, 0.46, 0.82), Color(0.94, 0.78, 0.10))
	st.generate_normals()
	return st.commit()


static func _build_sagging_utility_cables(
	parent: Node3D,
	spline: RoadSplineGenerator,
	max_d: float,
	lat_offset: float
) -> void:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span_m: float = 48.0
	var segs: int = 4
	var cable_r: float = 0.032
	var d_start: float = 10.0
	while d_start + span_m < max_d:
		var s0: SplineSample = spline.sample_at_distance(fposmod(d_start, max_d))
		var s1: SplineSample = spline.sample_at_distance(fposmod(d_start + span_m, max_d))
		var r0: Vector3 = Vector3(s0.forward.x, 0.0, s0.forward.z).normalized().cross(Vector3.UP).normalized()
		var r1: Vector3 = Vector3(s1.forward.x, 0.0, s1.forward.z).normalized().cross(Vector3.UP).normalized()
		var p_a: Vector3 = s0.position + r0 * lat_offset + Vector3(0.0, 6.2, 0.0)
		var p_b: Vector3 = s1.position + r1 * lat_offset + Vector3(0.0, 6.2, 0.0)
		if p_a.distance_to(p_b) < 75.0:
			var prev: Vector3 = p_a
			for k: int in range(1, segs + 1):
				var t: float = float(k) / float(segs)
				var sag: float = 0.68 * 4.0 * t * (1.0 - t)
				var cur: Vector3 = p_a.lerp(p_b, t) - Vector3(0.0, sag, 0.0)
				var perp: Vector3 = Vector3(0.0, cable_r, 0.0)
				st.add_vertex(prev - perp); st.add_vertex(cur - perp); st.add_vertex(cur + perp)
				st.add_vertex(prev - perp); st.add_vertex(cur + perp); st.add_vertex(prev + perp)
				prev = cur
		d_start += span_m
	st.generate_normals()
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "SaggingUtilityCables"
	mi.mesh = st.commit()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.13, 0.15)
	mat.roughness = 0.75
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta(&"full_loop_mesh", true)
	parent.add_child(mi)


## Builds a continuous spline-extruded road edge cross-section (gutter -> bevelled curb with
## crosswalk curb cuts -> 4.2m paved concrete/stone sidewalk -> buried skirt) in 1 draw call (S2.1.1).
static func _build_continuous_curb_and_sidewalk_ribbon(
	parent: Node3D,
	spline: RoadSplineGenerator,
	biome: RallyEnums.BiomeType,
	max_d: float,
	half_w: float
) -> void:
	var step_m: float = 6.0
	var num_steps: int = maxi(int(round(max_d / step_m)), 16)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# S3.1.2: Extend NYC paved concrete plaza apron flush to building podiums (zero bare dirt horizon gap!)
	var prof_lat: Array[float] = [0.02, 0.28, 0.42, 4.62, 4.86]
	var prof_y_full: Array[float] = [-0.02, 0.00, 0.18, 0.21, -0.22]
	var prof_y_cut: Array[float] = [-0.02, 0.00, 0.03, 0.16, -0.22]
	var prof_ao: Array[float] = [0.62, 0.68, 0.94, 0.96, 0.65]
	var prof_u: Array[float] = [0.0, 0.06, 0.10, 0.95, 1.0]
	if biome == RallyEnums.BiomeType.NEW_YORK_CITY or biome == RallyEnums.BiomeType.RUSSIAN_CITY or biome == RallyEnums.BiomeType.DESERT_CITY:
		prof_lat = [0.02, 0.28, 0.42, 4.62, 16.50, 17.10]
		prof_y_full = [-0.02, 0.00, 0.18, 0.20, 0.19, -0.24]
		prof_y_cut = [-0.02, 0.00, 0.03, 0.16, 0.18, -0.24]
		prof_ao = [0.62, 0.68, 0.94, 0.94, 0.82, 0.60]
		prof_u = [0.0, 0.05, 0.08, 0.44, 0.94, 1.0]
	var p_cnt: int = prof_lat.size()

	for side: float in [-1.0, 1.0]:
		var rings: Array[Array] = []
		var ring_v: Array[float] = []
		for i: int in range(num_steps + 1):
			var d: float = (float(i) / float(num_steps)) * max_d
			var sample_d: float = fposmod(d, max_d) if spline.closed_loop else minf(d, max_d)
			var s: SplineSample = spline.sample_at_distance(sample_d)
			var fwd: Vector3 = Vector3(s.forward.x, 0.0, s.forward.z)
			fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
			var right: Vector3 = fwd.cross(Vector3.UP).normalized()
			# Smooth curb cut within +-5.0m of every 140m crosswalk intersection (d = 34 + 140*k)
			var xw_phase: float = absf(fposmod(d - 34.0 + 70.0, 140.0) - 70.0)
			var cut_t: float = 1.0 - smoothstep(2.2, 5.2, xw_phase)
			var ring: Array[Vector3] = []
			for p: int in range(p_cnt):
				var y_h: float = lerpf(prof_y_full[p], prof_y_cut[p], cut_t)
				var pt: Vector3 = s.position + right * (side * (half_w + prof_lat[p])) + Vector3(0.0, y_h, 0.0)
				ring.append(pt)
			rings.append(ring)
			ring_v.append(d * 0.22)

		for i: int in range(num_steps):
			var r0: Array = rings[i]
			var r1: Array = rings[i + 1]
			var v0: float = ring_v[i]
			var v1: float = ring_v[i + 1]
			for p: int in range(p_cnt - 1):
				var p00: Vector3 = r0[p] as Vector3
				var p01: Vector3 = r0[p + 1] as Vector3
				var p10: Vector3 = r1[p] as Vector3
				var p11: Vector3 = r1[p + 1] as Vector3
				var c0: Color = Color(prof_ao[p], prof_ao[p], prof_ao[p], 1.0)
				var c1: Color = Color(prof_ao[p + 1], prof_ao[p + 1], prof_ao[p + 1], 1.0)
				var uv00: Vector2 = Vector2(prof_u[p], v0)
				var uv01: Vector2 = Vector2(prof_u[p + 1], v0)
				var uv10: Vector2 = Vector2(prof_u[p], v1)
				var uv11: Vector2 = Vector2(prof_u[p + 1], v1)
				if side > 0.0:
					st.set_color(c0); st.set_uv(uv00); st.add_vertex(p00)
					st.set_color(c0); st.set_uv(uv10); st.add_vertex(p10)
					st.set_color(c1); st.set_uv(uv11); st.add_vertex(p11)
					st.set_color(c0); st.set_uv(uv00); st.add_vertex(p00)
					st.set_color(c1); st.set_uv(uv11); st.add_vertex(p11)
					st.set_color(c1); st.set_uv(uv01); st.add_vertex(p01)
				else:
					st.set_color(c0); st.set_uv(uv00); st.add_vertex(p00)
					st.set_color(c1); st.set_uv(uv11); st.add_vertex(p11)
					st.set_color(c0); st.set_uv(uv10); st.add_vertex(p10)
					st.set_color(c0); st.set_uv(uv00); st.add_vertex(p00)
					st.set_color(c1); st.set_uv(uv01); st.add_vertex(p01)
					st.set_color(c1); st.set_uv(uv11); st.add_vertex(p11)

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = (
		Color(0.56, 0.57, 0.58) if biome == RallyEnums.BiomeType.NEW_YORK_CITY
		else (Color(0.72, 0.65, 0.54) if biome == RallyEnums.BiomeType.DESERT_CITY else Color(0.62, 0.65, 0.70))
	)
	if biome == RallyEnums.BiomeType.RUSSIAN_CITY:
		mat.albedo_texture = PbrMaterialFactory.get_urban_surface_detail_texture(&"salt_curb_slush")
		mat.uv1_scale = Vector3(0.32, 0.32, 1.0)
		mat.uv1_offset = Vector3.ZERO
	elif biome == RallyEnums.BiomeType.DESERT_CITY:
		mat.albedo_texture = PbrMaterialFactory.get_urban_surface_detail_texture(&"sandstone_block")
		mat.uv1_scale = Vector3(0.36, 0.36, 1.0)
		mat.uv1_offset = Vector3.ZERO
	else:
		mat.albedo_texture = PbrMaterialFactory.get_urban_surface_detail_texture(&"concrete_pavers")
		mat.uv1_scale = Vector3(0.55, 0.55, 1.0)
		mat.uv1_offset = Vector3.ZERO
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.86
	mat.metallic = 0.04
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "UrbanSidewalkRibbon"
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 0.0
	mi.set_meta("full_loop_mesh", true)
	parent.add_child(mi)


## Cycles urban traffic signal lens emissions smoothly (green -> amber -> red) for living city avenues.
static func update_urban_animations(landmark_root: Node3D, time_s: float) -> int:
	if landmark_root == null:
		return 0
	var phase: int = int(floor(fmod(time_s, 9.0) / 3.0)) # 0=Green, 1=Amber, 2=Red
	var updated: int = 0
	for ch: Node in landmark_root.get_children():
		if not ch.get_meta("is_traffic_signal", false):
			continue
		if ch is Node3D and not (ch as Node3D).visible:
			continue
		var r_mi: MeshInstance3D = ch.find_child("LensRed", true, false) as MeshInstance3D
		var a_mi: MeshInstance3D = ch.find_child("LensAmber", true, false) as MeshInstance3D
		var g_mi: MeshInstance3D = ch.find_child("LensGreen", true, false) as MeshInstance3D
		_set_lens_lit(g_mi, phase == 0, Color(0.10, 0.92, 0.28))
		_set_lens_lit(a_mi, phase == 1, Color(0.95, 0.65, 0.08))
		_set_lens_lit(r_mi, phase == 2, Color(0.95, 0.12, 0.08))
		updated += 1
	return updated


static func _set_lens_lit(mi: MeshInstance3D, lit: bool, col: Color) -> void:
	if mi == null or mi.mesh == null:
		return
	var mat: StandardMaterial3D = mi.get_active_material(0) as StandardMaterial3D
	if mat == null:
		return
	if not mi.has_meta("lens_mat_unique"):
		mat = mat.duplicate() as StandardMaterial3D
		mi.set_surface_override_material(0, mat)
		mi.set_meta("lens_mat_unique", true)
	mat.emission_enabled = lit
	mat.emission = col
	mat.emission_energy_multiplier = 2.2 if lit else 0.0


## Spatial streaming window: toggles visibility & collider processing on distant landmark nodes
## so large 5.4 km city districts stay lightweight on CPU/GPU while driving.
static func update_spatial_streaming(landmark_root: Node3D, focus_pos: Vector3, active_radius_m: float = 640.0) -> int:
	if landmark_root == null:
		return 0
	var r_sq: float = active_radius_m * active_radius_m
	var active_count: int = 0
	for ch: Node in landmark_root.get_children():
		if ch is MultiMeshInstance3D or ch.get_meta("full_loop_mesh", false):
			active_count += 1
			continue
		var n3: Node3D = ch as Node3D
		if n3 == null:
			continue
		var d_sq: float = Vector2(n3.position.x - focus_pos.x, n3.position.z - focus_pos.z).length_squared()
		var is_near: bool = (d_sq <= r_sq)
		if n3.visible != is_near:
			n3.visible = is_near
		if is_near:
			active_count += 1
	return active_count


static func _add_multimesh(
	parent: Node3D,
	mm_name: String,
	mesh: Mesh,
	mat: Material,
	xfs: Array[Transform3D],
	vis_end: float,
	cast_shadow: bool,
	colors: Array[Color] = []
) -> void:
	if xfs.is_empty():
		return
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var use_explicit_cols: bool = (colors.size() == xfs.size() and not colors.is_empty())
	var use_tint: bool = mm_name.begins_with("Batch_bldg_") or use_explicit_cols
	if use_tint:
		mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i: int in range(xfs.size()):
		mm.set_instance_transform(i, xfs[i])
		if use_explicit_cols:
			mm.set_instance_color(i, colors[i])
		elif use_tint:
			var h: int = (i * 2654435761) & 0xFFFF
			var dr: float = 0.90 + float(h % 15) * 0.01
			var dg: float = 0.90 + float((h >> 4) % 15) * 0.01
			var db: float = 0.90 + float((h >> 8) % 15) * 0.01
			mm.set_instance_color(i, Color(dr, dg, db, 1.0))
	var mmi: MultiMeshInstance3D = MultiMeshInstance3D.new()
	mmi.name = mm_name
	mmi.multimesh = mm
	mmi.material_override = mat
	# Do NOT distance-cull full-loop MultiMeshInstance3D by its loop center (center is 700+ m away!)
	mmi.visibility_range_end = 0.0
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)


static func _apply_visibility_range(node: Node, vis_end: float, cast_shadows: bool = true) -> void:
	var g: GeometryInstance3D = node as GeometryInstance3D
	if g != null:
		g.visibility_range_end = vis_end
		g.visibility_range_end_margin = 28.0
		if not cast_shadows:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child: Node in node.get_children():
		_apply_visibility_range(child, vis_end, cast_shadows)


## S7.1.1 — Overhead interior sodium/LED strips & shadow-free light pools inside rally tunnels.
static func _attach_tunnel_interior_lighting(tunnel_root: Node3D) -> void:
	if tunnel_root == null:
		return
	var strip_mat: StandardMaterial3D = StandardMaterial3D.new()
	strip_mat.albedo_color = Color(1.0, 0.86, 0.58)
	strip_mat.emission_enabled = true
	strip_mat.emission = Color(1.0, 0.80, 0.44)
	strip_mat.emission_energy_multiplier = 2.4
	strip_mat.roughness = 0.22

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tz: float in [-16.0, 0.0, 16.0]:
		var center: Vector3 = Vector3(0.0, 6.2, tz)
		var hs: Vector3 = Vector3(0.32, 0.14, 4.2) * 0.5
		_append_lit_box(st, center, hs)
	st.generate_normals()
	var strip_mi: MeshInstance3D = MeshInstance3D.new()
	strip_mi.name = "TunnelCeilingLightStrips"
	strip_mi.mesh = st.commit()
	strip_mi.material_override = strip_mat
	strip_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tunnel_root.add_child(strip_mi)

	for lz: float in [-10.0, 10.0]:
		var omni: OmniLight3D = OmniLight3D.new()
		omni.name = "TunnelInteriorLight_%.0f" % lz
		omni.position = Vector3(0.0, 5.4, lz)
		omni.light_color = Color(1.0, 0.82, 0.52)
		omni.light_energy = 2.6
		omni.omni_range = 24.0
		omni.omni_attenuation = 1.15
		omni.shadow_enabled = false
		tunnel_root.add_child(omni)


static func _append_lit_box(st: SurfaceTool, c: Vector3, hs: Vector3) -> void:
	var p: Array[Vector3] = [
		c + Vector3(-hs.x, -hs.y, -hs.z), c + Vector3(hs.x, -hs.y, -hs.z),
		c + Vector3(hs.x, -hs.y, hs.z), c + Vector3(-hs.x, -hs.y, hs.z),
		c + Vector3(-hs.x, hs.y, -hs.z), c + Vector3(hs.x, hs.y, -hs.z),
		c + Vector3(hs.x, hs.y, hs.z), c + Vector3(-hs.x, hs.y, hs.z),
	]
	var tris: Array[int] = [
		0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7,
		0, 1, 5, 0, 5, 4, 2, 3, 7, 2, 7, 6,
		1, 2, 6, 1, 6, 5, 3, 0, 4, 3, 4, 7,
	]
	for idx: int in tris:
		st.add_vertex(p[idx])


const FLYOVER_CLEARANCE_M: float = 7.4


## S7.1.1 — Multi-level concrete highway flyovers / overpasses (>= 6.5 m vertical clearance)
## merged into 1 MultiMeshInstance3D draw call across urban GP & Alpine pass stages.
static func _spawn_multi_level_flyovers(
	root: Node3D,
	spline: RoadSplineGenerator,
	biome: RallyEnums.BiomeType,
	stage_length_m: float
) -> void:
	var wants_flyover: bool = (
		biome == RallyEnums.BiomeType.NEW_YORK_CITY
		or biome == RallyEnums.BiomeType.DESERT_CITY
		or biome == RallyEnums.BiomeType.RUSSIAN_CITY
		or biome == RallyEnums.BiomeType.ALPINE_PASS
	)
	if not wants_flyover or stage_length_m < 1000.0:
		return
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span_hw: float = 12.6
	# Bridge deck & girder soffit at FLYOVER_CLEARANCE_M (7.4 m >= 6.5 m clearance requirement)
	_append_lit_box(st, Vector3(0.0, FLYOVER_CLEARANCE_M + 0.65, 0.0), Vector3(span_hw + 1.8, 0.65, 5.2))
	# Side parapet guardrails along upper roadway
	_append_lit_box(st, Vector3(0.0, FLYOVER_CLEARANCE_M + 1.65, -4.95), Vector3(span_hw + 1.8, 0.45, 0.25))
	_append_lit_box(st, Vector3(0.0, FLYOVER_CLEARANCE_M + 1.65, 4.95), Vector3(span_hw + 1.8, 0.45, 0.25))
	# Twin grounded support piers safely outside the shoulders (+-12.4 m)
	for sx: float in [-span_hw, span_hw]:
		_append_lit_box(st, Vector3(sx, (FLYOVER_CLEARANCE_M + 0.2) * 0.5 - 1.2, 0.0), Vector3(1.15, (FLYOVER_CLEARANCE_M + 0.2) * 0.5 + 1.2, 4.2))
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.54, 0.55, 0.56) if biome != RallyEnums.BiomeType.DESERT_CITY else Color(0.68, 0.60, 0.48)
	mat.roughness = 0.86

	var fracs: Array[float] = [0.50]
	if stage_length_m >= 2400.0:
		fracs = [0.34, 0.72]
	var xfs: Array[Transform3D] = []
	for fr: float in fracs:
		var d_m: float = stage_length_m * fr
		var sp: SplineSample = spline.sample_at_distance(d_m)
		var f_xz: Vector3 = Vector3(sp.forward.x, 0.0, sp.forward.z).normalized()
		if f_xz.length_squared() < 0.01:
			f_xz = Vector3(0.0, 0.0, -1.0)
		var r_xz: Vector3 = f_xz.cross(Vector3.UP).normalized()
		var b: Basis = Basis(r_xz, Vector3.UP, -f_xz)
		xfs.append(Transform3D(b, sp.position))
	_add_multimesh(root, "MultiLevelFlyoversMMI", mesh, mat, xfs, 0.0, false)


## S7.1.1 — Consolidated retroreflective FIA Drift-Zone Clip Markers on tight corners & chicanes.
static func _spawn_drift_zone_clip_markers(
	root: Node3D,
	spline: RoadSplineGenerator,
	stage_length_m: float
) -> void:
	if stage_length_m < 400.0:
		return
	var xfs: Array[Transform3D] = []
	var d_m: float = 80.0
	var last_clip_d: float = -200.0
	while d_m < stage_length_m - 60.0:
		var sp: SplineSample = spline.sample_at_distance(d_m)
		if absf(sp.curvature) >= 0.0055 and (d_m - last_clip_d) >= 180.0:
			var outside_sign: float = -1.0 if sp.curvature > 0.0 else 1.0
			var clip_pos: Vector3 = sp.position + sp.right * (outside_sign * (sp.road_half_width + 0.85))
			var f_xz: Vector3 = Vector3(sp.forward.x, 0.0, sp.forward.z).normalized()
			if f_xz.length_squared() < 0.01:
				f_xz = Vector3(0.0, 0.0, -1.0)
			var r_xz: Vector3 = f_xz.cross(Vector3.UP).normalized()
			xfs.append(Transform3D(Basis(r_xz, Vector3.UP, -f_xz), clip_pos))
			last_clip_d = d_m
		d_m += 20.0
	if xfs.is_empty():
		return
	var pylon: CylinderMesh = CylinderMesh.new()
	pylon.top_radius = 0.09
	pylon.bottom_radius = 0.22
	pylon.height = 1.45
	pylon.radial_segments = 10
	var clip_mat: Material = PbrMaterialFactory.create_retroreflector_material(Color(1.0, 0.34, 0.06), 1.65, 165.0)
	_add_multimesh(root, "DriftClipMarkersMMI", pylon, clip_mat, xfs, 0.0, false)


## S6.2.2 — Warm tungsten lit windows & apron floodlight on rural rally service garages.
static func _attach_service_garage_lighting(garage_root: Node3D) -> void:
	if garage_root == null:
		return
	var win_mat: StandardMaterial3D = StandardMaterial3D.new()
	win_mat.albedo_color = Color(1.0, 0.84, 0.56)
	win_mat.emission_enabled = true
	win_mat.emission = Color(1.0, 0.78, 0.42)
	win_mat.emission_energy_multiplier = 2.1
	win_mat.roughness = 0.25

	for side_x: float in [-3.4, 3.4]:
		var win_mi: MeshInstance3D = MeshInstance3D.new()
		win_mi.name = "GarageLitWindow_%s" % ("L" if side_x < 0.0 else "R")
		var wm: BoxMesh = BoxMesh.new()
		wm.size = Vector3(2.4, 1.35, 0.14)
		wm.material = win_mat
		win_mi.mesh = wm
		# Place flush outside road-facing garage facade (garage yaw = -PI/2 -> +Z local faces road)
		win_mi.position = Vector3(side_x, 2.05, 4.12)
		win_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		garage_root.add_child(win_mi)

	var fixture_mi: MeshInstance3D = MeshInstance3D.new()
	fixture_mi.name = "GarageFloodFixture"
	var fm: BoxMesh = BoxMesh.new()
	fm.size = Vector3(2.6, 0.18, 0.26)
	fm.material = win_mat
	fixture_mi.mesh = fm
	fixture_mi.position = Vector3(0.0, 3.95, 4.35)
	fixture_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	garage_root.add_child(fixture_mi)

	var flood: OmniLight3D = OmniLight3D.new()
	flood.name = "GarageApronFlood"
	flood.position = Vector3(0.0, 3.65, 5.4)
	flood.light_color = Color(1.0, 0.82, 0.56)
	flood.light_energy = 2.3
	flood.omni_range = 16.5
	flood.omni_attenuation = 1.15
	flood.shadow_enabled = false
	garage_root.add_child(flood)
	# S4.1.1: Weathered corrugated metal rust patina on rural service garages
	var rust_nrm: Texture2D = PbrMaterialFactory._load_pbr_tex("mud", "normal")
	var stack_g: Array[Node] = [garage_root]
	while not stack_g.is_empty():
		var cur_g: Node = stack_g.pop_back()
		var mi_g: MeshInstance3D = cur_g as MeshInstance3D
		if mi_g != null and mi_g.mesh != null and not mi_g.name.begins_with("Garage"):
			var src_m: StandardMaterial3D = mi_g.get_active_material(0) as StandardMaterial3D
			if src_m != null:
				var wm: StandardMaterial3D = src_m.duplicate() as StandardMaterial3D
				wm.albedo_color = src_m.albedo_color.lerp(Color(0.46, 0.34, 0.26), 0.22)
				wm.roughness = clampf(maxf(src_m.roughness, 0.72), 0.55, 0.94)
				if rust_nrm != null:
					wm.normal_enabled = true
					wm.normal_texture = rust_nrm
					wm.normal_scale = 0.38
				mi_g.set_surface_override_material(0, wm)
		for ch_g: Node in cur_g.get_children():
			stack_g.append(ch_g)


## S6.1.2 — Extract tunnel ranges and streetlamp spline distances for zone-aware exposure adaptation.
static func extract_exposure_zones(plan: Array[Dictionary]) -> Dictionary:
	var tunnel_ranges: Array[Vector2] = []
	var lamp_dists: PackedFloat32Array = PackedFloat32Array()
	for entry: Dictionary in plan:
		var aid: String = str(entry.get("id", ""))
		var d_m: float = float(entry.get("dist_m", 0.0))
		if aid.begins_with("tunnel_"):
			tunnel_ranges.append(Vector2(d_m - 28.0, d_m + 28.0))
		elif aid == "util_street_lamp_01":
			lamp_dists.append(d_m)
	return {
		"tunnel_ranges": tunnel_ranges,
		"streetlamp_dists": lamp_dists,
	}


## S6.1.2 — Wrap-safe query returning tunnel occupancy and smooth streetlamp proximity [0, 1].
static func evaluate_exposure_zone_at(
	dist_m: float,
	stage_length_m: float,
	is_closed_loop: bool,
	zones: Dictionary
) -> Dictionary:
	var q_d: float = fposmod(dist_m, stage_length_m) if (is_closed_loop and stage_length_m > 1.0) else dist_m
	var in_tunnel: bool = false
	var t_ranges: Array = zones.get("tunnel_ranges", []) as Array
	for r_var: Variant in t_ranges:
		var r: Vector2 = r_var as Vector2
		if q_d >= r.x and q_d <= r.y:
			in_tunnel = true
			break
		if is_closed_loop and stage_length_m > 1.0:
			var r_wrap_x: float = fposmod(r.x, stage_length_m)
			var r_wrap_y: float = fposmod(r.y, stage_length_m)
			if r_wrap_x > r_wrap_y and (q_d >= r_wrap_x or q_d <= r_wrap_y):
				in_tunnel = true
				break
	var lamp_f: float = 0.0
	var lamp_dists_v: Variant = zones.get("streetlamp_dists", PackedFloat32Array())
	if lamp_dists_v is PackedFloat32Array:
		var lamp_dists: PackedFloat32Array = lamp_dists_v as PackedFloat32Array
		var radius_m: float = 24.0
		for ld: float in lamp_dists:
			var dd: float = absf(q_d - ld)
			if is_closed_loop and stage_length_m > 1.0:
				dd = minf(dd, stage_length_m - dd)
			if dd < radius_m:
				var falloff: float = 1.0 - (dd / radius_m)
				if falloff > lamp_f:
					lamp_f = falloff
	return {
		"in_tunnel": in_tunnel,
		"streetlamp_factor": clampf(lamp_f, 0.0, 1.0),
	}
