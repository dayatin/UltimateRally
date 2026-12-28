# R00.1.3 — Gameplay, Physics & Track Selection Audit (AAA Overhaul `R00`–`R16`)

- **Date:** 2026-12-28
- **Scope:** `STAGE R00` / `PHASE R00.1` / `SUBPHASE R00.1.3` — Audit gameplay, physics, and track selection
- **Evidence Source:** Direct disk inspection of `career_manager.gd`, `stage_launch_config.gd`, `career_menu.gd`, `rally_stage.gd`, `world_streamer.gd`, `road_spline_generator.gd`, `surface_physics_table.gd`, and `race_mode_controller.gd`.

## 1. Track Selection & Event Configuration Audit (`P0` Defect Chain)

| Stage in Call Chain | Current Behavior | Defect / Gap |
|---|---|---|
| `CareerManager.get_championship_events()` | Defines 4 distinct events (`id`, `name`, `tier`, `biome`, `weather`, `length_m`, `seed`, `ai_skill`, `rewards`) | Only 4 events; lacks `track_id`, `surface_label`, `preview_path`, `recommended_vehicle`, `description`, `locked_biome` flag. |
| `CareerMenu` (`career_menu.gd`) | Passes full `ev` dict to `StageLaunchConfig.configure_career_event(ev)` and loads `rally_stage.tscn` | Cards have ~75% empty space (`ISS-010`); no previews or rich metadata. |
| `StageLaunchConfig` (`stage_launch_config.gd`) | Stores `event_id`, `race_mode`, `world_seed`, `stage_length_m`, `weather_type`, `ai_skill`, `ai_opponent_count` | **DROPS `ev["biome"]`!** (`ISS-009`, `P0-CRITICAL`). |
| `rally_stage.gd` | Instantiates `WorldStreamer` with only `world_seed`; calls `race_ctrl.configure_race(race_mode, stage_length_m)` | Never passes biome/track config to `WorldStreamer`; never passes `StageLaunchConfig.event_id` to `race_ctrl` (defaults to `&"stage_01"`). |
| `WorldStreamer` & `RoadSplineGenerator` | Calls `RoadSplineGenerator.new(world_seed)` → `BiomeDefinition.get_all_defaults()` cycling every `1500.0 m` | Every championship event starts at index `0` (`FOREST_GRAVEL`), AND would cycle to other biomes mid-stage instead of staying locked to the event's biome. |

## 2. Physics & Surface Handling Audit

- **`SurfacePhysicsTable` (`surface_physics_table.gd`):**
  - Distinct Pacejka parameters exist for `TARMAC` (`mu=1.18`), `GRAVEL` (`0.84`), `MUD` (`0.62`), `SNOW` (`0.54`), `ICE` (`0.26`), and `GRASS` (`0.68`).
  - **Gap:** `SAND` (Desert Canyon) and `VOLCANIC_ASH` (Volcanic Ash Rally) are missing and currently fall back to `GRAVEL`!
- **`RaceModeController` (`race_mode_controller.gd`):**
  - 6 modes implemented: `ENDLESS_HORIZON`, `TIME_TRIAL`, `STAGE_RALLY`, `FREE_ROAM`, `DRIFT_ATTACK`, `HILL_CLIMB`.
  - Clean countdown, checkpoint bonus, sector split, drift combo, and elevation-gain tracking.
- **Note on Existing Stability:** `120 Hz` fixed-step physics, floating-origin rebasing, and collision alignment are verified working (`174/174` prior baseline) and must be preserved during `STAGE R01`–`R16` upgrades.

## 3. Next Permitted Action

Awaiting explicit user approval before activating **`STAGE R00 / PHASE R00.2 / SUBPHASE R00.2.1 — Compare current visuals with expectations`**.
