---
name: compat-shader-authoring
description: Author and verify Godot gl_compatibility (OpenGL 3.3 / OpenGL ES 3.0) spatial and canvas shaders including triplanar terrain splatting, Gerstner water, parallax building windows, and retroreflectors. Do NOT use for Vulkan/Forward+ or Blender modeling.
---

# Skill: `compat-shader-authoring`

## Procedure
1. Author shaders under `game/shaders/` targeting `gl_compatibility` OpenGL 3.3 / OpenGL ES 3.0 only (no SDFGI, SSR, Forward+ `Decal`, or unguarded `hint_depth_texture`).
2. Keep albedo linear `[0.03, 0.85]` (snow `<= 0.78`), use mipmapped anisotropic textures, and apply equirectangular HDRI lookups for glass/paint/wet-asphalt reflections.
3. Verify zero shader compile errors via headless test run (`python scripts/run_tests.py`) and live GPU profile (`scripts/profile_gpu.gd`).
4. Verify perceptual exposure and absence of Moiré/banding via `scripts/audit_frame_metrics.py`.

## Progressive Disclosure
- Compat shader guardrails: [references/compat-glsl-guardrails.md](references/compat-glsl-guardrails.md)
