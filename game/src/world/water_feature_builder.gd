class_name WaterFeatureBuilder
extends RefCounted

## S3.3.2: Integrates gl_compatibility Gerstner water bodies across all biomes:
## - Ocean coastline & surf along Coastal Cliff Rally
## - Rivers beneath bridges (NYC suspension bridge, Alpine, Forest, Autumn)
## - Desert oasis lagoons (Desert City, Desert Canyon, Savannah)
## - Frozen riverbanks (Russian City, Nordic Snow)
## - Fordable shallow water crossings with SHALLOW_WATER physics/splash VFX metadata


static func spawn_water_features_for_stage(
	parent: Node3D,
	spline: RoadSplineGenerator,
	biome: RallyEnums.BiomeType,
	stage_length_m: float
) -> Node3D:
	var water_root: Node3D = Node3D.new()
	water_root.name = "WaterFeatures"
	water_root.set_meta(&"full_loop_mesh", true)
	parent.add_child(water_root)

	var max_d: float = maxf(stage_length_m, 600.0)
	match biome:
		RallyEnums.BiomeType.COASTAL_CLIFF:
			_add_coastal_ocean_ribbon(water_root, spline, max_d)
		RallyEnums.BiomeType.NEW_YORK_CITY:
			_add_bridge_river_channel(water_root, spline, max_d * 0.34, &"river", -3.4, 64.0, 220.0)
		RallyEnums.BiomeType.DESERT_CITY, RallyEnums.BiomeType.DESERT_CANYON:
			_add_oasis_lagoon(water_root, spline, max_d * 0.28, 46.0, 34.0, 52.0)
			_add_oasis_lagoon(water_root, spline, max_d * 0.72, -48.0, 30.0, 46.0)
		RallyEnums.BiomeType.RUSSIAN_CITY, RallyEnums.BiomeType.NORDIC_SNOW:
			_add_bridge_river_channel(water_root, spline, max_d * 0.36, &"frozen_river", -2.8, 56.0, 210.0)
		RallyEnums.BiomeType.FOREST_GRAVEL, RallyEnums.BiomeType.AUTUMN_HIGHLAND:
			_add_bridge_river_channel(water_root, spline, max_d * 0.44, &"river", -3.6, 48.0, 180.0)
			_add_fordable_water_crossing(water_root, spline, max_d * 0.22, 26.0)
			_add_fordable_water_crossing(water_root, spline, max_d * 0.68, 24.0)
		RallyEnums.BiomeType.TROPICAL_RAINFOREST:
			_add_bridge_river_channel(water_root, spline, max_d * 0.46, &"river", -3.2, 52.0, 180.0)
			_add_fordable_water_crossing(water_root, spline, max_d * 0.20, 30.0)
			_add_fordable_water_crossing(water_root, spline, max_d * 0.62, 28.0)
		RallyEnums.BiomeType.ALPINE_PASS:
			_add_bridge_river_channel(water_root, spline, max_d * 0.42, &"river", -4.2, 50.0, 180.0)
		RallyEnums.BiomeType.SAVANNAH_DIRT:
			_add_oasis_lagoon(water_root, spline, max_d * 0.32, 44.0, 32.0, 48.0)
			_add_fordable_water_crossing(water_root, spline, max_d * 0.64, 24.0)

	return water_root


static func _add_coastal_ocean_ribbon(parent: Node3D, spline: RoadSplineGenerator, max_d: float) -> void:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lat_cols: Array[float] = [20.0, 42.0, 95.0, 200.0, 340.0]
	var depth_cols: Array[float] = [0.0, 0.22, 0.58, 0.88, 1.0]
	var flow_cols: Array[float] = [0.90, 0.65, 0.40, 0.28, 0.20]
	var step_m: float = 25.0
	var rows: int = int(ceil(max_d / step_m)) + 1
	var cols: int = lat_cols.size()
	var pts: Array[Vector3] = []
	var vcols: Array[Color] = []
	pts.resize(rows * cols)
	vcols.resize(rows * cols)

	for r: int in range(rows):
		var d: float = minf(float(r) * step_m, max_d)
		var s: SplineSample = spline.sample_at_distance(d)
		var sea_y: float = s.position.y - 4.8
		for c: int in range(cols):
			var p: Vector3 = s.position + s.right * lat_cols[c]
			p.y = sea_y
			var idx: int = r * cols + c
			pts[idx] = p
			vcols[idx] = Color(depth_cols[c], flow_cols[c], 0.0, 1.0)

	for r: int in range(rows - 1):
		for c: int in range(cols - 1):
			var i00: int = r * cols + c
			var i10: int = (r + 1) * cols + c
			var i01: int = r * cols + (c + 1)
			var i11: int = (r + 1) * cols + (c + 1)
			st.set_color(vcols[i00]); st.set_uv(Vector2(float(c), float(r))); st.add_vertex(pts[i00])
			st.set_color(vcols[i10]); st.set_uv(Vector2(float(c), float(r + 1))); st.add_vertex(pts[i10])
			st.set_color(vcols[i01]); st.set_uv(Vector2(float(c + 1), float(r))); st.add_vertex(pts[i01])
			st.set_color(vcols[i01]); st.set_uv(Vector2(float(c + 1), float(r))); st.add_vertex(pts[i01])
			st.set_color(vcols[i10]); st.set_uv(Vector2(float(c), float(r + 1))); st.add_vertex(pts[i10])
			st.set_color(vcols[i11]); st.set_uv(Vector2(float(c + 1), float(r + 1))); st.add_vertex(pts[i11])

	st.generate_normals()
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "CoastalOceanSurf"
	mi.mesh = st.commit()
	mi.material_override = PbrMaterialFactory.create_water_material(&"ocean")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta(&"full_loop_mesh", true)
	parent.add_child(mi)


static func _add_bridge_river_channel(
	parent: Node3D,
	spline: RoadSplineGenerator,
	dist_m: float,
	preset: StringName,
	y_offset: float,
	width_m: float,
	span_m: float
) -> void:
	var s: SplineSample = spline.sample_at_distance(dist_m)
	var mesh: ArrayMesh = _build_subdivided_water_strip(width_m, span_m, 8, 12, 0.72)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "RiverChannel_%s_%d" % [String(preset), int(dist_m)]
	mi.mesh = mesh
	mi.material_override = PbrMaterialFactory.create_water_material(preset)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = s.position + Vector3(0.0, y_offset, 0.0)
	var yaw: float = atan2(s.forward.x, s.forward.z)
	mi.rotation = Vector3(0.0, yaw, 0.0)
	mi.set_meta(&"full_loop_mesh", true)
	parent.add_child(mi)


static func _add_oasis_lagoon(
	parent: Node3D,
	spline: RoadSplineGenerator,
	dist_m: float,
	lat_m: float,
	rad_x: float,
	rad_z: float
) -> void:
	var s: SplineSample = spline.sample_at_distance(dist_m)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: int = 5
	var segs: int = 24
	var center_p: Vector3 = Vector3.ZERO
	var center_c: Color = Color(1.0, 0.25, 0.0, 1.0)

	var ring_pts: Array[Array] = []
	var ring_cols: Array[Array] = []
	for r: int in range(1, rings + 1):
		var frac: float = float(r) / float(rings)
		var depth_v: float = clampf(1.0 - frac * frac, 0.0, 1.0)
		var r_pts: Array[Vector3] = []
		var r_cols: Array[Color] = []
		for i: int in range(segs + 1):
			var ang: float = float(i) / float(segs) * TAU
			var wobble: float = 1.0 + 0.10 * sin(ang * 3.0 + dist_m * 0.05)
			r_pts.append(Vector3(cos(ang) * rad_x * frac * wobble, 0.0, sin(ang) * rad_z * frac * wobble))
			r_cols.append(Color(depth_v, 0.22 * (1.0 - depth_v), 0.0, 1.0))
		ring_pts.append(r_pts)
		ring_cols.append(r_cols)

	# Inner fan
	var r0_p: Array = ring_pts[0]
	var r0_c: Array = ring_cols[0]
	for i: int in range(segs):
		st.set_color(center_c); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_p)
		st.set_color(r0_c[i] as Color); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(r0_p[i] as Vector3)
		st.set_color(r0_c[i + 1] as Color); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(r0_p[i + 1] as Vector3)
	# Outer concentric rings
	for r: int in range(rings - 1):
		var in_p: Array = ring_pts[r]
		var out_p: Array = ring_pts[r + 1]
		var in_c: Array = ring_cols[r]
		var out_c: Array = ring_cols[r + 1]
		for i: int in range(segs):
			st.set_color(in_c[i] as Color); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(in_p[i] as Vector3)
			st.set_color(out_c[i] as Color); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(out_p[i] as Vector3)
			st.set_color(out_c[i + 1] as Color); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(out_p[i + 1] as Vector3)
			st.set_color(in_c[i] as Color); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(in_p[i] as Vector3)
			st.set_color(out_c[i + 1] as Color); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(out_p[i + 1] as Vector3)
			st.set_color(in_c[i + 1] as Color); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(in_p[i + 1] as Vector3)

	st.generate_normals()
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "DesertOasisLagoon_%d" % int(dist_m)
	mi.mesh = st.commit()
	mi.material_override = PbrMaterialFactory.create_water_material(&"oasis")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = s.position + s.right * lat_m + Vector3(0.0, -0.25, 0.0)
	mi.set_meta(&"full_loop_mesh", true)
	parent.add_child(mi)


static func _add_fordable_water_crossing(
	parent: Node3D,
	spline: RoadSplineGenerator,
	dist_m: float,
	length_m: float
) -> void:
	var s: SplineSample = spline.sample_at_distance(dist_m)
	var width_m: float = maxf(s.road_half_width * 2.0 + 12.0, 22.0)
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "ShallowWaterFord_%d" % int(dist_m)
	mi.mesh = _build_subdivided_water_strip(length_m, width_m, 6, 8, 0.88)
	mi.material_override = PbrMaterialFactory.create_water_material(&"shallow_ford")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = s.position + Vector3(0.0, 0.06, 0.0)
	var yaw: float = atan2(s.forward.x, s.forward.z)
	mi.rotation = Vector3(0.0, yaw, 0.0)
	mi.set_meta(&"full_loop_mesh", true)
	parent.add_child(mi)

	# Surface-truth StaticBody3D pad triggers SHALLOW_WATER hydroplaning + splash VFX in RallyVehicleBody
	var pad: StaticBody3D = StaticBody3D.new()
	pad.name = "ShallowWaterSurfacePad_%d" % int(dist_m)
	pad.set_meta(&"override_surface_type", int(RallyEnums.SurfaceType.SHALLOW_WATER))
	pad.set_meta(&"wetness", 1.0)
	pad.position = s.position + Vector3(0.0, 0.01, 0.0)
	pad.rotation = Vector3(0.0, yaw, 0.0)
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(s.road_half_width * 2.0 + 2.0, 0.05, length_m)
	col.shape = box
	pad.add_child(col)
	pad.set_meta(&"full_loop_mesh", true)
	parent.add_child(pad)


static func _build_subdivided_water_strip(
	len_z: float,
	span_x: float,
	seg_z: int,
	seg_x: int,
	flow_val: float
) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = seg_x + 1
	var rows: int = seg_z + 1
	var pts: Array[Vector3] = []
	var vcols: Array[Color] = []
	pts.resize(rows * cols)
	vcols.resize(rows * cols)
	for r: int in range(rows):
		var tz: float = float(r) / float(seg_z)
		var z: float = (tz - 0.5) * len_z
		var bank_depth: float = sin(tz * PI)
		for c: int in range(cols):
			var tx: float = float(c) / float(seg_x)
			var x: float = (tx - 0.5) * span_x
			var edge_depth: float = sin(tx * PI)
			var d_val: float = clampf(bank_depth * (0.35 + 0.65 * edge_depth), 0.0, 1.0)
			var idx: int = r * cols + c
			pts[idx] = Vector3(x, 0.0, z)
			vcols[idx] = Color(d_val, flow_val, 0.0, 1.0)

	for r: int in range(seg_z):
		for c: int in range(seg_x):
			var i00: int = r * cols + c
			var i10: int = (r + 1) * cols + c
			var i01: int = r * cols + (c + 1)
			var i11: int = (r + 1) * cols + (c + 1)
			st.set_color(vcols[i00]); st.set_uv(Vector2(float(c), float(r))); st.add_vertex(pts[i00])
			st.set_color(vcols[i10]); st.set_uv(Vector2(float(c), float(r + 1))); st.add_vertex(pts[i10])
			st.set_color(vcols[i01]); st.set_uv(Vector2(float(c + 1), float(r))); st.add_vertex(pts[i01])
			st.set_color(vcols[i01]); st.set_uv(Vector2(float(c + 1), float(r))); st.add_vertex(pts[i01])
			st.set_color(vcols[i10]); st.set_uv(Vector2(float(c), float(r + 1))); st.add_vertex(pts[i10])
			st.set_color(vcols[i11]); st.set_uv(Vector2(float(c + 1), float(r + 1))); st.add_vertex(pts[i11])
	st.generate_normals()
	return st.commit()
