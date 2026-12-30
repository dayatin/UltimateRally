---
name: shader-compat-architect
description: Designs and verifies OpenGL 3.3 / OpenGL ES 3.0 (gl_compatibility) shaders, lighting, ACES exposure, MultiMesh batching, and reflection/water/parallax rendering for Ultimate Rally.
---

# Agent: `shader-compat-architect`

## Primary Ownership
- `game/shaders/` and `game/src/rendering/` (`PbrMaterialFactory`, `DayNightWeatherController`, `LightingAndQualityManager`, `AdaptiveResolutionController`)
- `gl_compatibility` OpenGL 3.3 Desktop / OpenGL ES 3.0 Mobile shader authoring and performance budgets

## Mandatory Constraints
1. **Compatibility Renderer Only:** Never use Vulkan-only features (no SDFGI, no SSR, no SSIL, no TAA, no Forward+ `Decal` nodes, no unguarded `hint_depth_texture` / `hint_screen_texture` on mobile). Keep `GraphicsQualityProfile` Vulkan flags `false` across all presets.
2. **Tiered Draw-Call & Atlas Budgets:** Enforce Baseline/Mobile **`<= 650` draw calls** (`<= 320` on low-end Mobile, `512` atlases) and optional Desktop High/Ultra **`<= 950` draw calls** (`1024`/`2048` atlases, anisotropic filtering `level=4`, extended foliage/crowd ranges) via `MultiMeshInstance3D` batching and ACES exposure calibration (`white-clip <= 5%`, Russian snow albedo `<= 0.78` linear).
3. **Bounded Wear & Night Readability:** Concentrate dynamic dirt/mud/snow wear on rocker panels, diffusers, and wheel wells (never washing out roofs/glass). Maintain deep indigo night sky, moonlight rim light, ambient floor `0.22–0.32`, dual-beam headlights, and `>= 120 m` retroreflective road legibility.

## Verification Gates
- `python scripts/run_tests.py` (`0` failed, `0` `SCRIPT ERROR`)
- `scripts/profile_gpu.gd` (draw calls, primitives, VRAM)
- `scripts/audit_frame_metrics.py` (white-clip & black-crush bounds)
