# STAGE R02 Validation Report — `R02.4.3`

**Date:** `2026-12-27`  
**Stage:** `STAGE R02` — Terrain and Rally Road Reconstruction (`R02.1.1` – `R02.4.3`)  
**Platform Verified:** Windows 11 x86_64 · Intel Core Ultra 5 225H · Intel Arc 130T GPU (8 GB, Driver `32.0.101.8132`) · Godot `4.7.2-stable` (OpenGL3 Compatibility for windowed captures)

## 1. Key Defects Caught & Resolved in `STAGE R02`

- **Sharp-corner terrain self-intersection (`R02.1.3`):** Outer hillside raycast test caught a `0.294 m` mesh/collision fold-over at `curv = 0.0196` (`col = 3`, `lat = -52 m`). Fixed via rolling `±60 m` `_compute_valley_right()` cross-section smoothing blended cleanly outside `±14 m`.
- **Reversed off-camber corner banking (`R02.2.2`, `ISS-003`):** Right-hand-rule audit caught inverted roll (`+curv * banking_factor`) tilting outside edges **downward** on every turn. Fixed to `-curv * banking_factor * 2.6` (`MAX_BANK_ANGLE_RAD = 0.18 rad`).
- **Disconnected road/shoulder/off-road/wetness physics (`R02.2.3`):** `TerrainChunkBuilder.query_surface_at_position()` was previously unused; wired origin-safe `surface_query_callback` on `RallyVehicleBody` so every wheel feels exact roadbed, shoulder, off-road grass, secondary mud/ice patches, and live rain wetness.
- **Striped shrub undergrowth quads (`R02.3.3`):** Replaced pine-comb-striped crossed quads with 5-lobe triplanar PBR grass-textured mossy bush clusters.

## 2. Features Delivered Across `R02.1` – `R02.4`

- **Terrain Foundation (`R02.1`):** `±140 m` (23-column) corridor, 4-layer domain-warped multi-scale noise, ridged multifractal mountain crests, slope-damped analytical erosion, incised V-shaped gullies, geological strata shelves.
- **Rally Roads (`R02.2`):** Pattern sequencer (straights, sweepers, tight corners, linked S-bend chicanes, tightening switchbacks), clothoid-like curvature ramping, smooth dynamic road half-width across biome transitions, inward super-elevation banking, dual wheel ruts, raised outer gravel/snow catch berms, inner drainage ditches.
- **Environment Geometry (`R02.3`):** Dual-ring 360° distant alpine mountain skyline (`HorizonMountainRing`, 1 draw call, triplanar rock albedo), `camera.far = 1500 m`, stratified cliff outcrops (`CliffsMMI`, `40–124 m`), denser pine forest (`±118 m`), galvanized W-beam steel corner guardrails (`GuardrailsMMI`), reflective orange-amber roadside delineator bollards (`BollardsMMI`), PBR mossy bush clusters.
- **Terrain Microdetails (`R02.4`):** Organic soil/loam patches, hillside erosion runoff streaks, damp drainage ditch trough shading, center loose-gravel ridge & deeper tyre-rut wear in `pbr_terrain.gdshader`, calibrated biome grass/road tints, loose 3D roadside pebble clusters (`PebblesMMI`), and fallen timber/branch debris (`DebrisMMI`).

## 3. Automated Test & Asset Results

| Check | Result |
| :--- | :--- |
| Full Automated Test Suite (`python scripts/run_tests.py`) | **86 / 86 PASS**, 0 failed, 0 warnings / 0 leaks |
| Asset & License Manifest (`python scripts/validate_assets.py`) | **30 / 30 PASS** (`game/assets/LICENSES.json`) |

## 4. Performance Benchmark Comparison (`R01.4.3` vs `R02.4.3`)

| Metric | `R01.4.3` Baseline | `R02.4.3` Measured | Delta |
| :--- | :---: | :---: | :---: |
| Physics step mean | `60.5 µs` | `65.0 µs` | `+4.5 µs` (per-wheel surface query) |
| Physics step p95 / p99 | `75.0 / 150.0 µs` | `91.0 / 195.0 µs` | Well under `8,333 µs` (`120 Hz` budget) |
| Chunk generation mean | `1.72 ms` | `3.98 ms` | `+2.26 ms` (`±140 m`, 6 noises, 9 MMIs) |
| Chunk generation p95 | `1.93 ms` | `4.61 ms` | Offloaded to worker threads at runtime |
| 25 km soak memory delta | `0.16 MB` | `0.24 MB` | `+0.08 MB` (bounded, 7 active chunks) |
| Static memory peak | `92.15 MB` | `92.72 MB` | `+0.57 MB` |

Raw benchmark archive: `docs/benchmarks/08_1_1_performance_benchmark.md`.

## 5. Visual Consistency Verification (`1280×720`, OpenGL3 GPU)

| Capture | Mean Luma | Luma Range | Assessment |
| :--- | :---: | :---: | :--- |
| `docs/visual_baselines/rally_stage_day_clear.png` | `0.478` | `1.000` | Natural pine-meadow exposure (down from pale `0.588`), dual-ring mountain skyline, cliffs, dense forest, mossy shrubs, damp ditches, pebbles, bollards, and 4 grounded WRC rally cars |
| `docs/visual_baselines/rally_stage_dusk_rain.png` | `0.022` | `1.000` | Wet gravel specular sheen under headlights, glowing orange-amber bollards clearly trace road corridor ahead |
| `docs/visual_baselines/proving_ground.png` | `0.508` | `0.897` | Unchanged clean tarmac grounding & shadow contact |

## 6. Remaining Backlog Honestly Deferred

- **External 3D photogrammetry `.glb` nature assets (`ISS-004`, `P1-HIGH`):** Scheduled next in **`STAGE R03`** (`R03.1.1`).
- **Overcast HDRI sky & dusk rain exposure / roof specular:** Scheduled in **`STAGE R04`**.
- **Cockpit interior & animated driver (`ISS-002`, `P2-MEDIUM`):** Scheduled in **`STAGE R06`** (`R06.1.3`).
- **Starter FWD gravel launch tuning (`ISS-008`, `P2-LOW`):** Scheduled in **`STAGE R05`** (`R05.1.1`).
- **Cross-platform runtime verification (`ISS-007`):** Only Windows x86_64 verified locally; Android/iOS/Linux/macOS in **`STAGE R14`**.
