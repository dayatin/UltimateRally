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

## Subphase 1.2.2 — Mobile Preset GPU Profile (Proxy on Windows OpenGL 3.3, `1280x720`)
**Device Access Check:** `ADB_NOT_FOUND` — no physical Android device (`iQOO 10R`) attached to this Windows host. Live Android FPS, frame pacing, thermals, and power draw remain **`UNVERIFIED`**.

| Preset | `draw_calls` | `primitives` | `objects` | `vram_mb` | `texture_mem_mb` | `resolution_scale` |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Desktop `high` (`1.2.1`) | `1358` | `2,572,506` | `1581` | `148.71 MB` | `127.60 MB` | `1.0` |
| `mobile_balanced` (`1.2.2`) | **`1358`** | **`2,572,506`** | **`1581`** | `138.71 MB` | `113.54 MB` | **`1.0`** |
| `mobile_battery` (`1.2.2`) | **`1358`** | **`2,572,506`** | **`1581`** | `134.65 MB` | `113.54 MB` | **`1.0`** |

**Critical Finding (`DEF-MOB-001`):** Mobile presets (`mobile_balanced` and `mobile_battery`) deliver **ZERO reduction** in draw calls (`1358`), objects (`1581`), triangle count (`2.57M`), or resolution scale (`1.0`) compared to Desktop `high` — explaining severe stuttering on mobile GPUs including 120Hz `iQOO 10R`.

## Subphase 1.2.3 — Evidence-Ranked Bottleneck Matrix
| Rank | Category | Bottleneck | Measured Evidence | Target Budget | Target Subphase |
| ---: | :--- | :--- | :--- | :--- | :--- |
| **1** | **GPU / Geometry** | Excessive triangles per frame across **all** presets (including `mobile_battery`) | **`2,572,506` primitives/frame** (identical on `high`, `mobile_balanced`, `mobile_battery`) | <= `450k` mobile / <= `1.0M` desktop | `8.3.3`, `9.2.3` |
| **2** | **GPU / Draw Calls** | Excessive draw calls & unbatched scene nodes | **`1,358` draw calls**, **`1,581` objects**, **`1,529` nodes** on all presets | <= `250` mobile / <= `450` desktop | `8.1.1`, `9.2.1` |
| **3** | **Mobile Preset Scaling** | `DEF-MOB-001`: Mobile presets do not scale LOD, scatter density, or resolution scale | `resolution_scale = 1.0`, identical draw calls & tris vs Desktop `high` | Adaptive `0.65–1.0` scale + mobile density | `8.2`, `8.3.3` |
| **4** | **VRAM / Textures** | Textures consume majority of video memory | **`127.60 MB`** textures (`85.8%` of `148.71 MB` VRAM) | <= `80 MB` mobile | `3.3.3`, `8.3.1` |
| **5** | **CPU / Physics** | Full-stage physics tick accounts for majority of CPU frame work | `perf_time_physics_ms = 2.78 ms` vs `perf_time_process_ms = 0.39 ms` (`120 Hz` desktop) | <= `1.8 ms` desktop / <= `2.0 ms` @ `60 Hz` mobile | `9.1.2` |
| **6** | **World Streaming** | Off-thread chunk generation P95 headroom | `chunk_gen_mean_ms = 12.72 ms`, `chunk_gen_p95_ms = 16.45 ms` (budget `<= 25 ms`) | <= `12 ms` P95 for city tracks | `5.4.3` |
| **7** | **Memory Hygiene** | Minor exit leaks | `3 ObjectDB instances were leaked at exit` in `profile_cpu.gd` | `0` leaked instances | `9.3.3` |

## Pending Live Hardware Baselines
- **Android iQOO 10R 120Hz (live FPS, frame pacing, thermals, RAM, power):** **`UNVERIFIED`** (`ADB_NOT_FOUND`; requires attached device or user-provided capture).

## Subphase 3.3.3 — Post-Stage-3 GPU Memory & Material Reuse Measurement (`high`, `1280x720`)
| Metric | `1.2.1` Baseline | `3.3.3` Post-Upgrade | Delta |
| :--- | ---: | ---: | ---: |
| `texture_mem_mb` | `127.60 MB` | **`127.60 MB`** | **`+0.00 MB` (zero extra VRAM via shared cache!)** |
| `buffer_mem_mb` | `21.10 MB` | `21.16 MB` | `+0.06 MB` |
| `vram_mb` | `148.71 MB` | `148.77 MB` | `+0.06 MB` |
| `static_mem_mb` | `66.06 MB` | `65.93 MB` | `-0.13 MB` |
| `draw_calls` / `primitives` | `1358` / `2.572M` | `1367` / `2.575M` | `+9` / `+0.1%` (target for Stages `4`, `8`, `9`) |

## Subphase 4.1.3 — Measured Prop Culling & Shadow Optimization (`high`, `1280x720`)
| Metric | `3.3.3` Before | `4.1.3` After | Delta |
| :--- | ---: | ---: | :--- |
| **`primitives` (tris/frame)** | `2,575,474` | **`772,074`** | **`-1,803,400` (`-70.0%`)** — NOW BELOW `1.0M` desktop budget! |
| `draw_calls` | `1367` | `1351` | `-16` |
| `objects_in_frame` | `1590` | `1574` | `-16` |
| `texture_mem_mb` / `vram_mb` | `127.60` / `148.77 MB` | `127.60` / `148.77 MB` | `0.00 MB` |

## Subphase 9.4.2 — Visual-Quality-to-Resource Ratio Summary (`1.2.1` → `9.4.1`)
| Enhancement | Quality Gain | Measured Cost / Saving | Efficiency Verdict |
| :--- | :--- | :--- | :--- |
| GLB PBR + ORM/AO upgrade (`3.3.1–3.3.3`) | Packed roughness/AO/normal across all landmarks | **`+0.00 MB`** texture VRAM (shared cache) | **Excellent** |
| Rock/cliff shadow trim & vis ranges (`4.1.3`) | Same close-range fidelity | **`-1.80M tris/frame (-70.0%)`**, `-16` draws | **Excellent** |
| 3 City tracks + 13 bespoke GLBs (`5.1–5.4`) | NYC, Desert City, Russian City w/ towers & gates | **`+0.05 MB` texture**, **`+0.10 MB` VRAM** total | **Excellent** |
| Car contact shadows, clearcoat & LODs (`6.1–6.2`) | Grounded CC0 cars + working Quaternius axles | `0` extra draw calls on hidden rigs (`9.1.1`) | **Excellent** |
| ACES/IBL/shadow/fog tuning (`4.3`, `7.1–7.2`) | Crisp sky, horizon depth, `200–300 km/h` FOV/blur | Fragment early-out skips 6 taps/px center (`9.2.2`) | **Excellent** |
| `DEF-MOB-001` fix + `30 Hz` HUD + GC reuse (`8.1`, `9.1`) | Live preset/chunk/LOD scaling + `60/90/120 Hz` | **`-180..360` allocs/s**, `103–134 µs` physics | **Excellent** |
| Guardrail shadow trim + `950 m` far clip (`9.2.1`, `9.2.3`) | Improved mobile Z-precision | **`-40` total draw calls** (`1,358 -> 1,318`) | **Good** |
| **Remaining Live Hardware Gap** | Live `iQOO 10R` 120 Hz FPS/thermals/power | **`UNVERIFIED`** (`ADB_NOT_FOUND`) | Pending device |

## Subphase 10.2.3 — Desktop vs. Mobile Preset GPU Comparison (`scripts/profile_gpu.gd`, Intel Arc 130T, `1280x720`)
| Preset | `draw_calls` | `primitives` | `objects` | `vram_mb` | `texture_mem_mb` | `static_mem_mb` |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| Desktop `high` (`10.2.3`) | `1,318` | `766,266` | `1,541` | `148.81 MB` | `127.65 MB` | `66.24 MB` |
| `mobile_balanced` (`10.2.3`) | `1,318` | `765,768` | `1,541` | **`134.75 MB`** (`-14.06 MB`) | **`113.58 MB`** (`-14.07 MB`) | `66.24 MB` |
| `mobile_battery` (`10.2.3`) | `1,318` | `765,768` | `1,541` | **`134.75 MB`** (`-14.06 MB`) | **`113.58 MB`** (`-14.07 MB`) | `66.24 MB` |

- **vs. `1.2.2` Baseline:** `primitives` dropped **`2,572,506 -> 765,768 (-70.2%)`**, `draw_calls` dropped **`1,358 -> 1,318 (-40)`**, and mobile presets save **`14.07 MB` (`-11.0%`)** of texture VRAM over desktop `high` via shadow-map / environment profile scaling.
- **Note on Proxy Measurement:** `scripts/profile_gpu.gd` applies `LightingAndQualityManager.apply_profile()` directly without triggering `rally_stage.gd`'s mobile OS `chunks_ahead`, landmark visibility (`220/300/420/520 m`), `GlbVehicleAdapter.apply_lod_policy()`, or `AdaptiveResolutionController` (`resolution_scale` stayed `1.0` in this desktop proxy harness).
- **Live Android `iQOO 10R`:** **`UNVERIFIED`** (`ADB_NOT_FOUND`).
