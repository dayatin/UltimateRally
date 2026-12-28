# R00.2.2 — Root Causes & Missing Features

- **Date:** 2026-12-28
- **Scope:** `STAGE R00` / `PHASE R00.2` / `SUBPHASE R00.2.2`

## Confirmed Root Causes

| ID | Priority | Symptom | Exact Technical Root Cause | Missing Dependency / Fix |
|---|---|---|---|---|
| `ISS-009` | `P0` | All 4 championship events launch the same `FOREST_GRAVEL` track | `StageLaunchConfig` drops `ev["biome"]`; `rally_stage.gd` passes no biome to `WorldStreamer` and drops `event_id` for `RaceModeController`; `RoadSplineGenerator` always initializes `BiomeDefinition.get_all_defaults()[0]` (`FOREST_GRAVEL`) and cycles every `1500 m`. | Data-driven `TrackConfig` resource + single-biome event locking in `WorldStreamer` / `RoadSplineGenerator` (`R01`). |
| `ISS-010` | `P1` | Championship event cards ~75% empty | `career_menu.gd` uses `SIZE_EXPAND_FILL` on `2×2` cards with only 3 short labels and 1 button. | Real captured track preview PNGs + rich metadata card layout (`R12.1`). |
| `ISS-011` | `P1` | Only 4 biomes exist instead of 10 | `BiomeDefinition` and `RallyEnums.BiomeType` only define `FOREST_GRAVEL`, `ALPINE_PASS`, `DESERT_CANYON`, `NORDIC_SNOW`. | 6 new biomes (`VOLCANIC_ASH`, `TROPICAL_RAINFOREST`, `COASTAL_CLIFF`, `AUTUMN_HIGHLAND`, `NIGHT_MOUNTAIN`, `SAVANNAH_DIRT`) + matching visual profiles (`R10`). |
| `ISS-012a` | `P1` | Hero car reads procedural/basic | `rally_car_mesh_builder.gd` builds a 29-station procedural loft; lacks high-poly beveled panels, tyre sidewall lettering, brake discs/calipers, and wear/rust/dirt masks. | Enhanced high-detail geometry/materials or CC0 licensed `.gltf` rally model + dynamic dirt/wear shader (`R02`). |
| `ISS-012b` | `P1` | Repeating gravel texture & flat distant mountains | `pbr_terrain.gdshader` lacks stochastic anti-tiling, micro-detail normals, displacement/parallax, and cliff strata banding; `HorizonMountainRing` is smooth/untextured. | Shader anti-tiling + strata + micro-normals + detailed ridged distant range (`R03`, `R04`). |
| `ISS-012c` | `P1` | Sparse/uniform vegetation | Only 1 foliage texture (`pine_foliage_albedo.png`) and 2 photogrammetry `.gltf` meshes (`fern_02`, `rock_07`). | Additional biome vegetation/rock assets + clustered Poisson/noise distribution (`R03.1`, `R05`). |
| `ISS-012d` | `P1` | Boxy gravel chips & flat dust | `surface_vfx_controller.gd` uses small solid gravel chips and lacks sunlit 3D volumetric smoke/dust scattering. | Instanced pebble meshes + soft volumetric/billboard smoke shader + stronger wind drift (`R08`). |
| `ISS-013` | `P2` | Missing `SAND` & `VOLCANIC_ASH` physics | `SurfacePhysicsTable.SURFACE_PARAMS` only defines 6 surfaces (`TARMAC`, `GRAVEL`, `MUD`, `SNOW`, `ICE`, `GRASS`). | Dedicated Pacejka/drag/rolling-resistance profiles for `SAND` and `VOLCANIC_ASH` (`R01.2.2`, `R10.3.2`). |
| `ISS-005` | `P2` | 3 ObjectDB leaks reported on some standalone `--script` runs | Residual unfreed object in standalone diagnostic harness (not reproduced with `--verbose` filter on `profile_cpu.gd` / `0` leaks in `run_tests.py`). | Re-verify after `R01`–`R02` teardown changes. |
| `ISS-007` | `P2` | Only Windows x86_64 runtime-verified locally | No JDK/Android SDK on host; macOS/iOS signing & runtime require macOS/Xcode. | Containerized Linux/Android validation + honest platform boundary reporting (`R15`). |
