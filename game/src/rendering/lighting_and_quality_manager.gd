class_name LightingAndQualityManager
extends Node

signal quality_tier_changed(tier: RallyEnums.QualityTier)

var active_profile: GraphicsQualityProfile = GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH)


func apply_quality_tier(
	tier: RallyEnums.QualityTier,
	world_env: WorldEnvironment = null,
	sun_light: DirectionalLight3D = null,
	viewport: Viewport = null,
	hdri_panorama: Texture2D = null
) -> GraphicsQualityProfile:
	var profile: GraphicsQualityProfile = GraphicsQualityProfile.create_for_tier(tier)
	return apply_profile(profile, world_env, sun_light, viewport, hdri_panorama)


func apply_profile(
	profile: GraphicsQualityProfile,
	world_env: WorldEnvironment = null,
	sun_light: DirectionalLight3D = null,
	viewport: Viewport = null,
	hdri_panorama: Texture2D = null
) -> GraphicsQualityProfile:
	active_profile = profile

	if world_env != null:
		if world_env.environment == null:
			world_env.environment = Environment.new()
		configure_environment(world_env.environment, active_profile, hdri_panorama)

	if sun_light != null:
		configure_sun_light(sun_light, active_profile)

	if viewport != null:
		var render_method: String = RenderingServer.get_current_rendering_method()
		viewport.scaling_3d_scale = active_profile.resolution_scale
		viewport.msaa_3d = active_profile.msaa_3d
		viewport.use_debanding = active_profile.use_debanding
		viewport.texture_mipmap_bias = active_profile.texture_mip_bias
		if active_profile.anisotropy_level >= 4:
			viewport.anisotropic_filtering_level = Viewport.ANISOTROPY_16X
		elif active_profile.anisotropy_level == 3:
			viewport.anisotropic_filtering_level = Viewport.ANISOTROPY_8X
		else:
			viewport.anisotropic_filtering_level = Viewport.ANISOTROPY_4X
		PbrMaterialFactory.set_preferred_atlas_resolution(active_profile.atlas_resolution)
		if render_method == "gl_compatibility":
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			viewport.use_taa = false
		else:
			viewport.screen_space_aa = active_profile.screen_space_aa
			viewport.use_taa = active_profile.use_taa and render_method != "mobile"
		if render_method != "dummy":
			RenderingServer.directional_shadow_atlas_set_size(active_profile.shadow_map_size, true)
			match active_profile.tier:
				RallyEnums.QualityTier.LOW:
					viewport.positional_shadow_atlas_size = 512
					RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
				RallyEnums.QualityTier.MEDIUM:
					viewport.positional_shadow_atlas_size = 1024
					RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
				RallyEnums.QualityTier.HIGH:
					viewport.positional_shadow_atlas_size = 2048
					RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
				_:
					viewport.positional_shadow_atlas_size = 2048
					RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)

	quality_tier_changed.emit(active_profile.tier)
	return active_profile


const DEFAULT_DAY_HDRI: String = "res://assets/hdri/day_clear.hdr"
const DYNAMIC_SKY_SHADER: String = "res://src/rendering/shaders/dynamic_rally_sky.gdshader"

static func configure_environment(
	env: Environment,
	profile: GraphicsQualityProfile,
	hdri_panorama: Texture2D = null
) -> void:
	env.background_mode = Environment.BG_SKY
	var sky: Sky = env.sky if env.sky != null else Sky.new()
	var tex: Texture2D = hdri_panorama
	if tex == null and ResourceLoader.exists(DEFAULT_DAY_HDRI):
		tex = load(DEFAULT_DAY_HDRI) as Texture2D

	if ResourceLoader.exists(DYNAMIC_SKY_SHADER):
		var sky_shader_mat: ShaderMaterial = ShaderMaterial.new()
		sky_shader_mat.shader = load(DYNAMIC_SKY_SHADER) as Shader
		sky_shader_mat.set_shader_parameter("use_panorama", 1.0 if tex != null else 0.0)
		if tex != null:
			sky_shader_mat.set_shader_parameter("panorama_tex", tex)
		sky_shader_mat.set_shader_parameter("energy_multiplier", 1.10)
		sky.sky_material = sky_shader_mat
	elif tex != null:
		var pano: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
		pano.panorama = tex
		pano.energy_multiplier = 1.10
		sky.sky_material = pano
	else:
		var proc_sky: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
		proc_sky.sky_top_color = Color(0.16, 0.34, 0.62)
		proc_sky.sky_horizon_color = Color(0.64, 0.75, 0.86)
		proc_sky.ground_horizon_color = Color(0.36, 0.34, 0.30)
		proc_sky.sun_angle_max = 28.0
		sky.sky_material = proc_sky
	env.sky = sky

	# Physical Sky IBL & reflections for clearcoat paint, glass, and wet surfaces
	match profile.tier:
		RallyEnums.QualityTier.LOW:
			sky.radiance_size = Sky.RADIANCE_SIZE_128
			sky.process_mode = Sky.PROCESS_MODE_AUTOMATIC
		RallyEnums.QualityTier.ULTRA:
			sky.radiance_size = Sky.RADIANCE_SIZE_512
			sky.process_mode = Sky.PROCESS_MODE_QUALITY
		_:
			sky.radiance_size = Sky.RADIANCE_SIZE_256
			sky.process_mode = Sky.PROCESS_MODE_AUTOMATIC

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.92
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# ACES Filmic tonemapping & calibrated physical exposure + cinematic color grading (S1.2.1 / ADR-0002)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.96
	env.tonemap_white = 6.5
	apply_cinematic_color_grading(env, 1.0, 1.06, 1.08)

	# Tier-gated post-processing & GI (Forward+-only features guarded against OpenGL3/Compatibility & Mobile)
	var is_forward_plus: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	env.ssao_enabled = profile.ssao_enabled and is_forward_plus
	env.ssao_radius = 1.65
	env.ssao_intensity = 1.60
	env.ssao_power = 1.35
	env.ssao_detail = 0.65
	env.ssao_light_affect = 0.25
	env.ssil_enabled = profile.ssil_enabled and is_forward_plus
	env.ssr_enabled = profile.ssr_enabled and is_forward_plus
	if env.ssr_enabled:
		env.ssr_max_steps = 48
		env.ssr_fade_in = 0.15
		env.ssr_fade_out = 2.0
		env.ssr_depth_tolerance = 0.25
	env.sdfgi_enabled = profile.sdfgi_enabled and is_forward_plus
	env.glow_enabled = profile.glow_enabled
	env.glow_intensity = 0.28
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.25

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.72, 0.79, 0.88)
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.30
	env.fog_aerial_perspective = 0.48
	env.fog_sky_affect = 0.10
	env.fog_height = -6.0
	env.fog_height_density = 0.004
	env.fog_density = 0.00068
	var allow_volumetric: bool = profile.volumetric_fog_enabled and RenderingServer.get_current_rendering_method() != "gl_compatibility"
	env.volumetric_fog_enabled = allow_volumetric
	if allow_volumetric:
		env.volumetric_fog_density = 0.0028 * profile.volumetric_fog_density_scale
		env.volumetric_fog_anisotropy = 0.58
		env.volumetric_fog_length = 140.0
		env.volumetric_fog_ambient_inject = 0.35
	else:
		env.fog_density = 0.00072


static func configure_sun_light(sun: DirectionalLight3D, profile: GraphicsQualityProfile) -> void:
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = profile.directional_shadow_max_distance
	match profile.directional_shadow_splits:
		2:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			sun.directional_shadow_split_1 = 0.22
		_:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			# Front-load shadow texel density tightly around player car, AI pack, curbs, and building bases (S1.2.2)
			if profile.tier == RallyEnums.QualityTier.ULTRA:
				sun.directional_shadow_split_1 = 0.055
				sun.directional_shadow_split_2 = 0.17
				sun.directional_shadow_split_3 = 0.44
			else:
				sun.directional_shadow_split_1 = 0.065
				sun.directional_shadow_split_2 = 0.19
				sun.directional_shadow_split_3 = 0.46
	sun.directional_shadow_blend_splits = profile.tier != RallyEnums.QualityTier.LOW
	sun.directional_shadow_fade_start = 0.86
	sun.directional_shadow_pancake_size = 24.0
	sun.shadow_bias = 0.018
	sun.shadow_normal_bias = 0.90
	match profile.tier:
		RallyEnums.QualityTier.LOW:
			sun.shadow_blur = 0.75
		RallyEnums.QualityTier.MEDIUM:
			sun.shadow_blur = 1.05
		RallyEnums.QualityTier.HIGH:
			sun.shadow_blur = 1.35
		_:
			sun.shadow_blur = 1.55


static var _filmic_lut_tex: GradientTexture1D

static func apply_cinematic_color_grading(
	env: Environment,
	brightness: float = 1.0,
	contrast: float = 1.06,
	saturation: float = 1.08
) -> void:
	if env == null:
		return
	if _filmic_lut_tex == null:
		var g: Gradient = Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.14, 0.50, 0.84, 1.0])
		g.colors = PackedColorArray([
			Color(0.012, 0.014, 0.018), # Rich deep blacks without crushing detail
			Color(0.115, 0.118, 0.125), # Clean shadow lift
			Color(0.500, 0.498, 0.496), # Neutral natural midtones
			Color(0.865, 0.858, 0.848), # Soft highlight roll-off
			Color(0.992, 0.986, 0.978), # Subtle warm filmic white point
		])
		_filmic_lut_tex = GradientTexture1D.new()
		_filmic_lut_tex.width = 256
		_filmic_lut_tex.gradient = g
	env.adjustment_enabled = true
	env.adjustment_brightness = clampf(brightness, 0.85, 1.18)
	env.adjustment_contrast = clampf(contrast, 0.92, 1.22)
	env.adjustment_saturation = clampf(saturation, 0.72, 1.22)
	env.adjustment_color_correction = _filmic_lut_tex


static func create_vehicle_reflection_probe(
	box_size: Vector3 = Vector3(18.0, 8.0, 18.0),
	update_mode: ReflectionProbe.UpdateMode = ReflectionProbe.UPDATE_ONCE
) -> ReflectionProbe:
	var probe: ReflectionProbe = ReflectionProbe.new()
	probe.name = "VehicleReflectionProbe"
	probe.size = box_size
	probe.position = Vector3(0.0, 1.8, 0.0)
	probe.update_mode = update_mode
	probe.box_projection = true
	probe.interior = false
	probe.enable_shadows = false
	probe.intensity = 1.0
	probe.max_distance = 140.0
	probe.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
	return probe
