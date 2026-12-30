extends RefCounted


func test_quality_tiers_match_adr_budgets() -> String:
	var low: GraphicsQualityProfile = GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.LOW)
	var med: GraphicsQualityProfile = GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.MEDIUM)
	var high: GraphicsQualityProfile = GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH)
	var ultra: GraphicsQualityProfile = GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.ULTRA)

	if low.volumetric_fog_enabled or low.ssao_enabled or low.sdfgi_enabled:
		return "LOW tier must disable volumetric fog, SSAO, and SDFGI"
	if not (low.max_draw_calls_budget < med.max_draw_calls_budget and med.max_draw_calls_budget < high.max_draw_calls_budget and high.max_draw_calls_budget < ultra.max_draw_calls_budget):
		return "Draw-call budgets must scale monotonically across tiers"
	if not (low.vram_budget_mb < med.vram_budget_mb and med.vram_budget_mb < high.vram_budget_mb and high.vram_budget_mb < ultra.vram_budget_mb):
		return "VRAM budgets must scale monotonically across tiers"
	if not ultra.sdfgi_enabled or not ultra.ssil_enabled or ultra.shadow_map_size != 4096:
		return "ULTRA tier missing expected high-end rendering features"
	return ""


func test_pbr_terrain_shader_and_material_clamping() -> String:
	var profile: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.FOREST_GRAVEL)
	var mat: ShaderMaterial = PbrMaterialFactory.create_terrain_material(profile, 0.65)
	if mat.shader == null:
		return "PBR terrain shader failed to load"
	if not is_equal_approx(float(mat.get_shader_parameter("wetness")), 0.65):
		return "Wetness shader parameter not set properly"
	if float(mat.get_shader_parameter("use_textures")) < 0.99 or mat.get_shader_parameter("road_albedo_tex") == null:
		return "PBR terrain material failed to bind Poly Haven road/verge/terrain textures"

	var clamped: Color = PbrMaterialFactory.clamp_pbr_albedo(Color(1.0, 0.0, 0.99))
	if clamped.r > 0.851 or clamped.g < 0.029:
		return "PBR albedo luminance clamping failed: %s" % str(clamped)

	var paint: StandardMaterial3D = PbrMaterialFactory.create_vehicle_paint_material(Color(0.95, 0.1, 0.1))
	if not paint.clearcoat_enabled or paint.albedo_color.r > 0.851:
		return "Vehicle clearcoat paint material misconfigured"
	return ""


func test_lighting_manager_configures_aces_and_tiers() -> String:
	var env: Environment = Environment.new()
	var sun: DirectionalLight3D = DirectionalLight3D.new()

	var low_p: GraphicsQualityProfile = GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.LOW)
	LightingAndQualityManager.configure_environment(env, low_p)
	LightingAndQualityManager.configure_sun_light(sun, low_p)

	if env.tonemap_mode != Environment.TONE_MAPPER_ACES:
		sun.free()
		return "Expected ACES Filmic tonemapping"
	if env.volumetric_fog_enabled or not env.fog_enabled:
		sun.free()
		return "LOW tier should use distance fog fallback instead of volumetric fog"
	if sun.directional_shadow_mode != DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS:
		sun.free()
		return "LOW tier should use 2 shadow splits"

	var high_p: GraphicsQualityProfile = GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH)
	LightingAndQualityManager.configure_environment(env, high_p)
	LightingAndQualityManager.configure_sun_light(sun, high_p)
	var is_fp: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	var ok_high: bool = (
		(env.volumetric_fog_enabled if is_fp else env.fog_enabled)
		and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		and sun.directional_shadow_blend_splits
		and sun.directional_shadow_split_1 < sun.directional_shadow_split_2
		and sun.directional_shadow_split_2 < sun.directional_shadow_split_3
		and sun.directional_shadow_fade_start >= 0.75
	)
	sun.free()
	if not ok_high:
		return "HIGH tier failed to configure volumetric fog and calibrated 4-split PSSM cascades"
	return ""


func test_reflection_probe_and_sky_radiance_scaling() -> String:
	var env: Environment = Environment.new()
	LightingAndQualityManager.configure_environment(env, GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.LOW))
	if env.sky == null or env.sky.radiance_size != Sky.RADIANCE_SIZE_128:
		return "LOW tier should use RADIANCE_SIZE_128 for mobile reflection budget"

	LightingAndQualityManager.configure_environment(env, GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH))
	if env.sky.radiance_size != Sky.RADIANCE_SIZE_256 or env.reflected_light_source != Environment.REFLECTION_SOURCE_SKY:
		return "HIGH tier should use RADIANCE_SIZE_256 with SKY reflection source"

	var is_fp_u: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	LightingAndQualityManager.configure_environment(env, GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.ULTRA))
	if env.sky.radiance_size != Sky.RADIANCE_SIZE_512 or (is_fp_u and (not env.ssr_enabled or env.ssr_max_steps < 32)):
		return "ULTRA tier should use RADIANCE_SIZE_512 and calibrated SSR (when Forward+)"

	var probe: ReflectionProbe = LightingAndQualityManager.create_vehicle_reflection_probe(Vector3(20.0, 8.0, 20.0))
	var ok_probe: bool = probe.box_projection and not probe.enable_shadows and probe.update_mode == ReflectionProbe.UPDATE_ONCE and probe.size == Vector3(20.0, 8.0, 20.0)
	probe.free()
	if not ok_probe:
		return "Vehicle ReflectionProbe helper returned unexpected configuration"
	return ""


func test_speed_motion_blur_and_aa_scaling() -> String:
	var rig: RallyCameraRig = RallyCameraRig.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 10.0
	for _i: int in range(20):
		rig.update_camera(Transform3D.IDENTITY, tel, 0.05)
	var blur_slow: float = rig.speed_blur_strength

	tel.speed_mps = 48.0
	for _i: int in range(25):
		rig.update_camera(Transform3D.IDENTITY, tel, 0.05)
	var blur_fast: float = rig.speed_blur_strength
	var has_shader: bool = rig._blur_mat != null and rig._blur_mat.shader != null
	rig.free()

	if not has_shader:
		return "speed_motion_blur.gdshader failed to load on RallyCameraRig"
	if blur_slow > 0.02 or blur_fast < 0.55:
		return "Speed motion blur scaling invalid (slow=%.2f, fast=%.2f)" % [blur_slow, blur_fast]
	return ""


func test_cinematic_color_grading_helper_and_clamping() -> String:
	var env: Environment = Environment.new()
	LightingAndQualityManager.apply_cinematic_color_grading(env, 1.5, 1.8, 0.1)
	if not env.adjustment_enabled:
		return "Color grading must enable environment adjustment"
	if env.adjustment_brightness > 1.181 or env.adjustment_contrast > 1.221 or env.adjustment_saturation < 0.719:
		return "Color grading clamping failed (b=%.2f, c=%.2f, s=%.2f)" % [
			env.adjustment_brightness, env.adjustment_contrast, env.adjustment_saturation
		]
	return ""


func test_surface_pbr_materials_gravel_dirt_mud_asphalt() -> String:
	var m_gravel: StandardMaterial3D = PbrMaterialFactory.create_surface_pbr_material("gravel")
	var m_dirt: StandardMaterial3D = PbrMaterialFactory.create_surface_pbr_material("dirt")
	var m_mud: StandardMaterial3D = PbrMaterialFactory.create_surface_pbr_material("mud")
	var m_asphalt: StandardMaterial3D = PbrMaterialFactory.create_surface_pbr_material("asphalt")

	for pair: Array in [["gravel", m_gravel], ["dirt", m_dirt], ["mud", m_mud], ["asphalt", m_asphalt]]:
		var m: StandardMaterial3D = pair[1] as StandardMaterial3D
		if m.albedo_texture == null or not m.normal_enabled or not m.ao_enabled or m.roughness_texture == null:
			return "Surface PBR material '%s' missing albedo/normal/AO/roughness maps" % str(pair[0])
	if not (m_mud.roughness < m_asphalt.roughness and m_asphalt.roughness < m_dirt.roughness and m_dirt.roughness <= m_gravel.roughness):
		return "Expected physical roughness ordering mud < asphalt < dirt <= gravel (got %.2f, %.2f, %.2f, %.2f)" % [
			m_mud.roughness, m_asphalt.roughness, m_dirt.roughness, m_gravel.roughness
		]
	return ""


func test_surface_pbr_materials_snow_rock_grass_sand() -> String:
	for s_key: String in ["snow", "rock", "grass", "sand"]:
		var m: StandardMaterial3D = PbrMaterialFactory.create_surface_pbr_material(s_key)
		if m.albedo_texture == null or not m.normal_enabled or not m.ao_enabled or m.roughness_texture == null:
			return "Surface PBR material '%s' missing albedo/normal/AO/roughness maps" % s_key

	var desert_prof: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.DESERT_CANYON)
	var desert_mat: ShaderMaterial = PbrMaterialFactory.create_terrain_material(desert_prof, 0.0)
	if desert_mat.get_shader_parameter("terrain_albedo_tex") == null or desert_mat.get_shader_parameter("rock_albedo_tex") == null:
		return "Desert Canyon terrain material missing sand/rock texture binding"
	if desert_mat.get_shader_parameter("terrain_albedo_tex") == desert_mat.get_shader_parameter("rock_albedo_tex"):
		return "Desert Canyon should bind distinct sand terrain texture vs cliff rock texture"
	for new_key: String in ["volcanic", "autumn_leaves"]:
		var nm: StandardMaterial3D = PbrMaterialFactory.create_surface_pbr_material(new_key)
		if nm.albedo_texture == null or not nm.normal_enabled or not nm.ao_enabled or nm.roughness_texture == null:
			return "New CC0 PBR surface '%s' missing albedo/normal/AO/roughness maps" % new_key
	return ""


func test_mobile_graphics_presets_and_platform_selection() -> String:
	var battery: GraphicsQualityProfile = GraphicsQualityProfile.create_mobile_preset(true)
	var balanced: GraphicsQualityProfile = GraphicsQualityProfile.create_mobile_preset(false)
	var desktop_high: GraphicsQualityProfile = GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH)

	if not battery.is_mobile_preset or not balanced.is_mobile_preset:
		return "Mobile presets must set is_mobile_preset = true"
	if battery.ssao_enabled or battery.volumetric_fog_enabled or battery.sdfgi_enabled or battery.reflection_probe_enabled:
		return "Mobile battery preset must disable heavy post-FX and reflection probes"
	if balanced.ssao_enabled or balanced.volumetric_fog_enabled or balanced.ssr_enabled or balanced.msaa_3d != Viewport.MSAA_DISABLED:
		return "Mobile balanced preset must disable SSAO, volumetric fog, SSR, and MSAA"
	if not (battery.resolution_scale < balanced.resolution_scale and balanced.resolution_scale < desktop_high.resolution_scale):
		return "Resolution scale must increase from Mobile Battery -> Mobile Balanced -> Desktop High"
	if not (battery.vram_budget_mb < balanced.vram_budget_mb and balanced.vram_budget_mb < desktop_high.vram_budget_mb):
		return "VRAM budget must stay strictly bounded for mobile presets"
	if battery.target_fps != 30 or balanced.target_fps != 60:
		return "Unexpected mobile target FPS (battery=%d, balanced=%d)" % [battery.target_fps, balanced.target_fps]
	if battery.shadow_map_size > 512 or balanced.shadow_map_size > 1024 or balanced.max_shadow_atlas_size > 1024:
		return "Mobile shadow atlas/map sizes exceed tight mobile thermal budget"
	if not GraphicsQualityProfile.is_mobile_platform("Android") or not GraphicsQualityProfile.is_mobile_platform("iOS"):
		return "is_mobile_platform must recognize Android and iOS"
	if GraphicsQualityProfile.is_mobile_platform("Windows"):
		return "is_mobile_platform must return false for Windows"
	if GraphicsQualityProfile.recommended_tier_for_platform("Android") != RallyEnums.QualityTier.MEDIUM:
		return "Expected MEDIUM recommended tier on Android"
	if GraphicsQualityProfile.recommended_tier_for_platform("Windows") != RallyEnums.QualityTier.HIGH:
		return "Expected HIGH recommended tier on Windows"
	return ""


func test_desktop_graphics_presets_and_apply_profile() -> String:
	var d_low: GraphicsQualityProfile = GraphicsQualityProfile.create_desktop_preset(RallyEnums.QualityTier.LOW)
	var d_med: GraphicsQualityProfile = GraphicsQualityProfile.create_desktop_preset(RallyEnums.QualityTier.MEDIUM)
	var d_high: GraphicsQualityProfile = GraphicsQualityProfile.create_desktop_preset(RallyEnums.QualityTier.HIGH)
	var d_ultra: GraphicsQualityProfile = GraphicsQualityProfile.create_desktop_preset(RallyEnums.QualityTier.ULTRA)

	for p: GraphicsQualityProfile in [d_low, d_med, d_high, d_ultra]:
		if p.is_mobile_preset or not p.display_name.begins_with("Desktop "):
			return "Desktop preset mislabeled: %s" % p.display_name
	if d_low.target_fps != 120 or d_med.target_fps != 120 or d_high.target_fps != 60 or d_ultra.target_fps != 60:
		return "Unexpected desktop target FPS values"
	if not d_ultra.use_taa or d_ultra.screen_space_aa != Viewport.SCREEN_SPACE_AA_DISABLED:
		return "Desktop Ultra must enable TAA and disable FXAA"
	if d_high.screen_space_aa != Viewport.SCREEN_SPACE_AA_FXAA or d_low.use_debanding:
		return "Desktop High/Low AA/debanding flags misconfigured"

	var rec_win: GraphicsQualityProfile = GraphicsQualityProfile.create_recommended_preset("Windows")
	var rec_ios: GraphicsQualityProfile = GraphicsQualityProfile.create_recommended_preset("iOS", true)
	if rec_win.is_mobile_preset or rec_win.tier != RallyEnums.QualityTier.HIGH:
		return "Recommended Windows preset should be Desktop High"
	if not rec_ios.is_mobile_preset or rec_ios.tier != RallyEnums.QualityTier.LOW:
		return "Recommended low-power iOS preset should be Mobile Battery"

	var mgr: LightingAndQualityManager = LightingAndQualityManager.new()
	var env: WorldEnvironment = WorldEnvironment.new()
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	var applied: GraphicsQualityProfile = mgr.apply_profile(d_ultra, env, sun)
	var is_fp_d: bool = RenderingServer.get_current_rendering_method() == "forward_plus"
	var ok: bool = applied == d_ultra and mgr.active_profile == d_ultra and env.environment != null and (env.environment.sdfgi_enabled if is_fp_d else env.environment.glow_enabled)
	mgr.free()
	env.free()
	sun.free()
	if not ok:
		return "LightingAndQualityManager.apply_profile failed to apply desktop Ultra profile"
	return ""


func test_desktop_compat_high_ultra_tier_budgets() -> String:
	var mob: GraphicsQualityProfile = GraphicsQualityProfile.create_mobile_preset(false)
	var dh: GraphicsQualityProfile = GraphicsQualityProfile.create_desktop_high_compat_preset()
	var du: GraphicsQualityProfile = GraphicsQualityProfile.create_desktop_ultra_compat_preset()

	if mob.max_draw_calls_budget > 650 or mob.atlas_resolution != 512:
		return "Mobile/Baseline budget violated (dc=%d, atlas=%d)" % [mob.max_draw_calls_budget, mob.atlas_resolution]
	if dh.max_draw_calls_budget > 950 or dh.atlas_resolution != 1024 or dh.anisotropy_level != 4:
		return "Desktop High Compat tier invalid (dc=%d, atlas=%d, aniso=%d)" % [dh.max_draw_calls_budget, dh.atlas_resolution, dh.anisotropy_level]
	if du.max_draw_calls_budget > 950 or du.atlas_resolution != 2048 or du.anisotropy_level != 4:
		return "Desktop Ultra Compat tier invalid (dc=%d, atlas=%d, aniso=%d)" % [du.max_draw_calls_budget, du.atlas_resolution, du.anisotropy_level]
	if dh.foliage_draw_distance_m <= mob.foliage_draw_distance_m or du.crowd_draw_distance_m <= dh.crowd_draw_distance_m:
		return "Extended foliage/crowd draw distances must scale Baseline < Desktop High < Desktop Ultra"
	for cp: GraphicsQualityProfile in [dh, du]:
		if cp.ssao_enabled or cp.ssil_enabled or cp.ssr_enabled or cp.sdfgi_enabled or cp.volumetric_fog_enabled or cp.use_taa:
			return "Compat Desktop tier '%s' must keep all Vulkan-only flags false" % cp.display_name
	return ""


func test_adaptive_resolution_and_frame_pacing() -> String:
	var ctrl: AdaptiveResolutionController = AdaptiveResolutionController.new()
	var mobile: GraphicsQualityProfile = GraphicsQualityProfile.create_mobile_preset(false)
	ctrl.configure_from_profile(mobile)
	if not is_equal_approx(ctrl.target_fps, 60.0) or not is_equal_approx(ctrl.min_scale, 0.50):
		return "AdaptiveResolutionController failed to configure from mobile profile"
	var start_scale: float = ctrl.current_scale

	# Simulate sustained heavy frames (26 ms @ 60 FPS target = 16.67 ms)
	for _i: int in range(180):
		ctrl.record_frame(0.026)
	var lowered_scale: float = ctrl.current_scale
	if not (lowered_scale < start_scale and lowered_scale >= ctrl.min_scale):
		return "Expected adaptive downscale under load (start=%.3f, lowered=%.3f, min=%.3f)" % [
			start_scale, lowered_scale, ctrl.min_scale
		]
	if ctrl.dropped_frames <= 0 or ctrl.scale_adjustments <= 0:
		return "Expected dropped frame and scale adjustment counters to increment"

	# Simulate sustained fast frames (10 ms @ 60 FPS target)
	for _i: int in range(400):
		ctrl.record_frame(0.010)
	var recovered_scale: float = ctrl.current_scale
	if not (recovered_scale > lowered_scale and recovered_scale <= ctrl.max_scale):
		return "Expected adaptive recovery under headroom (lowered=%.3f, recovered=%.3f, max=%.3f)" % [
			lowered_scale, recovered_scale, ctrl.max_scale
		]

	# Disabled mode must lock scale
	ctrl.enabled = false
	var locked_scale: float = ctrl.current_scale
	for _i: int in range(60):
		ctrl.record_frame(0.040)
	if not is_equal_approx(ctrl.current_scale, locked_scale):
		return "Disabled adaptive controller must not change resolution scale"

	var status: Dictionary = ctrl.get_status()
	if not status.has("current_scale") or not status.has("smoothed_frame_ms") or not status.has("target_frame_ms"):
		return "AdaptiveResolutionController.get_status() missing required keys"
	return ""


func test_automotive_glass_rubber_metal_and_carbon_materials() -> String:
	var paint: StandardMaterial3D = PbrMaterialFactory.create_vehicle_paint_material(Color(0.92, 0.08, 0.08))
	var carbon: StandardMaterial3D = PbrMaterialFactory.create_carbon_fiber_material()
	var rubber: StandardMaterial3D = PbrMaterialFactory.create_vulcanized_rubber_material()
	var metal: StandardMaterial3D = PbrMaterialFactory.create_brushed_metal_material()

	if not paint.clearcoat_enabled or not paint.uv1_triplanar or paint.clearcoat_roughness > 0.05:
		return "Vehicle paint must enable triplanar metallic clearcoat"
	if not carbon.clearcoat_enabled or carbon.albedo_texture == null or not carbon.normal_enabled:
		return "Carbon fiber material missing weave texture, normal map, or clearcoat"
	if rubber.metallic != 0.0 or rubber.roughness < 0.80:
		return "Vulcanized rubber must be dielectric and rough"
	if metal.metallic < 0.90 or not metal.normal_enabled:
		return "Brushed metal must have high metallic value and micro-grain normal"
	return ""


func test_all_four_graphics_presets_persist_and_build_platform_profiles() -> String:
	var tiers: Array[RallyEnums.QualityTier] = [
		RallyEnums.QualityTier.LOW,
		RallyEnums.QualityTier.MEDIUM,
		RallyEnums.QualityTier.HIGH,
		RallyEnums.QualityTier.ULTRA,
	]
	var prev_draw: int = 0
	var prev_part: float = 0.0
	for t: RallyEnums.QualityTier in tiers:
		var prof: SaveProfileData = SaveProfileData.new()
		prof.graphics_tier = t
		var rt: SaveProfileData = SaveProfileData.from_dict(prof.to_dict())
		if rt.graphics_tier != t:
			return "Graphics tier %d failed SaveProfileData roundtrip" % int(t)
		var desk: GraphicsQualityProfile = GraphicsQualityProfile.create_desktop_preset(t)
		if desk.max_draw_calls_budget <= prev_draw or desk.particle_budget_scale <= prev_part:
			return "Desktop tier %d budgets did not scale monotonically" % int(t)
		prev_draw = desk.max_draw_calls_budget
		prev_part = desk.particle_budget_scale

	# Out-of-range tier clamps cleanly to [0..3]
	var clamped_hi: SaveProfileData = SaveProfileData.from_dict({"graphics_tier": 99})
	var clamped_lo: SaveProfileData = SaveProfileData.from_dict({"graphics_tier": -5})
	if clamped_hi.graphics_tier != RallyEnums.QualityTier.ULTRA or clamped_lo.graphics_tier != RallyEnums.QualityTier.LOW:
		return "Out-of-range graphics_tier did not clamp to [LOW..ULTRA]"

	var mob_bat: GraphicsQualityProfile = GraphicsQualityProfile.create_mobile_preset(true)
	var mob_bal: GraphicsQualityProfile = GraphicsQualityProfile.create_mobile_preset(false)
	if not (mob_bat.is_mobile_preset and mob_bal.is_mobile_preset and mob_bat.resolution_scale < mob_bal.resolution_scale and mob_bat.foliage_density_scale < mob_bal.foliage_density_scale):
		return "Mobile Battery vs Balanced presets must scale resolution and foliage density"
	return ""


func test_refresh_rate_modes_and_frame_budgets() -> String:
	var m60: Array[int] = AdaptiveResolutionController.get_supported_refresh_modes(60.0)
	var m90: Array[int] = AdaptiveResolutionController.get_supported_refresh_modes(90.0)
	var m120: Array[int] = AdaptiveResolutionController.get_supported_refresh_modes(120.0)
	if m60 != [60]:
		return "60Hz display must disable 90/120 modes (got %s)" % str(m60)
	if m90 != [60, 90]:
		return "90Hz display must expose [60, 90] and disable 120 (got %s)" % str(m90)
	if m120 != [60, 90, 120]:
		return "120Hz display must expose [60, 90, 120] (got %s)" % str(m120)

	if absf(AdaptiveResolutionController.get_frame_budget_ms_for_fps(60) - 16.6667) > 0.01:
		return "60 FPS budget mismatch"
	if absf(AdaptiveResolutionController.get_frame_budget_ms_for_fps(90) - 11.1111) > 0.01:
		return "90 FPS budget mismatch"
	if absf(AdaptiveResolutionController.get_frame_budget_ms_for_fps(120) - 8.3333) > 0.01:
		return "120 FPS budget mismatch"

	# Verify 90 FPS adaptive pacing holds full scale under 10.5 ms and scales down under sustained 15 ms frames
	var arc: AdaptiveResolutionController = AdaptiveResolutionController.new()
	var prof: GraphicsQualityProfile = GraphicsQualityProfile.create_mobile_preset(false)
	prof.target_fps = 90
	prof.resolution_scale = 0.85
	arc.configure_from_profile(prof)
	for _i: int in range(30):
		arc.record_frame(0.0105)
	if absf(arc.current_scale - 0.85) > 0.001:
		return "90 FPS controller scaled down despite 10.5ms frames within 11.11ms budget"
	for _j: int in range(30):
		arc.record_frame(0.0155)
	if arc.current_scale >= 0.85:
		return "90 FPS controller failed to scale down under sustained 15.5ms frames"

	# Verify 120 FPS adaptive pacing holds full scale under 7.8 ms and scales down under sustained 10.5 ms frames
	var arc120: AdaptiveResolutionController = AdaptiveResolutionController.new()
	var p120: GraphicsQualityProfile = GraphicsQualityProfile.create_mobile_preset(false)
	p120.target_fps = 120
	p120.resolution_scale = 0.78
	arc120.configure_from_profile(p120)
	for _k: int in range(30):
		arc120.record_frame(0.0078)
	if absf(arc120.current_scale - 0.78) > 0.001:
		return "120 FPS controller scaled down despite 7.8ms frames within 8.33ms budget"
	for _m: int in range(30):
		arc120.record_frame(0.0105)
	if arc120.current_scale >= 0.78:
		return "120 FPS controller failed to scale down under sustained 10.5ms frames"
	return ""


func test_adaptive_resolution_hysteresis_prevents_pumping() -> String:
	var arc: AdaptiveResolutionController = AdaptiveResolutionController.new()
	var prof: GraphicsQualityProfile = GraphicsQualityProfile.create_mobile_preset(false)
	prof.target_fps = 60
	arc.configure_from_profile(prof)

	# Alternating borderline frames within deadband must cause zero resolution pumping
	for i: int in range(120):
		var dt: float = 0.015 if (i % 2) == 0 else 0.018
		arc.record_frame(dt)
	if arc.scale_adjustments != 0 or absf(arc.current_scale - prof.resolution_scale) > 0.001:
		return "Borderline oscillating frames triggered disruptive scaling (adj=%d, scale=%.3f)" % [arc.scale_adjustments, arc.current_scale]

	# Sustained overload drops smoothly, cooldown prevents double-drop on next tick
	for _j: int in range(16):
		arc.record_frame(0.025)
	var after_drop: float = arc.current_scale
	if after_drop >= prof.resolution_scale or after_drop < arc.min_scale:
		return "Expected controlled downscale after overload (scale=%.3f)" % after_drop
	arc.record_frame(0.025)
	if arc.scale_adjustments > 1 and arc.get_status()["cooldown_remaining"] > 0.0:
		return "Cooldown failed to gate back-to-back adjustments"

	# Sustained light frames recover gradually without exceeding max_scale
	for _k: int in range(160):
		arc.record_frame(0.008)
	if arc.current_scale <= after_drop or arc.current_scale > prof.resolution_scale + 0.001:
		return "Recovery failed or overshot max_scale (after_drop=%.3f, cur=%.3f, max=%.3f)" % [after_drop, arc.current_scale, prof.resolution_scale]
	return ""


func test_height_blended_triplanar_terrain_shader_compat() -> String:
	var sh: Shader = load("res://src/rendering/shaders/pbr_terrain.gdshader") as Shader
	if sh == null:
		return "Failed to load pbr_terrain.gdshader"
	var code: String = sh.code
	if code.find("sample_terrain_triplanar_rgb") < 0 or code.find("macro_fbm") < 0 or code.find("height_blend_depth") < 0:
		return "pbr_terrain.gdshader missing S3.1.2 triplanar/macro-fBM/height-blend functions"
	if code.find("hint_depth_texture") >= 0:
		return "pbr_terrain.gdshader must not use hint_depth_texture on gl_compatibility"
	var sampler_count: int = code.count("uniform sampler2D")
	if sampler_count > 16:
		return "pbr_terrain.gdshader exceeds OpenGL ES 3.0 16-sampler limit (%d)" % sampler_count

	var alpine_mat: ShaderMaterial = PbrMaterialFactory.create_terrain_material(BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.ALPINE_PASS))
	var desert_mat: ShaderMaterial = PbrMaterialFactory.create_terrain_material(BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.DESERT_CANYON))
	var alp_snow: float = float(alpine_mat.get_shader_parameter("snowline_altitude_m"))
	var des_snow: float = float(desert_mat.get_shader_parameter("snowline_altitude_m"))
	var snow_col: Color = alpine_mat.get_shader_parameter("snow_tint") as Color
	if alp_snow > 50.0 or des_snow < 500.0:
		return "Unexpected snowline_altitude_m (alpine=%.1f, desert=%.1f)" % [alp_snow, des_snow]
	var snow_lin: Color = snow_col.srgb_to_linear()
	if maxf(snow_lin.r, maxf(snow_lin.g, snow_lin.b)) > 0.785:
		return "Terrain snow_tint exceeds 0.78 linear ceiling (lin=%s)" % str(snow_lin)
	# S3.2.1: Verify paved/urban road microdetail shader parameters across tarmac vs gravel biomes
	var nyc_mat: ShaderMaterial = PbrMaterialFactory.create_terrain_material(BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.NEW_YORK_CITY))
	var forest_mat: ShaderMaterial = PbrMaterialFactory.create_terrain_material(BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.FOREST_GRAVEL))
	if float(nyc_mat.get_shader_parameter("is_paved_road")) < 0.9 or float(nyc_mat.get_shader_parameter("is_urban_circuit")) < 0.9 or float(nyc_mat.get_shader_parameter("double_yellow_center")) < 0.9:
		return "NYC road material missing paved/urban/double-yellow microdetail flags"
	if float(forest_mat.get_shader_parameter("is_paved_road")) > 0.1 or float(forest_mat.get_shader_parameter("is_urban_circuit")) > 0.1:
		return "Forest gravel material should not activate paved/urban road markings"
	return ""


func test_gerstner_water_shader_compat_and_presets() -> String:
	var sh: Shader = load("res://src/rendering/shaders/water_surface.gdshader") as Shader
	if sh == null:
		return "Failed to load water_surface.gdshader"
	var code: String = sh.code
	if code.find("gerstner_wave") < 0 or code.find("fresnel") < 0 or code.find("foam_mask") < 0:
		return "water_surface.gdshader missing Gerstner wave, Fresnel, or shoreline foam logic"
	if code.find("hint_depth_texture") >= 0 or code.find("hint_screen_texture") >= 0:
		return "water_surface.gdshader must not rely on hint_depth_texture or hint_screen_texture on gl_compatibility"
	if code.count("uniform sampler2D") > 4:
		return "water_surface.gdshader should stay ultra-lightweight on mobile texture units"

	for preset: StringName in [&"ocean", &"river", &"oasis", &"frozen_river", &"shallow_ford"]:
		var mat: ShaderMaterial = PbrMaterialFactory.create_water_material(preset)
		if mat == null or mat.shader != sh:
			return "Failed to create water material preset: %s" % String(preset)
		var fc: Color = mat.get_shader_parameter("foam_color") as Color
		var fc_lin: Color = fc.srgb_to_linear()
		if maxf(fc_lin.r, maxf(fc_lin.g, fc_lin.b)) > 0.785:
			return "Water foam_color exceeds 0.78 linear ceiling on preset %s" % String(preset)
	var frozen: ShaderMaterial = PbrMaterialFactory.create_water_material(&"frozen_river")
	if float(frozen.get_shader_parameter("ice_blend")) < 0.7:
		return "frozen_river preset must activate ice_blend"
	return ""


func test_building_window_parallax_shader_compat() -> String:
	var sh: Shader = load("res://src/rendering/shaders/building_window_parallax.gdshader") as Shader
	if sh == null:
		return "Failed to load building_window_parallax.gdshader"
	var code: String = sh.code
	if code.find("room_depth") < 0 or code.find("blind_drop") < 0 or code.find("fresnel") < 0 or code.find("night_emission_strength") < 0:
		return "building_window_parallax.gdshader missing interior parallax, blinds, Fresnel, or night lighting"
	if code.find("hint_depth_texture") >= 0 or code.find("hint_screen_texture") >= 0:
		return "building_window_parallax.gdshader must remain gl_compatibility safe"
	var mat: ShaderMaterial = PbrMaterialFactory.create_building_window_parallax_material(Color(0.18, 0.28, 0.40), 0.45)
	if mat == null or mat.shader != sh:
		return "Failed to create building window parallax material"
	return ""


func test_retroreflector_shader_and_rural_service_garage_lighting() -> String:
	var sh: Shader = load("res://src/rendering/shaders/retroreflector.gdshader") as Shader
	if sh == null:
		return "Failed to load retroreflector.gdshader"
	var code: String = sh.code
	if code.contains("sampler2D") or code.contains("hint_depth_texture") or not code.contains("max_distance_m"):
		return "retroreflector.gdshader must be 0-sampler gl_compatibility with max_distance_m"
	var tcode: String = FileAccess.get_file_as_string("res://src/rendering/shaders/pbr_terrain.gdshader")
	if not tcode.contains("line_cam_d") or not tcode.contains("stud_cam_d"):
		return "pbr_terrain.gdshader missing retroreflective lane-line / cat's-eye distance terms"

	var chev: ArrayMesh = EnvironmentPropMeshBuilder._build_rally_chevron_post_mesh()
	var gr: ArrayMesh = EnvironmentPropMeshBuilder._build_guardrail_section_mesh()
	var bol: ArrayMesh = EnvironmentPropMeshBuilder._build_road_bollard_mesh()
	if not (chev.surface_get_material(1) is ShaderMaterial) or not (gr.surface_get_material(1) is ShaderMaterial) or not (bol.surface_get_material(1) is ShaderMaterial):
		return "Chevron, guardrail reflector, and road bollard must use retroreflector ShaderMaterial"
	var chev_max: float = float((chev.surface_get_material(1) as ShaderMaterial).get_shader_parameter("max_distance_m"))
	if chev_max < 120.0:
		return "Chevron retroreflector max_distance_m %.1f < 120 m" % chev_max

	var dummy_garage: Node3D = Node3D.new()
	TrackLandmarkLibrary._attach_service_garage_lighting(dummy_garage)
	var has_wins: bool = dummy_garage.find_child("GarageLitWindow_L", false, false) != null and dummy_garage.find_child("GarageLitWindow_R", false, false) != null
	var has_flood: bool = dummy_garage.find_child("GarageApronFlood", false, false) is OmniLight3D
	dummy_garage.free()
	if not has_wins or not has_flood:
		return "Rural service garage missing warm lit windows or GarageApronFlood OmniLight3D"
	return ""


func test_bounded_rocker_diffuser_wheel_well_wear_mask() -> String:
	var sh: Shader = load("res://src/rendering/shaders/compat_hdri_reflection.gdshader") as Shader
	if sh == null:
		return "Failed to load compat_hdri_reflection.gdshader"
	var code: String = sh.code
	if not code.contains("compute_bounded_wear_mask") or not code.contains("wetness_sheen") or not code.contains("clearcoat_val"):
		return "compat_hdri_reflection.gdshader missing S2.1.3 wear mask / clearcoat / wetness uniforms"
	if code.contains("hint_depth_texture") or code.contains("hint_screen_texture") or code.count("uniform sampler2D") > 2:
		return "compat_hdri_reflection.gdshader violates gl_compatibility sampler safety"

	var w_rocker: float = PbrMaterialFactory.compute_localized_wear_weight(Vector3(0.95, 0.14, 0.0))
	var w_diffuser: float = PbrMaterialFactory.compute_localized_wear_weight(Vector3(0.0, 0.22, 1.98))
	var w_fwell: float = PbrMaterialFactory.compute_localized_wear_weight(Vector3(0.88, 0.26, -1.28))
	var w_rwell: float = PbrMaterialFactory.compute_localized_wear_weight(Vector3(0.88, 0.26, 1.28))
	var w_roof: float = PbrMaterialFactory.compute_localized_wear_weight(Vector3(0.0, 1.05, 0.1))
	if w_rocker < 0.80 or w_diffuser < 0.85 or w_fwell < 0.70 or w_rwell < 0.70:
		return "Lower wear zones too weak (rocker=%.2f, diffuser=%.2f, fwell=%.2f, rwell=%.2f)" % [w_rocker, w_diffuser, w_fwell, w_rwell]
	if w_roof > 0.001:
		return "Roof wear weight must remain clean (got %.3f)" % w_roof

	var snow_col: Color = PbrMaterialFactory.get_surface_dirt_color(RallyEnums.SurfaceType.SNOW).srgb_to_linear()
	if maxf(snow_col.r, maxf(snow_col.g, snow_col.b)) > 0.785:
		return "Snow dirt tint exceeds 0.78 linear ceiling"

	var entry: Dictionary = VehicleRoster.get_vehicle_by_id(&"rally_awd_wrc")
	var cfg: VehicleConfig = entry["config"] as VehicleConfig
	var rig: RallyVehicleRig = RallyVehicleRig.new(cfg)
	var wm: ShaderMaterial = rig.get_wear_shader_material()
	if wm == null:
		rig.free()
		return "RallyVehicleRig missing wear_shader_material"
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	var inp: InputState = InputState.new()
	tel.speed_mps = 30.0
	for i: int in range(4):
		tel.wheel_states[i].grounded = true
		tel.wheel_states[i].surface_type = RallyEnums.SurfaceType.GRAVEL
	for _s: int in range(20):
		rig.update_from_telemetry(tel, inp, null, null, false, 0.5)
	var d_gravel: float = rig.get_dirt_wear()
	var u_gravel: float = float(wm.get_shader_parameter("dirt_wear"))

	for i: int in range(4):
		tel.wheel_states[i].surface_type = RallyEnums.SurfaceType.WET_TARMAC
	for _s2: int in range(10):
		rig.update_from_telemetry(tel, inp, null, null, false, 0.5)
	var wet_after: float = rig.get_wetness_sheen()
	rig.reset_wear()
	var reset_ok: bool = rig.get_dirt_wear() == 0.0 and rig.get_wetness_sheen() == 0.0 and float(wm.get_shader_parameter("dirt_wear")) == 0.0
	rig.free()

	if d_gravel <= 0.05 or absf(u_gravel - d_gravel) > 0.001:
		return "Distance-scaled gravel wear not synced to shader (dirt=%.3f, shader=%.3f)" % [d_gravel, u_gravel]
	if wet_after <= 0.40:
		return "Wet tarmac failed to raise wetness_sheen (got %.2f)" % wet_after
	if not reset_ok:
		return "reset_wear() failed to clear shader dirt_wear and wetness_sheen"
	return ""
