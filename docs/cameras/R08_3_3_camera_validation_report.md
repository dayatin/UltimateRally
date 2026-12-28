# STAGE R08 — Cinematic Camera & Visual Presentation Validation Report (`R08.3.3`)

**Date:** 2026-12-27  
**Engine:** Godot `4.7.2-stable`  
**Test Suite Result:** **`133 passed, 0 failed`** (`0` script errors, `0` leaks)

## Summary of Completed Subphases (`STAGE R08`)
| Subphase | Deliverable | Verification |
|---|---|---|
| `R08.1.1` | Damped `_smoothed_look_target`, speed-sensitive chase pullback/lift, drift apex look-ahead | `test_chase_camera_pullback_and_drift_lookahead` |
| `R08.1.2` | Refined `COCKPIT`/`HOOD`/`BUMPER` framing + `65/35` banked-corner horizon roll blend | `test_cockpit_hood_bumper_framing_and_bank_tilt` |
| `R08.1.3` | `+4°` wide `CHASE_FAR` FOV + sweeping telephoto `CINEMATIC_DRONE` orbit/altitude breathing | `test_wide_chase_and_cinematic_drone_motion` |
| `R08.2.1` | Frame-rate-independent exponential smoothing (`1 - exp(-rate * dt)`) + gentle vertical damping | `test_framerate_independent_camera_smoothing` |
| `R08.2.2` | LOS collision pull-in ray + downward ground clearance guard (`+0.85 m` min) | `test_camera_terrain_clearance_guard` |
| `R08.2.3` | Turbo boost FOV punch (`+2.5°`), exponential FOV decay, high-speed micro-chatter | `test_boost_fov_punch_and_speed_chatter` |
| `R08.3.1` | Tier-gated `FXAA`/`TAA`/debanding + cross-platform peripheral `speed_motion_blur.gdshader` | `test_speed_motion_blur_and_aa_scaling` |
| `R08.3.2` | Shared clamped `apply_cinematic_color_grading()` + `glow_hdr_threshold = 1.15` | `test_cinematic_color_grading_helper_and_clamping` + `1280×720` inspection |
| `R08.3.3` | 600-frame all-mode camera soak verifying bounded FOV (`50–95°`) & `< 250 µs/frame` budget | `test_camera_all_modes_soak_and_budget` |

## Verified `1280×720` Visual Baselines (`docs/visual_baselines/`)
- `rally_stage_day_clear.png`: `mean_luma = 0.414`, `luma_range = 0.923`
- `rally_stage_dusk_rain.png`: `mean_luma = 0.149`, `luma_range = 1.000`
- `proving_ground.png`: `mean_luma = 0.525`, `luma_range = 0.983`

## Open Non-Blocking Issues (`state/known-issues.json`)
- `ISS-005` (P2-MEDIUM): 3 ObjectDB leaks in standalone probe exit (0 leaks in `run_tests.py`).
- `ISS-006` (P2-MEDIUM): Multiplayer & online systems → `STAGE R12`.
- `ISS-007` (P2-MEDIUM): Non-Windows runtime verification → `STAGE R14`.
