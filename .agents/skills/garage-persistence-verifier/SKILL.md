---
name: garage-persistence-verifier
description: Verify VehicleBuildSpec single-source-of-truth persistence across Garage UI, atomic SHA-256 SaveManager, StageLaunchConfig, RallyVehicleRig, GlbVehicleAdapter, and RallyVehicleBody. Do NOT use for terrain or shader work.
---

# Skill: `garage-persistence-verifier`

## Procedure
1. Confirm all visual and performance fields live in `VehicleBuildSpec` (`game/src/vehicles/vehicle_build_spec.gd`).
2. Verify `SaveManager` round-trips `VehicleBuildSpec` through atomic SHA-256 JSON without silent fallback.
3. Confirm both `RallyVehicleRig` (14 procedural cars) and `GlbVehicleAdapter` (9 CC0 GLB cars) + `RallyVehicleBody` reflect the exact saved spec on turntable and live stage.
4. Inspect test runner options (`python scripts/run_tests.py --help` if supported) and run `python scripts/run_tests.py` verifying `test_garage_stage_persistence.gd` and `0` `SCRIPT ERROR` lines.

## Progressive Disclosure
- Parity checklist: [references/persistence-parity-checklist.md](references/persistence-parity-checklist.md)
