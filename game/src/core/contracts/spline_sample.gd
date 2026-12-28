class_name SplineSample
extends RefCounted

var distance_m: float = 0.0
var position: Vector3 = Vector3.ZERO
var forward: Vector3 = Vector3.FORWARD
var right: Vector3 = Vector3.RIGHT
var up: Vector3 = Vector3.UP
var curvature: float = 0.0
var grade_rad: float = 0.0
var camber_rad: float = 0.0
var road_half_width: float = 4.5
var biome_id: RallyEnums.BiomeType = RallyEnums.BiomeType.FOREST_GRAVEL
var surface_type: RallyEnums.SurfaceType = RallyEnums.SurfaceType.GRAVEL
