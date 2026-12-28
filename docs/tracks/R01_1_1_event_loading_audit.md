# R01.1.1 — Event Selection & Stage Loading Audit

- **Date:** 2026-12-28
- **Scope:** `STAGE R01` / `PHASE R01.1` / `SUBPHASE R01.1.1`

## Verified Root Cause of Identical Track Launches (`ISS-009`, `P0`)

1. `CareerManager.get_championship_events()` already supplies distinct `id`, `name`, `tier`, `biome`, `weather`, `length_m`, `seed`, `ai_skill`, and `rewards` for all 4 original events.
2. `BiomeDefinition` & `BiomeVisualProfile` already define distinct road colours, terrain/verge colours, tree/rock densities, fog densities, road widths, grades, curvatures, banking, and primary/secondary surfaces for `FOREST_GRAVEL`, `ALPINE_PASS`, `DESERT_CANYON`, and `NORDIC_SNOW`.
3. **Break in propagation:**
   - `StageLaunchConfig.configure_career_event(ev)` omits `ev["biome"]` and lacks `track_id` / `locked_biome` / `TrackConfig`.
   - `WorldStreamer.initialize_world(seed_value)` lacks a `custom_biomes` / `start_biome` argument and always creates `RoadSplineGenerator.new(world_seed)` defaulting to index `0` (`FOREST_GRAVEL`), cycling every `1500.0 m`.
   - `rally_stage.gd` never propagates `biome` or `event_id` into `WorldStreamer` or `RaceModeController.configure_race()`.

## Exact Fix Blueprint (`R01.1.2` + `R01.1.3`)

- **`R01.1.2`:** Introduce data-driven `TrackConfig` (`game/src/gameplay/track_config.gd`) holding `event_id`, `track_id`, `display_name`, `biome`, `lock_single_biome`, `world_seed`, `length_m`, `weather`, `time_of_day_hour`, `ai_skill`, `primary_surface_label`, `difficulty_label`, `recommended_vehicle_id`, `preview_path`, and `rewards`, plus `TrackConfig.get_championship_tracks()`.
- **`R01.1.3`:** Update `StageLaunchConfig`, `WorldStreamer.initialize_world(seed_value, custom_biomes = [])`, `rally_stage.gd`, and `CareerManager.get_championship_events()` so every Championship event launches its exact locked biome, weather, lighting, seed, length, and `event_id`, while `ENDLESS_HORIZON` continues cycling all biomes.
