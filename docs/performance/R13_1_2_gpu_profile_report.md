# R13.1.2 — GPU Profile Report

**Date:** 2026-12-28  
**Scene:** `res://scenes/rally_stage/rally_stage.tscn` (`1280×720`, `HIGH` tier)  
**Renderer / Device:** OpenGL API 3.3.0 Compatibility — Intel(R) Arc(TM) 130T GPU (8GB)  
**Probe:** [profile_gpu.gd](file:///h:/rally/scripts/profile_gpu.gd) (`30` physics warmup + `15` rendered frames)

## Measured Baseline

| Metric | Measured Value | Optimization Target |
| :--- | :---: | :--- |
| `draw_calls` | **`2,432`** | Reduce via MultiMesh distance culling & shadow-caster pruning (`R13.2.1`) |
| `objects_in_frame` | **`2,658`** | Reduce per-chunk & vehicle sub-mesh shadow passes (`R13.2.1`) |
| `primitives` | **`2,910,816`** | Tighten far prop visibility ranges & shadow LODs (`R13.2.1`) |
| `texture_mem_mb` | **`465.54 MB`** | Audit mipmaps, HDRI preload, & uncompressed PBR maps (`R13.1.3` / `R13.2.2`) |
| `buffer_mem_mb` | **`29.31 MB`** | Nominal |
| `vram_mb` | **`494.85 MB`** | Target lower footprint on `LOW`/`MEDIUM` mobile presets (`R13.3.1`) |

## Note on Compatibility Warnings

- Godot logs expected Compatibility-renderer warnings for `volumetric_fog` and `screen_space_aa` (both active on Forward+/Mobile, safely ignored on OpenGL3 Compatibility).
