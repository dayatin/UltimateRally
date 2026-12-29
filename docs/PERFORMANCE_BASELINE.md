# Ultimate Rally — Performance Baseline

**Rollback Commit:** `7d1a475` (`main`)  
**Host Environment:** Windows x86_64, Godot `4.7.2-stable`, `gl_compatibility`

## Latest Verified Headless Benchmark (`docs/benchmarks/08_1_1_performance_benchmark.md`)
| Metric | Value | Budget | Result |
| :--- | ---: | ---: | :--- |
| `chunk_gen_mean_ms` | `12.85 ms` | <= 25.0 ms | `PASS` |
| `chunk_gen_p95_ms` | `17.08 ms` | <= 25.0 ms | `PASS` |
| `physics_step_mean_us` | `103.0 us` | <= 2000 us | `PASS` |
| `physics_step_p95_us` | `119.0 us` | <= 2000 us | `PASS` |
| `physics_step_p99_us` | `175.0 us` | <= 2000 us | `PASS` |
| `soak_25km_mem_delta_mb` | `0.43 MB` | <= 5.0 MB | `PASS` |
| `static_mem_peak_mb` | `132.17 MB` | <= 512 MB | `PASS` |
| `soak_active_chunks` | `7` | bounded | `PASS` |
| `soak_pool_reuses` | `248` | > 0 | `PASS` |

## Pending Live Hardware Baselines
- **Desktop GPU (FPS, frame times, CPU/GPU %, VRAM, load time):** `NOT STARTED` -> scheduled for Subphase `1.2.1`.
- **Android iQOO 10R 120Hz (FPS, frame pacing, thermals, RAM, power):** `NOT STARTED` -> scheduled for Subphase `1.2.2` (requires device connection or user-provided capture).
