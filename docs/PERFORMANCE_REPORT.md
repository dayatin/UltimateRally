# Performance Report — Urban Cities Reconstruction (S9.3)

**Host:** Windows x86_64, Godot `4.7.2-stable`, `gl_compatibility` OpenGL 3.3, Intel Arc 130T GPU (8GB)

## Post-Reconstruction Benchmark (`scripts/run_benchmark.py`)
| Metric | Value | Budget | Result |
| :--- | ---: | ---: | :--- |
| `chunk_gen_mean_ms` | **`12.49 ms`** | `<= 25.0 ms` | `PASS` |
| `chunk_gen_p95_ms` | **`16.68 ms`** | `<= 25.0 ms` | `PASS` |
| `physics_step_mean_us` | **`101.1 µs`** | `<= 2000 µs` | `PASS` |
| `physics_step_p95_us` | **`111.0 µs`** | `<= 2000 µs` | `PASS` |
| `physics_step_p99_us` | **`139.0 µs`** | `<= 2000 µs` | `PASS` |
| `soak_25km_mem_delta_mb` | **`0.43 MB`** | `<= 5.0 MB` | `PASS` |
| `soak_active_chunks` | **`7`** | bounded | `PASS` |
| `soak_pool_reuses` | **`248`** | `> 0` | `PASS` |
| `static_mem_peak_mb` | **`132.26 MB`** | `<= 512 MB` | `PASS` |

## Per-City Live GPU Profile (`scripts/profile_gpu.gd --preset=high`, Intel Arc 130T, `1280×720`)
| City Event | `draw_calls` | `primitives` (budget `<= 1.0M`) | `objects_in_frame` | `vram_mb` | `texture_mem_mb` | `static_mem_mb` |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| `new_york_city_gp` | `2,382` | **`557,756`** (`PASS`) | `2,630` | `130.90 MB` | `117.25 MB` | `86.99 MB` |
| `desert_city_mirage` | `2,176` | **`421,092`** (`PASS`) | `2,422` | `150.18 MB` | `136.83 MB` | `83.54 MB` |
| `russian_city_winter_gp` | `2,319` | **`442,240`** (`PASS`) | `2,567` | `142.04 MB` | `128.67 MB` | `87.97 MB` |

- **Note:** All 3 cities sit at **`421k–557k` primitives/frame** (44–58% below the 1.0M desktop cap) with spatial landmark streaming (`640 m` active window) enabled. Draw-call batching for individual GLB sub-meshes remains a further mobile optimization opportunity.

## External Hardware Status
- **Live Android `iQOO 10R` (120 Hz FPS, thermals, power):** **`UNVERIFIED`** (`ADB_NOT_FOUND`).
