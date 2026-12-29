# Ultimate Rally — Realism Overhaul Active TODO

Canonical status source of truth: [REALISM_OVERHAUL_TRACKER.md](docs/REALISM_OVERHAUL_TRACKER.md) (`scripts/manage_realism_tracker.py --status`).

## Completed
- [x] **Stage G (`SG.1.1`–`SG.2.2`)** — Antigravity IDE Governance & Best-Practices Bootstrap (`6 / 6 VERIFIED`)
- [x] **Stage 0 (`S0.1.1`–`S0.3.2`)** — P0 Bug Fixes, Garage Persistence & Perceptual QA Harness (`8 / 8 VERIFIED`)
- [x] **Stage 1 (`S1.1.1`–`S1.3.2`)** — `gl_compatibility` Render Pipeline, Instancing & Exposure (`6 / 6 VERIFIED`)
- [x] **Stage 2 (`S2.1.1`–`S2.3.3`)** — Spline Road Kit, Colliders, Surface Truth & Vehicle Physics (`7 / 7 VERIFIED`)
- [x] **Stage 3 (`S3.1.1`–`S3.3.2`)** — Terrain, Mountains, Water/Coasts & Microdetail Shaders (`5 / 5 VERIFIED`)

## Next Up (Stage 4 — Urban City Reconstruction, Foliage, Traffic & Full-Lap Population)
- [x] `S4.1.1`: Implement `building_window_parallax.gdshader` (3D recessed rooms, blinds, sky reflections, dusk/night warm-cool interior lighting)
- [x] `S4.1.2`: Rebuild NYC, Desert & Russian buildings (`>= 8` archetypes/city) with shopfronts, doors, signage, awnings, cornices, fire escapes, mashrabiya, onion domes & rooftop HVAC
- [ ] `S4.2.1`: Eliminate icosphere tree fallbacks; rebuild regional trees with tapered bark trunks/branches + layered alpha-scissor leaf/needle cards with wind sway
- [ ] `S4.2.2`: Replace moss pillow blobs with `MultiMesh` grass tufts, shrubs, ferns, wildflowers, desert scrub, fallen leaves & rock scree
- [ ] `S4.3.1`: Populate NYC, Desert, Russian & Rural tracks `0%–100%` with regional streetlamps, traffic signals, signage, shelters, snowbanks, chevrons & spectator zones + `test_urban_lap_wrap_density.gd`
- [ ] `S4.4.1`: Build `UrbanTrafficController` (spline-lane civilian traffic synced to traffic lights; parked cars & cross-street traffic in closed GP circuits)
- [ ] `S4.4.2`: Upgrade sidewalks and rally hairpins with vertex-animated pedestrians/spectators

## Upcoming Stages
- [ ] **Stage 5 (`S5.1.1`–`S5.3.2`):** Vehicle Model Overhaul, Interiors, Damage & Customization
- [ ] **Stage 6 (`S6.1.1`–`S6.3.1`):** Night Driving, Visibility, Lighting & Weather FX
- [ ] **Stage 7 (`S7.1.1`–`S7.3.2`):** Tracks, Competitive AI & Complete Racing Gameplay
- [ ] **Stage 8 (`S8.1.1`–`S8.3.1`):** 10-View Camera Rig, Audio Polish & Final Release Validation
