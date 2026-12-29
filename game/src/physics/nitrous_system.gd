class_name NitrousSystem
extends RefCounted

## S2.3.2 — Active Nitrous (N2O) System (separate from turbo BAR).
## Earns charge from drifts, airtime, slipstreaming, and near-misses;
## triggers torque surge, blue N2O exhaust flames, FOV kick, and thermal cooldown.

const MIN_ENGAGE_CHARGE: float = 0.12
const BASE_DRAIN_PER_S: float = 0.26
const FULL_DEPLETION_COOLDOWN_S: float = 2.5
const RELEASE_VALVE_COOLDOWN_S: float = 0.30
const DRIFT_CHARGE_PER_S: float = 0.11
const AIRTIME_CHARGE_PER_S: float = 0.18
const SLIPSTREAM_CHARGE_PER_S: float = 0.14
const NEAR_MISS_BONUS: float = 0.15

var upgrade_level: int = 0
var charge: float = 0.50
var is_active: bool = false
var cooldown_s: float = 0.0
var is_slipstreaming: bool = false


func reset(initial_charge: float = 0.50) -> void:
	charge = clampf(initial_charge, 0.0, 1.0)
	is_active = false
	cooldown_s = 0.0
	is_slipstreaming = false


func configure_level(level: int) -> void:
	upgrade_level = clampi(level, 0, 3)


func get_torque_multiplier() -> float:
	if not is_active:
		return 1.0
	return 1.28 + 0.07 * float(upgrade_level)


func get_capacity_scale() -> float:
	return 1.0 + 0.18 * float(upgrade_level)


func award_near_miss() -> void:
	if not is_active:
		charge = clampf(charge + NEAR_MISS_BONUS, 0.0, 1.0)


func step(
	want_nitrous: bool,
	speed_mps: float,
	slip_angle_rad: float,
	is_airborne: bool,
	delta: float
) -> float:
	var dt: float = maxf(delta, 0.0)
	if cooldown_s > 0.0:
		cooldown_s = maxf(cooldown_s - dt, 0.0)

	var was_active: bool = is_active
	if want_nitrous and cooldown_s <= 0.0 and (was_active or charge >= MIN_ENGAGE_CHARGE) and charge > 0.001:
		is_active = true
		var drain: float = (BASE_DRAIN_PER_S / get_capacity_scale()) * dt
		charge = maxf(charge - drain, 0.0)
		if charge <= 0.001:
			charge = 0.0
			is_active = false
			cooldown_s = FULL_DEPLETION_COOLDOWN_S
	else:
		if was_active:
			cooldown_s = maxf(cooldown_s, RELEASE_VALVE_COOLDOWN_S)
		is_active = false
		# Earn N2O charge through aggressive rally driving when not firing
		var gain: float = 0.0
		if absf(slip_angle_rad) > 0.22 and speed_mps > 12.0 and not is_airborne:
			gain += DRIFT_CHARGE_PER_S * dt
		if is_airborne and speed_mps > 14.0:
			gain += AIRTIME_CHARGE_PER_S * dt
		if is_slipstreaming and speed_mps > 16.0:
			gain += SLIPSTREAM_CHARGE_PER_S * dt
		if gain > 0.0:
			charge = clampf(charge + gain, 0.0, 1.0)

	return get_torque_multiplier()
