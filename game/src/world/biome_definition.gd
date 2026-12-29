class_name BiomeDefinition
extends Resource

@export var biome_type: RallyEnums.BiomeType = RallyEnums.BiomeType.FOREST_GRAVEL
@export var display_name: String = "Forest Gravel"
@export var primary_surface: RallyEnums.SurfaceType = RallyEnums.SurfaceType.GRAVEL
@export var secondary_surface: RallyEnums.SurfaceType = RallyEnums.SurfaceType.MUD
@export var road_half_width_m: float = 4.6
@export var max_grade_rad: float = 0.14
@export var max_curvature: float = 0.022
@export var banking_factor: float = 1.8
@export var elevation_scale_m: float = 18.0
@export var corner_aggressiveness: float = 1.0


static func create_default(b_type: RallyEnums.BiomeType) -> BiomeDefinition:
	var def: BiomeDefinition = BiomeDefinition.new()
	def.biome_type = b_type
	match b_type:
		RallyEnums.BiomeType.ALPINE_PASS:
			def.display_name = "Alpine Pass"
			def.primary_surface = RallyEnums.SurfaceType.TARMAC
			def.secondary_surface = RallyEnums.SurfaceType.GRAVEL
			def.road_half_width_m = 5.2
			def.max_grade_rad = 0.16
			def.max_curvature = 0.028
			def.banking_factor = 2.4
			def.elevation_scale_m = 28.0
			def.corner_aggressiveness = 1.25
		RallyEnums.BiomeType.FOREST_GRAVEL:
			def.display_name = "Forest Gravel"
			def.primary_surface = RallyEnums.SurfaceType.GRAVEL
			def.secondary_surface = RallyEnums.SurfaceType.MUD
			def.road_half_width_m = 5.4
			def.max_grade_rad = 0.13
			def.max_curvature = 0.022
			def.banking_factor = 1.8
			def.elevation_scale_m = 16.0
			def.corner_aggressiveness = 1.0
		RallyEnums.BiomeType.DESERT_CANYON:
			def.display_name = "Desert Canyon"
			def.primary_surface = RallyEnums.SurfaceType.SAND
			def.secondary_surface = RallyEnums.SurfaceType.GRAVEL
			def.road_half_width_m = 6.0
			def.max_grade_rad = 0.12
			def.max_curvature = 0.018
			def.banking_factor = 1.5
			def.elevation_scale_m = 22.0
			def.corner_aggressiveness = 0.85
		RallyEnums.BiomeType.NORDIC_SNOW:
			def.display_name = "Nordic Snow"
			def.primary_surface = RallyEnums.SurfaceType.SNOW
			def.secondary_surface = RallyEnums.SurfaceType.ICE
			def.road_half_width_m = 5.6
			def.max_grade_rad = 0.11
			def.max_curvature = 0.020
			def.banking_factor = 1.4
			def.elevation_scale_m = 14.0
			def.corner_aggressiveness = 0.95
		RallyEnums.BiomeType.VOLCANIC_ASH:
			def.display_name = "Volcanic Ash"
			def.primary_surface = RallyEnums.SurfaceType.VOLCANIC_ASH
			def.secondary_surface = RallyEnums.SurfaceType.GRAVEL
			def.road_half_width_m = 5.4
			def.max_grade_rad = 0.16
			def.max_curvature = 0.025
			def.banking_factor = 2.0
			def.elevation_scale_m = 30.0
			def.corner_aggressiveness = 1.20
		RallyEnums.BiomeType.TROPICAL_RAINFOREST:
			def.display_name = "Tropical Rainforest"
			def.primary_surface = RallyEnums.SurfaceType.MUD
			def.secondary_surface = RallyEnums.SurfaceType.GRAVEL
			def.road_half_width_m = 5.2
			def.max_grade_rad = 0.14
			def.max_curvature = 0.026
			def.banking_factor = 1.7
			def.elevation_scale_m = 20.0
			def.corner_aggressiveness = 1.15
		RallyEnums.BiomeType.COASTAL_CLIFF:
			def.display_name = "Coastal Cliff"
			def.primary_surface = RallyEnums.SurfaceType.TARMAC
			def.secondary_surface = RallyEnums.SurfaceType.GRAVEL
			def.road_half_width_m = 5.3
			def.max_grade_rad = 0.13
			def.max_curvature = 0.024
			def.banking_factor = 2.1
			def.elevation_scale_m = 26.0
			def.corner_aggressiveness = 1.10
		RallyEnums.BiomeType.AUTUMN_HIGHLAND:
			def.display_name = "Autumn Highland"
			def.primary_surface = RallyEnums.SurfaceType.GRAVEL
			def.secondary_surface = RallyEnums.SurfaceType.MUD
			def.road_half_width_m = 5.4
			def.max_grade_rad = 0.14
			def.max_curvature = 0.023
			def.banking_factor = 1.9
			def.elevation_scale_m = 19.0
			def.corner_aggressiveness = 1.05
		RallyEnums.BiomeType.NIGHT_MOUNTAIN:
			def.display_name = "Night Mountain"
			def.primary_surface = RallyEnums.SurfaceType.TARMAC
			def.secondary_surface = RallyEnums.SurfaceType.GRAVEL
			def.road_half_width_m = 4.3
			def.max_grade_rad = 0.17
			def.max_curvature = 0.029
			def.banking_factor = 2.5
			def.elevation_scale_m = 32.0
			def.corner_aggressiveness = 1.30
		RallyEnums.BiomeType.SAVANNAH_DIRT:
			def.display_name = "Savannah Dirt"
			def.primary_surface = RallyEnums.SurfaceType.GRAVEL
			def.secondary_surface = RallyEnums.SurfaceType.SAND
			def.road_half_width_m = 5.0
			def.max_grade_rad = 0.09
			def.max_curvature = 0.017
			def.banking_factor = 1.4
			def.elevation_scale_m = 11.0
			def.corner_aggressiveness = 0.80
		RallyEnums.BiomeType.NEW_YORK_CITY:
			def.display_name = "New York City"
			def.primary_surface = RallyEnums.SurfaceType.TARMAC
			def.secondary_surface = RallyEnums.SurfaceType.TARMAC
			def.road_half_width_m = 8.4 # 16.8m wide multi-lane Manhattan avenue for 250-300+ km/h overtaking
			def.max_grade_rad = 0.05
			def.max_curvature = 0.015
			def.banking_factor = 0.4
			def.elevation_scale_m = 6.0
			def.corner_aggressiveness = 0.72
		RallyEnums.BiomeType.DESERT_CITY:
			def.display_name = "Desert City"
			def.primary_surface = RallyEnums.SurfaceType.TARMAC
			def.secondary_surface = RallyEnums.SurfaceType.SAND
			def.road_half_width_m = 8.0
			def.max_grade_rad = 0.07
			def.max_curvature = 0.016
			def.banking_factor = 0.6
			def.elevation_scale_m = 9.0
			def.corner_aggressiveness = 0.78
		RallyEnums.BiomeType.RUSSIAN_CITY:
			def.display_name = "Russian City"
			def.primary_surface = RallyEnums.SurfaceType.TARMAC
			def.secondary_surface = RallyEnums.SurfaceType.SNOW
			def.road_half_width_m = 8.2
			def.max_grade_rad = 0.06
			def.max_curvature = 0.016
			def.banking_factor = 0.5
			def.elevation_scale_m = 7.5
			def.corner_aggressiveness = 0.75
	return def


static func get_all_defaults() -> Array[BiomeDefinition]:
	return [
		create_default(RallyEnums.BiomeType.FOREST_GRAVEL),
		create_default(RallyEnums.BiomeType.ALPINE_PASS),
		create_default(RallyEnums.BiomeType.DESERT_CANYON),
		create_default(RallyEnums.BiomeType.NORDIC_SNOW),
	]
