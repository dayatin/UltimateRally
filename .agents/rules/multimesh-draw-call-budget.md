---
trigger: model_decision
description: Enforce MultiMesh batching, material-slot limits, wrap-safe spatial streaming, and draw-call budgets when editing world streaming, landmarks, scatter, or Blender pipelines.
---

# Rule: `MultiMesh` Instancing & Draw-Call Budgets

1. **Hard Draw-Call Ceilings:** Target `<= 650` draw calls on Desktop High and `<= 320` draw calls on Mobile presets via chunk-scoped `MultiMeshInstance3D` pools for repeated curbs, trees, streetlamps, traffic lights, benches, signs, pedestrians, and parked cars.
2. **Material Slot Consolidation:** Keep modular Blender buildings to `2–3` shared material slots using mipmapped atlases (`tools/blender/blender_pipeline.py`).
3. **Wrap-Safe Full-Lap Continuity:** Always wrap spline distances with `fposmod(s, track_length)` in `WorldStreamer` and `TrackLandmarkLibrary` so urban props and districts never drop off near lap end (`0%–100%`) or across `Lap 2/3`.
4. **Shadow & Pool Discipline:** Disable directional shadow casting on distant skyline rows (`>= 70 m`), recycle `MultiMesh`/particle pools, and verify `chunk_gen_p95 <= 14 ms` and `soak_25km_mem_delta <= 1.0 MB`.
