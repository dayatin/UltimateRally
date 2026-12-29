class_name PropScatterData
extends RefCounted

const GUARDRAIL_COLLIDER_HEIGHT_M: float = 1.25
const GUARDRAIL_COLLIDER_BASE_SINK_M: float = -0.35
const GUARDRAIL_FRICTION: float = 0.08
const GUARDRAIL_BOUNCE: float = 0.12

var chunk_index: int = 0
var biome_id: RallyEnums.BiomeType = RallyEnums.BiomeType.FOREST_GRAVEL
var tree_transforms: Array[Transform3D] = []
var rock_transforms: Array[Transform3D] = []
var cliff_transforms: Array[Transform3D] = []
var shrub_transforms: Array[Transform3D] = []
var marker_transforms: Array[Transform3D] = []
var guardrail_transforms: Array[Transform3D] = []
var bollard_transforms: Array[Transform3D] = []
var pebble_transforms: Array[Transform3D] = []
var debris_transforms: Array[Transform3D] = []
var fern_transforms: Array[Transform3D] = []
var arch_transforms: Array[Transform3D] = []


func total_instance_count() -> int:
	return (
		tree_transforms.size()
		+ rock_transforms.size()
		+ cliff_transforms.size()
		+ shrub_transforms.size()
		+ marker_transforms.size()
		+ guardrail_transforms.size()
		+ bollard_transforms.size()
		+ pebble_transforms.size()
		+ debris_transforms.size()
		+ fern_transforms.size()
		+ arch_transforms.size()
	)


func build_multimesh_instances(
	profile: BiomeVisualProfile,
	quality_tier: RallyEnums.QualityTier = RallyEnums.QualityTier.HIGH,
	mmi_pool: Array[MultiMeshInstance3D] = []
) -> Array[MultiMeshInstance3D]:
	var nodes: Array[MultiMeshInstance3D] = []
	var is_mobile_low: bool = (quality_tier == RallyEnums.QualityTier.LOW)

	if not tree_transforms.is_empty():
		var tree_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_tree_mesh(profile)
		var tree_mmi: MultiMeshInstance3D = _make_mmi("TreesMMI", tree_mesh, tree_transforms, 180.0 if is_mobile_low else 260.0, 22.0, mmi_pool)
		tree_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if is_mobile_low else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		nodes.append(tree_mmi)

	if not rock_transforms.is_empty():
		var rock_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_rock_mesh(profile)
		var rock_mmi: MultiMeshInstance3D = _make_mmi("RocksMMI", rock_mesh, rock_transforms, 165.0, 18.0, mmi_pool)
		rock_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var rock_mat_ov: Material = EnvironmentPropMeshBuilder.get_rock_material_override(profile)
		if rock_mat_ov != null:
			rock_mmi.material_override = rock_mat_ov
		nodes.append(rock_mmi)

	if not cliff_transforms.is_empty():
		var cliff_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_cliff_mesh(profile)
		var cliff_mmi: MultiMeshInstance3D = _make_mmi("CliffsMMI", cliff_mesh, cliff_transforms, 360.0, 28.0, mmi_pool)
		cliff_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodes.append(cliff_mmi)

	if not shrub_transforms.is_empty():
		var shrub_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_shrub_mesh(profile)
		var shrub_mmi: MultiMeshInstance3D = _make_mmi("ShrubsMMI", shrub_mesh, shrub_transforms, 110.0, 14.0, mmi_pool)
		shrub_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodes.append(shrub_mmi)

	if not marker_transforms.is_empty():
		var marker_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_marker_mesh()
		var mark_mmi: MultiMeshInstance3D = _make_mmi("MarkersMMI", marker_mesh, marker_transforms, 160.0, 12.0, mmi_pool)
		mark_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodes.append(mark_mmi)

	if not guardrail_transforms.is_empty():
		var guard_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_guardrail_mesh(profile)
		var guard_mmi: MultiMeshInstance3D = _make_mmi("GuardrailsMMI", guard_mesh, guardrail_transforms, 180.0, 16.0, mmi_pool)
		guard_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodes.append(guard_mmi)

	if not bollard_transforms.is_empty():
		var bollard_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_bollard_mesh()
		var bol_mmi: MultiMeshInstance3D = _make_mmi("BollardsMMI", bollard_mesh, bollard_transforms, 165.0, 12.0, mmi_pool)
		bol_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodes.append(bol_mmi)

	if not is_mobile_low and not pebble_transforms.is_empty():
		var pebble_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_pebble_cluster_mesh(profile)
		var peb_mmi: MultiMeshInstance3D = _make_mmi("PebblesMMI", pebble_mesh, pebble_transforms, 55.0, 10.0, mmi_pool)
		peb_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodes.append(peb_mmi)

	if not is_mobile_low and not debris_transforms.is_empty():
		var debris_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_debris_mesh(profile)
		var deb_mmi: MultiMeshInstance3D = _make_mmi("DebrisMMI", debris_mesh, debris_transforms, 72.0, 10.0, mmi_pool)
		deb_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodes.append(deb_mmi)

	if not is_mobile_low and not fern_transforms.is_empty():
		var fern_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_fern_mesh(profile)
		if fern_mesh != null:
			var fern_mmi: MultiMeshInstance3D = _make_mmi("FernsMMI", fern_mesh, fern_transforms, 68.0, 12.0, mmi_pool)
			fern_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nodes.append(fern_mmi)

	if not arch_transforms.is_empty():
		var arch_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_arch_mesh(profile)
		if arch_mesh != null:
			var arch_mmi: MultiMeshInstance3D = _make_mmi("ArchesMMI", arch_mesh, arch_transforms, 320.0, 24.0, mmi_pool)
			arch_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			nodes.append(arch_mmi)

	return nodes


static func _make_mmi(
	node_name: String,
	mesh: Mesh,
	transforms: Array[Transform3D],
	vis_range_end: float = 0.0,
	vis_range_margin: float = 12.0,
	mmi_pool: Array[MultiMeshInstance3D] = []
) -> MultiMeshInstance3D:
	var mmi: MultiMeshInstance3D
	var mm: MultiMesh
	if not mmi_pool.is_empty():
		mmi = mmi_pool.pop_back()
		mmi.visible = true
		mmi.material_override = null
		mm = mmi.multimesh
		if mm == null:
			mm = MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mmi.multimesh = mm
	else:
		mmi = MultiMeshInstance3D.new()
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mmi.multimesh = mm
	mmi.name = node_name
	mmi.visibility_range_end = vis_range_end if vis_range_end > 0.0 else 0.0
	mmi.visibility_range_end_margin = vis_range_margin if vis_range_end > 0.0 else 0.0
	mm.mesh = mesh
	if mm.instance_count != transforms.size():
		mm.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	return mmi


## Builds a continuous, non-rideable inward-deflecting guardrail ribbon StaticBody3D
## (height 1.25 m, low friction 0.08, buried flared end-terminals) from guardrail_transforms (S2.1.2 / EC-15).
func build_guardrail_collider_body() -> StaticBody3D:
	if guardrail_transforms.is_empty():
		return null

	var faces: PackedVector3Array = PackedVector3Array()
	# Group consecutive guardrail segments into continuous runs (break if gap > 5.5 m)
	var runs: Array[Array] = []
	var cur_run: Array[Transform3D] = []
	for xf: Transform3D in guardrail_transforms:
		if cur_run.is_empty():
			cur_run.append(xf)
		else:
			var prev: Transform3D = cur_run[cur_run.size() - 1]
			if prev.origin.distance_to(xf.origin) <= 5.5:
				cur_run.append(xf)
			else:
				runs.append(cur_run)
				cur_run = [xf]
	if not cur_run.is_empty():
		runs.append(cur_run)

	for run: Array in runs:
		if run.is_empty():
			continue
		var pts: Array[Vector3] = []
		var rights: Array[Vector3] = []
		var fwds: Array[Vector3] = []
		for k: int in range(run.size()):
			var xf: Transform3D = run[k] as Transform3D
			var fwd: Vector3 = (-xf.basis.z).normalized()
			var right: Vector3 = xf.basis.x.normalized()
			if k == 0:
				# Buried flared start terminal (angled outward away from roadbed & sloped into ground)
				var term_start: Vector3 = xf.origin - fwd * 2.4 + right * 0.65
				pts.append(term_start)
				rights.append(right)
				fwds.append(fwd)
			pts.append(xf.origin)
			rights.append(right)
			fwds.append(fwd)
			if k == run.size() - 1:
				var term_end: Vector3 = xf.origin + fwd * 2.4 + right * 0.65
				pts.append(term_end)
				rights.append(right)
				fwds.append(fwd)

		# Extrude continuous 1.25 m tall, slightly inward-canted vertical ribbon (non-rideable!)
		for k: int in range(pts.size() - 1):
			var is_start_term: bool = (k == 0)
			var is_end_term: bool = (k == pts.size() - 2)
			var h0: float = 0.05 if is_start_term else GUARDRAIL_COLLIDER_HEIGHT_M
			var h1: float = 0.05 if is_end_term else GUARDRAIL_COLLIDER_HEIGHT_M
			var p0_bot: Vector3 = pts[k] + Vector3(0.0, GUARDRAIL_COLLIDER_BASE_SINK_M, 0.0)
			var p1_bot: Vector3 = pts[k + 1] + Vector3(0.0, GUARDRAIL_COLLIDER_BASE_SINK_M, 0.0)
			# Subtle 0.10 m inward cant at top deflects impacts smoothly back onto roadbed
			var p0_top: Vector3 = pts[k] + Vector3(0.0, h0, 0.0) - rights[k] * 0.10
			var p1_top: Vector3 = pts[k + 1] + Vector3(0.0, h1, 0.0) - rights[k + 1] * 0.10
			# Two-sided vertical deflecting ribbon
			faces.append(p0_bot); faces.append(p1_bot); faces.append(p1_top)
			faces.append(p0_bot); faces.append(p1_top); faces.append(p0_top)

	if faces.is_empty():
		return null

	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)

	var phys_mat: PhysicsMaterial = PhysicsMaterial.new()
	phys_mat.friction = GUARDRAIL_FRICTION
	phys_mat.bounce = GUARDRAIL_BOUNCE

	var body: StaticBody3D = StaticBody3D.new()
	body.name = "GuardrailBarrierBody"
	body.physics_material_override = phys_mat
	body.set_meta(&"is_guardrail_barrier", true)
	body.set_meta(&"barrier_height_m", GUARDRAIL_COLLIDER_HEIGHT_M)

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "GuardrailRibbonShape"
	col.shape = shape
	body.add_child(col)
	return body
