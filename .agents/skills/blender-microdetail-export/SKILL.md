---
name: blender-microdetail-export
description: Author, export, ground-validate, and license-register high-detail Blender 3.4.1 GLB assets inside Podman for buildings, foliage cards, street furniture, and vehicles. Do NOT use for GDScript shaders or runtime physics.
---

# Skill: `blender-microdetail-export`

## Procedure
1. Author generator scripts under `tools/blender/` importing shared helpers from `tools/blender/blender_pipeline.py` (`2–3` material slots per building, baked vertex AO `COLOR`, layered leaf cards — zero icosphere trees).
2. Run headless Blender in Podman (`localhost/ultimaterally-blender:latest --background --python /workspace/tools/blender/<script>.py`).
3. Inspect CLI options via `python scripts/validate_glb.py --help` and run `python scripts/validate_glb.py --check-ground <glb_paths>`.
4. Register all exported GLBs in `game/assets/LICENSES.json` and run `python scripts/validate_assets.py` (`exit 0`).
5. Run `Godot --headless --path game --import` before visual capture or testing.

## Progressive Disclosure
- Export & geometry rules: [references/blender-export-standards.md](references/blender-export-standards.md)
