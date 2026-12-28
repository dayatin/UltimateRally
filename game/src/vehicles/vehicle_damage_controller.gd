class_name VehicleDamageController
extends RefCounted

const MIN_IMPACT_IMPULSE_NS: float = 1800.0
const SEVERE_IMPACT_IMPULSE_NS: float = 16000.0

var state: DamageState = DamageState.new()
var rear_wing_detached: bool = false
var total_impacts_taken: int = 0


func reset_damage() -> void:
	state = DamageState.new()
	rear_wing_detached = false
	total_impacts_taken = 0


func apply_impact(local_hit_pos: Vector3, impulse_ns: float, sensitivity: float = 1.0) -> Dictionary:
	if impulse_ns < MIN_IMPACT_IMPULSE_NS:
		return {"damaged": false, "severity": 0.0, "zone": "none"}

	total_impacts_taken += 1
	var norm_sev: float = clampf(
		((impulse_ns - MIN_IMPACT_IMPULSE_NS) / (SEVERE_IMPACT_IMPULSE_NS - MIN_IMPACT_IMPULSE_NS)) * sensitivity,
		0.03,
		0.85
	)

	var zone: String = "center"
	if local_hit_pos.z < -0.6:
		zone = "front"
		state.body_front = clampf(state.body_front - norm_sev, 0.0, 1.0)
		state.engine = clampf(state.engine - norm_sev * 0.65, 0.0, 1.0)
		state.headlights = clampf(state.headlights - norm_sev * 0.95, 0.0, 1.0)
		if local_hit_pos.x <= 0.0:
			state.suspension_fl = clampf(state.suspension_fl - norm_sev * 0.55, 0.0, 1.0)
			state.tyre_fl = clampf(state.tyre_fl - norm_sev * 0.50, 0.0, 1.0)
		if local_hit_pos.x >= 0.0:
			state.suspension_fr = clampf(state.suspension_fr - norm_sev * 0.55, 0.0, 1.0)
			state.tyre_fr = clampf(state.tyre_fr - norm_sev * 0.50, 0.0, 1.0)
	elif local_hit_pos.z > 0.6:
		zone = "rear"
		state.body_rear = clampf(state.body_rear - norm_sev, 0.0, 1.0)
		state.transmission = clampf(state.transmission - norm_sev * 0.45, 0.0, 1.0)
		if local_hit_pos.x <= 0.0:
			state.suspension_rl = clampf(state.suspension_rl - norm_sev * 0.50, 0.0, 1.0)
			state.tyre_rl = clampf(state.tyre_rl - norm_sev * 0.45, 0.0, 1.0)
		if local_hit_pos.x >= 0.0:
			state.suspension_rr = clampf(state.suspension_rr - norm_sev * 0.50, 0.0, 1.0)
			state.tyre_rr = clampf(state.tyre_rr - norm_sev * 0.45, 0.0, 1.0)
		if state.body_rear < 0.35:
			rear_wing_detached = true
	elif local_hit_pos.x < 0.0:
		zone = "left"
		state.body_left = clampf(state.body_left - norm_sev, 0.0, 1.0)
		state.suspension_fl = clampf(state.suspension_fl - norm_sev * 0.45, 0.0, 1.0)
		state.suspension_rl = clampf(state.suspension_rl - norm_sev * 0.45, 0.0, 1.0)
		state.tyre_fl = clampf(state.tyre_fl - norm_sev * 0.35, 0.0, 1.0)
	else:
		zone = "right"
		state.body_right = clampf(state.body_right - norm_sev, 0.0, 1.0)
		state.suspension_fr = clampf(state.suspension_fr - norm_sev * 0.45, 0.0, 1.0)
		state.suspension_rr = clampf(state.suspension_rr - norm_sev * 0.45, 0.0, 1.0)
		state.tyre_fr = clampf(state.tyre_fr - norm_sev * 0.35, 0.0, 1.0)

	return {
		"damaged": true,
		"severity": norm_sev,
		"zone": zone,
		"rear_wing_detached": rear_wing_detached,
		"overall_integrity": state.overall_integrity(),
	}


func compute_mechanical_modifiers() -> Dictionary:
	var tyre_healths: Array[float] = [state.tyre_fl, state.tyre_fr, state.tyre_rl, state.tyre_rr]
	var susp_healths: Array[float] = [state.suspension_fl, state.suspension_fr, state.suspension_rl, state.suspension_rr]

	var wheel_grip_mults: Array[float] = []
	var susp_stiff_mults: Array[float] = []
	for i: int in range(4):
		var th: float = tyre_healths[i]
		# Sharp grip drop below 0.25 simulates a rally tyre puncture
		var grip_m: float = lerpf(0.38, 1.0, th) if th > 0.25 else lerpf(0.28, 0.45, th / 0.25)
		wheel_grip_mults.append(grip_m)
		susp_stiff_mults.append(lerpf(0.55, 1.0, susp_healths[i]))

	# Asymmetric front suspension damage creates slight steering pull
	var steering_pull: float = clampf((state.suspension_fr - state.suspension_fl) * 0.18, -0.18, 0.18)

	return {
		"engine_power_mult": lerpf(0.45, 1.0, state.engine),
		"shift_delay_mult": lerpf(2.4, 1.0, state.transmission),
		"wheel_grip_mults": wheel_grip_mults,
		"suspension_stiffness_mults": susp_stiff_mults,
		"steering_pull_bias": steering_pull,
		"aero_downforce_mult": 0.42 if rear_wing_detached else 1.0,
	}


func apply_visual_damage(rig: RallyVehicleRig) -> void:
	if rig == null:
		return
	if rig.rear_wing != null:
		rig.rear_wing.visible = not rear_wing_detached

	var integrity: float = state.overall_integrity()
	var dmg_frac: float = 1.0 - integrity
	rig.apply_wear_state(rig.get_dirt_wear(), dmg_frac, rig._dirt_tint)
	if rig.body_root != null:
		var tilt_x: float = (state.body_front - state.body_rear) * 0.04
		var tilt_z: float = (state.body_left - state.body_right) * 0.04
		rig.set_damage_tilt(tilt_x, tilt_z)
		rig.body_root.rotation = Vector3(tilt_x, 0.0, tilt_z)


func estimate_repair_cost(cost_per_damage_percent: int = 25) -> int:
	var dmg_percent: float = (1.0 - state.overall_integrity()) * 100.0
	var wing_fee: int = 400 if rear_wing_detached else 0
	return int(round(dmg_percent * float(cost_per_damage_percent))) + wing_fee


func repair_all(rig: RallyVehicleRig = null) -> void:
	reset_damage()
	if rig != null:
		rig.reset_wear()
		apply_visual_damage(rig)
