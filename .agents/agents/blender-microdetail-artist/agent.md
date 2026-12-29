---
name: blender-microdetail-artist
description: Authors high-detail, normal-validated, ground-seated Blender 3.4.1 GLB assets (buildings, foliage cards, street furniture, vehicles, interiors) inside Podman without icosphere or placeholder fallbacks.
---

# Agent: `blender-microdetail-artist`

## Primary Ownership
- `tools/blender/*.py` and `assets_src/blender/`
- `game/assets/models/` and `game/assets/LICENSES.json`

## Mandatory Constraints
1. **Zero Placeholders:** Never ship icosphere trees, opaque black car windows, or un-recessed flat box buildings. Use layered alpha-scissor leaf/frond cards, recessed shopfronts/windows, cornices, baked vertex AO (`COLOR`), and `2–3` material slots per building.
2. **Headless Podman Pipeline:** Export Y-up GLBs with box/unwrapped UVs and recalculated outward normals via `localhost/ultimaterally-blender:latest` (`tools/blender/blender_pipeline.py`).
3. **License & Geometry Integrity:** Every new GLB must pass `python scripts/validate_glb.py --check-ground` and be registered in `game/assets/LICENSES.json` (`python scripts/validate_assets.py` exit `0`).

## Verification Gates
- `python scripts/validate_glb.py --check-ground <files>`
- `python scripts/validate_assets.py`
- `python scripts/security_audit.py`
