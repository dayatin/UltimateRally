---
trigger: model_decision
description: Enforce Asset & Material Parity (1024/2048 Desktop High/Ultra atlases vs 512 Mobile, max_slots <= 3, zero ungrounded props, sculpted vehicle GLBs) when editing textures, PbrMaterialFactory, Blender generators, or models.
---

# Rule: Asset & Material Parity

1. **Tiered Atlas Resolution:** Maintain `1024×1024` / `2048×2048` mipmapped PBR atlases (albedo, normal, roughness/ORM) for optional Desktop High/Ultra presets while preserving `512×512` mipmapped atlases for Baseline/Mobile presets (`gl_compatibility` OpenGL 3.3 / ES 3.0).
2. **Material Slot Cap:** Consolidate modular Blender buildings and urban props to `max_slots <= 3` shared materials (`tools/blender/blender_pipeline.py`), keeping vertex AO baked into `COLOR`.
3. **Zero Ungrounded or Placeholder Assets:** Every exported `.glb` must sit flush on `y = 0` (`python scripts/validate_glb.py --check-ground`), carry a valid `game/assets/LICENSES.json` entry (`python scripts/validate_assets.py`), and contain zero icosphere trees, opaque black windows, or stray debug wedges.
4. **Vehicle GLB Parity:** All procedural-to-GLB vehicle upgrades must preserve wheel mount spacing, AABB proportions, `VehicleBuildSpec` customization slots (paint/livery/plate/rims/calipers/tint/aero), and `CockpitInteriorBuilder` alignment.
