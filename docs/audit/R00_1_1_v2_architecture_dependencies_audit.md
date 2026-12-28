# R00.1.1 — Architecture & Dependencies Audit (AAA Overhaul `R00`–`R16`)

- **Date:** 2026-12-28
- **Scope:** `STAGE R00` / `PHASE R00.1` / `SUBPHASE R00.1.1` — Audit architecture and dependencies
- **Engine:** Godot `4.7.2-stable` (`Forward Plus` desktop, `Mobile` mobile, `120 Hz` fixed physics)
- **Evidence Source:** Direct disk inspection of `game/project.godot`, `game/scenes/`, `game/src/`, `state/*.json`, and user-uploaded runtime screenshots (`media_1798435604697_14b9d08c.jpg`, `media_1798436184457_3480138a.jpg`).

## 1. Repository & Dependency Inventory

| Metric | Verified Count / Value |
|---|---|
| GDScript files (`.gd`) | `108` |
| Scene files (`.tscn`) | `6` (`boot`, `main_menu`, `career_menu`, `garage_menu`, `rally_stage`, `proving_ground`) |
| Shader files (`.gdshader`) | `4` |
| Files under `game/assets/` | `43` (`41` tracked & validated in `LICENSES.json`) |
| Autoloads | `WorldOrigin` (`res://src/core/world_origin_controller.gd`), `RallyInput` (`res://src/input/input_manager.gd`) |
| Physics Rate | `120 Hz` (`max_physics_steps_per_frame = 8`) |
| Texture Compression | `ETC2/ASTC` + `S3TC/BPTC` enabled |
| External Plugins / Addons | None (pure GDScript + native Godot `4.7.2` subsystems) |
| Build Toolchains (Host) | Windows x86_64 verified; Android JDK/SDK absent; iOS/macOS signing requires macOS/Xcode |

## 2. Module Dependency Architecture & Confirmed Defects

```text
CareerMenu (career_menu.gd)
  └─> StageLaunchConfig.configure_career_event(ev)   [DEFECT P0: DROPS ev["biome"]!]
        └─> rally_stage.gd (_ready)                   [DEFECT P0: Ignores biome / no TrackConfig]
              └─> WorldStreamer.initialize_world(seed) [DEFECT P0: No start_biome param]
                    └─> RoadSplineGenerator.new(seed)  [Defaults to BiomeDefinition[0] = FOREST_GRAVEL]
```

### Confirmed P0 Functional & Visual Defects

1. **`ISS-009` (`P0-CRITICAL`, Confirmed Root Cause): All 4 Championship Events Load `FOREST_GRAVEL`**
   - `CareerManager.get_championship_events()` defines 4 distinct events with unique `id`, `biome`, `weather`, `length_m`, `seed`, `ai_skill`, and `rewards`.
   - `StageLaunchConfig` (`game/src/gameplay/stage_launch_config.gd`) lacks a `biome` (or `track_config`) property and discards `ev["biome"]`.
   - `rally_stage.gd` never passes biome selection to `WorldStreamer` or `RoadSplineGenerator`.
   - `RoadSplineGenerator` always initializes with `BiomeDefinition.get_all_defaults()`, placing `FOREST_GRAVEL` at distance `0.0 m`.
   - **Fix scheduled:** `STAGE R01` (`R01.1.1`–`R01.3.3`) — data-driven `TrackConfig` + event-to-track mapping + biome-forced `RoadSplineGenerator` & `WorldStreamer`.

2. **`ISS-010` (`P1-HIGH`, Confirmed Root Cause): Championship Menu Cards Have ~75% Empty Space**
   - `game/scenes/career/career_menu.gd` gives each card `SIZE_EXPAND_FILL` inside a full-screen `2×2` `GridContainer`, but only populates 3 short text labels + 1 button — no track preview image, biome, surface, weather, difficulty, best time, or recommended car.
   - **Fix scheduled:** `STAGE R12` (`R12.1.1`–`R12.1.3`).

3. **`ISS-011` (`P1-HIGH`, Confirmed Gap): Only 4 Biomes Exist; 6 Required Tracks Missing**
   - `BiomeDefinition.get_all_defaults()` contains only `FOREST_GRAVEL`, `ALPINE_PASS`, `DESERT_CANYON`, and `NORDIC_SNOW`.
   - Missing required tracks: Volcanic Ash Rally, Tropical Rainforest Rally, Coastal Cliff Rally, Autumn Highland Rally, Night Mountain Rally, Savannah Dirt Rally.
   - **Fix scheduled:** `STAGE R10` (`R10.1.1`–`R10.3.3`).

4. **`ISS-012` (`P1-HIGH`, Visual Gap from User Screenshot `media_1798435604697_14b9d08c.jpg`):**
   - Hero vehicle silhouette, rear fascia, and paint/clearcoat still read as procedural/low-detail compared to AAA rally standard (`STAGE R02`).
   - Road gravel texture shows visible repetition and artificial guardrail segmentation; hillside vegetation clusters appear sparse and uniform (`STAGE R03`–`R05`).
   - Particle dust/gravel blocks look boxy/flat rather than physically sunlit volumetric dust plumes and dense instanced gravel (`STAGE R08`).
   - Distant mountains appear smooth/low-detail grey silhouettes without geological strata or rock faces (`STAGE R04`).

## 3. Verified Strengths Preserved

- `120 Hz` deterministic physics, suspension, LSD, and assists (`174/174` tests passing on prior baseline).
- Floating-origin rebase (`WorldOrigin`) and async chunk streaming pipeline.
- `41/41` CC0-licensed assets validated (`0` secrets, `0` unapproved telemetry).
- Cross-platform export presets (`Windows`, `Linux`, `macOS`, `Android`, `iOS`) and working Windows `UltimateRally.exe` build.
- Clean `gl_compatibility` renderer gating (zero OpenGL3 fallback warnings).

## 4. Next Permitted Action

Awaiting explicit user approval before activating **`STAGE R00 / PHASE R00.1 / SUBPHASE R00.1.2 — Audit assets, rendering, and graphics`**.
