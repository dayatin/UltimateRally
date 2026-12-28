# R00.2.3 — Prioritized Remediation Backlog (`P0` → `P3`)

- **Date:** 2026-12-28
- **Scope:** `STAGE R00` / `PHASE R00.2` / `SUBPHASE R00.2.3`

## P0 — Broken Functionality / Major Quality Blockers

1. **`ISS-009` — Championship track selection defect (`STAGE R01`)**
   - Add data-driven `TrackConfig` / `EventCatalog` with unique `event_id`, `track_id`, `seed`, `biome`, `weather`, `length_m`, `ai_skill`, `rewards`, `recommended_vehicle`, `preview_path`.
   - Fix `StageLaunchConfig` to propagate `TrackConfig` + `biome` + `event_id`.
   - Lock `WorldStreamer` / `RoadSplineGenerator` to the event's biome for Championship stages (keeping multi-biome cycling for `ENDLESS_HORIZON`).
   - Pass `event_id` into `RaceModeController.configure_race()`.
   - Capture & verify **4 visually distinct screenshots** (Forest Gravel, Alpine Tarmac, Desert Canyon, Nordic Snow).

## P1 — Essential Realism & Gameplay Improvements

2. **`ISS-012a` — Vehicle visual reconstruction (`STAGE R02`)**: Higher-detail body/panel geometry, tyre tread & sidewall lettering, brake discs/calipers, interior polish, and dynamic dirt/dust/mud/edge-wear/rust shaders.
3. **`ISS-012b` — Photogrammetry, terrain strata & road anti-repetition (`STAGE R03`, `STAGE R04`)**: Additional CC0 Poly Haven assets, stochastic anti-tiling + close-up detail normals in `pbr_terrain.gdshader`, ridged noise + erosion gullies, textured/stratified distant mountain range.
4. **`ISS-012c` — Biome vegetation & environmental props (`STAGE R05`)**: Multi-species trees/shrubs/dead wood, clustered organic placement, varied barriers/bridges/tunnels/signs.
5. **`ISS-012d` — Physical particles & volumetric smoke (`STAGE R08`)**: Replace boxy gravel chips with instanced pebble meshes, sunlit volumetric dust/smoke plumes, tighter contact skid decals.
6. **`ISS-011` — 6 additional rally tracks (`STAGE R10`)**: Volcanic Ash, Tropical Rainforest, Coastal Cliff, Autumn Highland, Night Mountain, Savannah Dirt (10 total distinct tracks).
7. **`ISS-010` — Championship menu redesign (`STAGE R12.1`)**: Compact, rich cards with **real captured track preview PNGs**, biome, surface, weather, difficulty, best time, recommended car, rewards, and controller/touch focus states.

## P2 — Advanced Visual, Physics & Platform Enhancements

8. **`ISS-013` — Dedicated `SAND` & `VOLCANIC_ASH` surface physics** (`R01.2.2`, `R10.3.2`).
9. **HDRI skies, lighting calibration, colour grading & atmosphere (`STAGE R06`, `STAGE R09`)**.
10. **Performance & draw-call optimization (`STAGE R14`)**: Reduce OpenGL3 Compatibility draw calls from `2,413` toward mobile/desktop targets.
11. **`ISS-005` — Verify zero ObjectDB leaks on standalone `--script` probes**.
12. **`ISS-007` — Non-Windows platform build/runtime validation (`STAGE R15`)**.

## P3 — Optional Polish & Future Content

13. Recorded audio sample banks (engine/turbo/gravel/rain/co-driver voice packs) replacing procedural synthesis where licensed CC0 assets are available (`R12.3`).
14. External WAN/relay matchmaking server hosting (outside local workspace scope).
