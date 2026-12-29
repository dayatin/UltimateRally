# Ultimate Rally: Infinite Horizons — Comprehensive Project Walkthrough

**Repository:** `H:\rally` (`https://github.com/dayatin/UltimateRally.git`)  
**Current HEAD:** `9121ba5` (`main`)  
**Release Tags:** `v0.1.0-alpha`, `v0.2.0-alpha`  
**Engine:** Godot `4.7.2-stable` (`gl_compatibility` — OpenGL 3.3 Desktop / OpenGL ES 3.0 Mobile)  
**Language:** Strictly typed GDScript (`untyped_declaration=2`) + Python tooling + Blender 3.4.1 Python generators  
**Local Windows Binary:** [UltimateRally.exe](file:///h:/rally/builds/windows/UltimateRally.exe) (`BOOT_OK`)

---

## 1. Executive Overview

**Ultimate Rally: Infinite Horizons** is a cross-platform 3D rally and urban street-circuit racing game targeting **Windows, Linux, macOS, Android, and iOS**. It combines:

- **Deterministic procedural world streaming** with floating-origin rebasing (`WorldOrigin`) for both endless rally stages and closed-loop multi-lap circuits.
- **13 playable tracks** (10 distinct rural/natural rally biomes + 3 expansive daylight urban city circuits: **New York City**, **Desert City**, and **Russian City**, each configured for **3-lap** races).
- **23 selectable vehicles** (14 procedural `RallyVehicleRig` rally classes + 9 verified CC0 external GLB cars from Kenney Car Kit 3.1 and Quaternius Cars Pack).
- **Custom 120 Hz desktop / 60 Hz mobile interpolated vehicle physics** (suspension, digressive dampers, Pacejka-style tyre model, friction ellipse, AWD/RWD/FWD drivetrain, turbo spool, LSD, ABS/TC).
- **49 validated 3D models** (`46` `.glb` + `3` `.gltf`), including bespoke rural & urban architecture, bridges, tunnels, utility lines, regional urban trees, street furniture, and a `20.6 m` Grand Prix start/finish arch authored headlessly via **Blender 3.4.1** in Podman.
- **Multi-agent engineering governance** (`.agents/` + `docs/` tracking trackers, ADRs, contracts, automated validators, and 208 unit/integration tests).

---

## 2. Repository Layout

| Path | Purpose |
| :--- | :--- |
| [game/](file:///h:/rally/game) | Godot 4.7.2 project (`project.godot`, `export_presets.cfg`, scenes, scripts, assets, tests) |
| [game/src/](file:///h:/rally/game/src) | **73** strictly typed GDScript modules organized across 12 domains |
| [game/scenes/](file:///h:/rally/game/scenes) | **6** scenes: `boot`, `main_menu`, `career_menu`, `garage_menu`, `proving_ground`, `rally_stage` |
| [game/assets/](file:///h:/rally/game/assets) | `46` `.glb`, `3` `.gltf`, HDRI skies, PBR textures, previews, and [LICENSES.json](file:///h:/rally/game/assets/LICENSES.json) (`113` files / `114` entries) |
| [game/tests/](file:///h:/rally/game/tests) | `27` unit test files + `4` integration test files (**208 passed, 0 failed**) |
| [tools/blender/](file:///h:/rally/tools/blender) | `10` headless Blender 3.4.1 asset generator scripts (shared `blender_pipeline.py`) |
| [assets_src/blender/](file:///h:/rally/assets_src/blender) | Editable `.blend` source files for bespoke buildings, bridges, tunnels, utilities, and urban props |
| [scripts/](file:///h:/rally/scripts) | `25` automation scripts (test runner, benchmark, GPU/CPU profilers, GLB/license/security audits, Windows export, tracker & framework validators) |
| [builds/windows/](file:///h:/rally/builds/windows) | Exported [UltimateRally.exe](file:///h:/rally/builds/windows/UltimateRally.exe) desktop release binary |
| [docs/](file:///h:/rally/docs) | ADRs, audit reports, visual captures (`docs/visual_checks/`), benchmarks, and tracking docs |
| [.agents/](file:///h:/rally/.agents) | Antigravity framework: `ROSTER.md`, `4` rule modules, `25` skills, `17` workflows, `3` templates |
| [state/](file:///h:/rally/state) | Legacy `R00–R16` JSON state trackers (`sync_tracker.py`) |
| [.github/workflows/ci-release.yml](file:///h:/rally/.github/workflows/ci-release.yml) | 5-platform CI build workflow (Windows, Linux, macOS, Android, iOS) |

---

## 3. Engine & Runtime Configuration (`game/project.godot`)

From [project.godot](file:///h:/rally/game/project.godot):

- **Main Scene:** `res://scenes/boot/boot.tscn`
- **Autoload Singletons:**
  - `WorldOrigin` → `res://src/core/world_origin_controller.gd` (floating-origin rebasing)
  - `RallyInput` → `res://src/input/input_manager.gd` (cross-platform input abstraction)
- **Display:** `1280×720`, `stretch/mode="canvas_items"`, `stretch/aspect="expand"`, landscape orientation (`handheld/orientation=0`)
- **Physics:** `120 Hz` desktop (`60 Hz` mobile override in `rally_stage.gd`), `max_physics_steps_per_frame=6`, `physics_interpolation=true`
- **Rendering:** `gl_compatibility` on both desktop and mobile; `import_etc2_astc=true` (Android/iOS) and `import_s3tc_bptc=true` (Windows/Linux/macOS)
- **Type Safety:** `untyped_declaration=2` (compile error), `inferred_declaration=1`, `unsafe_property_access=1`, `unsafe_method_access=1`

---

## 4. Architecture Diagram

```mermaid
flowchart TD
    Boot["boot.tscn"] --> MainMenu["main_menu.tscn"]
    MainMenu --> Career["career_menu.tscn (13 Events)"]
    MainMenu --> Garage["garage_menu.tscn (23 Vehicles)"]
    MainMenu --> Proving["proving_ground.tscn"]
    Career --> Launch["StageLaunchConfig"]
    Garage --> Save["SaveManager (SHA-256 JSON)"]
    Launch --> Stage["rally_stage.tscn"]
    Save --> Stage

    subgraph Runtime["Live Stage Runtime (rally_stage.gd)"]
        Streamer["WorldStreamer + RoadSplineGenerator"]
        Terrain["TerrainChunkBuilder (flat urban / ridged rural)"]
        Landmarks["TrackLandmarkLibrary (49 GLBs, 640m spatial window)"]
        Scatter["PropScatterGenerator (is_city exclusion gate)"]
        Physics["RallyVehicleBody + Drivetrain + Tyre + Suspension"]
        Visuals["RallyVehicleRig / GlbVehicleAdapter + ContactShadow"]
        AI["AiRaceCoordinator (3-car staggered pack)"]
        Audio["VehicleAudioSynthesizer + CoDriver + UrbanAmbience"]
        Render["DayNightWeather + LightingAndQuality + AdaptiveRes"]
        UI["RallyHud + Minimap + Tachometer + Pause/Touch"]
    end

    Stage --> Runtime
    Streamer --> Terrain
    Streamer --> Scatter
    Streamer --> Landmarks
    Physics --> Visuals
    Physics --> Audio
    Physics --> UI
    AI --> Physics
```

---

## 5. Source Code Modules (`game/src/` — 73 GDScript Files)

| Domain | Files | Key Responsibilities |
| :--- | ---: | :--- |
| `core` | 9 | `WorldOrigin` floating-origin controller, shared enums (`RallyEnums`), contracts (`InputState`, `VehicleTelemetry`, `DamageState`) |
| `world` | 11 | `RoadSplineGenerator`, `TerrainChunkBuilder`, `WorldStreamer` (async `WorkerThreadPool`), `PropScatterGenerator`, `TrackLandmarkLibrary`, `BiomeDefinition`, `BiomeVisualProfile` |
| `rendering` | 10 | `PbrMaterialFactory` (terrain PBR + mipmapped urban curtain-wall/masonry + ORM/AO), `DayNightWeatherController`, `LightingAndQualityManager`, `AdaptiveResolutionController` (`60/90/120 Hz`), `GraphicsQualityProfile`, `SurfaceVfxController`, `SkidMarkPool` |
| `physics` | 6 | `RallyVehicleBody`, `DrivetrainModel`, `TyreModel`, `SuspensionWheel`, `SurfacePhysicsTable`, `VehicleConfig` |
| `vehicles` | 6 | `VehicleRoster` (23 cars), `RallyVehicleRig`, `RallyCarMeshBuilder`, `GlbVehicleAdapter` (contact shadows, clearcoat polish, wheel/axle patterns, suspension droop, LOD), `VehicleDamageController`, `VehicleTuningSetup` |
| `gameplay` | 7 | `TrackConfig` (13 events + `default_laps`), `StageLaunchConfig`, `RaceModeController` (Endless, Time Trial, Stage Rally, Circuit Loop, Drift Attack, Hill Climb, Free Roam), `CareerManager`, `SaveManager` (atomic SHA-256), `SaveProfileData`, `GhostRecorder` |
| `ai` | 5 | `AiRaceCoordinator`, spline following, overtaking, hazard avoidance, stuck recovery, adaptive difficulty, co-driver pace notes |
| `audio` | 4 | `VehicleAudioSynthesizer` (layered RPM/turbo/surface), `CoDriverSpeechQueue` (ducking/priority), `UrbanAmbienceController` (procedural NYC/Desert/Russian city ambience), `AudioBusBootstrap` |
| `input` | 3 | `InputManager` (`RallyInput`), `InputProcessor` (deadzone, gamma, speed-sensitive steering), `InputProfile` (keyboard, gamepad, touch, tilt, remapping) |
| `ui` | 5 | `RallyHud` (30 Hz throttled), `RallyMinimap`, `TachometerDial`, `PauseSettingsOverlay`, `TouchControlsOverlay` |
| `cameras` | 1 | `RallyCameraRig` (chase, wide, hood, bumper, cockpit, drone; speed FOV & center-masked radial motion blur; `far=950 m`) |
| `net` | 6 | `NetProtocol`, `NetSessionManager`, `NetRaceCoordinator`, `NetVehicleInterpolator`, `NetAntiCheatValidator`, `LeaderboardStore` |

---

## 6. Scenes & Player Flow

1. **[boot.tscn](file:///h:/rally/game/scenes/boot/boot.tscn):** Verifies engine initialization (`BOOT_OK`), autoloads, and transitions cleanly into the main menu.
2. **[main_menu.tscn](file:///h:/rally/game/scenes/main_menu/main_menu.tscn):** Entry hub for Career, Quick Modes (Endless, Time Trial, Drift Attack, Hill Climb, Free Roam), Garage, and Proving Ground.
3. **[career_menu.tscn](file:///h:/rally/game/scenes/career/career_menu.tscn):** Lists all **13** championship events with real preview thumbnails, surface/weather/difficulty info, credit rewards, and launch routing via `StageLaunchConfig`.
4. **[garage_menu.tscn](file:///h:/rally/game/scenes/garage/garage_menu.tscn):** 3D turntable for all **23** vehicles, livery presets, wheel/tyre/aero tuning, repairs, and instant selection persistence (`DEF-GARAGE-001` fixed: all 9 free `0 Cr` CC0 GLB cars auto-unlock via `SaveManager.ensure_free_vehicles_unlocked()`).
5. **[proving_ground.tscn](file:///h:/rally/game/scenes/proving_ground/proving_ground.tscn):** Isolated deterministic physics test arena.
6. **[rally_stage.tscn](file:///h:/rally/game/scenes/rally_stage/rally_stage.tscn):** Live gameplay scene wiring streaming terrain, landmarks, weather/lighting, player & 3-car AI pack, HUD, minimap, touch controls, co-driver, and urban ambience.

---

## 7. Tracks & Urban Cities Reconstruction (`S1`–`S11`)

### All 13 Playable Tracks (`TrackConfig`)
- **Rural / Natural Rally (10 events):** Forest Gravel Open, Alpine Tarmac Cup, Desert Canyon Raid, Nordic Snow Masters, Volcanic Ash Rally, Tropical Rainforest Rally, Coastal Cliff Rally, Autumn Highland Rally, Night Mountain Rally, Savannah Dirt Rally.
- **Urban Grand Prix Circuits (3 events, `default_laps = 3`, `16.0–16.8 m` wide avenues):**
  - **`new_york_city_gp` (`4.8 km` × 3 laps, `16.8 m` wide, golden daylight `13:48`, exposure `+0.01`):** Midtown Glass/Art Deco → Historic Brownstone/Plaza → Downtown Towers, `bridge_nyc_suspension_01`, double-yellow lane markings, raised concrete curbs, zebra crosswalks, cross-streets, Manhattan maple trees, cantilevered traffic lights, benches, parked CC0 cars, and hidden rural mountain ring.
  - **`desert_city_mirage` (`5.2 km` × 3 laps, `16.0 m` wide, crisp desert sun `14:30`, exposure `-0.14`):** Glass Spires Downtown → Souk & Windtower Old Quarter → Oasis Boulevard, twin `bldg_desert_arch_gate_01` monumental arches, sandstone curbs, white lane dashes, multi-frond date palms, and low distant dune horizon (`0.36×`).
  - **`russian_city_winter_gp` (`5.4 km` × 3 laps, `16.4 m` wide, crisp winter daylight `11:48`, exposure `-0.08`):** Cathedral & Neoclassical Square → Seven-Sisters Boulevard → Imperial Avenue, twin `bldg_russian_avenue_gate_01` red-brick gates, metallic gold spires (zero Moiré aliasing), white winter lane lines, frosted twin-trunk silver birch trees, and hidden rural mountain ring.

### Key Urban Engineering Fixes Implemented
- **Flat Urban Ground Corridors:** [terrain_chunk_builder.gd](file:///h:/rally/game/src/world/terrain_chunk_builder.gd) flattens engineered ground inside `|lat| <= 96 m` with raised sidewalk curb aprons.
- **Zero Floating Buildings & Solid Colliders:** [track_landmark_library.gd](file:///h:/rally/game/src/world/track_landmark_library.gd) uses 5-point minimum-height footprint seating, `6 m` subterranean `FoundationPlinth` meshes, AABB-fitted `StaticBody3D` `SolidCollider` boxes on every urban building, and `PierColliders` on arches/bridges/gates.
- **Zero Rural Leakage in Cities:** [prop_scatter_generator.gd](file:///h:/rally/game/src/world/prop_scatter_generator.gd) excludes 100% of pine trees, dark wet boulders, cliffs, shrubs, driftwood logs, ferns, loose pebbles, and white rally bollards inside urban biomes.
- **Zero-Aliasing Urban PBR:** [pbr_material_factory.gd](file:///h:/rally/game/src/rendering/pbr_material_factory.gd) strips noisy rocky `gravel` normals off urban towers and start-precinct structures, applying crisp mipmapped procedural curtain-wall glass grids, architectural masonry cladding, and metallic gold domes/spires.
- **Spatial Streaming & Living Details:** `640 m` active landmark streaming window + `30 Hz` traffic signal lens animation (`green → amber → red`), `UrbanCrossStreets`, `UrbanCrosswalks`, `UrbanPedestrians`, real CC0 Kenney parked sedans/SUVs, and `UrbanAmbienceController` audio.

---

## 8. Vehicle Roster, Physics & Animation

- **Roster (23 cars in [vehicle_roster.gd](file:///h:/rally/game/src/vehicles/vehicle_roster.gd)):**
  - **14 procedural rally vehicles** (`RallyVehicleRig`): `wrc_hatch`, `wedge_coupe`, `sedan_evo`, `fastback_coupe`, `group_b_box`, `raid_pickup`, `hyper_rally` across FWD, RWD, and AWD classes (`580–980 Nm`).
  - **9 external CC0 GLB vehicles** (`GlbVehicleAdapter`): 6 Kenney Car Kit 3.1 + 3 Quaternius Cars Pack (`0 Cr` free unlock).
- **Physics Pipeline:**
  - `120 Hz` desktop / `60 Hz` mobile with interpolation.
  - Per-wheel surface queries (`TARMAC`, `GRAVEL`, `DIRT`, `MUD`, `SAND`, `SNOW`, `ICE`, `VOLCANIC_ASH`, wetness).
  - Speed-sensitive steering damping (`0.34`, ref `65 m/s`), `4200 Nm` ABS-modulated brakes, `4800 Nm` handbrake.
- **Animation & Visuals:**
  - Wheel spin, front-axle-only steering isolation, centered suspension compression/extension, airborne droop (`wt.grounded`), chassis roll/pitch/heave, steering wheel sync, wipers, lights/damage, clearcoat automotive paint polish, dynamic radial contact shadow fading when airborne, and tier-aware LODs (`140–340 m` AI fade margins).

---

## 9. Blender Asset Pipeline (`tools/blender/`)

All bespoke 3D assets are generated headlessly inside Podman (`localhost/ultimaterally-blender:latest`, Blender `3.4.1`) via shared [blender_pipeline.py](file:///h:/rally/tools/blender/blender_pipeline.py) and validated with [validate_glb.py](file:///h:/rally/scripts/validate_glb.py):

- **Rural Buildings (`build_buildings.py`):** `bldg_nordic_cabin_01`, `bldg_alpine_chalet_01`, `bldg_desert_outpost_01`, `bldg_service_garage_01`, `bldg_timing_tower_01`, `bldg_grandstand_01`
- **Bridges (`build_bridges.py`):** `bridge_alpine_truss_01`, `bridge_forest_timber_01`, `bridge_coastal_viaduct_01`, `bridge_nordic_concrete_01`
- **Tunnels (`build_tunnels.py`):** `tunnel_alpine_concrete_01`, `tunnel_nordic_snowshed_01`, `tunnel_rockcut_01`
- **Utilities (`build_utilities.py`):** `util_wood_pole_01`, `util_concrete_pole_01`, `util_street_lamp_01`, `util_catenary_cable_01`, `util_sign_gantry_01`
- **New York City (`build_nyc_architecture.py`):** `bldg_nyc_artdeco_tower_01`, `bldg_nyc_glass_tower_01`, `bldg_nyc_brownstone_block_01`, `bldg_nyc_corner_plaza_01`, `bridge_nyc_suspension_01`
- **Desert City (`build_desert_city_architecture.py`):** `bldg_desert_spire_01`, `bldg_desert_windtower_01`, `bldg_desert_souk_arcade_01`, `bldg_desert_arch_gate_01`
- **Russian City (`build_russian_city_architecture.py`):** `bldg_russian_sister_tower_01`, `bldg_russian_neoclassical_01`, `bldg_russian_cathedral_01`, `bldg_russian_avenue_gate_01`
- **Urban Trees, Street Furniture & Race Arch (`build_urban_props.py`):** `prop_tree_nyc_maple_01`, `prop_tree_desert_palm_01`, `prop_tree_russian_birch_01`, `prop_urban_traffic_light_01`, `prop_urban_bench_01`, `prop_urban_race_arch_01`
- **Photogrammetry/Decimation (`decimate_boulder.py`):** Supporting optimization script for natural rock scatter.

All `.blend` source files are tracked in [assets_src/blender/](file:///h:/rally/assets_src/blender).

---

## 10. Verified Quality, Performance & Visual Evidence

### Automated Checks
| Check | Command | Latest Verified Result |
| :--- | :--- | :--- |
| Full Test Suite | `python scripts/run_tests.py` | **`208 passed, 0 failed`**, `0` `SCRIPT ERROR` |
| GLB Geometry & Grounding | `python scripts/validate_glb.py --check-ground` | **`49 / 49` models PASS** |
| Asset License Manifest | `python scripts/validate_assets.py` | **`113` files / `114` entries PASS** |
| Security & Secret Audit | `python scripts/security_audit.py` | **`296` files scanned, `0` secrets, `0` unapproved telemetry** |
| S11 Framework Validation | `python scripts/validate_antigravity_framework.py` | Exit `0` (`skills=25, rules=4, workflows=17, subphases=159, 0 conflicts`) |
| 159-Subphase Tracker Sync | `python scripts/manage_urban_tracker.py` | **`159 / 159 VERIFIED` (`100.0%`)** |
| Windows Release Export | `python scripts/build_windows.py` | **`BOOT_OK`** (`UltimateRally.exe`) |

### Performance Metrics (`Intel Arc 130T`, OpenGL 3.3, `1280×720`)
- **Headless Benchmark (`scripts/run_benchmark.py`):** `chunk_gen_mean = 12.49 ms`, `chunk_gen_p95 = 16.68 ms` (`<= 25 ms`), `physics_step_mean = 101.1 µs`, `physics_step_p95 = 111.0 µs`, `soak_25km_mem_delta = 0.43 MB` (`<= 5.0 MB`), `static_mem_peak = 132.26 MB`.
- **Per-City GPU Profiles (`scripts/profile_gpu.gd --preset=high`):**
  - `new_york_city_gp`: **`546,280` primitives** (`<= 1.0M`), `2,363` draw calls, `131.13 MB` VRAM
  - `desert_city_mirage`: **`416,076` primitives** (`<= 1.0M`), `2,150` draw calls, `150.41 MB` VRAM
  - `russian_city_winter_gp`: **`436,828` primitives** (`<= 1.0M`), `2,294` draw calls, `142.27 MB` VRAM

### Live Rendered Visual Captures
- **Start Line:** [new_york_city_gp.png](file:///h:/rally/docs/visual_checks/new_york_city_gp.png) · [desert_city_mirage.png](file:///h:/rally/docs/visual_checks/desert_city_mirage.png) · [russian_city_winter_gp.png](file:///h:/rally/docs/visual_checks/russian_city_winter_gp.png)
- **Mid-Avenue (`~260 m`):** [new_york_city_gp_mid.png](file:///h:/rally/docs/visual_checks/new_york_city_gp_mid.png) · [desert_city_mirage_mid.png](file:///h:/rally/docs/visual_checks/desert_city_mirage_mid.png) · [russian_city_winter_gp_mid.png](file:///h:/rally/docs/visual_checks/russian_city_winter_gp_mid.png)
- **Full-Throttle Driving Sequences (9 PNGs):** [docs/visual_checks/sequences/](file:///h:/rally/docs/visual_checks/sequences)

---

## 11. Governance & Documentation Index

| Document | Purpose |
| :--- | :--- |
| [AGENTS.md](file:///h:/rally/AGENTS.md) & [GEMINI.md](file:///h:/rally/GEMINI.md) | Repository operating contract and Antigravity entry rules |
| [docs/IMPLEMENTATION_TRACKER.md](file:///h:/rally/docs/IMPLEMENTATION_TRACKER.md) / [.json](file:///h:/rally/docs/IMPLEMENTATION_TRACKER.json) | Individual 159-subphase `S1`–`S11` Urban Reconstruction tracker |
| [docs/GAP_ANALYSIS.md](file:///h:/rally/docs/GAP_ANALYSIS.md) | Screenshot-backed defect register (`CITY-001`–`CITY-009`) |
| [docs/ARCHITECTURE_DECISIONS.md](file:///h:/rally/docs/ARCHITECTURE_DECISIONS.md) | Urban architecture decisions (`ADR-001`–`ADR-006`) + legacy ADRs in [docs/adr/](file:///h:/rally/docs/adr) |
| [docs/ENGINEERING_CONTRACTS.md](file:///h:/rally/docs/ENGINEERING_CONTRACTS.md) | 10 global engineering contracts (`EC-01`–`EC-10`) |
| [docs/TEST_RESULTS.md](file:///h:/rally/docs/TEST_RESULTS.md) | Latest automated regression suite evidence (`208/208`) |
| [docs/VISUAL_VALIDATION.md](file:///h:/rally/docs/VISUAL_VALIDATION.md) | Before/after visual evidence and polish backlog |
| [docs/PERFORMANCE_REPORT.md](file:///h:/rally/docs/PERFORMANCE_REPORT.md) | Headless benchmark + per-city GPU table |
| [docs/BLOCKERS.md](file:///h:/rally/docs/BLOCKERS.md) | Honest external verification boundaries |
| [docs/FINAL_ACCEPTANCE_REPORT.md](file:///h:/rally/docs/FINAL_ACCEPTANCE_REPORT.md) | Sign-off summary with explicit external boundaries |
| [docs/QUALITY_GATES.md](file:///h:/rally/docs/QUALITY_GATES.md) | `QG-01`–`QG-10` gate matrix |
| [.agents/agents/ROSTER.md](file:///h:/rally/.agents/agents/ROSTER.md) | 15 core agents mapped cleanly to the 10 Urban Reconstruction roles |

---

## 12. Developer Quickstart

```powershell
# Run full automated test suite (208 tests)
python scripts/run_tests.py

# Validate GLB geometry, asset licenses, security, and S11 framework
python scripts/validate_assets.py
python scripts/security_audit.py
python scripts/validate_antigravity_framework.py

# Run headless performance benchmark & per-city GPU profile
python scripts/run_benchmark.py
$godot = "C:\Users\dayan\AppData\Local\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe"
& $godot --path game --script ../scripts/profile_gpu.gd -- --preset=high --event=new_york_city_gp

# Capture live city screenshots & driving motion sequences
& $godot --path game --script ../scripts/capture_city_screenshots.gd
& $godot --path game --script ../scripts/capture_gameplay_sequence.gd

# Export & smoke-test Windows x86_64 release binary
python scripts/build_windows.py
```

---

## 13. Known Honest External Boundaries

- **Live Android `iQOO 10R` (120 Hz FPS, thermals, power):** **`UNVERIFIED`** (`ADB_NOT_FOUND` on this Windows host — see `BLK-ANDROID-001` in [BLOCKERS.md](file:///h:/rally/docs/BLOCKERS.md)). Desktop proxy presets and `60/90/120 Hz` pacing/hysteresis tests are implemented and verified.
- **macOS / iOS / Linux Exports:** Local Windows `BOOT_OK` is verified here; multi-OS CI exports run via [.github/workflows/ci-release.yml](file:///h:/rally/.github/workflows/ci-release.yml) on pushed tags (`v0.1.0-alpha`, `v0.2.0-alpha`).
- **Known Benign Headless Audio Note:** Under immediate headless `Dummy`-driver exit (`--quit-after`), Godot 4.x may log `3 × AudioStreamGeneratorPlayback (ref=1)` during async audio-thread shutdown; the 25 km soak confirms zero growing leak (`0.43 MB` delta).
