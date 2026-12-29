---
trigger: model_decision
description: Enforce VehicleBuildSpec single-source-of-truth persistence and visual/physics parity across Garage, SaveManager, StageLaunchConfig, RallyVehicleRig, GlbVehicleAdapter, and RallyVehicleBody.
---

# Rule: `VehicleBuildSpec` Persistence Parity

1. **Single Source of Truth:** All vehicle selections and customizations (vehicle ID, livery, paint hex/finish, unique license plate, rims, calipers, tyre compound, aero kit, window tint, and engine/turbo/nitrous/suspension/brake/diff upgrades) must flow through `VehicleBuildSpec`.
2. **Zero Silent Fallback:** Persist `VehicleBuildSpec` through atomic SHA-256 `SaveManager` → `StageLaunchConfig` → `rally_stage.gd`. Both `RallyVehicleRig` (14 procedural cars) and `GlbVehicleAdapter` (9 CC0 GLB cars) + `RallyVehicleBody` must apply the exact saved spec.
3. **Unique Identity & Clean UI:** Never share hardcoded `UR-07` plates across player and AI cars, never emit duplicate `(CC0) (CC0 4x4)` labels, and never hardcode track counts (`"10 Global Tracks"`) when `TrackConfig` is the registry.
4. **Mandatory Verification:** Any edit touching garage, save data, or vehicle spawning must pass `test_garage_stage_persistence.gd` and `python scripts/run_tests.py` with `0` `SCRIPT ERROR` lines.
