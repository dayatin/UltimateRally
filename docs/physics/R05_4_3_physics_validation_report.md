# STAGE R05 — Vehicle Physics & Driving Realism Validation Report (`R05.4.3`)

**Date:** 2026-12-27  
**Engine:** Godot `4.7.2-stable` (fixed `120 Hz` physics tick)  
**Test Suite Result:** **`106 passed, 0 failed`** (`0` script errors, `0` leaks)

## Summary of Completed Subphases (`STAGE R05`)
| Subphase | Deliverable | Key Verification |
|---|---|---|
| `R05.1.1` | Starter FWD tune (`285 Nm / 1.05 bar / 4.30` FD, resolves `ISS-008`), `drivetrain_efficiency = 0.92`, downshift hysteresis, manual reverse lockout | `test_torque_curve_and_transmission_progression` |
| `R05.1.2` | WRC center-diff AWD handbrake decouple, airborne brake/handbrake wheel decay | `test_awd_handbrake_decouple_and_steering_symmetry` |
| `R05.1.3` | Explicit mass-scaled rally chassis inertia tensor (`Iyy > Ixx > Izz`) | `test_weight_transfer_and_inertia_tensor` |
| `R05.2.1` | Digressive dual-slope rally damper (`knee = 0.35 m/s`, `0.38` blow-off) + first-frame airborne touchdown spike guard | `test_digressive_damper_and_bump_stop` |
| `R05.2.2` | Smooth analog handbrake lateral-grip blend + low-speed brake hill-hold damping | `test_friction_ellipse_and_load_sensitivity` |
| `R05.2.3` | Per-surface viscous plowing drag (`mud/snow/grass`) + high-speed wet hydroplaning (`> 18 m/s`) | `test_surface_dependent_drag_and_hydroplaning` |
| `R05.3.1` | Mechanical LSD torque biasing (`lsd_lock_ratio = 0.55`) across `AWD`, `RWD`, and `FWD` axles | `test_lsd_transfers_torque_to_gripping_wheel` |
| `R05.3.2` | Self-aligning countersteer assist (`countersteer_assist = 0.28`) + high-angle drift yaw recovery damping | `test_countersteer_assist_and_drift_recovery` |
| `R05.3.3` | Toggleable `abs_enabled`, `traction_control_enabled`, `stability_control_enabled` (`compute_assisted_torques()`) | `test_abs_tc_and_stability_assists` |
| `R05.4.1` | Proving-ground gravel accel/brake/steer check (`FWD 5.87 m/s` in `2s`, `AWD > FWD`, `+1.32 m` steer in `0.75s`) | `test_roster_accel_brake_and_steer_validation` |
| `R05.4.2` | Multi-surface transition, `10°` ramp climb/jump, zero ground penetration, barrier non-tunneling | `test_slopes_jumps_collisions_and_transitions` |
| `R05.4.3` | Two-run `120 Hz` scripted throttle/steer/handbrake/brake determinism verification (`Δpos < 0.02 m`, `Δv < 0.02 m/s`) | `test_physics_step_determinism_and_reproducibility` |

## Open Non-Blocking Issues
- `ISS-002` (P2-MEDIUM): Cockpit interior & animated driver → **`STAGE R06` / `R06.1.3`** (next stage!).
- `ISS-005` (P2-MEDIUM): 3 ObjectDB leaks in standalone probe exit (0 leaks in `run_tests.py`).
- `ISS-006` (P2-MEDIUM): Multiplayer & online systems → `STAGE R12`.
- `ISS-007` (P2-MEDIUM): Non-Windows runtime verification → `STAGE R14`.
