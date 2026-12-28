# R15.2.2 — Game Modes & Progression QA

- **Date:** 2026-12-28
- **Status:** **PASS**

## Verified Coverage (`174/174` Suite PASS)

- **Race Modes & Rules:** `FREE_ROAM`, `DRIFT_ATTACK` (`1.0×–4.0×` combo, `1.8 s` grace), `HILL_CLIMB` (elevation gain), Rally Stage / Time Trial / AI Race timing & penalties (`test_full_rally_stage_and_ui.gd::test_hud_race_timing_modes_penalties_and_sectors`, `test_ai_overtaking_and_recovery.gd` `6/6`).
- **Career & Economy (`test_career_progression.gd` `4/4`):** championship rewards, vehicle unlocks, service park repair economy, 4-tier Championship points & unlock progression, 6 idempotent persistent achievements.
- **Garage & Tuning (`test_garage_menu.gd`):** 3D turntable, livery presets, `0..3` upgrades (`engine`, `turbo`, `suspension`, `brakes`), SHA-256 save persistence.
- **Multiplayer & Leaderboards (`test_multiplayer_net.gd` `9/9`):** lobby/ready/capacity, interpolation, standings/checkpoints, Top-20 leaderboard roundtrip, reconnect grace, anti-cheat validator.
