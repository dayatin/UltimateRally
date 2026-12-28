# R15.2.1 — Physics & Collision Stability QA

- **Date:** 2026-12-28
- **Status:** **PASS**

## Verified Test Coverage (`python scripts/run_tests.py` → `174/174 PASS`)

- **`test_vehicle_physics_core.gd` (`11/11` PASS):** torque curve & gears, AWD/RWD/FWD distribution, auto-upshift & boost spool, suspension spring/damper/ARB, digressive damper & bump stops, steering symmetry, AWD handbrake decouple, LSD torque transfer, countersteer assist, ABS/TC/stability assists.
- **`test_physics_proving_ground.gd` (`8/8` PASS):** tarmac settling/accel/braking, tarmac vs ice grip differential, weight transfer & inertia tensor, full roster validation, slopes/jumps/collisions/transitions, physics step determinism.
- **`test_world_streaming_soak.gd` collision checks:** `test_chunk_collision_sync_across_streaming_and_origin_shifts`, `test_continuous_multi_biome_zero_terrain_gaps` (65 chunks, `<= 1e-4 m`).
- **`test_full_rally_stage_and_ui.gd::test_multi_chunk_driving_and_collision_alignment`:** PASS (zero fall-through across 100 m chunk seam).

## Fixed-Timestep Budget (`scripts/profile_cpu.gd`)

- `avg_wall_step_ms = 8.28 ms` (locked `120 Hz` target `8.33 ms`)
- `max_wall_step_ms = 14.06 ms`
- `perf_time_physics_ms = 2.98 ms`
