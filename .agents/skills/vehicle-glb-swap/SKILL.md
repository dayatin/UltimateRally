---
name: vehicle-glb-swap
description: Replace a procedural RallyVehicleRig silhouette with a sculpted, ground-validated Blender 3.4.1 widebody GLB preserving wheel spacing, VehicleBuildSpec customization, cockpit alignment, and LOD2 proxies.
---

# Skill: Vehicle GLB Swap & Parity Check

## When to Use
- Upgrading any of the 14 procedural rally vehicles (`S2.1.1`–`S2.1.2`) to sculpted widebody `.glb` silhouettes or modifying `GlbVehicleAdapter`.

## Exclusions
- Do NOT alter `VehicleConfig` torque/mass/drivetrain curves unless explicitly scoped to a physics subphase.

## Procedure
1. Export Y-up widebody GLB from Podman Blender `3.4.1` (`tools/blender/blender_pipeline.py`) with beveled arches, roof scoop, louvers, dual recessed exhausts, carbon rear wing, mud flaps, tow hooks, multi-segment HDR taillights, baked vertex AO, and `<= 3` shared material slots.
2. Validate geometry & grounding: `python scripts/validate_glb.py --check-ground <glb>`.
3. Register or update license entry in `game/assets/LICENSES.json` and run `python scripts/validate_assets.py`.
4. Verify wheel mount alignment, `VehicleBuildSpec` paint/plate/rim/caliper/tint/aero slots, `CockpitInteriorBuilder` fit, and `VehicleDamageController` crumple/glass/debris.
5. Run `python scripts/run_tests.py` and inspect close-up OpenGL 3.3 garage & stage captures.
