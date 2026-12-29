# Ultimate Rally — Realism Overhaul Active TODO

Canonical status source of truth: [REALISM_OVERHAUL_TRACKER.md](docs/REALISM_OVERHAUL_TRACKER.md) (`scripts/manage_realism_tracker.py --status`).

## Completed
- [x] **Stage G (`SG.1.1`–`SG.2.2`)** — Antigravity IDE Governance & Best-Practices Bootstrap (`6 / 6 VERIFIED`)
- [x] **Stage 0 (`S0.1.1`–`S0.3.2`)** — P0 Bug Fixes, Garage Persistence & Perceptual QA Harness (`8 / 8 VERIFIED`)

## Next Up (Stage 1 — `gl_compatibility` Render Pipeline, Instancing & Exposure)
- [x] `S1.1.1`: Batch repeated props/curbs/trees/lights/benches/parked cars into `MultiMeshInstance3D` pools (`<= 650` High / `<= 320` Mobile)
- [ ] `S1.1.2`: Consolidate urban/prop textures into mipmapped atlases (`8–16x` Desktop, `4x` Mobile) & `2–3` material slots/building
- [ ] `S1.2.1`: Calibrate ACES tonemapping & per-biome exposure (Russian snow `< 3%` white-clip)
- [ ] `S1.2.2`: Tune PCF shadows + Blender vertex AO (`COLOR`) + equirectangular HDRI sky reflections
- [ ] `S1.3.1`: Fix modular spline wrap (`fposmod`) in `WorldStreamer`/`TrackLandmarkLibrary` for `0%–100%` population continuity
- [ ] `S1.3.2`: Add boot/load shader pre-warm and `MultiMesh`/particle pool recycling

## Upcoming Stages
- [ ] **Stage 2 (`S2.1.1`–`S2.3.3`):** Spline Road Kit, Colliders, Surface Truth & Vehicle Physics
- [ ] **Stage 3 (`S3.1.1`–`S3.3.2`):** Terrain, Mountains, Water/Coasts & Microdetail Shaders
- [ ] **Stage 4 (`S4.1.1`–`S4.4.2`):** Urban City Reconstruction, Foliage, Traffic & Full-Lap Population
- [ ] **Stage 5 (`S5.1.1`–`S5.3.2`):** Vehicle Model Overhaul, Interiors, Damage & Customization
- [ ] **Stage 6 (`S6.1.1`–`S6.3.1`):** Night Driving, Visibility, Lighting & Weather FX
- [ ] **Stage 7 (`S7.1.1`–`S7.3.2`):** Tracks, Competitive AI & Complete Racing Gameplay
- [ ] **Stage 8 (`S8.1.1`–`S8.3.1`):** 10-View Camera Rig, Audio Polish & Final Release Validation
