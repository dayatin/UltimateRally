# Ultimate Rally — Performance Baseline

**Rollback Commit:** `9c020c0` (`main`)  
**Host Environment:** Windows x86_64, Godot `4.7.2-stable`, `gl_compatibility` (OpenGL 3.3.0), **Intel(R) Arc(TM) 130T GPU (8GB)**

## Subphase 1.2.1 — Desktop Headless Benchmark (`scripts/run_benchmark.py`)
| Metric | Value | Budget | Result |
| :--- | ---: | ---: | :--- |
| `chunk_gen_mean_ms` | `12.72 ms` | <= 25.0 ms | `PASS` |
| `chunk_gen_p95_ms` | `16.45 ms` | <= 25.0 ms | `PASS` |
| `physics_step_mean_us` | `104.9 us` | <= 2000 us | `PASS` |
| `physics_step_p95_us` | `121.0 us` | <= 2000 us | `PASS` |
| `physics_step_p99_us` | `187.0 us` | <= 2000 us | `PASS` |
| `soak_25km_mem_delta_mb` | `0.43 MB` | <= 5.0 MB | `PASS` |
| `static_mem_peak_mb` | `132.17 MB` | <= 512 MB | `PASS` |
| `soak_active_chunks` | `7` | bounded | `PASS` |
| `soak_pool_reuses` | `248` | > 0 | `PASS` |

## Subphase 1.2.1 — Desktop Live Stage CPU Profile (`scripts/profile_cpu.gd`, 120 steps @ 120Hz)
| Metric | Value | Notes |
| :--- | ---: | :--- |
| `avg_wall_step_ms` | `8.33 ms` | Exact 120Hz cadence |
| `max_wall_step_ms` | `8.64 ms` | Minimal jitter headless |
| `perf_time_physics_ms` | `2.78 ms` | Full stage physics process |
| `perf_time_process_ms` | `0.39 ms` | Full stage `_process` |
| `memory_static_mb` | `122.85 MB` | Peak live stage static RAM |
| `node_count` | `1529` | High — candidate for batching/instancing (`9.2.1`) |
| `exit_leak_warning` | `3 ObjectDB instances` | Flagged for `9.3.3` leak cleanup |

## Subphase 1.2.1 — Desktop Live Stage GPU Profile (`scripts/profile_gpu.gd`, `1280x720`, `high` preset)
| Metric | Value | Concern |
| :--- | ---: | :--- |
| `draw_calls` | **`1358`** | **High** — target <= 250–350 for smooth 120Hz/mobile (`1.2.3`, `9.2.1`) |
| `primitives` | **`2,572,506`** | **Critical** — 2.57M tris/frame will severely bottleneck mobile GPUs (`1.2.3`, `9.2.3`) |
| `objects_in_frame` | `1581` | **High** — cull/batch/LOD opportunity |
| `vram_mb` | `148.71 MB` | Total video memory (`high`) |
| `texture_mem_mb` | `127.60 MB` | Dominant VRAM consumer (85.8% of VRAM) |
| `buffer_mem_mb` | `21.10 MB` | Geometry/vertex buffers |
| `static_mem_mb` | `66.06 MB` | With GPU driver active |
| `resolution_scale` | `1.0` | Native `1280x720` |

## Pending Live Hardware Baselines
- **Android iQOO 10R 120Hz (FPS, frame pacing, thermals, RAM, power):** `NOT STARTED` -> scheduled for Subphase `1.2.2` (requires attached Android device / user capture).
