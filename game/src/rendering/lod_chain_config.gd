class_name LodChainConfig
extends Resource

@export var lod0_end_m: float = 35.0
@export var lod1_end_m: float = 90.0
@export var lod2_end_m: float = 190.0
@export var lod3_end_m: float = 340.0
@export var fade_margin_m: float = 6.0


func scaled_for_tier(tier: RallyEnums.QualityTier) -> LodChainConfig:
	var scale: float = 1.0
	match tier:
		RallyEnums.QualityTier.LOW:
			scale = 0.55
		RallyEnums.QualityTier.MEDIUM:
			scale = 0.78
		RallyEnums.QualityTier.HIGH:
			scale = 1.0
		RallyEnums.QualityTier.ULTRA:
			scale = 1.35

	var cfg: LodChainConfig = LodChainConfig.new()
	cfg.lod0_end_m = lod0_end_m * scale
	cfg.lod1_end_m = lod1_end_m * scale
	cfg.lod2_end_m = lod2_end_m * scale
	cfg.lod3_end_m = lod3_end_m * scale
	cfg.fade_margin_m = fade_margin_m
	return cfg


func apply_to_lod_nodes(lod_nodes: Array[GeometryInstance3D]) -> void:
	var ranges: Array[Vector2] = [
		Vector2(0.0, lod0_end_m),
		Vector2(lod0_end_m, lod1_end_m),
		Vector2(lod1_end_m, lod2_end_m),
		Vector2(lod2_end_m, lod3_end_m),
	]
	for i: int in range(mini(lod_nodes.size(), ranges.size())):
		var node: GeometryInstance3D = lod_nodes[i]
		if node == null:
			continue
		node.visibility_range_begin = ranges[i].x
		node.visibility_range_end = ranges[i].y
		node.visibility_range_begin_margin = fade_margin_m if i > 0 else 0.0
		node.visibility_range_end_margin = fade_margin_m
		node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
