# Changelog — Ultimate Rally: Infinite Horizons

All notable milestones are appended chronologically.

## [Realism Overhaul — Stage G: Antigravity Governance Bootstrap] - 2026-12-29
- `SG.1.1`: Audited `.agents/`, `AGENTS.md`, `GEMINI.md`, and `scripts/validate_antigravity_framework.py` (`docs/audit/SG_1_1_antigravity_governance_audit.md`).
- `SG.1.2`: Created 5 specialized Antigravity agent definitions under `.agents/agents/<name>/agent.md` (`shader-compat-architect`, `blender-microdetail-artist`, `vehicle-dynamics-engineer`, `perceptual-qa-auditor`, `racing-ai-gameplay-engineer`) and synced `.agents/agents/ROSTER.md`.
- `SG.1.3`: Created 4 `trigger: model_decision` rule modules in `.agents/rules/` (`compat-shader-safety.md`, `multimesh-draw-call-budget.md`, `vehicle-build-spec-parity.md`, `one-subphase-gating.md`).
- `SG.1.4`: Created 5 focused skills with progressive-disclosure `references/` in `.agents/skills/` (`subphase-executor`, `perceptual-visual-audit`, `blender-microdetail-export`, `compat-shader-authoring`, `garage-persistence-verifier`).
- `SG.2.1`: Appended Engineering Contracts `EC-11`–`EC-16` to `docs/ENGINEERING_CONTRACTS.md` and Quality Gates `QG-11`–`QG-18` to `docs/QUALITY_GATES.md`.
- `SG.2.2`: Created `scripts/manage_realism_tracker.py`, `docs/REALISM_OVERHAUL_TRACKER.json`, `docs/REALISM_OVERHAUL_TRACKER.md`, `CHANGELOG.md`, and `TODO.md` (`6 / 56 VERIFIED` — Stage G COMPLETE).

## [Realism Overhaul — Stage 0: P0 Bug Fixes, Garage Persistence & Perceptual QA Harness] - 2026-12-29
- `S0.1.1`: Implemented canonical `VehicleBuildSpec` (`game/src/vehicles/vehicle_build_spec.gd`) covering vehicle ID, livery, paint hex/finish, unique deterministic plate text, rims, calipers, tyre compound, aero kit, window tint, and engine/turbo/nitrous/suspension/brake/diff upgrades + unit test (`209/209 PASS`).
- `S0.1.2`: Wired `VehicleBuildSpec` through `SaveProfileData`/`SaveManager` (atomic SHA-256) → `StageLaunchConfig` → `garage_menu.gd` → `rally_stage.gd` → `RallyVehicleRig` & `GlbVehicleAdapter` + `RallyVehicleBody` (`209/209 PASS`).
- `S0.1.3`: Fixed duplicate `(CC0) (CC0 4x4)` labels via `VehicleRoster.format_vehicle_title()`, replaced hardcoded `"10 Global Tracks"` with dynamic `TrackConfig` count (`13`), and wired live `VehicleBuildSpec` + CC0 GLB preview sync on both Main Menu and Garage turntables (`209/209 PASS`).
- `S0.2.1`: Fixed `TachometerDial` (`game/src/ui/tachometer_dial.gd`) z-order/layout using an outer-annulus RPM pointer (`get_needle_inner_radius() > get_digital_hub_radius()`) with a protected inner digital hub bezel so the RPM needle never overlaps `KM/H` speed or gear digits (`209/209 PASS`).
- `S0.2.2`: Replaced hardcoded shared `UR-07` plates and `07` door numbers with dynamic 5×7 bitmap plate & race-number texture generators in `RallyCarMeshBuilder`, wired `VehicleBuildSpec.AI_TEAM_LIVERIES` (12 distinct teams) and `create_ai_team_spec()` through `RallyVehicleRig`, `GlbVehicleAdapter`, and `rally_stage.gd` (`210/210 PASS`).
- `S0.2.3`: Implemented canonical staggered motorsport start-grid generator (`GRID_LONGITUDINAL_SPACING_M = 7.5 m`, `GRID_LATERAL_SEPARATION_M = 3.8 m`, safe roadbed margin) in `AiRaceCoordinator`, initialized AI `AiTacticalPlanner` lane offsets from grid slots, and wired player + AI grid spawning in `rally_stage.gd` (`211/211 PASS`).
- `S0.3.1`: Created `scripts/capture_full_lap_audit.gd` capturing `0%`, `15%`, `35%`, `55%`, `75%`, `90%` spline checkpoints across all 13 `TrackConfig` tracks plus garage turntable, `night_mountain_rally` headlight throw, and procedural/CC0 vehicle close-ups with structured `audit_manifest.json` telemetry (verified on OpenGL3 Intel Arc 130T, `13/13` smoke captures in `11 s`, `0` `SCRIPT ERROR`s).
- `S0.3.2`: Created `scripts/audit_frame_metrics.py` (white-clip, black-crush, urban prop count `>= 28`, HUD surface accuracy, draw-call ceilings, unique plates; JSON/Markdown reports) and `game/tests/integration/test_garage_stage_persistence.gd` (caught and fixed `StageLaunchConfig.player_build_spec` override bug in `rally_stage.gd`; `212/212 PASS`, Stage 0 COMPLETE).

## [Realism Overhaul — Stage 1: `gl_compatibility` Render Pipeline, Instancing & Exposure] - 2026-12-29
- `S1.1.1`: Refactored `TrackLandmarkLibrary` to extract and merge repeatable GLB buildings/trees/lamps/benches/parked cars + foundation plinths into consolidated `MultiMeshInstance3D` pools with meshless solid building colliders, added Mobile `LOW`-tier culling in `PropScatterData`, and batched static vehicle trim/wheel/suspension meshes + shadow-caster culling in `RallyVehicleRig`; OpenGL3 draw calls dropped `~73%` (`2346 -> 628` NYC, `2153 -> 572` Desert, `2295 -> 592` Russian, `1868 -> 521` Night, `1020 -> 276` Garage — `13/13` captures `<= 650`, `212/212 PASS`).
