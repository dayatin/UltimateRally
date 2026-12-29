class_name TerrainChunkNode
extends Node3D

var chunk_index: int = -1
var biome_id: RallyEnums.BiomeType = RallyEnums.BiomeType.FOREST_GRAVEL

var _mesh_instance: MeshInstance3D
var _static_body: StaticBody3D
var _collision_shape: CollisionShape3D
var _props_root: Node3D
var _mmi_pool: Array[MultiMeshInstance3D] = []
var mmi_pool_reuses: int = 0


func _init() -> void:
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.name = "TerrainMesh"
	add_child(_mesh_instance)

	_static_body = StaticBody3D.new()
	_static_body.name = "TerrainBody"
	_collision_shape = CollisionShape3D.new()
	_collision_shape.name = "TerrainCollision"
	_static_body.add_child(_collision_shape)
	add_child(_static_body)

	_props_root = Node3D.new()
	_props_root.name = "Props"
	add_child(_props_root)


func apply_chunk_data(
	chunk_data: TerrainChunkData,
	prop_data: PropScatterData,
	accumulated_origin_offset: Vector3,
	build_collision: bool = true
) -> void:
	chunk_index = chunk_data.chunk_index
	biome_id = chunk_data.biome_id
	name = "TerrainChunk_%d" % chunk_index

	# Position chunk in current floating-origin local space
	position = -accumulated_origin_offset

	var profile: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(biome_id)
	var mesh: ArrayMesh = chunk_data.build_array_mesh()
	var mat: ShaderMaterial = PbrMaterialFactory.get_shared_terrain_material(profile)
	mesh.surface_set_material(0, mat)
	_mesh_instance.mesh = mesh

	_static_body.set_meta(&"surface_type", int(chunk_data.dominant_surface))
	_static_body.set_meta(&"wetness", 0.0)
	if build_collision:
		_collision_shape.shape = chunk_data.build_collision_shape()
		_collision_shape.disabled = false
	else:
		_collision_shape.shape = null
		_collision_shape.disabled = true

	_clear_props()
	if prop_data != null:
		var before_pool: int = _mmi_pool.size()
		var mmis: Array[MultiMeshInstance3D] = prop_data.build_multimesh_instances(profile, RallyEnums.QualityTier.HIGH, _mmi_pool)
		mmi_pool_reuses += maxi(before_pool - _mmi_pool.size(), 0)
		for mmi: MultiMeshInstance3D in mmis:
			_props_root.add_child(mmi)
		if build_collision:
			var guard_body: StaticBody3D = prop_data.build_guardrail_collider_body()
			if guard_body != null:
				_props_root.add_child(guard_body)

	visible = true


func get_terrain_material() -> ShaderMaterial:
	if _mesh_instance != null and _mesh_instance.mesh != null and _mesh_instance.mesh.get_surface_count() > 0:
		return _mesh_instance.mesh.surface_get_material(0) as ShaderMaterial
	return null


func is_collision_synchronized() -> bool:
	if _mesh_instance == null or _mesh_instance.mesh == null:
		return false
	if _collision_shape == null or _collision_shape.disabled or _collision_shape.shape == null:
		return false
	var concave: ConcavePolygonShape3D = _collision_shape.shape as ConcavePolygonShape3D
	if concave == null or not concave.backface_collision:
		return false
	var arr_mesh: ArrayMesh = _mesh_instance.mesh as ArrayMesh
	if arr_mesh == null or arr_mesh.get_surface_count() == 0:
		return false
	var arrays: Array = arr_mesh.surface_get_arrays(0)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
	if concave.get_faces().size() != indices.size():
		return false
	return _mesh_instance.transform.is_equal_approx(_static_body.transform)


func is_collision_disabled_and_cleared() -> bool:
	return _collision_shape != null and _collision_shape.disabled and _collision_shape.shape == null


func recycle_to_pool() -> void:
	chunk_index = -1
	visible = false
	_collision_shape.disabled = true
	_collision_shape.shape = null
	_mesh_instance.mesh = null
	_clear_props()


func _clear_props() -> void:
	for child: Node in _props_root.get_children():
		_props_root.remove_child(child)
		var mmi: MultiMeshInstance3D = child as MultiMeshInstance3D
		if mmi != null:
			mmi.visible = false
			mmi.material_override = null
			_mmi_pool.append(mmi)
		else:
			child.free()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for mmi: MultiMeshInstance3D in _mmi_pool:
			if is_instance_valid(mmi):
				mmi.free()
		_mmi_pool.clear()
