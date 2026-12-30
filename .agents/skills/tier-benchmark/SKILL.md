---
name: tier-benchmark
description: Benchmark CPU physics, streaming soak, and OpenGL 3.3 GPU draw calls/VRAM across both Baseline/Mobile (<= 650 DC) and Desktop High/Ultra (<= 950 DC) quality tiers.
---

# Skill: Tiered Baseline vs Desktop High/Ultra Benchmark

## When to Use
- After changing `GraphicsQualityProfile`, `PbrMaterialFactory` atlases, `MultiMesh` batching, LOD ranges, or draw-distance budgets (`S1.1.3`, `S5.1.2`).

## Exclusions
- Do NOT claim physical Android `iQOO 10R` GPU/thermal results when `ADB_NOT_FOUND`.

## Procedure
1. Run CPU/streaming soak: `python scripts/run_benchmark.py` — assert `chunk_gen_p95 <= 14.0 ms` and `soak_25km_mem_delta <= 1.0 MB`.
2. Run GPU profiler on **Baseline/Default**: `scripts/profile_gpu.gd -- --preset=default` — assert `draw_calls <= 650`.
3. Run GPU profiler on **Desktop High/Ultra**: `scripts/profile_gpu.gd -- --preset=high` / `--preset=ultra` — assert `draw_calls <= 950`.
4. Run perceptual audit with matching ceiling (`--max-draw-calls=650` for Baseline, `--max-draw-calls=950` for Desktop High/Ultra).
5. Record exact measured metrics and note any hardware `UNVERIFIED` boundaries honestly.
