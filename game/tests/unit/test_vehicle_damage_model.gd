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
