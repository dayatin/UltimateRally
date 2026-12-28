class_name TerrainChunkData
extends RefCounted

var chunk_index: int = 0
var start_dist_m: float = 0.0
var end_dist_m: float = 100.0
var biome_id: RallyEnums.BiomeType = RallyEnums.BiomeType.FOREST_GRAVEL
var dominant_surface: RallyEnums.SurfaceType = RallyEnums.SurfaceType.GRAVEL
var rows: int = 0
var cols: int = 0

var vertices: PackedVector3Array = PackedVector3Array()
var normals: PackedVector3Array = PackedVector3Array()
var tangents: PackedFloat32Array = PackedFloat32Array()
var uvs: PackedVector2Array = PackedVector2Array()
var colors: PackedColorArray = PackedColorArray()
var indices: PackedInt32Array = PackedInt32Array()
var collision_faces: PackedVector3Array = PackedVector3Array()


func build_array_mesh() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	if vertices.is_empty() or indices.is_empty():
		return mesh
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	if tangents.size() == vertices.size() * 4:
		arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func build_collision_shape() -> ConcavePolygonShape3D:
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	# Double-sided collision prevents thin-mesh tunneling on hard landings or steep slopes
	shape.backface_collision = true
	if not collision_faces.is_empty():
		shape.set_faces(collision_faces)
	return shape
