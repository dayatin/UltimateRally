class_name BiomeVisualProfile
extends Resource

@export var biome_type: RallyEnums.BiomeType = RallyEnums.BiomeType.FOREST_GRAVEL
@export var road_color: Color = Color(0.46, 0.39, 0.30)
@export var verge_color: Color = Color(0.32, 0.34, 0.22)
@export var terrain_color: Color = Color(0.18, 0.27, 0.14)
@export var tree_foliage_color: Color = Color(0.11, 0.24, 0.11)
@export var rock_color: Color = Color(0.36, 0.35, 0.33)
@export var fog_color: Color = Color(0.72, 0.78, 0.84)
@export var fog_density: float = 0.0022
@export var tree_density_per_100m: int = 38
@export var rock_density_per_100m: int = 24
@export var tree_scale_range: Vector2 = Vector2(0.85, 1.55)
@export var rock_scale_range: Vector2 = Vector2(0.6, 2.2)


static func create_for_biome(b_type: RallyEnums.BiomeType) -> BiomeVisualProfile:
	var p: BiomeVisualProfile = BiomeVisualProfile.new()
	p.biome_type = b_type
	match b_type:
		RallyEnums.BiomeType.ALPINE_PASS:
			p.road_color = Color(0.18, 0.19, 0.21)
			p.verge_color = Color(0.36, 0.36, 0.34)
			p.terrain_color = Color(0.30, 0.34, 0.28)
			p.tree_foliage_color = Color(0.09, 0.21, 0.14)
			p.rock_color = Color(0.42, 0.43, 0.46)
			p.fog_color = Color(0.76, 0.83, 0.92)
			p.fog_density = 0.0021
			p.tree_density_per_100m = 58
			p.rock_density_per_100m = 48
		RallyEnums.BiomeType.FOREST_GRAVEL:
			p.road_color = Color(0.46, 0.39, 0.30)
			p.verge_color = Color(0.30, 0.33, 0.20)
			p.terrain_color = Color(0.17, 0.26, 0.13)
			p.tree_foliage_color = Color(0.10, 0.24, 0.10)
			p.rock_color = Color(0.36, 0.35, 0.33)
			p.fog_color = Color(0.68, 0.76, 0.74)
			p.fog_density = 0.0029
			p.tree_density_per_100m = 108
			p.rock_density_per_100m = 28
		RallyEnums.BiomeType.DESERT_CANYON:
			p.road_color = Color(0.58, 0.42, 0.28)
			p.verge_color = Color(0.64, 0.46, 0.30)
			p.terrain_color = Color(0.68, 0.44, 0.26)
			p.tree_foliage_color = Color(0.28, 0.38, 0.18)
			p.rock_color = Color(0.56, 0.34, 0.22)
			p.fog_color = Color(0.88, 0.78, 0.66)
			p.fog_density = 0.0019
			p.tree_density_per_100m = 14
			p.rock_density_per_100m = 58
		RallyEnums.BiomeType.NORDIC_SNOW:
			p.road_color = Color(0.76, 0.80, 0.85)
			p.verge_color = Color(0.84, 0.88, 0.93)
			p.terrain_color = Color(0.88, 0.92, 0.96)
			p.tree_foliage_color = Color(0.14, 0.24, 0.20)
			p.rock_color = Color(0.38, 0.42, 0.48)
			p.fog_color = Color(0.84, 0.89, 0.95)
			p.fog_density = 0.0036
			p.tree_density_per_100m = 74
			p.rock_density_per_100m = 32
		RallyEnums.BiomeType.VOLCANIC_ASH:
			# Weathered grey-charcoal pumice/ash tones preserve shadowed cliff strata without crushing to pure black
			p.road_color = Color(0.42, 0.39, 0.39)
			p.verge_color = Color(0.45, 0.41, 0.39)
			p.terrain_color = Color(0.44, 0.40, 0.38)
			p.tree_foliage_color = Color(0.32, 0.30, 0.28)
			p.rock_color = Color(0.50, 0.46, 0.45)
			p.fog_color = Color(0.62, 0.56, 0.52)
			p.fog_density = 0.0033
			p.tree_density_per_100m = 0
			p.rock_density_per_100m = 68
		RallyEnums.BiomeType.TROPICAL_RAINFOREST:
			p.road_color = Color(0.42, 0.22, 0.13)
			p.verge_color = Color(0.18, 0.28, 0.12)
			p.terrain_color = Color(0.11, 0.27, 0.10)
			p.tree_foliage_color = Color(0.08, 0.30, 0.09)
			p.rock_color = Color(0.26, 0.31, 0.24)
			p.fog_color = Color(0.56, 0.66, 0.62)
			p.fog_density = 0.0040
			p.tree_density_per_100m = 136
			p.rock_density_per_100m = 26
		RallyEnums.BiomeType.COASTAL_CLIFF:
			p.road_color = Color(0.24, 0.25, 0.27)
			p.verge_color = Color(0.50, 0.48, 0.38)
			p.terrain_color = Color(0.28, 0.39, 0.24)
			p.tree_foliage_color = Color(0.14, 0.28, 0.16)
			p.rock_color = Color(0.50, 0.48, 0.44)
			p.fog_color = Color(0.70, 0.80, 0.88)
			p.fog_density = 0.0028
			p.tree_density_per_100m = 48
			p.rock_density_per_100m = 52
		RallyEnums.BiomeType.AUTUMN_HIGHLAND:
			p.road_color = Color(0.42, 0.34, 0.25)
			p.verge_color = Color(0.46, 0.30, 0.18)
			p.terrain_color = Color(0.48, 0.32, 0.16)
			p.tree_foliage_color = Color(0.62, 0.28, 0.10)
			p.rock_color = Color(0.38, 0.36, 0.34)
			p.fog_color = Color(0.78, 0.72, 0.66)
			p.fog_density = 0.0034
			p.tree_density_per_100m = 96
			p.rock_density_per_100m = 34
		RallyEnums.BiomeType.NIGHT_MOUNTAIN:
			p.road_color = Color(0.14, 0.15, 0.18)
			p.verge_color = Color(0.24, 0.25, 0.28)
			p.terrain_color = Color(0.18, 0.21, 0.25)
			p.tree_foliage_color = Color(0.06, 0.12, 0.10)
			p.rock_color = Color(0.28, 0.30, 0.35)
			p.fog_color = Color(0.12, 0.16, 0.24)
			p.fog_density = 0.0024
			p.tree_density_per_100m = 58
			p.rock_density_per_100m = 50
		RallyEnums.BiomeType.SAVANNAH_DIRT:
			p.road_color = Color(0.56, 0.34, 0.20)
			p.verge_color = Color(0.62, 0.44, 0.26)
			p.terrain_color = Color(0.64, 0.54, 0.28)
			p.tree_foliage_color = Color(0.32, 0.36, 0.16)
			p.rock_color = Color(0.48, 0.38, 0.28)
			p.fog_color = Color(0.86, 0.78, 0.64)
			p.fog_density = 0.0023
			p.tree_density_per_100m = 26
			p.rock_density_per_100m = 30
		RallyEnums.BiomeType.NEW_YORK_CITY:
			p.road_color = Color(0.16, 0.17, 0.19)
			p.verge_color = Color(0.48, 0.49, 0.50)
			p.terrain_color = Color(0.28, 0.30, 0.33)
			p.tree_foliage_color = Color(0.14, 0.28, 0.14)
			p.rock_color = Color(0.38, 0.40, 0.44)
			p.fog_color = Color(0.68, 0.75, 0.84)
			p.fog_density = 0.0014
			p.tree_density_per_100m = 8
			p.rock_density_per_100m = 2
		RallyEnums.BiomeType.DESERT_CITY:
			p.road_color = Color(0.20, 0.20, 0.21)
			p.verge_color = Color(0.72, 0.58, 0.42)
			p.terrain_color = Color(0.76, 0.56, 0.36)
			p.tree_foliage_color = Color(0.22, 0.36, 0.16)
			p.rock_color = Color(0.62, 0.46, 0.32)
			p.fog_color = Color(0.88, 0.80, 0.66)
			p.fog_density = 0.0015
			p.tree_density_per_100m = 6
			p.rock_density_per_100m = 6
		RallyEnums.BiomeType.RUSSIAN_CITY:
			p.road_color = Color(0.18, 0.19, 0.22)
			p.verge_color = Color(0.56, 0.62, 0.70)
			p.terrain_color = Color(0.62, 0.68, 0.76)
			p.tree_foliage_color = Color(0.14, 0.22, 0.18)
			p.rock_color = Color(0.42, 0.44, 0.48)
			p.fog_color = Color(0.70, 0.78, 0.88)
			p.fog_density = 0.0020
			p.tree_density_per_100m = 10
			p.rock_density_per_100m = 3
	return p
