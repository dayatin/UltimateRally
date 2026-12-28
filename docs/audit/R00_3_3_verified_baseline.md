# Ultimate Rally: Infinite Horizons — Verified Baseline (`STAGE R00 / R00.3.3`)

**Subphase:** `R00.3.3` — Establish regression tests and verified baseline  
**Date:** 2026-12-27  
**Lead Agent:** `AGENT 11: QA ENGINEER` (reviewed by `AGENT 01: ORCHESTRATOR`)

---

## 1. Automated Verification Results

| Check | Command | Result | Key Metrics |
| :--- | :--- | :---: | :--- |
| Asset License Audit | `python scripts/validate_assets.py` | **PASS** | 30/30 asset files & `LICENSES.json` entries valid |
| Security Audit | `python scripts/security_audit.py` | **PASS** | 196 files scanned, 0 secrets, 0 unapproved telemetry, 100% licenses valid |
| State Tracker Sync | `python scripts/sync_tracker.py` | **PASS** | 6/6 `state/*.json` valid, 165 subphases synced |
| Automated Test Suite | `python scripts/run_tests.py` | **PASS** | **77 passed, 0 failed** (24 unit + 4 integration files, including `backface_collision`, CCD, +3.5m drop, -25m recovery, and 100m+ multi-chunk seam drive) |
| Performance Benchmark | `python scripts/run_benchmark.py` | **PASS** | Physics `60.6 µs` mean (`p95 = 90.0 µs`, `p99 = 166.0 µs`), chunk gen `1.74 ms` mean (`p95 = 1.97 ms`), 25 km soak memory delta `0.16 MB`, peak static RAM `92.12 MB` |
| GPU Visual Regression | `python scripts/run_visual_regression.py` | **PASS** | `1280×720` OpenGL3 captures: Day Clear (`mean_luma = 0.561`, `luma_range = 0.978`), Dusk Rain (`0.024` / `0.900`), Proving Ground (`0.505` / `0.967`) |

---

## 2. STAGE R00 Exit Gate Status

- **Vehicle & Terrain Stability:** Verified — double-sided `ConcavePolygonShape3D` (`backface_collision = true`), `continuous_cd = true`, `+0.25 m` suspension ray lift, equilibrium spawn height, clamped damper velocity, automatic below-terrain/out-of-bounds recovery, and passing 100 m+ multi-chunk driving test.
- **Root Causes Documented:** Confirmed in `docs/audit/R00_1_1_revised_repository_architecture_asset_audit.md`, `R00_1_2_runtime_diagnostics_and_screenshot_gap_analysis.md`, and `R00_1_3_root_cause_and_defect_register.md`.
- **Revised Engineering System Operational:** All 6 persistent state JSON trackers, `AGENTS.md`, `GEMINI.md`, `.agents/rules/*.md`, `.agents/skills/progress-tracking/SKILL.md`, `scripts/update_state.py`, and `scripts/sync_tracker.py` are updated and validated.

## 3. Open Non-P0 Issues Carried Forward

- `ISS-002` (P1): Procedural lofted vehicle mesh — addressed in `STAGE R01`.
- `ISS-003` (P1): Terrain lacks ridged noise, erosion/gullies, and road banking — addressed in `STAGE R02`.
- `ISS-004` (P1): No external 3D photogrammetry `.glb`/`.gltf` meshes — addressed in `STAGE R03`.
- `ISS-006` (P2): Multiplayer/online not yet implemented — addressed in `STAGE R12`.
- `ISS-007` (P2): Non-Windows target runtimes not yet verified — addressed in `STAGE R14`.
- `ISS-008` (P2): Starter FWD gravel launch feel — addressed in `STAGE R05`.
