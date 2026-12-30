extends RefCounted


func test_light_bump_causes_no_damage() -> String:
	var dmg: VehicleDamageController = VehicleDamageController.new()
	var res: Dictionary = dmg.apply_impact(Vector3(0.0, 0.3, -1.8), 900.0)
	if bool(res["damaged"]) or not is_equal_approx(dmg.state.overall_integrity(), 1.0):
		return "Light bump below threshold should not damage vehicle"
	return ""


func test_frontal_and_rear_impacts_degrade_mechanics_and_visuals() -> String:
	var dmg: VehicleDamageController = VehicleDamageController.new()
	var rig: RallyVehicleRig = RallyVehicleRig.new()

	# Heavy front-left impact
	dmg.apply_impact(Vector3(-0.7, 0.3, -1.9), 15000.0)
	var mods_front: Dictionary = dmg.compute_mechanical_modifiers()
	var power_m: float = float(mods_front["engine_power_mult"])
	var pull_bias: float = float(mods_front["steering_pull_bias"])

	# Heavy rear impact should detach rear wing
	dmg.apply_impact(Vector3(0.0, 0.5, 1.9), 16000.0)
	dmg.apply_impact(Vector3(0.0, 0.5, 1.9), 12000.0)
	var mods_rear: Dictionary = dmg.compute_mechanical_modifiers()
	dmg.apply_visual_damage(rig)
	var wing_vis_damaged: bool = rig.rear_wing.visible
	var repair_cost: int = dmg.estimate_repair_cost()

	dmg.repair_all(rig)
	var wing_vis_repaired: bool = rig.rear_wing.visible
	var integrity_repaired: float = dmg.state.overall_integrity()
	rig.free()

	if power_m >= 0.9:
		return "Expected heavy front impact to reduce engine power mult, got %.2f" % power_m
	if is_zero_approx(pull_bias):
		return "Expected asymmetric FL impact to introduce steering pull bias"
	if wing_vis_damaged or float(mods_rear["aero_downforce_mult"]) >= 0.9:
		return "Expected rear impact to detach rear wing and reduce aero downforce"
	if repair_cost <= 0 or not wing_vis_repaired or not is_equal_approx(integrity_repaired, 1.0):
		return "Repair flow failed (cost=%d, wing=%s, integrity=%.2f)" % [repair_cost, str(wing_vis_repaired), integrity_repaired]
	return ""


func test_crumple_debris_cracked_glass_broken_lights_and_glb_repair() -> String:
	var dmg: VehicleDamageController = VehicleDamageController.new()
	var rig: RallyVehicleRig = RallyVehicleRig.new()
	var glb_entry: Dictionary = VehicleRoster.get_vehicle_by_id(&"car_ext_quaternius_suv")
	var adapter: GlbVehicleAdapter = GlbVehicleAdapter.new()
	adapter.load_glb_vehicle(str(glb_entry["external_glb_path"]), float(glb_entry.get("glb_scale", 1.0)), float(glb_entry.get("glb_yaw_offset_deg", 180.0)))

	# Severe frontal & side impacts trigger crumple, cracked glass, detached splitter/mirrors, broken lights
	var res_f: Dictionary = dmg.apply_impact(Vector3(0.0, 0.3, -1.9), 18000.0)
	dmg.apply_impact(Vector3(-0.9, 0.4, 0.0), 16000.0)
	dmg.apply_visual_damage(rig, adapter)
	var holder: Node3D = Node3D.new()
	var debris: RigidBody3D = dmg.spawn_detached_debris(holder, Vector3.ZERO)

	var glass_n: MeshInstance3D = rig.body_root.get_node_or_null("GreenhouseGlass") as MeshInstance3D
	var cracked_ok: bool = dmg.glass_cracked and glass_n != null and glass_n.material_override != null
	var crumple_ok: bool = rig.body_root.scale.z < 0.99 and adapter._body_pivot.scale.z < 0.99
	var lights_ok: bool = dmg.headlights_broken and is_zero_approx(rig.headlight_lens_material.emission_energy_multiplier)
	var split_ok: bool = dmg.front_splitter_detached and (res_f.get("detached_parts", []) as Array).has(&"front_splitter")
	var debris_ok: bool = debris != null and dmg.debris_spawned_count == 1

	# Garage repair restores 100% of procedural & GLB visuals
	dmg.repair_all(rig, adapter)
	var repaired_ok: bool = (
		is_equal_approx(rig.body_root.scale.z, 1.0)
		and is_equal_approx(adapter._body_pivot.scale.z, 1.0)
		and not dmg.glass_cracked
		and not dmg.headlights_broken
		and not dmg.front_splitter_detached
		and (glass_n.material_override == null if glass_n != null else false)
	)
	holder.free()
	rig.free()
	adapter.free()

	if not (cracked_ok and crumple_ok and lights_ok and split_ok and debris_ok):
		return "Visual damage mismatch (cracked=%s, crumple=%s, lights=%s, split=%s, debris=%s)" % [str(cracked_ok), str(crumple_ok), str(lights_ok), str(split_ok), str(debris_ok)]
	if not repaired_ok:
		return "Garage repair failed to restore crumple/glass/lights/splitter across procedural & GLB rigs"
	return ""
