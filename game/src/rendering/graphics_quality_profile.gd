class_name GraphicsQualityProfile
extends Resource

@export var tier: RallyEnums.QualityTier = RallyEnums.QualityTier.HIGH
@export var display_name: String = "High"
@export var resolution_scale: float = 1.0
@export var shadow_map_size: int = 2048
@export var directional_shadow_splits: int = 4
@export var directional_shadow_max_distance: float = 180.0
@export var msaa_3d: Viewport.MSAA = Viewport.MSAA_2X
@export var ssao_enabled: bool = true
@export var ssil_enabled: bool = false
@export var ssr_enabled: bool = false
@export var sdfgi_enabled: bool = false
@export var volumetric_fog_enabled: bool = true
@export var volumetric_fog_density_scale: float = 1.0
@export var glow_enabled: bool = true
@export var chunk_view_ahead: int = 5
@export var particle_budget_scale: float = 1.0
@export var max_draw_calls_budget: int = 1100
@export var vram_budget_mb: int = 2500
@export var is_mobile_preset: bool = false
@export var target_fps: int = 60
@export var reflection_probe_enabled: bool = true
@export var foliage_density_scale: float = 1.0
@export var max_shadow_atlas_size: int = 2048
@export var texture_mip_bias: float = 0.0
@export var use_taa: bool = false
@export var screen_space_aa: Viewport.ScreenSpaceAA = Viewport.SCREEN_SPACE_AA_FXAA
@export var use_debanding: bool = true
@export var atlas_resolution: int = 512
@export var anisotropy_level: int = 2
@export var foliage_draw_distance_m: float = 200.0
@export var crowd_draw_distance_m: float = 140.0


static func create_for_tier(target_tier: RallyEnums.QualityTier) -> GraphicsQualityProfile:
	var p: GraphicsQualityProfile = GraphicsQualityProfile.new()
	p.tier = target_tier
	match target_tier:
		RallyEnums.QualityTier.LOW:
			p.display_name = "Low"
			p.resolution_scale = 0.75
			p.shadow_map_size = 1024
			p.directional_shadow_splits = 2
			p.directional_shadow_max_distance = 75.0
			p.msaa_3d = Viewport.MSAA_DISABLED
			p.ssao_enabled = false
			p.ssil_enabled = false
			p.ssr_enabled = false
			p.sdfgi_enabled = false
			p.volumetric_fog_enabled = false
			p.volumetric_fog_density_scale = 0.0
			p.glow_enabled = false
			p.chunk_view_ahead = 3
			p.particle_budget_scale = 0.35
			p.max_draw_calls_budget = 350
			p.vram_budget_mb = 600
			p.target_fps = 60
			p.reflection_probe_enabled = false
			p.foliage_density_scale = 0.5
			p.max_shadow_atlas_size = 1024
			p.texture_mip_bias = 0.5
			p.use_taa = false
			p.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			p.use_debanding = false
		RallyEnums.QualityTier.MEDIUM:
			p.display_name = "Medium"
			p.resolution_scale = 0.85
			p.shadow_map_size = 2048
			p.directional_shadow_splits = 3
			p.directional_shadow_max_distance = 120.0
			p.msaa_3d = Viewport.MSAA_2X
			p.ssao_enabled = true
			p.ssil_enabled = false
			p.ssr_enabled = false
			p.sdfgi_enabled = false
			p.volumetric_fog_enabled = true
			p.volumetric_fog_density_scale = 0.6
			p.glow_enabled = true
			p.chunk_view_ahead = 4
			p.particle_budget_scale = 0.65
			p.max_draw_calls_budget = 650
			p.vram_budget_mb = 1200
			p.target_fps = 60
			p.reflection_probe_enabled = true
			p.foliage_density_scale = 0.75
			p.max_shadow_atlas_size = 2048
			p.texture_mip_bias = 0.0
			p.use_taa = false
			p.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			p.use_debanding = true
		RallyEnums.QualityTier.HIGH:
			p.display_name = "High"
			p.resolution_scale = 1.0
			p.shadow_map_size = 2048
			p.directional_shadow_splits = 4
			p.directional_shadow_max_distance = 180.0
			p.msaa_3d = Viewport.MSAA_2X
			p.ssao_enabled = true
			p.ssil_enabled = false
			p.ssr_enabled = false
			p.sdfgi_enabled = false
			p.volumetric_fog_enabled = true
			p.volumetric_fog_density_scale = 1.0
			p.glow_enabled = true
			p.chunk_view_ahead = 5
			p.particle_budget_scale = 1.0
			p.max_draw_calls_budget = 1100
			p.vram_budget_mb = 2500
			p.target_fps = 60
			p.reflection_probe_enabled = true
			p.foliage_density_scale = 1.0
			p.max_shadow_atlas_size = 2048
			p.texture_mip_bias = 0.0
			p.use_taa = false
			p.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			p.use_debanding = true
			p.atlas_resolution = 1024
			p.anisotropy_level = 3
			p.foliage_draw_distance_m = 320.0
			p.crowd_draw_distance_m = 220.0
		RallyEnums.QualityTier.ULTRA:
			p.display_name = "Ultra"
			p.resolution_scale = 1.0
			p.shadow_map_size = 4096
			p.directional_shadow_splits = 4
			p.directional_shadow_max_distance = 260.0
			p.msaa_3d = Viewport.MSAA_4X
			p.ssao_enabled = true
			p.ssil_enabled = true
			p.ssr_enabled = true
			p.sdfgi_enabled = true
			p.volumetric_fog_enabled = true
			p.volumetric_fog_density_scale = 1.0
			p.glow_enabled = true
			p.chunk_view_ahead = 6
			p.particle_budget_scale = 1.35
			p.max_draw_calls_budget = 1600
			p.vram_budget_mb = 4000
			p.target_fps = 60
			p.reflection_probe_enabled = true
			p.foliage_density_scale = 1.25
			p.max_shadow_atlas_size = 4096
			p.texture_mip_bias = 0.0
			p.use_taa = true
			p.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			p.use_debanding = true
			p.atlas_resolution = 2048
			p.anisotropy_level = 4
			p.foliage_draw_distance_m = 440.0
			p.crowd_draw_distance_m = 300.0
	return p


## Optional gl_compatibility Desktop High preset (<= 950 DC, 1024 atlases, aniso level=4, zero Vulkan flags).
static func create_desktop_high_compat_preset() -> GraphicsQualityProfile:
	var p: GraphicsQualityProfile = create_desktop_preset(RallyEnums.QualityTier.HIGH)
	p.display_name = "Desktop High (Compat)"
	p.max_draw_calls_budget = 850
	p.ssao_enabled = false
	p.ssil_enabled = false
	p.ssr_enabled = false
	p.sdfgi_enabled = false
	p.volumetric_fog_enabled = false
	p.volumetric_fog_density_scale = 0.0
	p.use_taa = false
	p.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	p.atlas_resolution = 1024
	p.anisotropy_level = 4
	p.foliage_draw_distance_m = 320.0
	p.crowd_draw_distance_m = 220.0
	return p


## Optional gl_compatibility Desktop Ultra preset (<= 950 DC, 2048 atlases, aniso level=4, zero Vulkan flags).
static func create_desktop_ultra_compat_preset() -> GraphicsQualityProfile:
	var p: GraphicsQualityProfile = create_desktop_preset(RallyEnums.QualityTier.ULTRA)
	p.display_name = "Desktop Ultra (Compat)"
	p.max_draw_calls_budget = 950
	p.shadow_map_size = 4096
	p.max_shadow_atlas_size = 4096
	p.ssao_enabled = false
	p.ssil_enabled = false
	p.ssr_enabled = false
	p.sdfgi_enabled = false
	p.volumetric_fog_enabled = false
	p.volumetric_fog_density_scale = 0.0
	p.use_taa = false
	p.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	p.atlas_resolution = 2048
	p.anisotropy_level = 4
	p.foliage_draw_distance_m = 440.0
	p.crowd_draw_distance_m = 300.0
	p.foliage_density_scale = 1.25
	return p


static func create_desktop_preset(target_tier: RallyEnums.QualityTier) -> GraphicsQualityProfile:
	var p: GraphicsQualityProfile = create_for_tier(target_tier)
	p.is_mobile_preset = false
	p.display_name = "Desktop %s" % p.display_name
	match target_tier:
		RallyEnums.QualityTier.LOW, RallyEnums.QualityTier.MEDIUM:
			p.target_fps = 120
		_:
			p.target_fps = 60
	return p


static func create_recommended_preset(os_name: String = "", low_power_mobile: bool = false) -> GraphicsQualityProfile:
	if is_mobile_platform(os_name):
		return create_mobile_preset(low_power_mobile)
	return create_desktop_preset(recommended_tier_for_platform(os_name))


static func create_mobile_preset(low_power: bool = false) -> GraphicsQualityProfile:
	var p: GraphicsQualityProfile = GraphicsQualityProfile.new()
	p.is_mobile_preset = true
	p.ssao_enabled = false
	p.ssil_enabled = false
	p.ssr_enabled = false
	p.sdfgi_enabled = false
	p.volumetric_fog_enabled = false
	p.volumetric_fog_density_scale = 0.0
	p.msaa_3d = Viewport.MSAA_DISABLED
	p.reflection_probe_enabled = false
	if low_power:
		p.tier = RallyEnums.QualityTier.LOW
		p.display_name = "Mobile Battery"
		p.resolution_scale = 0.65
		p.shadow_map_size = 512
		p.max_shadow_atlas_size = 1024
		p.directional_shadow_splits = 1
		p.directional_shadow_max_distance = 55.0
		p.glow_enabled = false
		p.chunk_view_ahead = 2
		p.particle_budget_scale = 0.25
		p.foliage_density_scale = 0.35
		p.max_draw_calls_budget = 250
		p.vram_budget_mb = 400
		p.target_fps = 30
		p.texture_mip_bias = 0.75
		p.use_taa = false
		p.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		p.use_debanding = false
	else:
		p.tier = RallyEnums.QualityTier.MEDIUM
		p.display_name = "Mobile Balanced"
		p.resolution_scale = 0.80
		p.shadow_map_size = 1024
		p.max_shadow_atlas_size = 1024
		p.directional_shadow_splits = 2
		p.directional_shadow_max_distance = 85.0
		p.glow_enabled = true
		p.chunk_view_ahead = 3
		p.particle_budget_scale = 0.45
		p.foliage_density_scale = 0.55
		p.max_draw_calls_budget = 420
		p.vram_budget_mb = 750
		p.target_fps = 60
		p.texture_mip_bias = 0.15
		p.use_taa = false
		p.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		p.use_debanding = true
	return p


static func is_mobile_platform(os_name: String = "") -> bool:
	var target: String = os_name if not os_name.is_empty() else OS.get_name()
	return target == "Android" or target == "iOS"


static func recommended_tier_for_platform(os_name: String = "") -> RallyEnums.QualityTier:
	return RallyEnums.QualityTier.MEDIUM if is_mobile_platform(os_name) else RallyEnums.QualityTier.HIGH
