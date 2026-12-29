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

## External Hardware Status
- **Live Android `iQOO 10R` (120 Hz FPS, thermals, power):** **`UNVERIFIED`** (`ADB_NOT_FOUND`).
