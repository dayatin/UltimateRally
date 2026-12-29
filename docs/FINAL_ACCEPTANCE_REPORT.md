# Final Acceptance Report — Urban Cities Reconstruction (S10.3)

**Acceptance Status:** **`IN_PROGRESS — NOT ACCEPTED YET`** (Cannot declare final acceptance until 100% of mandatory 159 subphases in `docs/IMPLEMENTATION_TRACKER.json` are `VERIFIED` and all remaining P0/P1 gaps are closed.)  
**Date:** `2026-12-29`  
**Build:** Updated `H:\rally\builds\windows\UltimateRally.exe` (`BOOT_OK`)

## Core Critical Defects Eliminated & Visually Verified
1. **Floating Buildings (`CITY-001`) — `VERIFIED`:** Flattened urban terrain corridors in `TerrainChunkBuilder`, added 5-point minimum-height footprint seating + 6 m subterranean foundation plinths + `StaticBody3D` solid colliders in `TrackLandmarkLibrary`. Zero floating edges in all 3 live city captures.
2. **Incompatible Rural Props (`CITY-002`) — `VERIFIED`:** Added `is_city` exclusion gate in `PropScatterGenerator`. Zero pine trees, dark wet boulders, cliffs, driftwood logs, ferns, loose pebbles, or white rally bollards inside NYC, Desert City, or Russian City.
3. **1-Lap Races (`CITY-003`) — `VERIFIED`:** Added `TrackConfig.default_laps = 3` wired through `StageLaunchConfig.target_laps` into `rally_stage.gd`. All 3 live city HUDs display **`LAP 1/3`**.
4. **Moiré Facade Noise (`CITY-004`) — `VERIFIED`:** Upgraded `PbrMaterialFactory.upgrade_glb_materials()` with crisp mipmapped procedural curtain-wall glass & architectural masonry cladding (zero gravel noise on skyscrapers, gilded domes, or start-precinct grandstand/garage).
5. **Sparse 1-Row Corridors & Rural Mountains (`CITY-005`) — `VERIFIED`:** Expanded all 3 cities to 3-row districts (`±24 m`, `±52 m`, `±84 m`), hid rural mountain ring in NYC & Russian City, scaled Desert City horizon to low dunes (`0.36×`).
6. **Desert Overexposure (`CITY-007`) — `VERIFIED`:** Applied `-0.14` solar exposure bias and balanced clear daylight (`14:30`).
7. **Urban Lane Markings, Curbs & Regional Street Trees (`CITY-008`) — `VERIFIED`:** Added full-loop `MultiMeshInstance3D` double-yellow NYC lane lines, white Desert/Russian lane dashes, raised concrete curbs, and regional street tree silhouettes (NYC green maples, Desert palms, Russian silver birches). Fixed distance-culling bug (`visibility_range_end = 0.0`) so all 4 layers render along the entire circuit.

## Verified Evidence
- **Screenshots:** [new_york_city_gp.png](file:///h:/rally/docs/visual_checks/new_york_city_gp.png), [desert_city_mirage.png](file:///h:/rally/docs/visual_checks/desert_city_mirage.png), [russian_city_winter_gp.png](file:///h:/rally/docs/visual_checks/russian_city_winter_gp.png)
- **Automated Tests:** **`205 passed, 0 failed`**, `0` script errors
- **Benchmark:** `chunk_gen_p95=16.68 ms`, `physics_mean=101.1 µs`, `soak_25km_delta=0.43 MB`
- **Security Audit:** `287` files scanned, `0` secrets, `100%` licenses valid
- **Windows Binary:** `H:\rally\builds\windows\UltimateRally.exe` (`BOOT_OK`)

## Honest Remaining Backlog (NOT Claimed Complete)
- Live Android `iQOO 10R` hardware profiling (`ADB_NOT_FOUND` — external blocker `BLK-ANDROID-001`).
- Bespoke Blender leafy/frond street tree meshes (currently clean regional `MultiMesh` silhouettes).
- Ambient moving cross-traffic & animated pedestrians.
- Full 159-subphase S11 governance expansion beyond existing verified `.agents/` roster/rules/skills/workflows.
