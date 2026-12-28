# R13.4.3 — Long-Duration Performance Stability & STAGE R13 Sign-Off Report

- **Date:** 2026-12-28
- **Host:** Windows x86_64, Godot `4.7.2-stable`, Intel Arc 130T GPU (8 GB)
- **Status:** **PASS** (173/173 headless tests & soak suites passing, `0` script/parse errors)

## Final CPU & Memory Stability (`scripts/profile_cpu.gd`)

| Metric | `R13.1.1` Baseline | Final `R13.4.3` | Delta |
|---|---:|---:|---:|
| `avg_wall_step_ms` | `8.28 ms` | `8.28 ms` | `0.00 ms` (locked `120 Hz` cadence) |
| `max_wall_step_ms` | `14.04 ms` | `14.06 ms` | `+0.02 ms` |
| `perf_time_physics_ms` | `2.98 ms` | `2.98 ms` | `0.00 ms` |
| `perf_time_process_ms` | `0.03 ms` | `0.04 ms` | `+0.01 ms` |
| `memory_static_mb` | `144.58 MB` | **`116.46 MB`** | **`-28.12 MB` (`-19.4%`)** |
| `node_count` | `1,268` | `1,268` | `0` |

## Long-Duration Soak Suites Verified (`python scripts/run_tests.py` → `173 passed, 0 failed`)

- **`test_50km_endless_streaming_and_floating_origin_soak`** — PASS
- **`test_extended_distance_100km_stability_and_origin_precision`** — PASS (`<= 0.02 m` roundtrip error, `>= 80` rebases)
- **`test_memory_cleanup_and_chunk_unloading_bounds`** — PASS (3-cycle stream/clear/teardown, bounded node/memory growth)
- **`test_continuous_multi_biome_zero_terrain_gaps`** — PASS (65 chunks, `0..6,500 m`, zero gaps `<= 1e-4 m`)
- **`test_ai_coordinator_full_stage_soak_and_career_progression`** — PASS (200-frame multi-agent AI soak + 4-tier Championship)
- **`test_camera_all_modes_soak_and_budget`** — PASS
- **`test_multiplayer_stability_latency_and_packet_loss_soak`** — PASS (4-peer `400`-tick `20 Hz` `~10%` loss soak)

## Open Non-Blocking Boundary Notes

- **`ISS-005` (`P2-MEDIUM`):** Standalone `--script` probe exit reports `3 ObjectDB instances were leaked at exit` (`0` leaks inside `run_tests.py`).
- **`ISS-007` (`P2-MEDIUM`):** Linux/Android/iOS/macOS builds and real-device performance profiling remain queued for `STAGE R14`.
- **OpenGL3 Compatibility draw calls:** `2,413` draw calls observed on Compatibility backend (`R13.4.1`/`R13.4.2`); re-verify on `Vulkan Forward+` / `Mobile` / `Metal` hardware in `STAGE R14`.

## STAGE R13 Outcome

- **VRAM (`HIGH` baseline → optimized):** `494.85 MB → 411.70 MB` (`-83.15 MB`, `-16.8%` with `--preset=high` / `453.69 MB` default).
- **Primitives:** `2,910,816 → 2,774,304` (`-136,512`, `-4.7%`).
- **Static RAM (`profile_cpu.gd`):** `144.58 MB → 116.46 MB` (`-28.12 MB`, `-19.4%`).
- **Quality Scaling:** Mobile (`Mobile Battery`, `Mobile Balanced`) and Desktop (`LOW`–`ULTRA`) presets plus `AdaptiveResolutionController` implemented and verified.
