class_name PbrMaterialFactory
extends Object

const TERRAIN_SHADER_PATH: String = "res://src/rendering/shaders/pbr_terrain.gdshader"
const WATER_SHADER_PATH: String = "res://src/rendering/shaders/water_surface.gdshader"
const BUILDING_WINDOW_PARALLAX_SHADER_PATH: String = "res://src/rendering/shaders/building_window_parallax.gdshader"
const CROWD_ANIM_SHADER_PATH: String = "res://src/rendering/shaders/crowd_pedestrian_anim.gdshader"
const PBR_BASE_DIR: String = "res://assets/textures/pbr"
const MIN_PBR_ALBEDO: float = 0.03
const MAX_PBR_ALBEDO: float = 0.85

static var _tex_cache: Dictionary = {}
static var _shared_biome_mats: Dictionary = {}


static func clear_caches() -> void:
	_tex_cache.clear()
	_shared_biome_mats.clear()


static func clamp_pbr_albedo(color: Color) -> Color:
	return Color(
		clampf(color.r, MIN_PBR_ALBEDO, MAX_PBR_ALBEDO),
		clampf(color.g, MIN_PBR_ALBEDO, MAX_PBR_ALBEDO),
		clampf(color.b, MIN_PBR_ALBEDO, MAX_PBR_ALBEDO),
		color.a
	)


static func _load_pbr_tex(folder: String, map_name: String) -> Texture2D:
	var path: String = "%s/%s/%s_%s.png" % [PBR_BASE_DIR, folder, folder, map_name]
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var tex: Texture2D = load(path) as Texture2D
		_tex_cache[path] = tex
		return tex
	return null


static func _bind_layer(mat: ShaderMaterial, prefix: String, folder: String) -> bool:
	var alb: Texture2D = _load_pbr_tex(folder, "albedo")
	var nrm: Texture2D = _load_pbr_tex(folder, "normal")
	var orm: Texture2D = _load_pbr_tex(folder, "orm")
	if alb != null:
		mat.set_shader_parameter(prefix + "_albedo_tex", alb)
	if nrm != null:
		mat.set_shader_parameter(prefix + "_normal_tex", nrm)
	if orm != null:
		mat.set_shader_parameter(prefix + "_orm_tex", orm)
	return alb != null


static func create_terrain_material(profile: BiomeVisualProfile, wetness: float = 0.0) -> ShaderMaterial:
	var shader: Shader = load(TERRAIN_SHADER_PATH) as Shader
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("road_albedo", clamp_pbr_albedo(profile.road_color))
	mat.set_shader_parameter("verge_albedo", clamp_pbr_albedo(profile.verge_color))
	mat.set_shader_parameter("terrain_albedo", clamp_pbr_albedo(profile.terrain_color))
	mat.set_shader_parameter("wetness", clampf(wetness, 0.0, 1.0))

	# Map each biome to its verified Poly Haven photogrammetry PBR texture layers
	var road_folder: String = "gravel"
	var verge_folder: String = "mud"
	var terrain_folder: String = "grass"
	var road_tint: Color = Color(1.06, 0.98, 0.88)
	var verge_tint: Color = Color(0.92, 0.90, 0.82)
	var terrain_tint: Color = Color(0.86, 0.96, 0.78)
	var rock_tint: Color = Color(0.88, 0.88, 0.86)

	match profile.biome_type:
		RallyEnums.BiomeType.ALPINE_PASS:
			road_folder = "tarmac"
			verge_folder = "gravel"
			terrain_folder = "grass"
			road_tint = Color(0.76, 0.78, 0.82)
			verge_tint = Color(0.82, 0.80, 0.74)
			terrain_tint = Color(0.62, 0.74, 0.54)
		RallyEnums.BiomeType.FOREST_GRAVEL:
			road_folder = "gravel"
			verge_folder = "mud"
			terrain_folder = "grass"
			road_tint = Color(0.96, 0.86, 0.74)
			verge_tint = Color(0.72, 0.66, 0.54)
			terrain_tint = Color(0.58, 0.72, 0.48)
		RallyEnums.BiomeType.DESERT_CANYON:
			road_folder = "sand"
			verge_folder = "sand"
			terrain_folder = "sand"
			road_tint = Color(0.90, 0.68, 0.46)
			verge_tint = Color(1.02, 0.80, 0.56)
			terrain_tint = Color(1.04, 0.82, 0.58)
			rock_tint = Color(0.96, 0.60, 0.38)
		RallyEnums.BiomeType.NORDIC_SNOW:
			road_folder = "snow"
			verge_folder = "snow"
			terrain_folder = "snow"
			road_tint = clamp_snow_albedo(Color(0.74, 0.80, 0.88))
			verge_tint = clamp_snow_albedo(Color(0.84, 0.88, 0.94))
			terrain_tint = clamp_snow_albedo(Color(0.86, 0.90, 0.96))
			rock_tint = Color(0.68, 0.74, 0.82)
		RallyEnums.BiomeType.VOLCANIC_ASH:
			road_folder = "volcanic"
			verge_folder = "volcanic"
			terrain_folder = "volcanic"
			road_tint = Color(0.72, 0.68, 0.69)
			verge_tint = Color(0.64, 0.60, 0.60)
			terrain_tint = Color(0.56, 0.52, 0.53)
			rock_tint = Color(0.49, 0.45, 0.47)
		RallyEnums.BiomeType.TROPICAL_RAINFOREST:
			road_folder = "mud"
			verge_folder = "mud"
			terrain_folder = "grass"
			road_tint = Color(0.72, 0.56, 0.42)
			verge_tint = Color(0.48, 0.56, 0.36)
			terrain_tint = Color(0.36, 0.62, 0.34)
			rock_tint = Color(0.56, 0.60, 0.52)
		RallyEnums.BiomeType.COASTAL_CLIFF:
			road_folder = "tarmac"
			verge_folder = "sand"
			terrain_folder = "grass"
			road_tint = Color(0.84, 0.85, 0.87)
			verge_tint = Color(0.92, 0.86, 0.72)
			terrain_tint = Color(0.62, 0.70, 0.50)
			rock_tint = Color(0.78, 0.76, 0.70)
		RallyEnums.BiomeType.AUTUMN_HIGHLAND:
			road_folder = "gravel"
			verge_folder = "autumn_leaves"
			terrain_folder = "autumn_leaves"
			road_tint = Color(0.90, 0.78, 0.64)
			verge_tint = Color(0.94, 0.68, 0.44)
			terrain_tint = Color(0.86, 0.58, 0.36)
			rock_tint = Color(0.64, 0.60, 0.56)
		RallyEnums.BiomeType.NIGHT_MOUNTAIN:
			road_folder = "tarmac"
			verge_folder = "gravel"
			terrain_folder = "rock"
			road_tint = Color(0.64, 0.66, 0.72)
			verge_tint = Color(0.58, 0.60, 0.66)
			terrain_tint = Color(0.46, 0.50, 0.58)
			rock_tint = Color(0.54, 0.58, 0.66)
		RallyEnums.BiomeType.SAVANNAH_DIRT:
			road_folder = "gravel"
			verge_folder = "sand"
			terrain_folder = "grass"
			road_tint = Color(0.92, 0.62, 0.40)
			verge_tint = Color(0.96, 0.78, 0.52)
			terrain_tint = Color(0.96, 0.84, 0.46)
			rock_tint = Color(0.76, 0.60, 0.44)
		RallyEnums.BiomeType.NEW_YORK_CITY:
			road_folder = "tarmac"
			verge_folder = "tarmac"
			terrain_folder = "rock"
			road_tint = Color(0.62, 0.64, 0.68)
			verge_tint = Color(0.84, 0.85, 0.86)
			terrain_tint = Color(0.56, 0.58, 0.62)
			rock_tint = Color(0.66, 0.68, 0.72)
		RallyEnums.BiomeType.DESERT_CITY:
			road_folder = "tarmac"
			verge_folder = "sand"
			terrain_folder = "sand"
			road_tint = Color(0.68, 0.66, 0.64)
			verge_tint = Color(1.00, 0.82, 0.58)
			terrain_tint = Color(1.04, 0.84, 0.60)
			rock_tint = Color(0.92, 0.66, 0.44)
		RallyEnums.BiomeType.RUSSIAN_CITY:
			road_folder = "tarmac"
			verge_folder = "snow"
			terrain_folder = "snow"
			road_tint = Color(0.62, 0.65, 0.72)
			verge_tint = clamp_snow_albedo(Color(0.74, 0.80, 0.88))
			terrain_tint = clamp_snow_albedo(Color(0.78, 0.83, 0.90))
			rock_tint = Color(0.66, 0.70, 0.78)

	var ok_road: bool = _bind_layer(mat, "road", road_folder)
	var ok_verge: bool = _bind_layer(mat, "verge", verge_folder)
	var ok_terrain: bool = _bind_layer(mat, "terrain", terrain_folder)
	_bind_layer(mat, "rock", "rock")

	mat.set_shader_parameter("road_tint", road_tint)
	mat.set_shader_parameter("verge_tint", verge_tint)
	mat.set_shader_parameter("terrain_tint", terrain_tint)
	mat.set_shader_parameter("rock_tint", rock_tint)
	var r_rough: float = 0.88
	var t_rough: float = 0.92
	match profile.biome_type:
		RallyEnums.BiomeType.ALPINE_PASS:
			r_rough = 0.72
			t_rough = 0.90
		RallyEnums.BiomeType.NORDIC_SNOW:
			r_rough = 0.66
			t_rough = 0.68
		RallyEnums.BiomeType.DESERT_CANYON:
			r_rough = 0.89
			t_rough = 0.90
	mat.set_shader_parameter("road_roughness", r_rough)
	mat.set_shader_parameter("terrain_roughness", t_rough)
	mat.set_shader_parameter("use_textures", 1.0 if (ok_road and ok_verge and ok_terrain) else 0.0)
	mat.set_shader_parameter("triplanar_sharpness", 4.5)
	mat.set_shader_parameter("macro_breakup_strength", 0.65)
	mat.set_shader_parameter("height_blend_depth", 0.14)
	var snow_alt: float = 999.0
	if profile.biome_type == RallyEnums.BiomeType.ALPINE_PASS:
		snow_alt = TerrainChunkBuilder.ALPINE_SNOWLINE_BASE_M
	elif profile.biome_type == RallyEnums.BiomeType.NIGHT_MOUNTAIN:
		snow_alt = TerrainChunkBuilder.ALPINE_SNOWLINE_BASE_M + 8.0
	mat.set_shader_parameter("snowline_altitude_m", snow_alt)
	mat.set_shader_parameter("snow_tint", clamp_snow_albedo(Color(0.75, 0.79, 0.86)))
	var paved_flag: float = 1.0 if road_folder == "tarmac" else 0.0
	var urban_flag: float = 1.0 if (
		profile.biome_type == RallyEnums.BiomeType.NEW_YORK_CITY
		or profile.biome_type == RallyEnums.BiomeType.DESERT_CITY
		or profile.biome_type == RallyEnums.BiomeType.RUSSIAN_CITY
	) else 0.0
	var yellow_center: float = 1.0 if profile.biome_type == RallyEnums.BiomeType.NEW_YORK_CITY else 0.0
	mat.set_shader_parameter("is_paved_road", paved_flag)
	mat.set_shader_parameter("is_urban_circuit", urban_flag)
	mat.set_shader_parameter("double_yellow_center", yellow_center)
	return mat


static func get_shared_terrain_material(profile: BiomeVisualProfile) -> ShaderMaterial:
	var key: int = int(profile.biome_type)
	if _shared_biome_mats.has(key):
		return _shared_biome_mats[key] as ShaderMaterial
	var mat: ShaderMaterial = create_terrain_material(profile, 0.0)
	_shared_biome_mats[key] = mat
	return mat


static func create_surface_pbr_material(surface_key: String) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	var folder: String = "gravel"
	var tint: Color = Color(0.95, 0.90, 0.84)
	var rough: float = 0.88
	var nrm_scale: float = 1.25
	var spec: float = 0.40
	var scale_uv: float = 0.24

	match surface_key.to_lower():
		"asphalt", "tarmac":
			folder = "tarmac"
			tint = Color(0.84, 0.85, 0.88)
			rough = 0.72
			nrm_scale = 1.0
			spec = 0.48
			scale_uv = 0.24
		"gravel":
			folder = "gravel"
			tint = Color(0.94, 0.86, 0.76)
			rough = 0.88
			nrm_scale = 1.35
			spec = 0.36
			scale_uv = 0.28
		"dirt":
			folder = "gravel"
			tint = Color(0.88, 0.68, 0.48)
			rough = 0.86
			nrm_scale = 1.25
			spec = 0.34
			scale_uv = 0.26
		"mud":
			folder = "mud"
			tint = Color(0.82, 0.74, 0.64)
			rough = 0.56
			nrm_scale = 1.45
			spec = 0.62
			scale_uv = 0.26
		"snow":
			folder = "snow"
			tint = Color(0.92, 0.95, 0.98)
			rough = 0.64
			nrm_scale = 1.05
			spec = 0.55
			scale_uv = 0.20
		"rock":
			folder = "rock"
			tint = Color(0.84, 0.82, 0.80)
			rough = 0.90
			nrm_scale = 1.50
			spec = 0.35
			scale_uv = 0.22
		"grass":
			folder = "grass"
			tint = Color(0.62, 0.74, 0.48)
			rough = 0.92
			nrm_scale = 1.30
			spec = 0.28
			scale_uv = 0.18
		"sand":
			folder = "sand"
			tint = Color(0.96, 0.80, 0.58)
			rough = 0.89
			nrm_scale = 1.20
			spec = 0.32
			scale_uv = 0.18
		"volcanic", "volcanic_ash":
			folder = "volcanic"
			tint = Color(0.56, 0.54, 0.56)
			rough = 0.91
			nrm_scale = 1.55
			spec = 0.38
			scale_uv = 0.24
		"autumn_leaves", "autumn":
			folder = "autumn_leaves"
			tint = Color(0.92, 0.72, 0.46)
			rough = 0.88
			nrm_scale = 1.38
			spec = 0.30
			scale_uv = 0.22

	mat.albedo_color = clamp_pbr_albedo(tint)
	mat.metallic = 0.0
	mat.metallic_specular = spec
	mat.roughness = rough
	var alb: Texture2D = _load_pbr_tex(folder, "albedo")
	var nrm: Texture2D = _load_pbr_tex(folder, "normal")
	var orm: Texture2D = _load_pbr_tex(folder, "orm")
	if alb != null:
		mat.albedo_texture = alb
	if nrm != null:
		mat.normal_enabled = true
		mat.normal_texture = nrm
		mat.normal_scale = nrm_scale
	if orm != null:
		mat.ao_enabled = true
		mat.ao_texture = orm
		mat.roughness_texture = orm
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(scale_uv, scale_uv, scale_uv)
	return mat


static func prewarm_biome(b_type: RallyEnums.BiomeType) -> void:
	var prof: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(b_type)
	get_shared_terrain_material(prof)
	EnvironmentPropMeshBuilder.get_tree_mesh(prof)
	EnvironmentPropMeshBuilder.get_rock_mesh(prof)
	EnvironmentPropMeshBuilder.get_shrub_mesh(prof)
	EnvironmentPropMeshBuilder.get_marker_mesh()


static var _prewarmed_shaders: Array[Shader] = []


## S6.2.2 — Shared gl_compatibility retroreflector material for chevrons, delineators & guardrail tabs.
static func create_retroreflector_material(color: Color, strength: float = 1.65, max_distance_m: float = 165.0) -> Material:
	var sh: Shader = load("res://src/rendering/shaders/retroreflector.gdshader") as Shader
	if sh != null:
		var sm: ShaderMaterial = ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("reflector_color", color)
		sm.set_shader_parameter("reflect_strength", strength)
		sm.set_shader_parameter("max_distance_m", max_distance_m)
		return sm
	var fallback: StandardMaterial3D = StandardMaterial3D.new()
	fallback.albedo_color = color
	fallback.emission_enabled = true
	fallback.emission = color
	fallback.emission_energy_multiplier = strength
	fallback.roughness = 0.22
	return fallback


static func prewarm_shaders() -> int:
	if not _prewarmed_shaders.is_empty():
		return _prewarmed_shaders.size()
	var paths: Array[String] = [
		"res://src/rendering/shaders/pbr_terrain.gdshader",
		"res://src/rendering/shaders/water_surface.gdshader",
		"res://src/rendering/shaders/building_window_parallax.gdshader",
		"res://src/rendering/shaders/crowd_pedestrian_anim.gdshader",
		"res://src/rendering/shaders/compat_hdri_reflection.gdshader",
		"res://src/rendering/shaders/foliage_wind.gdshader",
		"res://src/rendering/shaders/dynamic_rally_sky.gdshader",
		"res://src/rendering/shaders/speed_motion_blur.gdshader",
		"res://src/rendering/shaders/headlight_cone.gdshader",
		"res://src/rendering/shaders/retroreflector.gdshader",
		"res://src/rendering/shaders/desert_heat_shimmer.gdshader",
		"res://src/rendering/shaders/lod2_car_proxy.gdshader",
	]
	for p: String in paths:
		if ResourceLoader.exists(p):
			var sh: Shader = load(p) as Shader
			if sh != null:
				_prewarmed_shaders.append(sh)
	get_urban_facade_atlas()
	return _prewarmed_shaders.size()


static func create_water_material(preset: StringName = &"ocean") -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load(WATER_SHADER_PATH) as Shader
	var foam_safe: Color = clamp_snow_albedo(Color(0.76, 0.80, 0.84))
	mat.set_shader_parameter("foam_color", foam_safe)
	mat.set_shader_parameter("ice_color", clamp_snow_albedo(Color(0.72, 0.78, 0.84)))
	match preset:
		&"ocean":
			mat.set_shader_parameter("shallow_color", Color(0.08, 0.36, 0.40))
			mat.set_shader_parameter("deep_color", Color(0.03, 0.11, 0.24))
			mat.set_shader_parameter("wave_amplitude", 0.34)
			mat.set_shader_parameter("wave_frequency", 0.20)
			mat.set_shader_parameter("wave_speed", 1.25)
			mat.set_shader_parameter("foam_width", 0.28)
			mat.set_shader_parameter("ice_blend", 0.0)
			mat.set_shader_parameter("base_roughness", 0.06)
		&"river":
			mat.set_shader_parameter("shallow_color", Color(0.10, 0.28, 0.26))
			mat.set_shader_parameter("deep_color", Color(0.04, 0.13, 0.18))
			mat.set_shader_parameter("wave_amplitude", 0.14)
			mat.set_shader_parameter("wave_frequency", 0.42)
			mat.set_shader_parameter("wave_speed", 1.65)
			mat.set_shader_parameter("foam_width", 0.22)
			mat.set_shader_parameter("ice_blend", 0.0)
			mat.set_shader_parameter("base_roughness", 0.08)
		&"oasis":
			mat.set_shader_parameter("shallow_color", Color(0.10, 0.46, 0.44))
			mat.set_shader_parameter("deep_color", Color(0.04, 0.22, 0.30))
			mat.set_shader_parameter("sky_horizon_color", Color(0.82, 0.76, 0.66))
			mat.set_shader_parameter("wave_amplitude", 0.08)
			mat.set_shader_parameter("wave_frequency", 0.35)
			mat.set_shader_parameter("wave_speed", 0.65)
			mat.set_shader_parameter("foam_width", 0.14)
			mat.set_shader_parameter("ice_blend", 0.0)
			mat.set_shader_parameter("base_roughness", 0.05)
		&"frozen_river":
			mat.set_shader_parameter("shallow_color", Color(0.12, 0.20, 0.28))
			mat.set_shader_parameter("deep_color", Color(0.04, 0.09, 0.16))
			mat.set_shader_parameter("wave_amplitude", 0.05)
			mat.set_shader_parameter("wave_frequency", 0.30)
			mat.set_shader_parameter("wave_speed", 0.45)
			mat.set_shader_parameter("foam_width", 0.16)
			mat.set_shader_parameter("ice_blend", 0.85)
			mat.set_shader_parameter("base_roughness", 0.14)
		&"shallow_ford":
			mat.set_shader_parameter("shallow_color", Color(0.18, 0.26, 0.24))
			mat.set_shader_parameter("deep_color", Color(0.09, 0.16, 0.18))
			mat.set_shader_parameter("wave_amplitude", 0.06)
			mat.set_shader_parameter("wave_frequency", 0.65)
			mat.set_shader_parameter("wave_speed", 1.85)
			mat.set_shader_parameter("foam_width", 0.34)
			mat.set_shader_parameter("ice_blend", 0.0)
			mat.set_shader_parameter("base_roughness", 0.10)
	return mat


static func prewarm_all_biomes() -> void:
	for b_val: int in [
		RallyEnums.BiomeType.FOREST_GRAVEL,
		RallyEnums.BiomeType.ALPINE_PASS,
		RallyEnums.BiomeType.DESERT_CANYON,
		RallyEnums.BiomeType.NORDIC_SNOW,
	]:
		prewarm_biome(b_val as RallyEnums.BiomeType)


static func get_panel_gap_normal_map() -> ImageTexture:
	var cache_key: String = "__vehicle_panel_gap_nrm_256"
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as ImageTexture
	var sz: int = 256
	var img: Image = Image.create(sz, sz, true, Image.FORMAT_RGB8)
	img.fill(Color(0.5, 0.5, 1.0))
	for y: int in range(sz):
		for x: int in range(sz):
			var nx: float = 0.0
			var ny: float = 0.0
			var dx: int = x % 128
			var dy: int = y % 128
			if dx == 0:
				nx = -0.58
			elif dx == 1:
				nx = 0.58
			elif dx == 64 and y > 40 and y < 216:
				nx = -0.28
			elif dx == 65 and y > 40 and y < 216:
				nx = 0.28
			if dy == 0:
				ny = -0.52
			elif dy == 1:
				ny = 0.52
			var fx: int = x - 196
			var fy: int = y - 84
			var r_sq: int = fx * fx + fy * fy
			if r_sq >= 196 and r_sq <= 256:
				var len_f: float = maxf(sqrt(float(r_sq)), 1.0)
				nx = (float(fx) / len_f) * 0.42
				ny = (float(fy) / len_f) * 0.42
			img.set_pixel(x, y, Color(clampf(0.5 + nx * 0.5, 0.0, 1.0), clampf(0.5 + ny * 0.5, 0.0, 1.0), 1.0))
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[cache_key] = tex
	return tex


static func create_vehicle_paint_material(
	base_color: Color,
	metallic: float = 0.62,
	roughness: float = 0.22,
	clearcoat: float = 0.96
) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = clamp_pbr_albedo(base_color)
	mat.metallic = clampf(metallic, 0.0, 1.0)
	mat.metallic_specular = 0.72
	mat.roughness = clampf(roughness, 0.05, 0.95)
	mat.clearcoat_enabled = clearcoat > 0.01
	mat.clearcoat = clampf(clearcoat, 0.0, 1.0)
	mat.clearcoat_roughness = 0.035
	mat.rim_enabled = clearcoat > 0.5
	mat.rim = 0.22
	mat.rim_tint = 0.40
	var flake_nrm: Texture2D = _get_metallic_flake_normal()
	if flake_nrm != null and metallic > 0.25:
		mat.normal_enabled = true
		mat.normal_texture = flake_nrm
		mat.normal_scale = 0.20
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(10.0, 10.0, 10.0)
	else:
		mat.normal_enabled = true
		mat.normal_texture = get_panel_gap_normal_map()
		mat.normal_scale = 0.26
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(0.55, 0.55, 0.55)
	return mat


static func create_carbon_fiber_material() -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.93, 0.96)
	mat.metallic = 0.38
	mat.metallic_specular = 0.68
	mat.roughness = 0.28
	mat.clearcoat_enabled = true
	mat.clearcoat = 0.92
	mat.clearcoat_roughness = 0.06
	var weave_tex: Texture2D = _get_carbon_weave_texture()
	if weave_tex != null:
		mat.albedo_texture = weave_tex
		mat.normal_enabled = true
		mat.normal_texture = _get_metallic_flake_normal()
		mat.normal_scale = 0.12
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(8.0, 8.0, 8.0)
	return mat


static func _get_metallic_flake_normal() -> Texture2D:
	var key: String = "__metallic_flake_nrm"
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var img: Image = Image.create(64, 64, false, Image.FORMAT_RGB8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42071
	for y: int in range(64):
		for x: int in range(64):
			var nx: float = rng.randf_range(0.42, 0.58)
			var ny: float = rng.randf_range(0.42, 0.58)
			img.set_pixel(x, y, Color(nx, ny, 0.96))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func _get_carbon_weave_texture() -> Texture2D:
	var key: String = "__carbon_weave_alb"
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var img: Image = Image.create(32, 32, false, Image.FORMAT_RGB8)
	for y: int in range(32):
		for x: int in range(32):
			# 2x2 diagonal twill motorsport carbon weave pattern
			var cell: int = ((x / 4) + (y / 4)) % 4
			var sub: int = (x + y) % 4
			var shade: float = 0.085 if cell < 2 else 0.038
			if sub == 0:
				shade *= 1.18
			img.set_pixel(x, y, Color(shade, shade * 1.03, shade * 1.08))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func create_tyre_rubber_material() -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = clamp_pbr_albedo(Color(0.06, 0.06, 0.065))
	mat.metallic = 0.0
	mat.metallic_specular = 0.32
	mat.roughness = 0.88
	return mat


static func create_automotive_glass_material(tint_alpha: float = 0.42) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	# S5.1.2: Transparent tinted safety glass (fixes opaque pitch-black windshields)
	mat.albedo_color = Color(0.14, 0.22, 0.30, clampf(tint_alpha, 0.24, 0.72))
	mat.metallic = 0.28
	mat.metallic_specular = 0.96
	mat.roughness = 0.05
	mat.clearcoat_enabled = true
	mat.clearcoat = 1.0
	mat.clearcoat_roughness = 0.02
	mat.rim_enabled = true
	mat.rim = 0.58
	mat.rim_tint = 0.42
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	return mat


static func create_matte_plastic_material(base_color: Color = Color(0.055, 0.058, 0.065)) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = clamp_pbr_albedo(base_color)
	mat.metallic = 0.0
	mat.metallic_specular = 0.42
	mat.roughness = 0.64
	mat.clearcoat_enabled = false
	var flake_nrm: Texture2D = _get_metallic_flake_normal()
	if flake_nrm != null:
		mat.normal_enabled = true
		mat.normal_texture = flake_nrm
		mat.normal_scale = 0.08
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(12.0, 12.0, 12.0)
	return mat


static func create_brushed_metal_material(
	base_color: Color = Color(0.82, 0.84, 0.86),
	roughness: float = 0.22
) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = clamp_pbr_albedo(base_color)
	mat.metallic = 0.94
	mat.metallic_specular = 0.84
	mat.roughness = clampf(roughness, 0.08, 0.65)
	mat.clearcoat_enabled = false
	var flake_nrm: Texture2D = _get_metallic_flake_normal()
	if flake_nrm != null:
		mat.normal_enabled = true
		mat.normal_texture = flake_nrm
		mat.normal_scale = 0.05
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(14.0, 14.0, 14.0)
	return mat


static func create_vulcanized_rubber_material(base_color: Color = Color(0.055, 0.058, 0.062)) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = clamp_pbr_albedo(base_color)
	mat.metallic = 0.0
	mat.metallic_specular = 0.28
	mat.roughness = 0.86
	mat.clearcoat_enabled = false
	var flake_nrm: Texture2D = _get_metallic_flake_normal()
	if flake_nrm != null:
		mat.normal_enabled = true
		mat.normal_texture = flake_nrm
		mat.normal_scale = 0.14
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(16.0, 16.0, 16.0)
	return mat


static func get_surface_dirt_color(surface_type: RallyEnums.SurfaceType) -> Color:
	match surface_type:
		RallyEnums.SurfaceType.MUD:
			return Color(0.24, 0.17, 0.11)
		RallyEnums.SurfaceType.SAND:
			return Color(0.62, 0.46, 0.30)
		RallyEnums.SurfaceType.SNOW, RallyEnums.SurfaceType.ICE:
			return clamp_snow_albedo(Color(0.76, 0.82, 0.88))
		RallyEnums.SurfaceType.SLUSH:
			return clamp_snow_albedo(Color(0.56, 0.58, 0.60))
		RallyEnums.SurfaceType.DIRT:
			return Color(0.46, 0.34, 0.22)
		RallyEnums.SurfaceType.VOLCANIC_ASH:
			return Color(0.18, 0.17, 0.19)
		RallyEnums.SurfaceType.GRASS:
			return Color(0.28, 0.26, 0.18)
		RallyEnums.SurfaceType.TARMAC, RallyEnums.SurfaceType.WET_TARMAC:
			return Color(0.22, 0.21, 0.22) # Brake dust / rubber marbling
		RallyEnums.SurfaceType.SHALLOW_WATER:
			return Color(0.32, 0.28, 0.22)
		_:
			return Color(0.42, 0.34, 0.24) # Gravel dust


static func get_edge_wear_grime_texture() -> Texture2D:
	var key: String = "__edge_wear_grime_tex"
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var sz: int = 128
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = 90317
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 4
	noise.frequency = 0.08
	for y: int in range(sz):
		for x: int in range(sz):
			var n: float = noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var speck: float = maxf(0.0, noise.get_noise_2d(float(x) * 3.1 + 17.0, float(y) * 3.1 - 11.0))
			# Subtle rust/primer edge chips mixed with neutral dust grime
			var is_chip: float = smoothstep(0.62, 0.80, n + speck * 0.35)
			var base_col: Color = Color(0.56, 0.48, 0.38).lerp(Color(0.36, 0.18, 0.11), is_chip * 0.55)
			var alpha: float = clampf(smoothstep(0.28, 0.78, n) * 0.72 + is_chip * 0.28, 0.0, 1.0)
			img.set_pixel(x, y, Color(base_col.r, base_col.g, base_col.b, alpha))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func create_anodized_metal_material(
	base_color: Color = Color(0.84, 0.14, 0.10)
) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = clamp_pbr_albedo(base_color)
	mat.metallic = 0.78
	mat.metallic_specular = 0.70
	mat.roughness = 0.28
	mat.clearcoat_enabled = false
	return mat


static func _get_urban_facade_texture(palette_key: String, base_col: Color) -> Texture2D:
	var cache_key: String = "urban_tex::%s::%s" % [palette_key, base_col.to_html(false)]
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as Texture2D
	var w: int = 128
	var h: int = 128
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var is_glass: bool = (palette_key == "glass")
	var frame_col: Color = base_col.darkened(0.32) if is_glass else base_col.darkened(0.18)
	var pane_a: Color = base_col.lightened(0.06) if is_glass else base_col.lightened(0.04)
	var pane_b: Color = base_col.darkened(0.08) if is_glass else base_col.darkened(0.05)
	var cols: int = 4
	var rows: int = 4
	var cw: int = w / cols
	var ch: int = h / rows
	for y: int in range(h):
		var ry: int = y % ch
		var row_i: int = y / ch
		for x: int in range(w):
			var rx: int = x % cw
			var col_i: int = x / cw
			if is_glass:
				var is_mullion: bool = (rx < 2 or rx >= cw - 1 or ry < 3 or ry >= ch - 1)
				if is_mullion:
					img.set_pixel(x, y, frame_col)
				else:
					var tint: float = float((col_i * 7 + row_i * 13) % 5) * 0.04
					var c: Color = pane_a.lerp(pane_b, float(ry) / float(ch) * 0.65).lightened(tint * 0.5)
					img.set_pixel(x, y, c)
			else:
				var is_band: bool = (ry < 2)
				var is_joint: bool = (rx < 1 and (row_i % 2 == 0)) or (rx == cw / 2 and (row_i % 2 == 1))
				if is_band or is_joint:
					img.set_pixel(x, y, frame_col)
				else:
					var c2: Color = pane_a.lerp(pane_b, float((col_i + row_i) % 2) * 0.4)
					img.set_pixel(x, y, c2)
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[cache_key] = tex
	return tex


static var _preferred_atlas_res: int = 512


static func set_preferred_atlas_resolution(resolution_px: int) -> void:
	_preferred_atlas_res = clampi(resolution_px, 512, 2048)


static func get_preferred_atlas_resolution() -> int:
	return _preferred_atlas_res


## Consolidated mipmapped urban facade & prop atlas (S3.1.1: 1024x1024 Desktop High/Ultra, 512x512 Mobile/Baseline):
## Quadrants: [0,0] curtain-wall glass w/ blinds, [1,0] weathered brick/ashlar masonry,
##            [0,1] brushed riveted steel trim, [1,1] concrete sidewalk pavers & limestone joints.
static func get_urban_facade_atlas(resolution_px: int = -1) -> ImageTexture:
	var target_res: int = resolution_px if resolution_px > 0 else _preferred_atlas_res
	var sz: int = 1024 if target_res >= 1024 else 512
	var cache_key: String = "__urban_facade_atlas_%d" % sz
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as ImageTexture
	var half: int = sz / 2
	var sc: int = sz / 512
	var img: Image = Image.create(sz, sz, true, Image.FORMAT_RGB8)
	for y: int in range(sz):
		var qy: int = 0 if y < half else 1
		var ly: int = y % half
		for x: int in range(sz):
			var qx: int = 0 if x < half else 1
			var lx: int = x % half
			var col: Color
			if qx == 0 and qy == 0:
				# Quadrant 0,0: Curtain-wall glass panes with mullions, recessed sills & subtle blind bands
				var cw: int = 32 * sc
				var ch: int = 44 * sc
				var rx: int = lx % cw
				var ry: int = ly % ch
				if rx < 3 * sc or ry < 4 * sc:
					var frame_v: float = 0.22 + (0.04 if ry == 3 * sc else 0.0)
					col = Color(frame_v, frame_v + 0.025, frame_v + 0.065)
				else:
					var grad: float = clampf(float(ry) / float(ch), 0.0, 1.0)
					var cell_h: int = (lx / cw) * 17 + (ly / ch) * 31
					var cell_v: float = float(cell_h % 5) * 0.022
					var sill_ao: float = 0.86 if ry > ch - 5 * sc else 1.0
					var blind_h: float = 0.25 + float(cell_h % 3) * 0.14
					col = Color(0.54 + cell_v, 0.65 + cell_v, 0.77 + cell_v).lerp(Color(0.32, 0.40, 0.52), grad * 0.48)
					if grad < blind_h and (cell_h % 2 == 0):
						var slat: float = 0.94 if (ry % (3 * sc) == 0) else 1.0
						col = col.lerp(Color(0.68, 0.69, 0.66), 0.32) * slat
					col *= sill_ao
			elif qx == 1 and qy == 0:
				# Quadrant 1,0: Weathered running-bond brick / ashlar masonry with mortar & rain streaks
				var bw: int = 32 * sc
				var bh: int = 16 * sc
				var row_i: int = ly / bh
				var rx2: int = (lx + (row_i % 2) * (bw / 2)) % bw
				var ry2: int = ly % bh
				var col_i: int = (lx + (row_i % 2) * (bw / 2)) / bw
				if ry2 < 2 * sc or rx2 < 2 * sc:
					var mg: float = 0.54 + float((lx * 7 + ly * 13) % 5) * 0.015
					col = Color(mg, mg * 0.99, mg * 0.96)
				else:
					var brick_h: int = (col_i * 19 + row_i * 37) % 11
					var tone: float = 0.79 + float(brick_h) * 0.016
					var streak: float = 1.0 - 0.06 * float((lx / (4 * sc)) % 3 == 0 and ly > half / 2)
					var grit: float = 0.97 + float((lx * 11 + ly * 23) % 5) * 0.012
					var v_final: float = clampf(tone * streak * grit, 0.56, 0.94)
					col = Color(v_final, v_final * 0.985, v_final * 0.965)
			elif qx == 0 and qy == 1:
				# Quadrant 0,1: Brushed dark architectural metal panels with seams & rivets
				var panel_seam: bool = (lx % (64 * sc) < 2 * sc) or (ly % (64 * sc) < 2 * sc)
				if panel_seam:
					col = Color(0.46, 0.48, 0.51)
				else:
					var streak2: float = 0.70 + float((ly * 17 + (lx / (8 * sc)) * 3) % 7) * 0.022
					var rvx: int = lx % (64 * sc)
					var rvy: int = ly % (64 * sc)
					var rivet: bool = (rvx > 4 * sc and rvx < 7 * sc) and ((rvy > 4 * sc and rvy < 7 * sc) or (rvy > 56 * sc and rvy < 59 * sc))
					if rivet:
						streak2 *= 1.12
					col = Color(streak2, streak2 * 1.01, streak2 * 1.03)
			else:
				# Quadrant 1,1: Precast concrete sidewalk pavers with expansion joints & fine aggregate
				var pw: int = 64 * sc
				var px_p: int = lx % pw
				var py_p: int = ly % pw
				if px_p < 2 * sc or py_p < 2 * sc:
					col = Color(0.50, 0.50, 0.49)
				else:
					var slab_v: float = float(((lx / pw) * 13 + (ly / pw) * 7) % 4) * 0.02
					var bevel: float = 0.91 if (px_p < 4 * sc or py_p < 4 * sc or px_p > pw - 3 * sc or py_p > pw - 3 * sc) else 1.0
					var grain: float = 0.84 + slab_v + float((lx * 13 + ly * 29) % 7) * 0.012
					var gv: float = grain * bevel
					col = Color(gv, gv, gv * 0.985)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[cache_key] = tex
	return tex


## S3.1.1 — Matching tangent-space normal atlas for brick mortar, window mullions, steel seams & paver joints.
static func get_urban_facade_normal_atlas(resolution_px: int = -1) -> ImageTexture:
	var target_res: int = resolution_px if resolution_px > 0 else _preferred_atlas_res
	var sz: int = 1024 if target_res >= 1024 else 512
	var cache_key: String = "__urban_facade_nrm_atlas_%d" % sz
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as ImageTexture
	var half: int = sz / 2
	var sc: int = sz / 512
	var img: Image = Image.create(sz, sz, true, Image.FORMAT_RGB8)
	for y: int in range(sz):
		var qy: int = 0 if y < half else 1
		var ly: int = y % half
		for x: int in range(sz):
			var qx: int = 0 if x < half else 1
			var lx: int = x % half
			var nx: float = 0.0
			var ny: float = 0.0
			if qx == 0 and qy == 0:
				var cw: int = 32 * sc
				var ch: int = 44 * sc
				var rx: int = lx % cw
				var ry: int = ly % ch
				if rx == 3 * sc:
					nx = 0.48
				elif rx == cw - 1:
					nx = -0.48
				if ry == 4 * sc:
					ny = 0.48
				elif ry == ch - 1:
					ny = -0.48
			elif qx == 1 and qy == 0:
				var bw: int = 32 * sc
				var bh: int = 16 * sc
				var row_i: int = ly / bh
				var rx2: int = (lx + (row_i % 2) * (bw / 2)) % bw
				var ry2: int = ly % bh
				if rx2 == 2 * sc:
					nx = 0.56
				elif rx2 == bw - 1:
					nx = -0.56
				if ry2 == 2 * sc:
					ny = 0.56
				elif ry2 == bh - 1:
					ny = -0.56
			elif qx == 0 and qy == 1:
				var sp: int = 64 * sc
				if lx % sp == 2 * sc:
					nx = 0.36
				elif lx % sp == sp - 1:
					nx = -0.36
				if ly % sp == 2 * sc:
					ny = 0.36
				elif ly % sp == sp - 1:
					ny = -0.36
			else:
				var pw: int = 64 * sc
				var px_p: int = lx % pw
				var py_p: int = ly % pw
				if px_p == 2 * sc:
					nx = 0.52
				elif px_p == pw - 1:
					nx = -0.52
				if py_p == 2 * sc:
					ny = 0.52
				elif py_p == pw - 1:
					ny = -0.52
			img.set_pixel(x, y, Color(clampf(0.5 + nx * 0.5, 0.0, 1.0), clampf(0.5 + ny * 0.5, 0.0, 1.0), 1.0))
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[cache_key] = tex
	return tex


static func _u_hash2(ix: int, iy: int) -> float:
	var n: int = (ix * 374761393 + iy * 668265263) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0


static func _u_vnoise(x: float, y: float) -> float:
	var ix: int = int(floor(x))
	var iy: int = int(floor(y))
	var fx: float = x - float(ix)
	var fy: float = y - float(iy)
	var ux: float = fx * fx * (3.0 - 2.0 * fx)
	var uy: float = fy * fy * (3.0 - 2.0 * fy)
	var a: float = _u_hash2(ix, iy)
	var b: float = _u_hash2(ix + 1, iy)
	var c: float = _u_hash2(ix, iy + 1)
	var d: float = _u_hash2(ix + 1, iy + 1)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uy)


## S3.1.1 — Dedicated procedural detail maps for urban asphalt cracks, winter salt curbs & desert sandstone.
static func get_urban_surface_detail_texture(variant: StringName, resolution_px: int = -1) -> ImageTexture:
	var target_res: int = resolution_px if resolution_px > 0 else _preferred_atlas_res
	var sz: int = 1024 if target_res >= 1024 else 512
	var cache_key: String = "__urban_detail_%s_%d" % [String(variant), sz]
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as ImageTexture
	var img: Image = Image.create(sz, sz, true, Image.FORMAT_RGB8)
	var sc: float = float(sz) / 512.0
	for y: int in range(sz):
		var fy: float = float(y) / sc
		for x: int in range(sz):
			var fx: float = float(x) / sc
			var col: Color
			if variant == &"salt_curb_slush":
				var joint: bool = (int(fx) % 128 < 3)
				var salt_band: float = clampf(1.0 - (float(y) / float(sz)) * 2.2, 0.0, 1.0)
				var mott: float = _u_vnoise(fx * 0.045, fy * 0.045) * 0.65 + _u_vnoise(fx * 0.14, fy * 0.14) * 0.35
				var grit: float = _u_hash2(x, y) * 0.06 - 0.03
				var base_v: float = clampf((0.52 if not joint else 0.34) + grit, 0.25, 0.65)
				var base_c: Color = Color(base_v, base_v + 0.02, base_v + 0.05)
				var salt_c: Color = clamp_snow_albedo(Color(0.75, 0.78, 0.84))
				col = base_c.lerp(salt_c, clampf(salt_band * smoothstep(0.28, 0.78, mott), 0.0, 0.88))
			elif variant == &"tar_asphalt_cracks":
				var agg: float = 0.20 + _u_hash2(x, y) * 0.09 + _u_vnoise(fx * 0.06, fy * 0.06) * 0.06
				var w: float = _u_vnoise(fx * 0.018, fy * 0.018) * 18.0 + _u_vnoise(fx * 0.05, fy * 0.05) * 6.0
				var c1: float = absf(_u_vnoise((fx + w) * 0.014, (fy - w) * 0.014) - 0.50)
				var c2: float = absf(_u_vnoise((fx - w * 0.6) * 0.021 + 11.3, (fy + w * 0.4) * 0.021) - 0.50)
				var is_tar: bool = (c1 < 0.0085 or c2 < 0.0075)
				var v_t: float = 0.09 if is_tar else agg
				col = Color(v_t, v_t * 1.01, v_t * 1.03)
			elif variant == &"concrete_pavers":
				var pw_s: int = int(64.0 * sc)
				var px_s: int = x % maxi(pw_s, 1)
				var py_s: int = y % maxi(pw_s, 1)
				if px_s < int(2.0 * sc) or py_s < int(2.0 * sc):
					col = Color(0.42, 0.42, 0.41)
				else:
					var si_x: int = x / maxi(pw_s, 1)
					var si_y: int = y / maxi(pw_s, 1)
					var slab_t: float = 0.68 + _u_hash2(si_x, si_y) * 0.09
					var agg_g: float = _u_vnoise(fx * 0.09, fy * 0.09) * 0.06 - 0.03 + _u_hash2(x, y) * 0.03
					var bevel_s: float = 0.92 if (px_s < int(4.0 * sc) or py_s < int(4.0 * sc)) else 1.0
					var cv: float = clampf((slab_t + agg_g) * bevel_s, 0.40, 0.80)
					col = Color(cv, cv, cv * 0.98)
			else: # &"sandstone_block"
				var bw: int = int(64.0 * sc)
				var bh: int = int(32.0 * sc)
				var ri: int = y / maxi(bh, 1)
				var ci: int = (x + (ri % 2) * (bw / 2)) / maxi(bw, 1)
				var rx: int = (x + (ri % 2) * (bw / 2)) % maxi(bw, 1)
				var ry: int = y % maxi(bh, 1)
				if rx < int(2.0 * sc) or ry < int(2.0 * sc):
					var m: float = 0.48 + _u_hash2(x, y) * 0.06
					col = Color(m * 1.02, m * 0.84, m * 0.60)
				else:
					var blk: float = 0.72 + _u_hash2(ci, ri) * 0.14
					var grain: float = _u_vnoise(fx * 0.08, fy * 0.12) * 0.09 - 0.045 + _u_hash2(x, y) * 0.04
					var pit: float = blk + grain
					col = Color(clampf(pit * 1.02, 0.42, 0.84), clampf(pit * 0.85, 0.36, 0.76), clampf(pit * 0.63, 0.26, 0.60))
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[cache_key] = tex
	return tex


static func create_hdri_reflection_material(
	base_color: Color,
	metallic: float = 0.45,
	roughness: float = 0.14,
	reflection_strength: float = 0.65,
	hdri_tex: Texture2D = null
) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load("res://src/rendering/shaders/compat_hdri_reflection.gdshader") as Shader
	mat.set_shader_parameter("albedo_color", clamp_pbr_albedo(base_color))
	mat.set_shader_parameter("metallic_val", clampf(metallic, 0.0, 1.0))
	mat.set_shader_parameter("roughness_val", clampf(roughness, 0.04, 1.0))
	mat.set_shader_parameter("reflection_strength", clampf(reflection_strength, 0.0, 1.5))
	var tex: Texture2D = hdri_tex
	if tex == null and ResourceLoader.exists("res://assets/hdri/sky_clear_day.hdr"):
		tex = load("res://assets/hdri/sky_clear_day.hdr") as Texture2D
	if tex != null:
		mat.set_shader_parameter("hdri_panorama", tex)
		mat.set_shader_parameter("use_hdri_tex", 1.0)
	else:
		mat.set_shader_parameter("use_hdri_tex", 0.0)
	return mat


## S2.1.3 / EC-18 — Clearcoat automotive paint shader with bounded rocker/diffuser/wheel-well grime & wetness.
static func create_vehicle_clearcoat_wear_shader_material(
	base_color: Color,
	metallic: float = 0.62,
	roughness: float = 0.22,
	clearcoat: float = 0.96,
	hdri_tex: Texture2D = null
) -> ShaderMaterial:
	var mat: ShaderMaterial = create_hdri_reflection_material(base_color, metallic, roughness, 0.42, hdri_tex)
	mat.set_shader_parameter("clearcoat_val", clampf(clearcoat, 0.0, 1.0))
	mat.set_shader_parameter("dirt_wear", 0.0)
	mat.set_shader_parameter("edge_wear", 0.0)
	mat.set_shader_parameter("wetness_sheen", 0.0)
	mat.set_shader_parameter("dirt_tint", Color(0.42, 0.34, 0.24, 1.0))
	return mat


## Deterministic mirror of compat_hdri_reflection.gdshader compute_bounded_wear_mask() zone envelope.
static func compute_localized_wear_weight(local_pos: Vector3) -> float:
	var rocker: float = 1.0 - smoothstep(0.14, 0.48, local_pos.y)
	var rear_band: float = smoothstep(1.10, 1.92, local_pos.z) * (1.0 - smoothstep(0.30, 0.74, local_pos.y))
	var f_well: float = exp(-pow(absf(local_pos.z - (-1.28)) / 0.56, 2.0)) * (1.0 - smoothstep(0.22, 0.60, local_pos.y))
	var r_well: float = exp(-pow(absf(local_pos.z - 1.28) / 0.58, 2.0)) * (1.0 - smoothstep(0.24, 0.64, local_pos.y))
	var base_zone: float = clampf(maxf(maxf(rocker * 0.92, rear_band * 0.95), maxf(f_well, r_well) * 0.90), 0.0, 1.0)
	var roof_clean: float = 1.0 - smoothstep(0.76, 0.90, local_pos.y)
	return clampf(base_zone * roof_clean, 0.0, 1.0)


static func update_vehicle_wear_mask(
	mat: ShaderMaterial,
	dirt_wear: float,
	edge_wear: float,
	dirt_tint: Color,
	wetness_sheen: float = 0.0
) -> void:
	if mat == null:
		return
	mat.set_shader_parameter("dirt_wear", clampf(dirt_wear, 0.0, 1.0))
	mat.set_shader_parameter("edge_wear", clampf(edge_wear, 0.0, 1.0))
	mat.set_shader_parameter("dirt_tint", clamp_pbr_albedo(dirt_tint))
	mat.set_shader_parameter("wetness_sheen", clampf(wetness_sheen, 0.0, 1.0))


## S2.1.4 — Consolidated 128x128 mipmapped LOD2 outer-grid rally car proxy atlas:
##   V [0.00..0.25]: Neutral paint panel shading + subtle door/hood seams
##   V [0.25..0.50]: Tinted windshield/side glass gradient + dark pillar borders
##   V [0.50..0.75]: Left half tyre rubber tread; right half alloy wheel-spoke rosette
##   V [0.75..1.00]: Left half headlight projector optics; right half multi-segment LED taillight
static func get_lod2_proxy_atlas_texture() -> ImageTexture:
	var cache_key: String = "__lod2_car_proxy_atlas_128"
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as ImageTexture
	var sz: int = 128
	var img: Image = Image.create(sz, sz, true, Image.FORMAT_RGB8)
	for y: int in range(sz):
		var v: float = (float(y) + 0.5) / float(sz)
		for x: int in range(sz):
			var u: float = (float(x) + 0.5) / float(sz)
			var col: Color = Color(0.85, 0.85, 0.85)
			if v < 0.25:
				var lv: float = v / 0.25
				var shade: float = lerpf(0.84, 1.00, clampf(lv, 0.0, 1.0))
				# Subtle horizontal beltline shadow crease (no harsh plaid grid)
				if absf(lv - 0.56) < 0.022:
					shade *= 0.92
				col = Color(shade, shade, shade)
			elif v < 0.50:
				var lv: float = (v - 0.25) / 0.25
				var border: bool = (u < 0.06 or u > 0.94 or lv < 0.08 or lv > 0.92)
				if border:
					col = Color(0.28, 0.32, 0.38)
				else:
					var g: float = lerpf(0.68, 1.08, 1.0 - lv)
					col = Color(g * 0.88, g * 0.96, g)
			elif v < 0.75:
				var lv: float = (v - 0.50) / 0.25
				if u < 0.5:
					# Matte rubber tyre tread + dark carbon weave bars
					var lug: float = 0.5 + 0.5 * sin(u * 120.0 + lv * 24.0)
					var tr: float = lerpf(0.055, 0.115, lug)
					col = Color(tr, tr, tr * 1.03)
				else:
					# Wheel side face: dark tyre sidewall wrapping silver 8-spoke alloy hub
					var dx: float = (u - 0.75) * 4.0
					var dy: float = (lv - 0.5) * 2.0
					var r: float = sqrt(dx * dx + dy * dy)
					if r > 0.62:
						col = Color(0.075, 0.075, 0.082)
					elif r > 0.54:
						col = Color(0.56, 0.58, 0.62)
					elif r < 0.14:
						col = Color(0.20, 0.22, 0.25)
					else:
						var ang: float = atan2(dy, dx)
						var spoke: float = 0.5 + 0.5 * cos(ang * 8.0)
						var v_s: float = 0.72 if spoke > 0.38 else 0.12
						col = Color(v_s, v_s * 1.02, v_s * 1.05)
			else:
				var lv: float = (v - 0.75) / 0.25
				if u < 0.5:
					var p: float = 0.72 + 0.28 * sin(u * 18.0)
					col = Color(p, p * 0.98, p * 0.92)
				else:
					var seg: float = 0.55 if (absf(lv - 0.5) < 0.10 or int(u * 24.0) % 4 == 0) else 1.0
					col = Color(seg, seg * 0.65, seg * 0.60)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[cache_key] = tex
	return tex


static func create_lod2_car_proxy_material(body_color: Color) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load("res://src/rendering/shaders/lod2_car_proxy.gdshader") as Shader
	mat.set_shader_parameter("body_color", clamp_pbr_albedo(body_color))
	mat.set_shader_parameter("headlight_energy", 0.45)
	mat.set_shader_parameter("brake_energy", 0.35)
	mat.set_shader_parameter("proxy_atlas", get_lod2_proxy_atlas_texture())
	return mat


static func create_crowd_material(cheer_intensity: float = 0.75) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load(CROWD_ANIM_SHADER_PATH) as Shader
	mat.set_shader_parameter("cheer_intensity", clampf(cheer_intensity, 0.0, 1.5))
	mat.set_shader_parameter("anim_speed", 2.6)
	mat.set_shader_parameter("roughness_val", 0.82)
	return mat


static func create_building_window_parallax_material(
	glass_tint: Color = Color(0.18, 0.28, 0.38),
	night_emission: float = 0.32,
	room_size_m: Vector2 = Vector2(3.2, 3.6)
) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load(BUILDING_WINDOW_PARALLAX_SHADER_PATH) as Shader
	mat.set_shader_parameter("glass_tint", clamp_pbr_albedo(glass_tint))
	mat.set_shader_parameter("night_emission_strength", clampf(night_emission, 0.0, 2.5))
	mat.set_shader_parameter("room_size_m", room_size_m)
	return mat


static func get_leaf_cluster_card_texture(kind: StringName = &"maple") -> ImageTexture:
	var cache_key: String = "__leaf_card_%s" % String(kind)
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as ImageTexture
	var sz: int = 128
	var img: Image = Image.create(sz, sz, true, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var is_palm: bool = (kind == &"palm")
	for y: int in range(sz):
		var v: float = float(y) / float(sz - 1)
		for x: int in range(sz):
			var u: float = float(x) / float(sz - 1)
			if is_palm:
				# Pinnate palm frond with central rachis & serrated leaflets
				var dist_mid: float = absf(v - 0.5) * 2.0
				var env: float = sin(clampf(u, 0.0, 1.0) * PI)
				var leaflet: float = 0.5 + 0.5 * sin(u * 68.0 - dist_mid * 6.0)
				if dist_mid < env * (0.45 + 0.52 * leaflet):
					var shade: float = clampf(0.68 + 0.28 * (1.0 - dist_mid) + 0.12 * leaflet, 0.45, 1.0)
					img.set_pixel(x, y, Color(shade * 0.88, shade, shade * 0.78, 1.0))
			else:
				# Clustered organic deciduous/birch leaf sprig silhouette (zero blocky boxes or icospheres)
				var dx: float = (u - 0.5) * 2.0
				var dy: float = (v - 0.5) * 2.0
				var r: float = sqrt(dx * dx + dy * dy)
				var ang: float = atan2(dy, dx)
				var lobes: float = 0.64 + 0.22 * sin(ang * 5.0 + 0.6) + 0.12 * cos(ang * 9.0 - 0.4)
				var leaf_holes: float = sin(u * 26.0 + v * 14.0) * cos(v * 24.0 - u * 12.0)
				if r < lobes and (r < 0.34 or leaf_holes > -0.35):
					var grad: float = clampf(0.62 + 0.34 * (1.0 - v) + 0.10 * leaf_holes, 0.42, 1.0)
					img.set_pixel(x, y, Color(grad * 0.94, grad, grad * 0.92, 1.0))
	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[cache_key] = tex
	return tex


static func create_foliage_card_material(tint: Color, kind: StringName = &"maple") -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load("res://src/rendering/shaders/foliage_wind.gdshader") as Shader
	var safe_tint: Color = clamp_snow_albedo(tint) if kind == &"birch" else clamp_pbr_albedo(tint)
	mat.set_shader_parameter("albedo_tex", get_leaf_cluster_card_texture(kind))
	mat.set_shader_parameter("albedo_tint", safe_tint)
	mat.set_shader_parameter("alpha_scissor", 0.42)
	mat.set_shader_parameter("roughness_val", 0.84)
	mat.set_shader_parameter("wind_strength", 0.14)
	mat.set_shader_parameter("wind_speed", 1.55)
	mat.set_shader_parameter("sway_base_y", 1.2)
	mat.set_shader_parameter("sway_height", 5.5)
	return mat


static func get_ground_foliage_card_texture(kind: StringName = &"grass_wildflower") -> ImageTexture:
	var cache_key: String = "__ground_foliage_%s" % String(kind)
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as ImageTexture
	var sz: int = 128
	var img: Image = Image.create(sz, sz, true, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var is_desert: bool = (kind == &"desert_scrub")
	var is_autumn: bool = (kind == &"autumn_leaves")
	var is_snow: bool = (kind == &"snow_scrub")

	# Draw 11 organic fanning grass/scrub blades + optional meadow wildflowers / autumn leaves
	var blade_count: int = 9 if is_desert else 13
	for bi: int in range(blade_count):
		var frac: float = float(bi) / float(blade_count - 1)
		var base_x: float = 0.16 + frac * 0.68
		var lean: float = (frac - 0.5) * (0.42 if is_desert else 0.34)
		var max_h: float = 0.58 + 0.34 * sin(frac * PI + float(bi % 3) * 0.4)
		var half_w_base: float = 0.022 if is_desert else 0.032
		for py: int in range(sz):
			var v: float = 1.0 - float(py) / float(sz - 1) # 0 at bottom, 1 at top
			if v > max_h:
				continue
			var t: float = v / maxf(max_h, 0.01)
			var cx: float = base_x + lean * t * t
			var hw: float = half_w_base * (1.0 - t * 0.85)
			var x_min: int = maxi(int(floor((cx - hw) * float(sz - 1))), 0)
			var x_max: int = mini(int(ceil((cx + hw) * float(sz - 1))), sz - 1)
			var shade: float = clampf(0.46 + 0.50 * t, 0.35, 1.0)
			var col: Color
			if is_desert:
				col = Color(shade * 0.78, shade * 0.72, shade * 0.46, 1.0)
			elif is_autumn:
				col = Color(shade * 0.92, shade * 0.54, shade * 0.24, 1.0) if (bi % 2 == 0) else Color(shade * 0.76, shade * 0.32, shade * 0.18, 1.0)
			elif is_snow:
				col = Color(shade * 0.68, shade * 0.74, shade * 0.76, 1.0)
			else:
				col = Color(shade * 0.66, shade * 0.88, shade * 0.44, 1.0)
			for px: int in range(x_min, x_max + 1):
				img.set_pixel(px, py, col)

	# Scatter tiny wildflower blossoms on meadow grass / fallen leaves on autumn tufts
	if not is_desert and not is_snow:
		var dots: Array[Vector2] = [Vector2(0.28, 0.62), Vector2(0.52, 0.76), Vector2(0.70, 0.58), Vector2(0.40, 0.48)]
		for di: int in range(dots.size()):
			var dc: Vector2 = dots[di]
			var fcol: Color = Color(0.95, 0.78, 0.22, 1.0) if (di % 2 == 0) else Color(0.92, 0.90, 0.86, 1.0)
			if is_autumn:
				fcol = Color(0.86, 0.34, 0.14, 1.0)
			var cx_i: int = int(dc.x * float(sz - 1))
			var cy_i: int = int((1.0 - dc.y) * float(sz - 1))
			for oy: int in range(-3, 4):
				for ox: int in range(-3, 4):
					if ox * ox + oy * oy <= 9:
						var px2: int = clampi(cx_i + ox, 0, sz - 1)
						var py2: int = clampi(cy_i + oy, 0, sz - 1)
						img.set_pixel(px2, py2, fcol)

	img.generate_mipmaps()
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[cache_key] = tex
	return tex


static func create_ground_foliage_card_material(tint: Color, kind: StringName = &"grass_wildflower") -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load("res://src/rendering/shaders/foliage_wind.gdshader") as Shader
	var safe_tint: Color = clamp_snow_albedo(tint) if kind == &"snow_scrub" else clamp_pbr_albedo(tint)
	mat.set_shader_parameter("albedo_tex", get_ground_foliage_card_texture(kind))
	mat.set_shader_parameter("albedo_tint", safe_tint)
	mat.set_shader_parameter("alpha_scissor", 0.38)
	mat.set_shader_parameter("roughness_val", 0.88)
	mat.set_shader_parameter("wind_strength", 0.16)
	mat.set_shader_parameter("wind_speed", 1.75)
	mat.set_shader_parameter("sway_base_y", 0.0)
	mat.set_shader_parameter("sway_height", 0.85)
	return mat


static func clamp_snow_albedo(c: Color) -> Color:
	# S1.2.1: Enforce snow albedo <= 0.78 linear with cool blue sky fill so white-clip stays < 3%
	var lin: Color = c.srgb_to_linear()
	lin.r = clampf(lin.r, 0.04, 0.72)
	lin.g = clampf(lin.g, 0.05, 0.75)
	lin.b = clampf(lin.b, 0.06, 0.78)
	return lin.linear_to_srgb()


static func upgrade_glb_materials(node: Node, asset_id: String = "") -> void:
	var is_urban_asset: bool = (
		asset_id.begins_with("bldg_nyc_")
		or asset_id.begins_with("bldg_desert_")
		or asset_id.begins_with("bldg_russian_")
		or asset_id.begins_with("bridge_nyc_")
		or asset_id == "bldg_grandstand_01"
		or asset_id == "bldg_service_garage_01"
		or asset_id == "bldg_timing_tower_01"
	)
	var mi: MeshInstance3D = node as MeshInstance3D
	if mi != null and mi.mesh != null:
		var surf_cnt: int = mi.mesh.get_surface_count()
		for s_idx: int in range(surf_cnt):
			var src_mat: Material = mi.get_active_material(s_idx)
			var std: StandardMaterial3D = src_mat as StandardMaterial3D
			if std == null or std.albedo_texture != null:
				continue
			var cache_key: String = "glb_pbr::%s::%s::%s" % [str(is_urban_asset), std.resource_name, std.albedo_color.to_html(false)]
			if _shared_biome_mats.has(cache_key):
				mi.set_surface_override_material(s_idx, _shared_biome_mats[cache_key] as Material)
				continue
			var lname_pre: String = std.resource_name.to_lower()
			if lname_pre.contains("foliagecard") or (asset_id.begins_with("prop_tree_") and lname_pre.contains("foliage")):
				var f_kind: StringName = &"palm" if (lname_pre.contains("palm") or asset_id.contains("palm")) else (&"birch" if (lname_pre.contains("birch") or asset_id.contains("birch")) else &"maple")
				var f_mat: ShaderMaterial = create_foliage_card_material(std.albedo_color, f_kind)
				_shared_biome_mats[cache_key] = f_mat
				mi.set_surface_override_material(s_idx, f_mat)
				continue
			if is_urban_asset and (lname_pre.contains("glass") or lname_pre.contains("window")):
				var w_tint: Color = clamp_pbr_albedo(std.albedo_color).lerp(Color(0.20, 0.30, 0.42), 0.40)
				var p_mat: ShaderMaterial = create_building_window_parallax_material(w_tint, 0.30)
				_shared_biome_mats[cache_key] = p_mat
				mi.set_surface_override_material(s_idx, p_mat)
				continue
			var up: StandardMaterial3D = std.duplicate() as StandardMaterial3D
			up.albedo_color = clamp_pbr_albedo(std.albedo_color)
			up.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			up.vertex_color_use_as_albedo = true
			var lname: String = std.resource_name.to_lower()
			if lname.contains("gold") or lname.contains("brass") or lname.contains("spire") or lname.contains("dome"):
				up.roughness = 0.24
				up.metallic = 0.88
				up.metallic_specular = 0.85
			elif lname.contains("glass") or lname.contains("window"):
				# Crisp mipmapped curtain-wall glass from consolidated atlas — zero Moire stipple
				up.emission_enabled = false
				up.roughness = 0.14
				up.metallic = 0.68
				up.metallic_specular = 0.88
				up.albedo_color = up.albedo_color.lerp(Color(0.24, 0.34, 0.48), 0.45)
				if is_urban_asset:
					up.albedo_texture = get_urban_facade_atlas()
					up.uv1_triplanar = true
					up.uv1_scale = Vector3(0.08, 0.08, 0.08)
					up.uv1_offset = Vector3(0.0, 0.0, 0.0)
			elif lname.contains("steel") or lname.contains("metal") or lname.contains("hardware") or lname.contains("crossarm"):
				up.roughness = clampf(up.roughness, 0.30, 0.48)
				up.metallic = maxf(up.metallic, 0.80)
				if is_urban_asset:
					up.albedo_texture = get_urban_facade_atlas()
					up.uv1_triplanar = true
					up.uv1_scale = Vector3(0.08, 0.08, 0.08)
					up.uv1_offset = Vector3(0.0, 0.5, 0.0)
			elif is_urban_asset:
				# ADR-004 + S3.1.1: Clean geometric brick/mortar/paver atlas + matching normal map (zero noisy gravel stipple!).
				up.roughness = clampf(up.roughness, 0.68, 0.88)
				up.metallic = 0.04
				up.metallic_specular = 0.36
				up.ao_enabled = false
				up.albedo_texture = get_urban_facade_atlas()
				up.normal_enabled = true
				up.normal_texture = get_urban_facade_normal_atlas()
				up.normal_scale = 0.58
				up.uv1_triplanar = true
				up.uv1_scale = Vector3(0.07, 0.07, 0.07)
				up.uv1_offset = Vector3(0.5, 0.0, 0.0)
			elif lname.contains("snow"):
				var sn_nrm: Texture2D = _load_pbr_tex("snow", "normal")
				var sn_orm: Texture2D = _load_pbr_tex("snow", "orm")
				if sn_nrm != null:
					up.normal_enabled = true
					up.normal_texture = sn_nrm
					up.normal_scale = 0.48
					up.uv1_triplanar = true
					up.uv1_scale = Vector3(0.35, 0.35, 0.35)
				if sn_orm != null:
					up.ao_enabled = true
					up.ao_texture = sn_orm
					up.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
					up.ao_light_affect = 0.45
					up.roughness_texture = sn_orm
					up.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
				up.roughness = 0.88
			elif lname.contains("concrete") or lname.contains("stone") or lname.contains("adobe") or lname.contains("rock") or lname.contains("plinth"):
				var rk_nrm: Texture2D = _load_pbr_tex("gravel", "normal")
				var rk_orm: Texture2D = _load_pbr_tex("gravel", "orm")
				if rk_nrm != null:
					up.normal_enabled = true
					up.normal_texture = rk_nrm
					up.normal_scale = 0.62
					up.uv1_triplanar = true
					up.uv1_scale = Vector3(0.28, 0.28, 0.28)
				if rk_orm != null:
					up.ao_enabled = true
					up.ao_texture = rk_orm
					up.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
					up.ao_light_affect = 0.60
					up.roughness_texture = rk_orm
					up.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
				up.roughness = 0.90
			elif lname.contains("wood") or lname.contains("timber") or lname.contains("falu") or lname.contains("pergola"):
				var wd_nrm: Texture2D = _load_pbr_tex("mud", "normal")
				var wd_orm: Texture2D = _load_pbr_tex("mud", "orm")
				if wd_nrm != null:
					up.normal_enabled = true
					up.normal_texture = wd_nrm
					up.normal_scale = 0.42
					up.uv1_triplanar = true
					up.uv1_scale = Vector3(0.45, 0.45, 0.45)
				if wd_orm != null:
					up.ao_enabled = true
					up.ao_texture = wd_orm
					up.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
					up.ao_light_affect = 0.50
					up.roughness_texture = wd_orm
					up.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
				up.roughness = 0.84
			_shared_biome_mats[cache_key] = up
			mi.set_surface_override_material(s_idx, up)
	for child: Node in node.get_children():
		upgrade_glb_materials(child, asset_id)
