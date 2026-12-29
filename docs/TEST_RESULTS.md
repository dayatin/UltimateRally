# Test Results — Urban Cities Reconstruction (S10.1)

**Suite:** `python scripts/run_tests.py` (Godot `4.7.2-stable`, headless)

- **Previous Baseline (`v0.1.0-alpha`):** `205 passed, 0 failed`, `0` `SCRIPT ERROR` lines.
- **Post-Reconstruction Verification (`2026-12-29`):** **`208 passed, 0 failed`**, `0` `SCRIPT ERROR` lines (includes `test_urban_cities_zero_rural_scatter_3_laps_and_solid_colliders`, `test_urban_ground_contact_zero_overlap_and_3_lap_progression`, and `test_urban_solid_collider_blocks_physics_raycast_and_leaves_road_clear`).
- **Security Audit:** **`287` files scanned, `0` secrets, `0` unapproved telemetry, `100%` asset licenses valid.**
- **Windows Release Export:** `H:\rally\builds\windows\UltimateRally.exe` rebuilt and smoke-launched (`BOOT_OK`).

## Key Verified Coverage
- `test_closed_loop_circuits.gd`: Closed-loop continuity across all 3 city biomes (`NEW_YORK_CITY`, `DESERT_CITY`, `RUSSIAN_CITY`).
- `test_track_landmarks.gd`: NYC, Desert City & Russian City landmark plans, clearances & unique GLB assets (`31/31`).
- `test_full_rally_stage_and_ui.gd`: `test_city_tracks_spawn_ai_landmarks_and_complete_race` (AI spawns, live landmarks, checkpoints, race finish).
- `test_vehicle_rig_animation.gd`: `test_all_23_vehicles_models_materials_animations_and_consistency` (`14` procedural + `9` CC0 GLB).
- `test_world_streaming_soak.gd`: `50 km` / `100 km` streaming stability & floating-origin rebase.
