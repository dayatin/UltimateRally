---
description: Upgrade a procedural RallyVehicleRig to a ground-validated sculpted widebody GLB with full VehicleBuildSpec and cockpit parity.
---

# Workflow: `/vehicle-glb-swap`

1. Read skill `.agents/skills/vehicle-glb-swap/SKILL.md`.
2. Generate/export the sculpted widebody GLB via Podman Blender `3.4.1` (`tools/blender/blender_pipeline.py`).
3. Validate with `python scripts/validate_glb.py --check-ground <glb>` and `python scripts/validate_assets.py`.
4. Wire through `GlbVehicleAdapter` / `VehicleRoster`, confirming wheel mounts, `VehicleBuildSpec` slots, cockpit fit, and damage.
5. Verify with `python scripts/run_tests.py` and OpenGL 3.3 close-up captures.
