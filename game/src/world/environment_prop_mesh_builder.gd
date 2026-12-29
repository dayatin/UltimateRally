class_name EnvironmentPropMeshBuilder
extends Object

const BARK_ALBEDO: String = "res://assets/textures/pbr/bark/bark_albedo.png"
const BARK_NORMAL: String = "res://assets/textures/pbr/bark/bark_normal.png"
const BARK_ORM: String = "res://assets/textures/pbr/bark/bark_orm.png"

const ROCK_ALBEDO: String = "res://assets/textures/pbr/rock/rock_albedo.png"
const ROCK_NORMAL: String = "res://assets/textures/pbr/rock/rock_normal.png"
const ROCK_ORM: String = "res://assets/textures/pbr/rock/rock_orm.png"

const FOLIAGE_ALBEDO: String = "res://assets/textures/props/pine_foliage_albedo.png"
const FOLIAGE_WIND_SHADER: String = "res://src/rendering/shaders/foliage_wind.gdshader"
const ROCK_GLTF_PATH: String = "res://assets/models/photogrammetry/rock_07/rock_07_1k.gltf"
const BOULDER_GLTF_PATH: String = "res://assets/models/photogrammetry/boulder_01/boulder_01_1k.gltf"
const FERN_GLTF_PATH: String = "res://assets/models/photogrammetry/fern_02/fern_02_1k.gltf"

static var _mesh_cache: Dictionary = {}
static var _foliage_materials: Array[ShaderMaterial] = []


static func create_foliage_wind_material(
	albedo_tex: Texture2D,
	tint: Color,
	scissor_threshold: float,
	wind_strength: float,
	sway_base_y: float,
	sway_height: float
) -> Material:
	if albedo_tex != null and ResourceLoader.exists(FOLIAGE_WIND_SHADER):
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = load(FOLIAGE_WIND_SHADER) as Shader
		sm.set_shader_parameter("albedo_tex", albedo_tex)
		sm.set_shader_parameter("albedo_tint", tint)
		sm.set_shader_parameter("alpha_scissor", scissor_threshold)
		sm.set_shader_parameter("wind_strength", wind_strength)
		sm.set_shader_parameter("sway_base_y", sway_base_y)
		sm.set_shader_parameter("sway_height", sway_height)
		sm.set_meta(&"base_wind_strength", wind_strength)
		_foliage_materials.append(sm)
		return sm
	var fb: StandardMaterial3D = StandardMaterial3D.new()
	fb.albedo_color = tint
	fb.roughness = 0.88
	fb.cull_mode = BaseMaterial3D.CULL_DISABLED
	if albedo_tex != null:
		fb.albedo_texture = albedo_tex
		fb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		fb.alpha_scissor_threshold = scissor_threshold
	return fb


static func update_foliage_interactions(wind_vec: Vector3, vehicle_world_pos: Vector3, vehicle_speed_mps: float) -> void:
	var wind_spd: float = wind_vec.length()
	var wind_mult: float = clampf(0.65 + wind_spd * 0.14, 0.55, 2.4)
	var wind_dir_2d: Vector2 = Vector2(wind_vec.x, wind_vec.z)
	if wind_dir_2d.length_squared() < 0.01:
		wind_dir_2d = Vector2(0.86, 0.50)
	var wake_s: float = clampf((vehicle_speed_mps - 4.0) / 28.0, 0.0, 1.2)
	for sm: ShaderMaterial in _foliage_materials:
		if sm == null:
			continue
		var base_ws: float = float(sm.get_meta(&"base_wind_strength", 0.12))
		sm.set_shader_parameter("wind_strength", clampf(base_ws * wind_mult, 0.04, 0.45))
		sm.set_shader_parameter("wind_speed", lerpf(1.2, 2.8, clampf(wind_spd / 12.0, 0.0, 1.0)))
		sm.set_shader_parameter("wind_dir", wind_dir_2d.normalized())
		sm.set_shader_parameter("wake_origin", vehicle_world_pos)
		sm.set_shader_parameter("wake_strength", wake_s)


static func get_tree_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var key: String = "tree_%d" % int(profile.biome_type)
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var mesh: ArrayMesh
	match profile.biome_type:
		RallyEnums.BiomeType.DESERT_CANYON:
			mesh = _build_desert_cactus_mesh(profile)
		RallyEnums.BiomeType.TROPICAL_RAINFOREST:
			mesh = _build_palm_tree_mesh(profile)
		RallyEnums.BiomeType.AUTUMN_HIGHLAND:
			mesh = _build_deciduous_tree_mesh(profile)
		RallyEnums.BiomeType.SAVANNAH_DIRT:
			mesh = _build_acacia_tree_mesh(profile)
		_:
			mesh = _build_layered_conifer_tree_mesh(profile)
	_mesh_cache[key] = mesh
	return mesh


static func get_rock_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var use_boulder: bool = (
		profile.biome_type == RallyEnums.BiomeType.ALPINE_PASS
		or profile.biome_type == RallyEnums.BiomeType.VOLCANIC_ASH
		or profile.biome_type == RallyEnums.BiomeType.COASTAL_CLIFF
		or profile.biome_type == RallyEnums.BiomeType.NIGHT_MOUNTAIN
	)
	var base_key: String = "boulder_gltf_shared" if use_boulder else "rock_gltf_shared"
	if _mesh_cache.has(base_key):
		return _mesh_cache[base_key] as ArrayMesh
	var gltf_path: String = BOULDER_GLTF_PATH if use_boulder else ROCK_GLTF_PATH
	var gltf_name: String = "boulder_01" if use_boulder else "rock_07"
	var gltf_rock: ArrayMesh = _load_normalized_gltf_mesh(gltf_path, gltf_name, 1.65, 0.22)
	if gltf_rock != null:
		_mesh_cache[base_key] = gltf_rock
		return gltf_rock
	var key: String = "rock_%d" % int(profile.biome_type)
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var mesh: ArrayMesh = _build_sculpted_boulder_mesh(profile)
	_mesh_cache[key] = mesh
	return mesh


static func get_rock_material_override(profile: BiomeVisualProfile) -> Material:
	var mat_key: String = "rock_mat_%d" % int(profile.biome_type)
	if _mesh_cache.has(mat_key):
		return _mesh_cache[mat_key] as Material
	var base_mesh: ArrayMesh = get_rock_mesh(profile)
	if base_mesh == null or base_mesh.get_surface_count() == 0:
		return null
	var src_mat: StandardMaterial3D = base_mesh.surface_get_material(0) as StandardMaterial3D
	if src_mat == null:
		return null
	var tinted: StandardMaterial3D = src_mat.duplicate() as StandardMaterial3D
	if profile.biome_type == RallyEnums.BiomeType.DESERT_CANYON:
		tinted.albedo_color = Color(1.06, 0.70, 0.46)
		tinted.roughness = 0.92
	elif profile.biome_type == RallyEnums.BiomeType.NORDIC_SNOW:
		tinted.albedo_color = Color(0.84, 0.89, 0.95)
		tinted.roughness = 0.84
	elif profile.biome_type == RallyEnums.BiomeType.ALPINE_PASS:
		tinted.albedo_color = Color(0.82, 0.85, 0.88)
		tinted.roughness = 0.88
	else:
		tinted.albedo_color = Color(0.76, 0.79, 0.70)
		tinted.roughness = 0.90
	_mesh_cache[mat_key] = tinted
	return tinted


static func get_fern_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var key: String = "fern_%d" % int(profile.biome_type)
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var gltf_fern: ArrayMesh = _load_normalized_gltf_mesh(FERN_GLTF_PATH, "fern_02_b", 1.75, 0.06)
	if gltf_fern != null:
		var mat: StandardMaterial3D = gltf_fern.surface_get_material(0) as StandardMaterial3D
		if mat != null:
			var f_tint: Color = Color(1.0, 1.0, 1.0)
			if profile.biome_type == RallyEnums.BiomeType.NORDIC_SNOW:
				f_tint = Color(0.76, 0.84, 0.82)
			elif profile.biome_type == RallyEnums.BiomeType.ALPINE_PASS:
				f_tint = Color(0.84, 0.92, 0.80)
			var fm: Material = create_foliage_wind_material(mat.albedo_texture, f_tint, 0.42, 0.08, 0.04, 0.75)
			gltf_fern.surface_set_material(0, fm)
		_mesh_cache[key] = gltf_fern
		return gltf_fern
	return null


static func _load_normalized_gltf_mesh(
	gltf_path: String,
	node_name_match: String,
	target_width_m: float,
	sink_y_m: float
) -> ArrayMesh:
	if not ResourceLoader.exists(gltf_path):
		return null
	var packed: PackedScene = load(gltf_path) as PackedScene
	if packed == null:
		return null
	var inst: Node = packed.instantiate()
	var found_mi: MeshInstance3D = _find_mesh_instance(inst, node_name_match)
	if found_mi == null or found_mi.mesh == null or found_mi.mesh.get_surface_count() == 0:
		inst.free()
		return null

	var src_mesh: Mesh = found_mi.mesh
	var src_mat: Material = src_mesh.surface_get_material(0)
	var aabb: AABB = src_mesh.get_aabb()
	var max_xz: float = maxf(maxf(aabb.size.x, aabb.size.z), 1e-4)
	var scale_f: float = target_width_m / max_xz
	var center_xz: Vector3 = Vector3(
		aabb.position.x + aabb.size.x * 0.5,
		aabb.position.y,
		aabb.position.z + aabb.size.z * 0.5
	)

	var arrays: Array = src_mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	for i: int in range(verts.size()):
		verts[i] = (verts[i] - center_xz) * scale_f - Vector3(0.0, sink_y_m, 0.0)
	arrays[Mesh.ARRAY_VERTEX] = verts

	var out_mesh: ArrayMesh = ArrayMesh.new()
	out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if src_mat != null:
		out_mesh.surface_set_material(0, src_mat)
	inst.free()
	return out_mesh


static func _find_mesh_instance(node: Node, name_sub: String) -> MeshInstance3D:
	if node is MeshInstance3D and String(node.name).contains(name_sub):
		return node as MeshInstance3D
	for child: Node in node.get_children():
		var hit: MeshInstance3D = _find_mesh_instance(child, name_sub)
		if hit != null:
			return hit
	if node is MeshInstance3D:
		return node as MeshInstance3D
	return null


static func get_cliff_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var key: String = "cliff_%d" % int(profile.biome_type)
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var mesh: ArrayMesh = _build_cliff_outcrop_mesh(profile)
	_mesh_cache[key] = mesh
	return mesh


static func get_arch_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var key: String = "arch_%d" % int(profile.biome_type)
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var mesh: ArrayMesh = _build_stone_portal_arch_mesh(profile)
	_mesh_cache[key] = mesh
	return mesh


static func _build_stone_portal_arch_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	var base_tint: Color = Color(0.56, 0.54, 0.51)
	match profile.biome_type:
		RallyEnums.BiomeType.DESERT_CANYON:
			base_tint = Color(0.74, 0.50, 0.36)
		RallyEnums.BiomeType.NORDIC_SNOW:
			base_tint = Color(0.68, 0.72, 0.76)
		RallyEnums.BiomeType.ALPINE_PASS:
			base_tint = Color(0.60, 0.62, 0.65)
		RallyEnums.BiomeType.VOLCANIC_ASH:
			base_tint = Color(0.40, 0.38, 0.37)
		RallyEnums.BiomeType.TROPICAL_RAINFOREST:
			base_tint = Color(0.44, 0.48, 0.42)
		RallyEnums.BiomeType.SAVANNAH_DIRT:
			base_tint = Color(0.68, 0.54, 0.40)
		_:
			base_tint = Color(0.54, 0.52, 0.49)
	mat.albedo_color = base_tint
	mat.roughness = 0.88
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.28, 0.28, 0.28)
	if ResourceLoader.exists(ROCK_ALBEDO):
		mat.albedo_texture = load(ROCK_ALBEDO) as Texture2D
	if ResourceLoader.exists(ROCK_NORMAL):
		mat.normal_enabled = true
		mat.normal_texture = load(ROCK_NORMAL) as Texture2D
		mat.normal_scale = 0.85
	if ResourceLoader.exists(ROCK_ORM):
		mat.orm_texture = load(ROCK_ORM) as Texture2D

	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = base_tint.darkened(0.22)
	trim_mat.roughness = 0.82
	trim_mat.uv1_triplanar = true
	trim_mat.uv1_scale = Vector3(0.35, 0.35, 0.35)

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Clear inner roadbed span: 13.6 m (x in [-6.8, +6.8]), abutment centers at +-7.9 m
	var inner_half_w: float = 6.8
	var pillar_w: float = 2.2
	var pillar_depth: float = 3.4
	var pillar_x: float = inner_half_w + pillar_w * 0.5
	var pillar_bottom_y: float = -2.5
	var pillar_top_y: float = 5.4
	var pillar_h: float = pillar_top_y - pillar_bottom_y
	var pillar_cy: float = (pillar_bottom_y + pillar_top_y) * 0.5

	# Grounded left/right stone abutment pillars
	_append_box(st, Vector3(-pillar_x, pillar_cy, 0.0), Vector3(pillar_w, pillar_h, pillar_depth))
	_append_box(st, Vector3( pillar_x, pillar_cy, 0.0), Vector3(pillar_w, pillar_h, pillar_depth))

	# Segmented semicircular-flattened stone arch voussoirs (inner clearance at crown >= 6.0 m)
	var arch_segs: int = 9
	var arch_rx: float = inner_half_w + 0.55
	var arch_ry: float = 1.95
	var spring_y: float = 4.95
	var ring_thick: float = 1.15
	for i: int in range(arch_segs):
		var t0: float = float(i) / float(arch_segs)
		var t1: float = float(i + 1) / float(arch_segs)
		var a0: float = lerpf(PI, 0.0, t0)
		var a1: float = lerpf(PI, 0.0, t1)
		var p_in0: Vector3 = Vector3(cos(a0) * arch_rx, spring_y + sin(a0) * arch_ry, 0.0)
		var p_in1: Vector3 = Vector3(cos(a1) * arch_rx, spring_y + sin(a1) * arch_ry, 0.0)
		var mid_a: float = (a0 + a1) * 0.5
		var seg_center: Vector3 = (p_in0 + p_in1) * 0.5 + Vector3(cos(mid_a) * ring_thick * 0.5, sin(mid_a) * ring_thick * 0.5, 0.0)
		var seg_len: float = p_in0.distance_to(p_in1) + 0.45
		var is_keystone: bool = (i == arch_segs / 2)
		var seg_h: float = ring_thick + (0.28 if is_keystone else 0.0)
		var seg_d: float = pillar_depth + (0.35 if is_keystone else -0.25)
		var tilt: float = mid_a - PI * 0.5
		_append_rotated_box(st, seg_center, Vector3(seg_len, seg_h, seg_d), tilt)

	# Solid overhead parapet / lintel spanning full width
	var lintel_span: float = (inner_half_w + pillar_w + 0.35) * 2.0
	_append_box(st, Vector3(0.0, 7.65, 0.0), Vector3(lintel_span, 1.05, pillar_depth * 0.86))

	st.generate_normals()
	st.commit(mesh)
	mesh.surface_set_material(0, mat)

	# Trim surface: pillar plinth caps & top coping ledge
	var st_trim: SurfaceTool = SurfaceTool.new()
	st_trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(st_trim, Vector3(-pillar_x, 0.25, 0.0), Vector3(pillar_w + 0.45, 0.55, pillar_depth + 0.45))
	_append_box(st_trim, Vector3( pillar_x, 0.25, 0.0), Vector3(pillar_w + 0.45, 0.55, pillar_depth + 0.45))
	_append_box(st_trim, Vector3(-pillar_x, pillar_top_y + 0.12, 0.0), Vector3(pillar_w + 0.42, 0.36, pillar_depth + 0.42))
	_append_box(st_trim, Vector3( pillar_x, pillar_top_y + 0.12, 0.0), Vector3(pillar_w + 0.42, 0.36, pillar_depth + 0.42))
	_append_box(st_trim, Vector3(0.0, 8.28, 0.0), Vector3(lintel_span + 0.55, 0.32, pillar_depth + 0.18))
	st_trim.generate_normals()
	st_trim.commit(mesh)
	mesh.surface_set_material(1, trim_mat)
	return mesh


static func _append_rotated_box(st: SurfaceTool, center: Vector3, size: Vector3, z_rot_rad: float) -> void:
	var h: Vector3 = size * 0.5
	var b: Basis = Basis(Vector3.BACK, z_rot_rad)
	var v000: Vector3 = center + b * Vector3(-h.x, -h.y, -h.z)
	var v001: Vector3 = center + b * Vector3(-h.x, -h.y,  h.z)
	var v010: Vector3 = center + b * Vector3(-h.x,  h.y, -h.z)
	var v011: Vector3 = center + b * Vector3(-h.x,  h.y,  h.z)
	var v100: Vector3 = center + b * Vector3( h.x, -h.y, -h.z)
	var v101: Vector3 = center + b * Vector3( h.x, -h.y,  h.z)
	var v110: Vector3 = center + b * Vector3( h.x,  h.y, -h.z)
	var v111: Vector3 = center + b * Vector3( h.x,  h.y,  h.z)
	var faces: Array[Array] = [
		[v001, v101, v111, v011],
		[v100, v000, v010, v110],
		[v101, v100, v110, v111],
		[v000, v001, v011, v010],
		[v011, v111, v110, v010],
		[v000, v100, v101, v001],
	]
	for f: Array in faces:
		_add_tri_uv(st, f[0] as Vector3, f[2] as Vector3, f[1] as Vector3, Vector2(0, 0), Vector2(1, 1), Vector2(1, 0))
		_add_tri_uv(st, f[0] as Vector3, f[3] as Vector3, f[2] as Vector3, Vector2(0, 0), Vector2(0, 1), Vector2(1, 1))


static func build_horizon_mountain_ring(world_seed: int = 2026) -> ArrayMesh:
	var key: String = "horizon_vista_rings_%d" % world_seed
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var noise_a: FastNoiseLite = FastNoiseLite.new()
	noise_a.seed = world_seed + 1117
	noise_a.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_a.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise_a.fractal_octaves = 4
	noise_a.fractal_gain = 0.50
	noise_a.fractal_lacunarity = 2.05
	noise_a.frequency = 0.0014

	var noise_b: FastNoiseLite = FastNoiseLite.new()
	noise_b.seed = world_seed + 8291
	noise_b.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_b.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise_b.fractal_octaves = 4
	noise_b.frequency = 0.00095

	var warp_n: FastNoiseLite = FastNoiseLite.new()
	warp_n.seed = world_seed + 15319
	warp_n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	warp_n.fractal_type = FastNoiseLite.FRACTAL_FBM
	warp_n.fractal_octaves = 2
	warp_n.frequency = 0.00075

	# S3.1.1: Three concentric eroded glacial vista rings spanning 1.2 km to 3.5 km
	# with domain-warped fBM massifs, talus toes, rocky cliff strata & Alpine snowlines.
	var segs: int = 192
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# [r_base, r_peak, h_min, h_max, y_base, snowline_h, base_tint, haze_mix]
	var rings: Array[Array] = [
		[1080.0, 1340.0, 72.0, 185.0, -55.0, 175.0, Color(0.28, 0.31, 0.34), 0.14], # 1.2 km eroded foothills
		[1820.0, 2280.0, 145.0, 380.0, -85.0, 275.0, Color(0.35, 0.40, 0.46), 0.30], # 2.2 km stratified massif
		[2920.0, 3480.0, 235.0, 620.0, -120.0, 390.0, Color(0.45, 0.51, 0.60), 0.48], # 3.4 km Alpine snowline range
	]
	var fog_haze_col: Color = Color(0.62, 0.70, 0.80)
	var snow_col: Color = Color(0.76, 0.80, 0.86) # Clamped <= 0.78 linear to prevent snow white-clip

	for rg: Array in rings:
		var r_base: float = float(rg[0])
		var r_peak: float = float(rg[1])
		var h_min: float = float(rg[2])
		var h_max: float = float(rg[3])
		var y_base: float = float(rg[4])
		var snowline_h: float = float(rg[5])
		var tint: Color = rg[6] as Color
		var haze_mix: float = float(rg[7])

		var row0: Array[Vector3] = [] # valley base skirt
		var row1: Array[Vector3] = [] # concave talus scree apron
		var row2: Array[Vector3] = [] # rocky cliff strata shoulder
		var row3: Array[Vector3] = [] # eroded glacial crest
		var col0: Array[Color] = []
		var col1: Array[Color] = []
		var col2: Array[Color] = []
		var col3: Array[Color] = []

		for i: int in range(segs + 1):
			var ang: float = float(i) / float(segs) * TAU
			var dir: Vector2 = Vector2(cos(ang), sin(ang))
			var sp: Vector2 = dir * r_peak * 0.55
			var wx: float = warp_n.get_noise_2d(sp.x, sp.y) * 260.0
			var wz: float = warp_n.get_noise_2d(sp.x + 412.0, sp.y - 289.0) * 260.0
			var wp: Vector2 = sp + Vector2(wx, wz)

			var r_n: float = clampf(noise_a.get_noise_2d(wp.x, wp.y) * 0.5 + 0.5, 0.0, 1.0)
			var f_n: float = clampf(noise_b.get_noise_2d(wp.x * 1.15, wp.y * 1.15) * 0.5 + 0.5, 0.0, 1.0)
			# Soft-capped eroded ridge profile (eliminates spiky triangle cones)
			var eroded_r: float = r_n * (1.25 - 0.35 * r_n)
			var glacial_f: float = f_n * f_n * (3.0 - 2.0 * f_n)
			var h_peak: float = lerpf(h_min, h_max, clampf(eroded_r * 0.56 + glacial_f * 0.44, 0.0, 1.0))

			var r_talus: float = lerpf(r_base, r_peak, 0.34) - f_n * 55.0
			var r_cliff: float = lerpf(r_base, r_peak, 0.68) - eroded_r * 45.0
			var h_talus: float = lerpf(y_base, h_peak, 0.28 + (f_n - 0.5) * 0.08)
			var h_cliff: float = lerpf(y_base, h_peak, 0.66 + (eroded_r - 0.5) * 0.10)

			row0.append(Vector3(dir.x * r_base, y_base, dir.y * r_base))
			row1.append(Vector3(dir.x * r_talus, h_talus, dir.y * r_talus))
			row2.append(Vector3(dir.x * r_cliff, h_cliff, dir.y * r_cliff))
			row3.append(Vector3(dir.x * r_peak, h_peak, dir.y * r_peak))

			var strata: float = 0.88 + 0.12 * sin(h_cliff * 0.11)
			var c_base: Color = (tint * 0.64).lerp(fog_haze_col, haze_mix * 0.85)
			var c_talus: Color = (tint * 0.82).lerp(fog_haze_col, haze_mix * 0.72)
			var c_cliff: Color = (tint * (0.94 * strata)).lerp(fog_haze_col, haze_mix * 0.58)
			var snow_t: float = clampf((h_peak - snowline_h) / 115.0, 0.0, 1.0)
			var c_peak: Color = tint.lerp(snow_col, snow_t * 0.74).lerp(fog_haze_col, haze_mix * 0.52)
			col0.append(c_base)
			col1.append(c_talus)
			col2.append(c_cliff)
			col3.append(c_peak)

		var band_pts: Array[Array] = [[row0, row1, col0, col1, 0.0, 0.33], [row1, row2, col1, col2, 0.33, 0.68], [row2, row3, col2, col3, 0.68, 1.0]]
		for bd: Array in band_pts:
			var lo_p: Array[Vector3] = bd[0] as Array[Vector3]
			var hi_p: Array[Vector3] = bd[1] as Array[Vector3]
			var lo_c: Array[Color] = bd[2] as Array[Color]
			var hi_c: Array[Color] = bd[3] as Array[Color]
			var v0: float = float(bd[4])
			var v1: float = float(bd[5])
			for i: int in range(segs):
				var u0: float = float(i) / 12.0
				var u1: float = float(i + 1) / 12.0
				st.set_color(lo_c[i]); st.set_uv(Vector2(u0, v0)); st.add_vertex(lo_p[i])
				st.set_color(hi_c[i]); st.set_uv(Vector2(u0, v1)); st.add_vertex(hi_p[i])
				st.set_color(hi_c[i + 1]); st.set_uv(Vector2(u1, v1)); st.add_vertex(hi_p[i + 1])
				st.set_color(lo_c[i]); st.set_uv(Vector2(u0, v0)); st.add_vertex(lo_p[i])
				st.set_color(hi_c[i + 1]); st.set_uv(Vector2(u1, v1)); st.add_vertex(hi_p[i + 1])
				st.set_color(lo_c[i + 1]); st.set_uv(Vector2(u1, v0)); st.add_vertex(lo_p[i + 1])

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.96
	mat.metallic = 0.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if ResourceLoader.exists(ROCK_ALBEDO):
		mat.albedo_texture = load(ROCK_ALBEDO) as Texture2D
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(0.010, 0.010, 0.010)
	mesh.surface_set_material(0, mat)
	_mesh_cache[key] = mesh
	return mesh


static func get_shrub_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var key: String = "shrub_%d" % int(profile.biome_type)
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var mesh: ArrayMesh = _build_shrub_cluster_mesh(profile)
	_mesh_cache[key] = mesh
	return mesh


static func get_marker_mesh() -> ArrayMesh:
	var key: String = "rally_marker"
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var mesh: ArrayMesh = _build_rally_chevron_post_mesh()
	_mesh_cache[key] = mesh
	return mesh


static func get_guardrail_mesh(profile: BiomeVisualProfile = null) -> ArrayMesh:
	var b_id: int = int(profile.biome_type) if profile != null else -1
	var key: String = "rally_guardrail_%d" % b_id
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var mesh: ArrayMesh = _build_guardrail_section_mesh(profile)
	_mesh_cache[key] = mesh
	return mesh


static func get_bollard_mesh() -> ArrayMesh:
	var key: String = "rally_bollard"
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var mesh: ArrayMesh = _build_road_bollard_mesh()
	_mesh_cache[key] = mesh
	return mesh


static func get_pebble_cluster_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var key: String = "pebble_%d" % int(profile.biome_type)
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var mesh: ArrayMesh = _build_pebble_cluster_mesh(profile)
	_mesh_cache[key] = mesh
	return mesh


static func get_debris_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var key: String = "debris_%d" % int(profile.biome_type)
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var mesh: ArrayMesh = _build_fallen_debris_mesh(profile)
	_mesh_cache[key] = mesh
	return mesh


static func _build_layered_conifer_tree_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()

	# Surface 0: Tapered bark trunk rooted -0.75m below ground to prevent slope floating
	var bark_mat: StandardMaterial3D = StandardMaterial3D.new()
	bark_mat.albedo_color = Color(0.78, 0.72, 0.66)
	bark_mat.roughness = 0.94
	if ResourceLoader.exists(BARK_ALBEDO):
		bark_mat.albedo_texture = load(BARK_ALBEDO) as Texture2D
	if ResourceLoader.exists(BARK_NORMAL):
		bark_mat.normal_enabled = true
		bark_mat.normal_texture = load(BARK_NORMAL) as Texture2D
		bark_mat.normal_scale = 1.2
	if ResourceLoader.exists(BARK_ORM):
		bark_mat.ao_enabled = true
		bark_mat.ao_texture = load(BARK_ORM) as Texture2D
	bark_mat.uv1_scale = Vector3(2.0, 4.0, 1.0)

	var st_trunk: SurfaceTool = SurfaceTool.new()
	st_trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trunk_rings: Array[Array] = [
		[-0.75, 0.36],
		[ 0.00, 0.28],
		[ 1.60, 0.21],
		[ 3.80, 0.14],
		[ 5.80, 0.06],
	]
	var segs: int = 8
	for r_idx: int in range(trunk_rings.size() - 1):
		var y0: float = float(trunk_rings[r_idx][0])
		var rad0: float = float(trunk_rings[r_idx][1])
		var y1: float = float(trunk_rings[r_idx + 1][0])
		var rad1: float = float(trunk_rings[r_idx + 1][1])
		var v0: float = float(r_idx) / float(trunk_rings.size() - 1)
		var v1: float = float(r_idx + 1) / float(trunk_rings.size() - 1)
		for s: int in range(segs):
			var a0: float = float(s) / float(segs) * TAU
			var a1: float = float(s + 1) / float(segs) * TAU
			var u0: float = float(s) / float(segs)
			var u1: float = float(s + 1) / float(segs)
			var p00: Vector3 = Vector3(cos(a0) * rad0, y0, sin(a0) * rad0)
			var p01: Vector3 = Vector3(cos(a1) * rad0, y0, sin(a1) * rad0)
			var p10: Vector3 = Vector3(cos(a0) * rad1, y1, sin(a0) * rad1)
			var p11: Vector3 = Vector3(cos(a1) * rad1, y1, sin(a1) * rad1)
			# Outward CW winding
			_add_tri_uv(st_trunk, p00, p01, p10, Vector2(u0, v0), Vector2(u1, v0), Vector2(u0, v1))
			_add_tri_uv(st_trunk, p01, p11, p10, Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1))
	st_trunk.generate_normals()
	st_trunk.commit(mesh)
	mesh.surface_set_material(0, bark_mat)

	# Surface 1: 5 overlapping scalloped conifer bough tiers (irregular natural silhouette + wind sway shader)
	var base_fol: Color = profile.tree_foliage_color
	var fol_tint: Color
	if profile.biome_type == RallyEnums.BiomeType.NORDIC_SNOW:
		fol_tint = base_fol.lerp(Color(0.82, 0.88, 0.93), 0.56)
	elif profile.biome_type == RallyEnums.BiomeType.ALPINE_PASS:
		fol_tint = Color(
			clampf(base_fol.r * 1.9 + 0.11, 0.12, 0.56),
			clampf(base_fol.g * 2.0 + 0.14, 0.18, 0.66),
			clampf(base_fol.b * 2.1 + 0.12, 0.14, 0.58)
		)
	else:
		fol_tint = Color(
			clampf(base_fol.r * 2.2 + 0.14, 0.15, 0.72),
			clampf(base_fol.g * 2.1 + 0.16, 0.20, 0.78),
			clampf(base_fol.b * 2.0 + 0.10, 0.12, 0.65)
		)
	var fol_tex: Texture2D = load(FOLIAGE_ALBEDO) as Texture2D if ResourceLoader.exists(FOLIAGE_ALBEDO) else null
	var fol_mat: Material = create_foliage_wind_material(fol_tex, fol_tint, 0.28, 0.16, 1.4, 6.8)

	var st_fol: SurfaceTool = SurfaceTool.new()
	st_fol.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each tier: [base_y, tip_y, outer_radius, branch_lobes, phase_offset]
	var tiers: Array[Array] = [
		[1.55, 3.65, 2.15, 9, 0.0],
		[2.75, 4.95, 1.85, 9, 0.35],
		[3.95, 6.05, 1.50, 8, 0.72],
		[5.05, 7.05, 1.12, 7, 1.15],
		[6.10, 7.95, 0.70, 6, 1.60],
	]
	for t: Array in tiers:
		var y_base: float = float(t[0])
		var y_tip: float = float(t[1])
		var rad: float = float(t[2])
		var lobes: int = int(t[3])
		var phase: float = float(t[4])
		var apex: Vector3 = Vector3(0.0, y_tip, 0.0)
		var pts: int = lobes * 2
		for i: int in range(pts):
			var a0: float = phase + float(i) / float(pts) * TAU
			var a1: float = phase + float(i + 1) / float(pts) * TAU
			var r0: float = rad * (1.06 if (i % 2) == 0 else 0.70)
			var r1: float = rad * (1.06 if ((i + 1) % 2) == 0 else 0.70)
			var droop0: float = -0.26 if (i % 2) == 0 else 0.14
			var droop1: float = -0.26 if ((i + 1) % 2) == 0 else 0.14
			var p0: Vector3 = Vector3(cos(a0) * r0, y_base + droop0, sin(a0) * r0)
			var p1: Vector3 = Vector3(cos(a1) * r1, y_base + droop1, sin(a1) * r1)
			# Upper foliage skirt
			_add_tri_uv(st_fol, p0, p1, apex, Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(0.5, 0.0))
			# Underside volume closure toward trunk
			var inner: Vector3 = Vector3(0.0, y_base + 0.35, 0.0)
			_add_tri_uv(st_fol, p1, p0, inner, Vector2(1.0, 1.0), Vector2(0.0, 1.0), Vector2(0.5, 0.5))

	st_fol.generate_normals()
	st_fol.commit(mesh)
	mesh.surface_set_material(1, fol_mat)
	return mesh


static func _build_sculpted_boulder_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = profile.rock_color.lerp(Color(0.86, 0.85, 0.82), 0.55)
	mat.roughness = 0.90
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.75, 0.75, 0.75)
	if ResourceLoader.exists(ROCK_ALBEDO):
		mat.albedo_texture = load(ROCK_ALBEDO) as Texture2D
	if ResourceLoader.exists(ROCK_NORMAL):
		mat.normal_enabled = true
		mat.normal_texture = load(ROCK_NORMAL) as Texture2D
		mat.normal_scale = 1.35
	if ResourceLoader.exists(ROCK_ORM):
		mat.ao_enabled = true
		mat.ao_texture = load(ROCK_ORM) as Texture2D

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Displaced angular boulder (faceted strata & ridges, flattened base sunk slightly below y=0)
	var lat_steps: int = 7
	var lon_steps: int = 10
	var grid: Array[Array] = []
	for la: int in range(lat_steps + 1):
		var v: float = float(la) / float(lat_steps)
		var phi: float = v * PI
		var row: Array[Vector3] = []
		for lo: int in range(lon_steps + 1):
			var u: float = float(lo) / float(lon_steps)
			var theta: float = u * TAU
			var dir: Vector3 = Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
			# Deterministic multi-frequency angular rock displacement
			var d1: float = sin(dir.x * 3.7 + 0.6) * cos(dir.z * 3.1 - 0.4) * 0.24
			var d2: float = absf(sin(dir.y * 5.2 + dir.x * 2.4)) * 0.16
			var d3: float = cos(dir.z * 6.3 - dir.y * 3.5) * 0.10
			var rad: float = 0.92 + d1 + d2 + d3
			var pt: Vector3 = Vector3(dir.x * rad * 1.15, dir.y * rad * 0.78 + 0.34, dir.z * rad * 0.96)
			if pt.y < -0.22:
				pt.y = -0.22
			row.append(pt)
		grid.append(row)

	for la: int in range(lat_steps):
		for lo: int in range(lon_steps):
			var p00: Vector3 = grid[la][lo] as Vector3
			var p01: Vector3 = grid[la][lo + 1] as Vector3
			var p10: Vector3 = grid[la + 1][lo] as Vector3
			var p11: Vector3 = grid[la + 1][lo + 1] as Vector3
			var u0: float = float(lo) / float(lon_steps)
			var u1: float = float(lo + 1) / float(lon_steps)
			var v0: float = float(la) / float(lat_steps)
			var v1: float = float(la + 1) / float(lat_steps)
			_add_tri_uv(st, p00, p10, p01, Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v0))
			_add_tri_uv(st, p01, p10, p11, Vector2(u1, v0), Vector2(u0, v1), Vector2(u1, v1))

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func _build_cliff_outcrop_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = profile.rock_color.lerp(Color(0.76, 0.74, 0.72), 0.50)
	mat.roughness = 0.92
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	if ResourceLoader.exists(ROCK_ALBEDO):
		mat.albedo_texture = load(ROCK_ALBEDO) as Texture2D
	if ResourceLoader.exists(ROCK_NORMAL):
		mat.normal_enabled = true
		mat.normal_texture = load(ROCK_NORMAL) as Texture2D
		mat.normal_scale = 1.45
	if ResourceLoader.exists(ROCK_ORM):
		mat.ao_enabled = true
		mat.ao_texture = load(ROCK_ORM) as Texture2D

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Tall stratified angular cliff outcrop sunk -1.6m below y=0 to embed cleanly into steep slopes
	var levels: Array[Array] = [
		[-1.6, 4.6, 2.8],
		[ 0.2, 4.1, 2.4],
		[ 2.1, 3.2, 1.9],
		[ 3.8, 1.9, 1.2],
		[ 5.0, 0.6, 0.5],
	]
	var segs: int = 10
	var grid: Array[Array] = []
	for li: int in range(levels.size()):
		var y: float = float(levels[li][0])
		var rx: float = float(levels[li][1])
		var rz: float = float(levels[li][2])
		var row: Array[Vector3] = []
		for si: int in range(segs + 1):
			var a: float = float(si) / float(segs) * TAU
			var fac: float = 0.80 + 0.28 * sin(a * 3.0 + float(li) * 0.9) + 0.14 * cos(a * 5.0 - float(li) * 0.5)
			row.append(Vector3(cos(a) * rx * fac, y + sin(a * 2.0) * 0.18, sin(a) * rz * fac))
		grid.append(row)

	for li: int in range(levels.size() - 1):
		for si: int in range(segs):
			var p00: Vector3 = grid[li][si] as Vector3
			var p01: Vector3 = grid[li][si + 1] as Vector3
			var p10: Vector3 = grid[li + 1][si] as Vector3
			var p11: Vector3 = grid[li + 1][si + 1] as Vector3
			_add_tri_uv(st, p00, p01, p10, Vector2(0, 0), Vector2(1, 0), Vector2(0, 1))
			_add_tri_uv(st, p01, p11, p10, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func _build_shrub_cluster_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.38, 0.44, 0.24)
	mat.roughness = 0.96
	if profile.biome_type == RallyEnums.BiomeType.DESERT_CANYON:
		mat.albedo_color = Color(0.56, 0.48, 0.30)
		mat.roughness = 0.94
	elif profile.biome_type == RallyEnums.BiomeType.NORDIC_SNOW:
		mat.albedo_color = Color(0.82, 0.87, 0.92)
		mat.roughness = 0.88
	elif profile.biome_type == RallyEnums.BiomeType.ALPINE_PASS:
		mat.albedo_color = Color(0.34, 0.38, 0.25)
	mat.metallic = 0.0
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(1.6, 1.6, 1.6)
	var grass_alb: String = "res://assets/textures/pbr/grass/grass_albedo.png"
	var grass_nrm: String = "res://assets/textures/pbr/grass/grass_normal.png"
	if ResourceLoader.exists(grass_alb):
		mat.albedo_texture = load(grass_alb) as Texture2D
	if ResourceLoader.exists(grass_nrm):
		mat.normal_enabled = true
		mat.normal_texture = load(grass_nrm) as Texture2D
		mat.normal_scale = 1.6

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 5 overlapping sculpted organic bush-dome lobes rooted -0.22m below y=0 (zero stripe artifacts)
	var puffs: Array[Array] = [
		[Vector3( 0.00, 0.26,  0.00), 0.56, 0.46],
		[Vector3( 0.42, 0.16,  0.18), 0.42, 0.34],
		[Vector3(-0.38, 0.14,  0.22), 0.40, 0.32],
		[Vector3( 0.14, 0.12, -0.40), 0.38, 0.30],
		[Vector3(-0.24, 0.15, -0.28), 0.36, 0.30],
	]
	var lat_segs: int = 4
	var lon_segs: int = 7
	for pf: Array in puffs:
		var center: Vector3 = pf[0] as Vector3
		var rad_xz: float = float(pf[1])
		var rad_y: float = float(pf[2])
		var grid: Array[Array] = []
		for la: int in range(lat_segs + 1):
			var phi: float = float(la) / float(lat_segs) * PI
			var row: Array[Vector3] = []
			for lo: int in range(lon_segs + 1):
				var theta: float = float(lo) / float(lon_segs) * TAU
				var jitter: float = 0.86 + 0.18 * sin(theta * 3.0 + center.x * 5.0) * cos(phi * 2.0)
				var pt: Vector3 = center + Vector3(
					sin(phi) * cos(theta) * rad_xz * jitter,
					cos(phi) * rad_y * jitter,
					sin(phi) * sin(theta) * rad_xz * jitter
				)
				if pt.y < -0.22:
					pt.y = -0.22
				row.append(pt)
			grid.append(row)
		for la: int in range(lat_segs):
			for lo: int in range(lon_segs):
				var p00: Vector3 = grid[la][lo] as Vector3
				var p01: Vector3 = grid[la][lo + 1] as Vector3
				var p10: Vector3 = grid[la + 1][lo] as Vector3
				var p11: Vector3 = grid[la + 1][lo + 1] as Vector3
				_add_tri_uv(st, p00, p10, p01, Vector2(0, 0), Vector2(0, 1), Vector2(1, 0))
				_add_tri_uv(st, p01, p10, p11, Vector2(1, 0), Vector2(0, 1), Vector2(1, 1))

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func _build_rally_chevron_post_mesh() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()

	# Surface 0: Dark galvanized steel post rooted -0.45m below ground + twin backing brackets + sign frame
	var post_mat: StandardMaterial3D = StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.20, 0.22, 0.24)
	post_mat.metallic = 0.65
	post_mat.roughness = 0.42
	var st_post: SurfaceTool = SurfaceTool.new()
	st_post.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(st_post, Vector3(0.0, 0.45, 0.0), Vector3(0.08, 1.80, 0.08))
	_append_box(st_post, Vector3(0.0, 1.24, 0.025), Vector3(0.54, 0.05, 0.04))
	_append_box(st_post, Vector3(0.0, 1.00, 0.025), Vector3(0.54, 0.05, 0.04))
	_append_box(st_post, Vector3(0.0, 1.12, 0.036), Vector3(0.72, 0.56, 0.03))
	st_post.generate_normals()
	st_post.commit(mesh)
	mesh.surface_set_material(0, post_mat)

	# Surface 1: High-visibility yellow rally corner chevron sign board
	var sign_mat: StandardMaterial3D = StandardMaterial3D.new()
	sign_mat.albedo_color = Color(0.95, 0.74, 0.06)
	sign_mat.roughness = 0.32
	var st_sign: SurfaceTool = SurfaceTool.new()
	st_sign.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(st_sign, Vector3(0.0, 1.12, 0.055), Vector3(0.66, 0.50, 0.025))
	st_sign.generate_normals()
	st_sign.commit(mesh)
	mesh.surface_set_material(1, sign_mat)

	return mesh


static func _build_guardrail_section_mesh(profile: BiomeVisualProfile = null) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	var biome: int = int(profile.biome_type) if profile != null else int(RallyEnums.BiomeType.FOREST_GRAVEL)

	# Surface 0: Seamless 3.72m overlapping barrier (zero corner gaps at 3.2m placement spacing)
	var st_rail: SurfaceTool = SurfaceTool.new()
	st_rail.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rail_mat: StandardMaterial3D = StandardMaterial3D.new()

	if biome == int(RallyEnums.BiomeType.ALPINE_PASS):
		# Authentic Alpine stone/concrete mountain parapet wall with coping cap
		rail_mat.albedo_color = Color(0.66, 0.65, 0.62)
		rail_mat.roughness = 0.90
		rail_mat.metallic = 0.0
		rail_mat.uv1_triplanar = true
		rail_mat.uv1_scale = Vector3(0.85, 0.85, 0.85)
		if ResourceLoader.exists(ROCK_ALBEDO):
			rail_mat.albedo_texture = load(ROCK_ALBEDO) as Texture2D
		if ResourceLoader.exists(ROCK_NORMAL):
			rail_mat.normal_enabled = true
			rail_mat.normal_texture = load(ROCK_NORMAL) as Texture2D
		_append_box(st_rail, Vector3(0.0, 0.18, 0.0), Vector3(0.36, 1.08, 3.72))
		_append_box(st_rail, Vector3(0.0, 0.76, 0.0), Vector3(0.44, 0.11, 3.74))
	else:
		if biome == int(RallyEnums.BiomeType.DESERT_CANYON):
			rail_mat.albedo_color = Color(0.62, 0.52, 0.42)
			rail_mat.metallic = 0.35
			rail_mat.roughness = 0.68
		elif biome == int(RallyEnums.BiomeType.NORDIC_SNOW):
			rail_mat.albedo_color = Color(0.66, 0.69, 0.72)
			rail_mat.metallic = 0.65
			rail_mat.roughness = 0.44
		else:
			rail_mat.albedo_color = Color(0.54, 0.56, 0.58)
			rail_mat.metallic = 0.78
			rail_mat.roughness = 0.42
		# Overlapping W-beam steel rails + center rib + spacer blocks + dual grounded posts
		_append_box(st_rail, Vector3(0.0, 0.68, 0.0), Vector3(0.08, 0.14, 3.72))
		_append_box(st_rail, Vector3(0.0, 0.50, 0.0), Vector3(0.08, 0.14, 3.72))
		_append_box(st_rail, Vector3(-0.02, 0.59, 0.0), Vector3(0.05, 0.07, 3.72))
		_append_box(st_rail, Vector3(0.04, 0.59, -1.10), Vector3(0.09, 0.24, 0.12))
		_append_box(st_rail, Vector3(0.04, 0.59,  1.10), Vector3(0.09, 0.24, 0.12))
		_append_box(st_rail, Vector3(0.08, 0.18, -1.10), Vector3(0.08, 1.40, 0.10))
		_append_box(st_rail, Vector3(0.08, 0.18,  1.10), Vector3(0.08, 1.40, 0.10))

	st_rail.generate_normals()
	st_rail.commit(mesh)
	mesh.surface_set_material(0, rail_mat)

	# Surface 1: High-visibility red/orange reflective tabs (+ tall snow pole on Nordic Snow)
	var ref_mat: StandardMaterial3D = StandardMaterial3D.new()
	ref_mat.albedo_color = Color(0.95, 0.36, 0.08) if biome == int(RallyEnums.BiomeType.NORDIC_SNOW) else Color(0.92, 0.22, 0.12)
	ref_mat.emission_enabled = true
	ref_mat.emission = ref_mat.albedo_color * 0.9
	ref_mat.emission_energy_multiplier = 0.50
	ref_mat.roughness = 0.24
	var st_ref: SurfaceTool = SurfaceTool.new()
	st_ref.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tab_x: float = -0.20 if biome == int(RallyEnums.BiomeType.ALPINE_PASS) else -0.052
	_append_box(st_ref, Vector3(tab_x, 0.59, 0.0), Vector3(0.025, 0.095, 0.32))
	if biome == int(RallyEnums.BiomeType.NORDIC_SNOW):
		_append_box(st_ref, Vector3(0.08, 1.18, 0.0), Vector3(0.035, 0.95, 0.035))
	st_ref.generate_normals()
	st_ref.commit(mesh)
	mesh.surface_set_material(1, ref_mat)
	return mesh


static func _build_road_bollard_mesh() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	var white_mat: StandardMaterial3D = StandardMaterial3D.new()
	white_mat.albedo_color = Color(0.86, 0.87, 0.85)
	white_mat.roughness = 0.52

	# Surface 0: Flexible white roadside delineator post rooted -0.35m below ground + dark weather cap
	var st_post: SurfaceTool = SurfaceTool.new()
	st_post.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(st_post, Vector3(0.0, 0.26, 0.0), Vector3(0.085, 1.22, 0.052))
	_append_box(st_post, Vector3(0.0, 0.89, 0.0), Vector3(0.092, 0.045, 0.058))
	_append_box(st_post, Vector3(0.0, 0.02, 0.0), Vector3(0.11, 0.08, 0.075))
	st_post.generate_normals()
	st_post.commit(mesh)
	mesh.surface_set_material(0, white_mat)

	# Surface 1: High-visibility reflective orange-amber collar band
	var ref_mat: StandardMaterial3D = StandardMaterial3D.new()
	ref_mat.albedo_color = Color(0.96, 0.42, 0.06)
	ref_mat.emission_enabled = true
	ref_mat.emission = Color(1.0, 0.45, 0.08)
	ref_mat.emission_energy_multiplier = 0.72
	ref_mat.roughness = 0.20
	var st_band: SurfaceTool = SurfaceTool.new()
	st_band.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(st_band, Vector3(0.0, 0.76, 0.0), Vector3(0.098, 0.14, 0.062))
	_append_box(st_band, Vector3(0.0, 0.44, 0.0), Vector3(0.095, 0.06, 0.058))
	st_band.generate_normals()
	st_band.commit(mesh)
	mesh.surface_set_material(1, ref_mat)
	return mesh


static func _build_pebble_cluster_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	if profile.biome_type == RallyEnums.BiomeType.DESERT_CANYON:
		mat.albedo_color = Color(0.84, 0.62, 0.42)
	elif profile.biome_type == RallyEnums.BiomeType.NORDIC_SNOW:
		mat.albedo_color = Color(0.76, 0.80, 0.86)
	elif profile.biome_type == RallyEnums.BiomeType.ALPINE_PASS:
		mat.albedo_color = Color(0.62, 0.64, 0.66)
	else:
		mat.albedo_color = profile.rock_color.lerp(Color(0.66, 0.62, 0.56), 0.52)
	mat.roughness = 0.92
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(2.4, 2.4, 2.4)
	if ResourceLoader.exists(ROCK_ALBEDO):
		mat.albedo_texture = load(ROCK_ALBEDO) as Texture2D
	if ResourceLoader.exists(ROCK_NORMAL):
		mat.normal_enabled = true
		mat.normal_texture = load(ROCK_NORMAL) as Texture2D

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stones: Array[Array] = [
		[Vector3( 0.00, 0.015,  0.00), Vector3(0.095, 0.052, 0.078), 0.2],
		[Vector3( 0.19, 0.012,  0.08), Vector3(0.072, 0.038, 0.062), 1.4],
		[Vector3(-0.14, 0.012,  0.11), Vector3(0.064, 0.034, 0.068), 2.3],
		[Vector3( 0.06, 0.010, -0.15), Vector3(0.054, 0.030, 0.048), 3.7],
	]
	for sn: Array in stones:
		_append_faceted_stone(st, sn[0] as Vector3, sn[1] as Vector3, float(sn[2]))
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func _build_fallen_debris_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	if profile.biome_type == RallyEnums.BiomeType.DESERT_CANYON:
		mat.albedo_color = Color(0.66, 0.56, 0.44)
	elif profile.biome_type == RallyEnums.BiomeType.NORDIC_SNOW:
		mat.albedo_color = Color(0.60, 0.52, 0.44).lerp(Color(0.84, 0.88, 0.92), 0.42)
	else:
		mat.albedo_color = Color(0.56, 0.48, 0.40)
	mat.roughness = 0.94
	if ResourceLoader.exists(BARK_ALBEDO):
		mat.albedo_texture = load(BARK_ALBEDO) as Texture2D
	if ResourceLoader.exists(BARK_NORMAL):
		mat.normal_enabled = true
		mat.normal_texture = load(BARK_NORMAL) as Texture2D
	mat.uv1_scale = Vector3(1.5, 2.5, 1.0)

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Tapered 6-sided organic timber log + splintered side fork resting sunk slightly into verge soil
	_append_tapered_limb(st, Vector3(-0.68, 0.035, -0.02), Vector3(0.66, 0.030, 0.03), 0.082, 0.056, 6)
	_append_tapered_limb(st, Vector3(0.14, 0.042, 0.02), Vector3(0.56, 0.065, 0.28), 0.044, 0.022, 5)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


static func _append_faceted_stone(st: SurfaceTool, center: Vector3, radii: Vector3, phase: float) -> void:
	var segs: int = 6
	var top: Vector3 = center + Vector3(sin(phase) * radii.x * 0.16, radii.y, cos(phase) * radii.z * 0.16)
	var bot: Vector3 = center + Vector3(0.0, -radii.y * 0.55, 0.0)
	var ring: Array[Vector3] = []
	for i: int in range(segs):
		var a: float = phase + float(i) / float(segs) * TAU
		var jit: float = 0.80 + 0.30 * sin(a * 2.0 + phase * 1.7)
		ring.append(center + Vector3(cos(a) * radii.x * jit, radii.y * 0.12 * sin(a * 3.0), sin(a) * radii.z * jit))
	for i: int in range(segs):
		var p0: Vector3 = ring[i]
		var p1: Vector3 = ring[(i + 1) % segs]
		_add_tri_uv(st, p0, p1, top, Vector2(0, 0), Vector2(1, 0), Vector2(0.5, 1))
		_add_tri_uv(st, p1, p0, bot, Vector2(1, 0), Vector2(0, 0), Vector2(0.5, 1))


static func _append_tapered_limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, segs: int) -> void:
	var axis: Vector3 = (b - a)
	if axis.length_squared() < 1e-6:
		return
	var fwd: Vector3 = axis.normalized()
	var ref_up: Vector3 = Vector3.UP if absf(fwd.y) < 0.9 else Vector3.RIGHT
	var side: Vector3 = fwd.cross(ref_up).normalized()
	var up: Vector3 = side.cross(fwd).normalized()
	for i: int in range(segs):
		var a0: float = float(i) / float(segs) * TAU
		var a1: float = float(i + 1) / float(segs) * TAU
		var d0: Vector3 = side * cos(a0) + up * sin(a0)
		var d1: Vector3 = side * cos(a1) + up * sin(a1)
		var p00: Vector3 = a + d0 * ra
		var p01: Vector3 = a + d1 * ra
		var p10: Vector3 = b + d0 * rb
		var p11: Vector3 = b + d1 * rb
		_add_tri_uv(st, p00, p01, p10, Vector2(0, 0), Vector2(1, 0), Vector2(0, 1))
		_add_tri_uv(st, p01, p11, p10, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))


static func _build_desert_cactus_mesh(_profile: BiomeVisualProfile) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.33, 0.44, 0.26)
	mat.roughness = 0.86
	mat.metallic = 0.0
	if ResourceLoader.exists(BARK_NORMAL):
		mat.normal_enabled = true
		mat.normal_texture = load(BARK_NORMAL) as Texture2D
		mat.normal_scale = 0.65
	mat.uv1_scale = Vector3(2.5, 1.5, 1.0)

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Helper-like vertical tapered cylinder segment builder for main stem + 2 curved saguaro arms
	var segs: int = 8
	var stem_rings: Array[Array] = [
		[-0.65, 0.24],
		[ 0.00, 0.26],
		[ 1.40, 0.28],
		[ 2.90, 0.25],
		[ 3.85, 0.19],
		[ 4.15, 0.06],
	]
	for ri: int in range(stem_rings.size() - 1):
		var y0: float = float(stem_rings[ri][0])
		var r0: float = float(stem_rings[ri][1])
		var y1: float = float(stem_rings[ri + 1][0])
		var r1: float = float(stem_rings[ri + 1][1])
		for si: int in range(segs):
			var a0: float = float(si) / float(segs) * TAU
			var a1: float = float(si + 1) / float(segs) * TAU
			var p00: Vector3 = Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p01: Vector3 = Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p10: Vector3 = Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var p11: Vector3 = Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			_add_tri_uv(st, p00, p01, p10, Vector2(0, 0), Vector2(1, 0), Vector2(0, 1))
			_add_tri_uv(st, p01, p11, p10, Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))

	# Side arms (horizontal elbow + vertical column)
	var arms: Array[Array] = [
		[Vector3(0.54, 1.85, 0.0), Vector3(0.68, 0.22, 0.22)],
		[Vector3(0.84, 2.55, 0.0), Vector3(0.28, 1.45, 0.28)],
		[Vector3(-0.50, 2.25, 0.08), Vector3(0.62, 0.20, 0.20)],
		[Vector3(-0.76, 2.85, 0.08), Vector3(0.26, 1.25, 0.26)],
	]
	for arm: Array in arms:
		_append_box(st, arm[0] as Vector3, arm[1] as Vector3)

	st.generate_normals()
	st.commit(mesh)
	mesh.surface_set_material(0, mat)
	return mesh


static func _build_palm_tree_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	var trunk_mat: StandardMaterial3D = StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.42, 0.31, 0.20)
	trunk_mat.roughness = 0.90
	if ResourceLoader.exists(BARK_NORMAL):
		trunk_mat.normal_enabled = true
		trunk_mat.normal_texture = load(BARK_NORMAL) as Texture2D

	var leaf_mat: StandardMaterial3D = StandardMaterial3D.new()
	leaf_mat.albedo_color = profile.tree_foliage_color.lightened(0.08)
	leaf_mat.roughness = 0.72
	leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Curved tall palm trunk
	var st_trunk: SurfaceTool = SurfaceTool.new()
	st_trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = [
		Vector3(0.0, -0.6, 0.0),
		Vector3(0.10, 1.4, 0.05),
		Vector3(0.28, 3.6, 0.12),
		Vector3(0.48, 5.8, 0.18),
		Vector3(0.60, 7.6, 0.22),
	]
	var rads: Array[float] = [0.30, 0.24, 0.19, 0.15, 0.12]
	for i: int in range(pts.size() - 1):
		_append_tapered_limb(st_trunk, pts[i], pts[i + 1], rads[i], rads[i + 1], 7)
	st_trunk.generate_normals()
	st_trunk.commit(mesh)
	mesh.surface_set_material(0, trunk_mat)

	# 7 radiating arched palm fronds
	var st_leaf: SurfaceTool = SurfaceTool.new()
	st_leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var crown: Vector3 = pts[pts.size() - 1]
	var frond_count: int = 7
	for fi: int in range(frond_count):
		var ang: float = float(fi) / float(frond_count) * TAU
		var dir: Vector3 = Vector3(cos(ang), 0.0, sin(ang))
		var side: Vector3 = Vector3(-dir.z, 0.0, dir.x)
		var p0: Vector3 = crown
		var p1: Vector3 = crown + dir * 1.45 + Vector3(0.0, 0.75, 0.0)
		var p2: Vector3 = crown + dir * 2.95 + Vector3(0.0, 0.15, 0.0)
		var p3: Vector3 = crown + dir * 3.85 + Vector3(0.0, -0.75, 0.0)
		_add_tri_uv(st_leaf, p0 - side * 0.18, p0 + side * 0.18, p1 + side * 0.42, Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.4))
		_add_tri_uv(st_leaf, p0 - side * 0.18, p1 + side * 0.42, p1 - side * 0.42, Vector2(0, 0), Vector2(1, 0.4), Vector2(0, 0.4))
		_add_tri_uv(st_leaf, p1 - side * 0.42, p1 + side * 0.42, p2 + side * 0.28, Vector2(0, 0.4), Vector2(1, 0.4), Vector2(1, 0.8))
		_add_tri_uv(st_leaf, p1 - side * 0.42, p2 + side * 0.28, p2 - side * 0.28, Vector2(0, 0.4), Vector2(1, 0.8), Vector2(0, 0.8))
		_add_tri_uv(st_leaf, p2 - side * 0.28, p2 + side * 0.28, p3, Vector2(0, 0.8), Vector2(1, 0.8), Vector2(0.5, 1.0))
	st_leaf.generate_normals()
	st_leaf.commit(mesh)
	mesh.surface_set_material(1, leaf_mat)
	return mesh


static func _build_deciduous_tree_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	var trunk_mat: StandardMaterial3D = StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.28, 0.20, 0.14)
	trunk_mat.roughness = 0.92
	var leaf_mat: StandardMaterial3D = StandardMaterial3D.new()
	leaf_mat.albedo_color = profile.tree_foliage_color
	leaf_mat.roughness = 0.84

	var st_trunk: SurfaceTool = SurfaceTool.new()
	st_trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_tapered_limb(st_trunk, Vector3(0.0, -0.6, 0.0), Vector3(0.0, 2.8, 0.0), 0.34, 0.20, 7)
	_append_tapered_limb(st_trunk, Vector3(0.0, 2.3, 0.0), Vector3(1.1, 4.1, 0.4), 0.16, 0.08, 6)
	_append_tapered_limb(st_trunk, Vector3(0.0, 2.4, 0.0), Vector3(-0.9, 4.2, 0.6), 0.15, 0.08, 6)
	_append_tapered_limb(st_trunk, Vector3(0.0, 2.5, 0.0), Vector3(-0.2, 4.4, -1.0), 0.15, 0.08, 6)
	st_trunk.generate_normals()
	st_trunk.commit(mesh)
	mesh.surface_set_material(0, trunk_mat)

	var st_leaf: SurfaceTool = SurfaceTool.new()
	st_leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lobes: Array[Array] = [
		[Vector3(0.0, 5.2, 0.0), 2.15, 1.55],
		[Vector3(1.3, 4.4, 0.5), 1.45, 1.15],
		[Vector3(-1.1, 4.5, 0.7), 1.40, 1.10],
		[Vector3(-0.3, 4.6, -1.1), 1.50, 1.15],
		[Vector3(0.2, 6.4, 0.1), 1.25, 0.95],
	]
	for lb: Array in lobes:
		var c: Vector3 = lb[0] as Vector3
		var rx: float = float(lb[1])
		var ry: float = float(lb[2])
		_append_faceted_ellipsoid(st_leaf, c, rx, ry, rx)
	st_leaf.generate_normals()
	st_leaf.commit(mesh)
	mesh.surface_set_material(1, leaf_mat)
	return mesh


static func _build_acacia_tree_mesh(profile: BiomeVisualProfile) -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	var trunk_mat: StandardMaterial3D = StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.26, 0.19, 0.13)
	trunk_mat.roughness = 0.94
	var leaf_mat: StandardMaterial3D = StandardMaterial3D.new()
	leaf_mat.albedo_color = profile.tree_foliage_color
	leaf_mat.roughness = 0.86

	var st_trunk: SurfaceTool = SurfaceTool.new()
	st_trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_tapered_limb(st_trunk, Vector3(0.0, -0.6, 0.0), Vector3(0.15, 2.7, 0.05), 0.30, 0.18, 7)
	_append_tapered_limb(st_trunk, Vector3(0.12, 2.4, 0.04), Vector3(1.8, 4.2, 0.6), 0.14, 0.07, 6)
	_append_tapered_limb(st_trunk, Vector3(0.12, 2.4, 0.04), Vector3(-1.7, 4.1, 0.4), 0.14, 0.07, 6)
	_append_tapered_limb(st_trunk, Vector3(0.12, 2.4, 0.04), Vector3(0.1, 4.3, -1.6), 0.14, 0.07, 6)
	st_trunk.generate_normals()
	st_trunk.commit(mesh)
	mesh.surface_set_material(0, trunk_mat)

	# Characteristic wide flat-topped umbrella savannah acacia crown
	var st_leaf: SurfaceTool = SurfaceTool.new()
	st_leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_faceted_ellipsoid(st_leaf, Vector3(0.0, 4.55, 0.0), 3.6, 0.72, 3.2)
	_append_faceted_ellipsoid(st_leaf, Vector3(1.9, 4.35, 0.6), 2.1, 0.55, 1.8)
	_append_faceted_ellipsoid(st_leaf, Vector3(-1.8, 4.25, 0.4), 2.0, 0.52, 1.8)
	st_leaf.generate_normals()
	st_leaf.commit(mesh)
	mesh.surface_set_material(1, leaf_mat)
	return mesh


static func _append_faceted_ellipsoid(st: SurfaceTool, center: Vector3, rx: float, ry: float, rz: float) -> void:
	var segs: int = 8
	var top: Vector3 = center + Vector3(0.0, ry, 0.0)
	var bot: Vector3 = center + Vector3(0.0, -ry * 0.75, 0.0)
	var mid_h: float = ry * 0.18
	for i: int in range(segs):
		var a0: float = float(i) / float(segs) * TAU
		var a1: float = float(i + 1) / float(segs) * TAU
		var u0: Vector3 = center + Vector3(cos(a0) * rx * 0.82, mid_h + 0.18 * ry, sin(a0) * rz * 0.82)
		var u1: Vector3 = center + Vector3(cos(a1) * rx * 0.82, mid_h + 0.18 * ry, sin(a1) * rz * 0.82)
		var l0: Vector3 = center + Vector3(cos(a0) * rx, -mid_h, sin(a0) * rz)
		var l1: Vector3 = center + Vector3(cos(a1) * rx, -mid_h, sin(a1) * rz)
		_add_tri_uv(st, top, u1, u0, Vector2(0.5, 0), Vector2(1, 0.35), Vector2(0, 0.35))
		_add_tri_uv(st, u0, u1, l1, Vector2(0, 0.35), Vector2(1, 0.35), Vector2(1, 0.75))
		_add_tri_uv(st, u0, l1, l0, Vector2(0, 0.35), Vector2(1, 0.75), Vector2(0, 0.75))
		_add_tri_uv(st, l0, l1, bot, Vector2(0, 0.75), Vector2(1, 0.75), Vector2(0.5, 1))


static func _add_tri_uv(
	st: SurfaceTool,
	a: Vector3, b: Vector3, c: Vector3,
	uva: Vector2, uvb: Vector2, uvc: Vector2
) -> void:
	st.set_uv(uva)
	st.add_vertex(a)
	st.set_uv(uvb)
	st.add_vertex(b)
	st.set_uv(uvc)
	st.add_vertex(c)


static func _append_box(st: SurfaceTool, center: Vector3, size: Vector3) -> void:
	var h: Vector3 = size * 0.5
	var c: Vector3 = center
	var v000: Vector3 = c + Vector3(-h.x, -h.y, -h.z)
	var v001: Vector3 = c + Vector3(-h.x, -h.y,  h.z)
	var v010: Vector3 = c + Vector3(-h.x,  h.y, -h.z)
	var v011: Vector3 = c + Vector3(-h.x,  h.y,  h.z)
	var v100: Vector3 = c + Vector3( h.x, -h.y, -h.z)
	var v101: Vector3 = c + Vector3( h.x, -h.y,  h.z)
	var v110: Vector3 = c + Vector3( h.x,  h.y, -h.z)
	var v111: Vector3 = c + Vector3( h.x,  h.y,  h.z)
	var faces: Array[Array] = [
		[v001, v101, v111, v011], # +Z
		[v100, v000, v010, v110], # -Z
		[v101, v100, v110, v111], # +X
		[v000, v001, v011, v010], # -X
		[v011, v111, v110, v010], # +Y
		[v000, v100, v101, v001], # -Y
	]
	for f: Array in faces:
		_add_tri_uv(st, f[0] as Vector3, f[2] as Vector3, f[1] as Vector3, Vector2(0, 0), Vector2(1, 1), Vector2(1, 0))
		_add_tri_uv(st, f[0] as Vector3, f[3] as Vector3, f[2] as Vector3, Vector2(0, 0), Vector2(0, 1), Vector2(1, 1))
