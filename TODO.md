# Ultimate Rally — Realism Overhaul Active TODO

Canonical status source of truth: [REALISM_OVERHAUL_TRACKER.md](docs/REALISM_OVERHAUL_TRACKER.md) (`scripts/manage_realism_tracker.py --status`).

## Completed
- [x] **Stage G (`SG.1.1`–`SG.2.2`)** — Antigravity IDE Governance & Best-Practices Bootstrap (`6 / 6 VERIFIED`)

## Next Up (Stage 0 — P0 Bug Fixes, Garage Persistence & Perceptual QA Harness)
- [x] `S0.1.1`: Implement canonical `VehicleBuildSpec` (`game/src/vehicles/vehicle_build_spec.gd`)
- [x] `S0.1.2`: Wire `SaveManager` → `StageLaunchConfig` → `rally_stage.gd` for full `VehicleBuildSpec` parity
- [ ] `S0.1.3`: Fix duplicate `(CC0) (CC0 4x4)` labels, dynamic `TrackConfig` track count, and live garage turntable sync
- [ ] `S0.2.1`: Fix `TachometerDial` z-order/layout so RPM needle never overlaps `KM/H` or gear digits
- [ ] `S0.2.2`: Replace shared `UR-07` plates with unique per-vehicle plates & distinct AI team liveries
- [ ] `S0.2.3`: Fix `AiRaceCoordinator` start-grid spacing (`>= 6.5 m` longitudinal, `>= 3.8 m` lateral staggered)
- [ ] `S0.3.1`: Create `scripts/capture_full_lap_audit.gd` (`0%`–`90%` across all 13 tracks + garage/night)
- [ ] `S0.3.2`: Create `scripts/audit_frame_metrics.py` + `test_garage_stage_persistence.gd`

## Upcoming Stages
- [ ] **Stage 1 (`S1.1.1`–`S1.3.2`):** `gl_compatibility` Render Pipeline, Instancing & Exposure
- [ ] **Stage 2 (`S2.1.1`–`S2.3.3`):** Spline Road Kit, Colliders, Surface Truth & Vehicle Physics
- [ ] **Stage 3 (`S3.1.1`–`S3.3.2`):** Terrain, Mountains, Water/Coasts & Microdetail Shaders
- [ ] **Stage 4 (`S4.1.1`–`S4.4.2`):** Urban City Reconstruction, Foliage, Traffic & Full-Lap Population
- [ ] **Stage 5 (`S5.1.1`–`S5.3.2`):** Vehicle Model Overhaul, Interiors, Damage & Customization
- [ ] **Stage 6 (`S6.1.1`–`S6.3.1`):** Night Driving, Visibility, Lighting & Weather FX
- [ ] **Stage 7 (`S7.1.1`–`S7.3.2`):** Tracks, Competitive AI & Complete Racing Gameplay
- [ ] **Stage 8 (`S8.1.1`–`S8.3.1`):** 10-View Camera Rig, Audio Polish & Final Release Validation
