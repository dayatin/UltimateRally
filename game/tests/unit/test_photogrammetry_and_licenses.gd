extends RefCounted


func test_lod_chain_scaling_and_visibility_ranges() -> String:
	var base: LodChainConfig = LodChainConfig.new()
	var low: LodChainConfig = base.scaled_for_tier(RallyEnums.QualityTier.LOW)
	var ultra: LodChainConfig = base.scaled_for_tier(RallyEnums.QualityTier.ULTRA)
	if not (low.lod0_end_m < base.lod0_end_m and base.lod0_end_m < ultra.lod0_end_m):
		return "LOD0 end distance must scale monotonically with quality tier"

	var lod0: MeshInstance3D = MeshInstance3D.new()
	var lod1: MeshInstance3D = MeshInstance3D.new()
	var nodes: Array[GeometryInstance3D] = [lod0, lod1]
	base.apply_to_lod_nodes(nodes)
	var ok: bool = is_equal_approx(lod0.visibility_range_end, base.lod0_end_m) and is_equal_approx(lod1.visibility_range_begin, base.lod0_end_m)
	lod0.free()
	lod1.free()
	if not ok:
		return "apply_to_lod_nodes failed to configure seamless visibility ranges"
	return ""


func test_asset_manifest_license_validation_and_credits() -> String:
	var live_manifest: Dictionary = AssetManifestLoader.load_manifest()
	var live_errors: Array[String] = AssetManifestLoader.validate_entries(live_manifest)
	if not live_errors.is_empty():
		return "Live LICENSES.json failed validation: %s" % str(live_errors)

	var sample_bad: Dictionary = {
		"assets": [
			{"name": "ScanRock01", "path": "rocks/rock01.glb", "author": "PolyHaven", "license": "CC0-1.0"},
			{"name": "IllegalScan", "path": "rocks/nc.glb", "author": "Someone", "license": "CC-BY-NC-4.0"},
		]
	}
	var bad_errors: Array[String] = AssetManifestLoader.validate_entries(sample_bad)
	if bad_errors.size() != 1:
		return "Expected exactly 1 rejected non-commercial license, got %d" % bad_errors.size()

	var credits: String = AssetManifestLoader.build_attribution_credits(sample_bad)
	if "ScanRock01" not in credits or "PolyHaven" not in credits:
		return "Expected attribution credits to include registered third-party asset"
	return ""


func test_gltf_photogrammetry_scale_orientation_and_materials() -> String:
	var profile: BiomeVisualProfile = BiomeVisualProfile.create_for_biome(RallyEnums.BiomeType.FOREST_GRAVEL)
	var rock_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_rock_mesh(profile)
	var fern_mesh: ArrayMesh = EnvironmentPropMeshBuilder.get_fern_mesh(profile)

	if rock_mesh == null or fern_mesh == null:
		return "Failed to load normalized CC0 glTF rock_07 or fern_02 mesh"

	var r_aabb: AABB = rock_mesh.get_aabb()
	var f_aabb: AABB = fern_mesh.get_aabb()
	var r_w: float = maxf(r_aabb.size.x, r_aabb.size.z)
	var f_w: float = maxf(f_aabb.size.x, f_aabb.size.z)
	if r_w < 1.2 or r_w > 2.2 or r_aabb.position.y > 0.0:
		return "rock_07 scale/grounding invalid: width=%.2fm, min_y=%.3fm" % [r_w, r_aabb.position.y]
	if f_w < 1.2 or f_w > 2.4 or f_aabb.position.y > 0.0:
		return "fern_02 scale/grounding invalid: width=%.2fm, min_y=%.3fm" % [f_w, f_aabb.position.y]

	var r_mat: StandardMaterial3D = rock_mesh.surface_get_material(0) as StandardMaterial3D
	var f_raw: Material = fern_mesh.surface_get_material(0)
	if r_mat == null or r_mat.albedo_texture == null or not r_mat.normal_enabled:
		return "rock_07 PBR material missing albedo texture or normal map"
	var f_ok: bool = false
	if f_raw is StandardMaterial3D:
		var f_std: StandardMaterial3D = f_raw as StandardMaterial3D
		f_ok = f_std.albedo_texture != null and f_std.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	elif f_raw is ShaderMaterial:
		var f_sm: ShaderMaterial = f_raw as ShaderMaterial
		f_ok = f_sm.get_shader_parameter("albedo_tex") != null and float(f_sm.get_shader_parameter("alpha_scissor")) > 0.1
	if not f_ok:
		return "fern_02 PBR material missing albedo texture or alpha scissor cutout"
	return ""
