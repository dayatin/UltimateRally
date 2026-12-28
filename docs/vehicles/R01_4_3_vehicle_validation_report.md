# STAGE R01 Validation Report — `R01.4.3`

**Date:** `2026-12-27`  
**Stage:** `STAGE R01` — Realistic Rally Vehicle Reconstruction (`R01.1.1` – `R01.4.3`)  
**Platform Verified:** Windows 11 x86_64 · Intel Core Ultra 5 225H · Intel Arc 130T GPU (8 GB, Driver `32.0.101.8132`) · Godot `4.7.2-stable` (OpenGL3 Compatibility for windowed captures)

## 1. Geometry & Alignment Fixes Verified in `R01.4.3`

- **Side greenhouse rear corner tuck** (`game/src/vehicles/rally_car_mesh_builder.gd`): Pulled rear bottom vertex from `z=1.08` to `z=0.86` and top rear vertex from `z=0.88` to `z=0.78`, eliminating C-pillar protrusion verified in `car_wheel_3q.png`.
- **Front fascia lighting alignment** (`game/src/vehicles/rally_car_mesh_builder.gd`, `game/src/vehicles/rally_vehicle_rig.gd`): Shifted `HeadlightBezel_L/R` (`z=-2.14`), `HeadlightLens_L/R` (`z=-2.16`), `FrontGrille` (`z=-2.135`), `FrontSplitter` (`z=-2.10`), and `IntercoolerCore` (`z=-2.148`) forward onto the outer front nose curve so lamps and grille render cleanly without being recessed behind the shell.

## 2. Automated Test & Asset Results

| Check | Command | Result |
| :--- | :--- | :--- |
| Full Unit + Integration Suite | `python scripts/run_tests.py` | **79 / 79 PASS**, 0 failed, 0 warnings / 0 leaks |
| Vehicle Dimension & Alignment | `test_vehicle_dimensions_and_wheel_alignment` | **PASS** (wheelbase, track width, AABB, spindle parts) |
| Vehicle Rig Animation & Wipers/Lights | `test_vehicle_rig_wheel_suspension_and_steering_animation`, `test_vehicle_rig_wipers_and_lights` | **PASS** |
| Vehicle Shared Mesh Cache & LOD Policy | `test_vehicle_lod_policy_and_mesh_cache` | **PASS** (`>= 6` cached meshes, distinct liveries, `FarLodProxy < 25%` vertices, tier range scaling, AI micro shadows OFF) |
| Garage Turntable & Tuning Persistence | `test_garage_menu_3d_turntable_livery_and_tuning_persistence` | **PASS** |
| Multi-Chunk Collision & Alignment | `test_multi_chunk_driving_and_collision_alignment` | **PASS** |
| Asset & License Manifest | `python scripts/validate_assets.py` | **30 / 30 PASS** (`game/assets/LICENSES.json`) |

## 3. Runtime Performance Benchmark Comparison (`R00.3.3` vs `R01.4.3`)

| Metric | `R00.3.3` Baseline | `R01.4.3` Measured | Delta |
| :--- | :---: | :---: | :---: |
| Physics step mean | `60.6 µs` | `60.5 µs` | `-0.1 µs` |
| Physics step p95 | — | `75.0 µs` | — |
| Physics step p99 | — | `150.0 µs` | — |
| Chunk generation mean | `1.74 ms` | `1.72 ms` | `-0.02 ms` |
| Chunk generation p95 | — | `1.93 ms` | — |
| 25 km soak memory delta | `0.16 MB` | `0.16 MB` | `0.00 MB` |
| Static memory peak | `92.12 MB` | `92.15 MB` | `+0.03 MB` |
| Soak active chunks / pool reuses | — | `7` / `248` | — |

Raw archived benchmark: `docs/benchmarks/08_1_1_performance_benchmark.md`.

## 4. Visual Regression Captures (`1280×720`, OpenGL3 GPU)

| Capture | Dimensions | Mean Luma | Luma Range | Notes |
| :--- | :---: | :---: | :---: | :--- |
| `car_wheel_3q.png` (scratch close-up) | `1280×720` | — | — | Clean C-pillar window tuck, nose headlights/grille visible, open deep-dish 10-spoke rims, red metallic flake clearcoat, `"07"` door decal |
| `docs/visual_baselines/rally_stage_day_clear.png` | `1280×720` | `0.560` | `0.971` | Player + 3 AI cars sharing cached meshes with distinct liveries, `"UR-07"` plate, gravel PBR normal relief, shadows, trees, rocks, HUD |
| `docs/visual_baselines/proving_ground.png` | `1280×720` | `0.509` | `0.910` | Clean tarmac grounding (`2 km/h` settle), proper shadow contact, zero sinking |
| `docs/visual_baselines/rally_stage_dusk_rain.png` | `1280×720` | `0.023` | `1.000` | Headlights illuminate gravel road & AI cars cleanly in rain; dusk exposure & bright roof decal specular deferred to `STAGE R04` |

## 5. Remaining Scope Honestly Deferred

- **Cockpit interior & driver animation (`ISS-002` residual):** Scheduled for `STAGE R06` (`R06.1.3`).
- **Ridged mountains, hydraulic erosion, road banking (`ISS-003`):** Scheduled for `STAGE R02`.
- **External 3D photogrammetry nature models (`ISS-004`):** Scheduled for `STAGE R02`/`R03`.
- **Overcast HDRI look & dusk rain exposure / roof specular:** Scheduled for `STAGE R04`.
- **Front nose bumper curvature polish (minor headlight bezel depth ~0.02 m):** Acceptable for `STAGE R01` parametric shell; revisit only if upgrading exterior shell later.
- **Cross-platform runtime verification (`ISS-007`):** Only Windows x86_64 verified locally; Android/iOS/Linux/macOS scheduled in `STAGE R14`.
