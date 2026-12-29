# Ultimate Rally — Realism Overhaul Active TODO

Canonical status source of truth: [REALISM_OVERHAUL_TRACKER.md](docs/REALISM_OVERHAUL_TRACKER.md) (`scripts/manage_realism_tracker.py --status`).

## Completed
- [x] **Stage G (`SG.1.1`–`SG.2.2`)** — Antigravity IDE Governance & Best-Practices Bootstrap (`6 / 6 VERIFIED`)
- [x] **Stage 0 (`S0.1.1`–`S0.3.2`)** — P0 Bug Fixes, Garage Persistence & Perceptual QA Harness (`8 / 8 VERIFIED`)
- [x] **Stage 1 (`S1.1.1`–`S1.3.2`)** — `gl_compatibility` Render Pipeline, Instancing & Exposure (`6 / 6 VERIFIED`)

## Next Up (Stage 2 — Spline Road Kit, Colliders, Surface Truth & Vehicle Physics)
- [x] `S2.1.1`: Continuous spline-extruded road cross-sections (cambered road → gutter → bevelled curb → `3–5 m` paved sidewalk)
- [x] `S2.1.2`: Replace rideable guardrail boxes with continuous inward-deflecting ribbon colliders (`height 1.1–1.4 m`, `friction 0.08`) + `test_guardrail_deflection.gd`
- [x] `S2.2.1`: Fix `SurfacePhysicsTable` per-wheel surface detection via physics raycast metadata + exact spline road half-width
- [x] `S2.2.2`: Gate dust/sand/snow/water/smoke/skids strictly to per-wheel contact tag + `test_surface_truth_on_all_tracks.gd`
- [ ] `S2.3.1`: Tune Pacejka combined-slip curves, load transfer, anti-roll, gravel/snow power-slide grip & water hydroplaning
- [ ] `S2.3.2`: Implement active Nitrous (`N2O`) system (separate from turbo `BAR`)
- [ ] `S2.3.3`: Jump bump-stops/sparks, knockable roadside props, car-to-car collisions, driving assists + `test_nitrous_drift_jump_physics.gd`

## Upcoming Stages
- [ ] **Stage 3 (`S3.1.1`–`S3.3.2`):** Terrain, Mountains, Water/Coasts & Microdetail Shaders
- [ ] **Stage 4 (`S4.1.1`–`S4.4.2`):** Urban City Reconstruction, Foliage, Traffic & Full-Lap Population
- [ ] **Stage 5 (`S5.1.1`–`S5.3.2`):** Vehicle Model Overhaul, Interiors, Damage & Customization
- [ ] **Stage 6 (`S6.1.1`–`S6.3.1`):** Night Driving, Visibility, Lighting & Weather FX
- [ ] **Stage 7 (`S7.1.1`–`S7.3.2`):** Tracks, Competitive AI & Complete Racing Gameplay
- [ ] **Stage 8 (`S8.1.1`–`S8.3.1`):** 10-View Camera Rig, Audio Polish & Final Release Validation
