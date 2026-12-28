# STAGE R07 — Dynamic Weather & Particle Effects Validation Report (`R07.3.3`)

**Date:** 2026-12-27  
**Engine:** Godot `4.7.2-stable`  
**Test Suite Result:** **`124 passed, 0 failed`** (`0` script errors, `0` leaks)

## Summary of Completed Subphases (`STAGE R07`)
| Subphase | Deliverable | Verification |
|---|---|---|
| `R07.1.1` | 4 ballistic `GravelChips` emitters (`gravity = -11.5 m/s²`, loose surfaces) + `-vehicle_forward` kick-up direction | `test_gravel_chips_and_direction_alignment` |
| `R07.1.2` | `0.28 m` skid-mark spacing deduplication + `+0.028 m` normal lift + `render_priority = -2` | `test_skid_mark_spacing_deduplicates_stamps` |
| `R07.1.3` | 4 `SpraySplash` emitters for wet-road water spray & dark mud splashes + live wetness wiring in `rally_stage.gd` | `test_mud_splash_and_water_spray_roost` |
| `R07.2.1` | `EngineDamageSmoke` (steam → dark oil smoke under `< 72%` engine health) + `ExhaustVapour` emitters | `test_engine_damage_smoke_and_exhaust_plume` |
| `R07.2.2` | `WeatherType.DUST_STORM`, `dust_intensity`, `DustStorm` & `FogMist` emitters alongside rain/snow | `test_weather_rain_snow_fog_and_dust_storms` |
| `R07.2.3` | Unified `active_wind_vector` cross-drift coupling across dust, spray, smoke, and precipitation | `test_wind_drives_dust_spray_and_smoke` |
| `R07.3.1` | `dust_intensity` smooth blending + opt-in `dynamic_weather_enabled` cycle (`95 s` interval) | `test_dynamic_weather_dust_blend_and_auto_cycle` |
| `R07.3.2` | `SurfacePhysicsTable.apply_weather_effects()` (snowfall slush/slip, dust grit, wetness) + `ENDLESS_HORIZON` dynamic weather | `test_weather_effects_on_surface_grip_and_drag` |
| `R07.3.3` | Monotonic `LOW < MEDIUM < HIGH < ULTRA` particle budgets (`LOW <= 650`) + `300`-frame `< 500 µs/frame` CPU soak | `test_particle_budget_scaling_and_update_cost` |

## Open Non-Blocking Issues (`state/known-issues.json`)
- `ISS-005` (P2-MEDIUM): 3 ObjectDB leaks in standalone probe exit (0 leaks in `run_tests.py`).
- `ISS-006` (P2-MEDIUM): Multiplayer & online systems → `STAGE R12`.
- `ISS-007` (P2-MEDIUM): Non-Windows runtime verification → `STAGE R14`.
