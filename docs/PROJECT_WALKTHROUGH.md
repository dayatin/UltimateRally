# Ultimate Rally: Infinite Horizons — Comprehensive Project Walkthrough

**Repository:** `H:\rally` (`https://github.com/dayatin/UltimateRally.git`)  
**Branch / Code Baseline:** `main` at `0f34d59` (all code & polish commits pushed to `origin/main`)  
**Completed Programs:**  
- **Realism, Microdetails & Full Racing Overhaul (`SG`–`S8`):** **`56 / 56 VERIFIED` (`100.0%`)** — [REALISM_OVERHAUL_TRACKER.md](file:///h:/rally/docs/REALISM_OVERHAUL_TRACKER.md)  
- **Urban Cities Reconstruction (`S1`–`S11`):** **`159 / 159 VERIFIED` (`100.0%`)** — [IMPLEMENTATION_TRACKER.md](file:///h:/rally/docs/IMPLEMENTATION_TRACKER.md)  
**Engine:** Godot `4.7.2-stable` (`gl_compatibility` — OpenGL 3.3 Desktop / OpenGL ES 3.0 Mobile)  
**Language:** Strictly typed GDScript (`untyped_declaration=2`) + Python automation + Blender `3.4.1` headless generators  
**Local Windows Binary:** [UltimateRally.exe](file:///h:/rally/builds/windows/UltimateRally.exe) (`BOOT_OK | Ultimate Rally: Infinite Horizons v0.1.0-alpha | Physics: 120Hz | OriginController: true | ShadersPrewarmed: 11`)

---

## 1. Executive Overview

**Ultimate Rally: Infinite Horizons** is a cross-platform 3D rally and urban street-circuit racing game targeting **Windows, Linux, macOS, Android, and iOS**. Key pillars delivered and verified on Desktop/OpenGL 3.3:

- **Deterministic procedural streaming** with floating-origin rebasing (`WorldOrigin`), wrap-safe closed-loop `fposmod()` streaming across `Lap 1/2/3`, and pooled `TerrainChunkNode` / `MultiMeshInstance3D` recycling (`chunk_gen_p95 = 11.73 ms`, `soak_25km_delta = 0.46 MB`).
- **13 playable tracks** (10 natural/mountain/coastal/night rally stages with eroded glacial valleys, steep `10%–16%` climbs/descents, hairpins, blind crests, lit tunnels, flyovers, and water features + 3 expansive daylight **3-lap urban Grand Prix circuits**: **New York City**, **Desert City**, and **Russian City**).
- **23 selectable vehicles** (14 procedural `RallyVehicleRig` rally classes + 9 verified CC0 external GLB cars from Kenney Car Kit 3.1 and Quaternius Cars Pack), all equipped with exterior microdetails, transparent safety glass, 3D headlights, multi-segment emissive taillights, brake rotors/calipers, progressive dirt/mud/snow wear masks, shared cockpit interiors (`CockpitInteriorBuilder`), mesh crumple/debris/cracked-glass damage (`VehicleDamageController`), and deep persistent customization via **`VehicleBuildSpec`**.
- **Custom `120 Hz` desktop / `60 Hz` mobile interpolated vehicle physics:** Pacejka combined-slip curves, load transfer, hydroplaning drag, per-wheel `SurfacePhysicsTable` truth (12 surface states), active **Nitrous (`N2O`)**, jump stabilization & bump-stop sparks, knockable roadside props, elastic car-to-car rubs, inward-deflecting guardrail ribbon colliders, manual/sequential gearbox, live brake bias, and toggleable driving assists (`ABS`/`TCS`/`Stability`/`Counter-steer`).
- **Competitive multi-car AI:** **`12`-car Desktop / `8`-car Mobile** GP grids (`3` AI in Endless) with 12 named driver personas, staggered motorsport starts, late-apex braking, slipstreaming, strategic `N2O`, pack separation, and fast stuck recovery.
- **11 `gl_compatibility` spatial/canvas/sky shaders** (all prewarmed at boot, zero Vulkan-only features, zero unguarded depth/screen texture dependencies), consolidated `MultiMesh` batching (`max_dc = 626 <= 650` across all 82 audit frames), and calibrated ACES exposure (`82 / 82` OpenGL 3.3 perceptual audit PASS, `0` violations).
- **Full racing loop & career depth:** 5-light FIA start countdown gantry, live PB sector split deltas, position/gap HUD, track-limits penalties, drift-zone combo badges, best-lap ghosts, podium/reward breakdown, 4-tier Career Championships, 12-rival standings, 4 sponsors, daily challenge seeds, **`32` achievements**, `30 s` instant replay (`KEY_P`), and an **11-perspective `RallyCameraRig`**.
- **Multi-layer audio immersion:** 4 distinct engine combustion profiles (`I4_TURBO`, `FLAT_4`, `V6`, `V8`), straight-cut transmission whine, BOV/anti-lag pops, nitrous jet hiss, water splash, snow crunch, barrier scrape, tunnel/bridge `AudioEffectReverb`, co-driver speech ducking queue, and urban/crowd cheer ambience.
- **Antigravity multi-agent governance:** `5` specialized agents under `.agents/agents/`, `8` rule modules, `30` skills, `17` workflows, `EC-01`–`EC-16`, `QG-01`–`QG-18`, validated via `scripts/validate_antigravity_framework.py` (`exit 0`, `0 conflicts`).

---

## 2. Repository Layout

| Path | Count / Scope | Purpose |
| :--- | :--- | :--- |
| [game/](file:///h:/rally/game) | Godot `4.7.2` project | `project.godot`, `export_presets.cfg`, scenes, scripts, assets, tests |
| [game/src/](file:///h:/rally/game/src) | **81** `.gd` files (12 domains) | Strictly typed GDScript runtime codebase |
| [game/src/rendering/shaders/](file:///h:/rally/game/src/rendering/shaders) | **11** `.gdshader` files | Boot-prewarmed `gl_compatibility` shaders |
| [game/scenes/](file:///h:/rally/game/scenes) | **6** scenes | `boot`, `main_menu`, `career_menu`, `garage_menu`, `proving_ground`, `rally_stage` |
| [game/assets/](file:///h:/rally/game/assets) | **61** models (`58` `.glb` + `3` `.gltf`) | Bespoke Blender architecture/props, CC0 vehicles, HDRIs, PBR textures, [LICENSES.json](file:///h:/rally/game/assets/LICENSES.json) (`125` files / `126` entries) |
| [game/tests/](file:///h:/rally/game/tests) | **31** unit + **8** integration files | **`247 passed, 0 failed`** headless suite |
| [tools/blender/](file:///h:/rally/tools/blender) | **11** Python scripts | Headless Blender `3.4.1` asset generators inside Podman (shared `blender_pipeline.py`) |
| [assets_src/blender/](file:///h:/rally/assets_src/blender) | Editable `.blend` sources | Rural/NYC/Desert/Russian buildings, bridges, tunnels, utilities, urban props |
| [scripts/](file:///h:/rally/scripts) | **28** automation scripts | Test runner, benchmark, CPU/GPU profilers, full-lap capture, perceptual frame audit, GLB/license/security/framework validators, Windows export, trackers |
| [builds/windows/](file:///h:/rally/builds/windows) | Desktop binary | Exported [UltimateRally.exe](file:///h:/rally/builds/windows/UltimateRally.exe) (`BOOT_OK`) |
| [docs/](file:///h:/rally/docs) | Trackers, reports, ADRs | `REALISM_OVERHAUL_TRACKER`, `IMPLEMENTATION_TRACKER`, `FINAL_ACCEPTANCE_REPORT`, benchmarks, visual checks |
| [.agents/](file:///h:/rally/.agents) | `5` agents, `8` rules, `30` skills, `17` workflows | Antigravity IDE governance & specialist engineering contract |
| [.github/workflows/ci-release.yml](file:///h:/rally/.github/workflows/ci-release.yml) | 5-platform CI | Windows, Linux, macOS, Android, iOS build automation |

---

## 3. Engine & Runtime Configuration (`game/project.godot`)

From [project.godot](file:///h:/rally/game/project.godot):

- **Main Scene:** `res://scenes/boot/boot.tscn` (prewarms all `11` `gl_compatibility` shaders via `PbrMaterialFactory.prewarm_shaders()`)
- **Autoload Singletons:**
  - `WorldOrigin` → `res://src/core/world_origin_controller.gd` (floating-origin rebasing via `accumulated_world_offset`, `REBASE_THRESHOLD_M = 500.0`)
  - `RallyInput` → `res://src/input/input_manager.gd` (keyboard, gamepad, touch buttons, virtual steering, tilt)
- **Display:** `1280×720`, `stretch/mode="canvas_items"`, `stretch/aspect="expand"`, landscape orientation
- **Physics:** `120 Hz` desktop (`60 Hz` mobile override), `max_physics_steps_per_frame=6`, `physics_interpolation=true`
- **Rendering:** `gl_compatibility` on both desktop and mobile; `import_etc2_astc=true` (Android/iOS), `import_s3tc_bptc=true` (desktop); tiered anisotropic filtering (`level=3` desktop / `level=2` mobile)
- **Type Safety:** `untyped_declaration=2` (compile error), `inferred_declaration=1`, `unsafe_property_access=1`, `unsafe_method_access=1`

---

## 4. Architecture Diagram

```mermaid
flowchart TD
    Boot["boot.tscn (Shader Prewarm: 11)"] --> MainMenu["main_menu.tscn (Lit Service Bay)"]
    MainMenu --> Career["career_menu.tscn (13 Tracks / 4 Tiers)"]
    MainMenu --> Garage["garage_menu.tscn (23 Cars + VehicleBuildSpec)"]
    MainMenu --> Proving["proving_ground.tscn"]
    Career --> Launch["StageLaunchConfig"]
    Garage --> Save["SaveManager (Atomic SHA-256 JSON)"]
    Launch --> Stage["rally_stage.tscn"]
    Save --> Stage

    subgraph Runtime["Live Stage Runtime (rally_stage.gd)"]
        Streamer["WorldStreamer + RoadSplineGenerator (fposmod wrap)"]
        Terrain["TerrainChunkBuilder (Glacial valleys / Flat cities / Start apron)"]
        Landmarks["TrackLandmarkLibrary (MultiMesh pools + Flyovers + Water + Tunnels)"]
        Traffic["UrbanTrafficController (Main-lane / Cross-street / Parked MMIs)"]
        Physics["RallyVehicleBody + Pacejka Tyre + NitrousSystem + KnockableProp"]
        Vehicles["RallyVehicleRig / GlbVehicleAdapter + Cockpit + Damage"]
        AI["AiRaceCoordinator (12 Desktop / 8 Mobile, 12 personas)"]
        Audio["VehicleAudioSynthesizer (4 profiles + Reverb) + CoDriver + Crowd"]
        Render["DayNightWeather + Zone Exposure + 11 Compat Shaders"]
        Cam["RallyCameraRig (11 views + LOS/ground collision)"]
        UI["RallyHud + 5-Light Start + Minimap + Tachometer + Replay"]
    end

    Stage --> Runtime
    Streamer --> Terrain
    Streamer --> Landmarks
    Streamer --> Traffic
    Physics --> Vehicles
    Physics --> Audio
    Physics --> Cam
    Physics --> UI
    AI --> Physics
```

---

## 5. Source Code Modules (`game/src/` — 81 GDScript Files)

| Domain | Files | Key Modules & Responsibilities |
| :--- | ---: | :--- |
| `world` | 14 | `RoadSplineGenerator` (closed-loop Fourier hairpins/chicanes/climbs/crests), `TerrainChunkBuilder` (domain-warped glacial valleys, cliff strata, talus scree, snowlines, flat urban planes, rural start-line apron), `TerrainChunkNode`, `TerrainChunkData`, `WorldStreamer` (wrap-safe async `WorkerThreadPool` + pooling), `PropScatterGenerator`, `PropScatterData` (inward-deflecting guardrail ribbon colliders), `TrackLandmarkLibrary` (`MultiMesh` batching, continuous curbs/sidewalks w/ ADA cuts, flyovers, drift clips, tunnel lighting, animated crowds, exposure zones), `WaterFeatureBuilder`, `UrbanTrafficController`, `KnockableProp`, `EnvironmentPropMeshBuilder` (vista rings & foliage cards), `BiomeDefinition`, `BiomeVisualProfile` |
| `rendering` | 10 | `PbrMaterialFactory` (`512×512` urban atlas, leaf/shrub alpha-scissor cards, panel-gap normal map, cracked glass texture, snow albedo clamp `<= 0.78`, `11`-shader boot prewarm), `DayNightWeatherController` (indigo night sky/moon rim/ambient floor `0.272`, smooth tunnel/streetlamp/twilight exposure adaptation), `LightingAndQualityManager`, `AdaptiveResolutionController`, `GraphicsQualityProfile`, `LodChainConfig`, `AssetManifestLoader`, `WeatherState`, `SurfaceVfxController` (headlight weather drift, heat shimmer, gated spray/dust/snow), `SkidMarkPool` |
| `vehicles` | 9 | `VehicleBuildSpec` (canonical single-source-of-truth customization), `VehicleRoster` (23 cars), `RallyVehicleRig` (exterior microdetails, dual-beam headlights + cones, crimson brake bounce, compact 1-DC outer-grid proxy), `GlbVehicleAdapter` (weighted smooth normals, safety glass, rotors/calipers, dirt/snow wear masks), `CockpitInteriorBuilder` (dash, cage, A-pillars, live digital cluster, 5 shift LEDs, animated wheel/shifter/handbrake), `ServiceBayShowroomBuilder` (lit garage & main menu bay), `VehicleDamageController` (crumple, detached debris, cracked glass, broken lights, smoke, repair), `RallyCarMeshBuilder` (dynamic 5×7 plate & number textures), `VehicleTuningSetup` |
| `core` | 9 | `WorldOriginController`, `RallyEnums` (12 surface types, biomes, race states), `InputState`, `VehicleTelemetry` (assist/nitrous/brake-bias/damage fields), `DamageState`, shared contracts |
| `gameplay` | 8 | `TrackConfig` (13 events + `default_laps`), `StageLaunchConfig` (carries `VehicleBuildSpec`, `traffic_enabled`), `RaceModeController` (5-light start countdown, live sector split deltas, track-limits penalties, drift combos, podium breakdown), `CareerManager` (4 tiers, 12 rivals, 4 sponsors, daily challenge seeds, `32` achievements), `SaveManager` (atomic SHA-256), `SaveProfileData`, `GhostRecorder`, `InstantReplayBuffer` (`30 s` `20 Hz` ring buffer) |
| `physics` | 7 | `RallyVehicleBody` (manual/sequential gearbox, live brake bias, driving assists, car-to-car elastic rubs), `DrivetrainModel`, `TyreModel` (Pacejka combined-slip, load sensitivity, hydroplaning), `SuspensionWheel` (velocity bump-stop damping), `NitrousSystem` (`N2O` earning/burn/thermal cooldown), `SurfacePhysicsTable`, `VehicleConfig` |
| `net` | 6 | `NetProtocol`, `NetSessionManager`, `NetRaceCoordinator`, `NetVehicleInterpolator`, `NetAntiCheatValidator`, `LeaderboardStore` |
| `ai` | 5 | `AiRaceCoordinator` (`12` Desktop / `8` Mobile grid scaling, staggered motorsport grid spacing), `AiDifficultyProfile` (12 named personas), `AiDriverController` (late-apex braking, slipstream draft, strategic `N2O`), `AiTacticalPlanner` (pack separation, fast `1.8 s` stuck recovery), co-driver pace notes |
| `ui` | 5 | `RallyHud` (30 Hz throttled, 5-light gantry, sector deltas, gap-to-leader, drift combo badge, finish podium card, animated pace-note pulse), `RallyMinimap` (surface badge), `TachometerDial` (outer-annulus needle never overlapping digits), `PauseSettingsOverlay`, `TouchControlsOverlay` |
| `audio` | 4 | `VehicleAudioSynthesizer` (`I4_TURBO`, `FLAT_4`, `V6`, `V8`, straight-cut whine, BOV/anti-lag, `N2O` hiss, splash/crunch/scrape, tunnel/bridge `AudioEffectReverb`), `CoDriverSpeechQueue`, `UrbanAmbienceController` (biome ambience + crowd proximity cheer), `AudioBusBootstrap` |
| `input` | 3 | `InputManager`, `InputProcessor`, `InputProfile` |
| `cameras` | 1 | `RallyCameraRig` (11 views, LOS/ground collision avoidance, impact shake, `N2O`/speed FOV kick, `snap_to_target()`, persisted settings, `far = 4200 m`) |

---

## 6. `gl_compatibility` Shader Suite (11 Shaders — All Boot-Prewarmed)

Located in [game/src/rendering/shaders/](file:///h:/rally/game/src/rendering/shaders):

1. `pbr_terrain.gdshader` — Slope-blended triplanar terrain splatting, macro anti-tiling, height-blended snowline (`<= 0.78` linear), aggregate asphalt micro-normals, rubber racing lines, sealed tar cracks, FIA apex kerbs, manholes, drain grates, expansion joints, retroreflective cat's eyes/lane lines, wet-tarmac sky reflection, and animated raindrop puddle ripples.
2. `water_surface.gdshader` — Gerstner waves + Schlick Fresnel + vertex-depth shoreline foam (`ocean`, `river`, `oasis`, `frozen_river`, `shallow_ford`, `0` depth/screen samplers).
3. `building_window_parallax.gdshader` — 3D interior-mapped parallax rooms, Venetian blinds, mullions/spandrels, Fresnel sky reflection, warm/cool dusk-night lighting (`0` samplers).
4. `crowd_pedestrian_anim.gdshader` — Distance-faded vertex-animated cheering/arm-wave/bounce + seasonal `MultiMesh.use_colors` outfits (`0` samplers).
5. `compat_hdri_reflection.gdshader` — Equirectangular HDRI sky lookup + Schlick Fresnel + baked vertex AO.
6. `foliage_wind.gdshader` — Alpha-scissor leaf/palm/shrub card wind sway.
7. `dynamic_rally_sky.gdshader` — Daytime scattering + deep luminous indigo night sky dome, tilted Milky Way veil, twinkling starfield, lunar halo & cratered moon disc.
8. `speed_motion_blur.gdshader` — Center-masked peripheral radial speed blur (`~80–225 km/h`).
9. `headlight_cone.gdshader` — Fresnel-softened volumetric dual-beam headlight cones (`0` samplers).
10. `retroreflector.gdshader` — Prismatic `165–175 m` headlight-return glow for rally chevrons, guardrail tabs & delineator bollards (`0` samplers).
11. `desert_heat_shimmer.gdshader` — Sunlit horizon thermal distortion wave (`0` screen textures/samplers).

---

## 7. Scenes, Modes & Controls

### Scenes (`game/scenes/`)
1. **[boot.tscn](file:///h:/rally/game/scenes/boot/boot.tscn):** Initializes engine, prewarms 11 shaders, emits `BOOT_OK`.
2. **[main_menu.tscn](file:///h:/rally/game/scenes/main_menu/main_menu.tscn):** Live lit `ServiceBayShowroomBuilder` backdrop, dynamic `13`-track & `23`-car roster readouts, launch dashboard (Endless, Career, Time Trial, Drift Attack, Hill Climb, Free Roam, Garage, Proving Ground).
3. **[career_menu.tscn](file:///h:/rally/game/scenes/career/career_menu.tscn):** 4-tier Championship selector (`Clubman Rally` → `World Legend`), 13 event cards with previews, rival standings, sponsors, daily challenge seed, and 32 achievements.
4. **[garage_menu.tscn](file:///h:/rally/game/scenes/garage/garage_menu.tscn):** Lit motorsport service bay turntable for all 23 vehicles with live `VehicleBuildSpec` persistence: 8 paint swatches, 5 finishes (`gloss`/`metallic`/`matte`/`satin`/`pearl`), sanitized unique license plate editor (rejects `UR-07`), rim styles, caliper colors, aero kits, window tint slider, and `ENGINE`/`TURBO`/`NITROUS`/`SUSPENSION`/`BRAKES`/`DIFF` upgrades + repairs.
5. **[proving_ground.tscn](file:///h:/rally/game/scenes/proving_ground/proving_ground.tscn):** Isolated physics validation arena.
6. **[rally_stage.tscn](file:///h:/rally/game/scenes/rally_stage/rally_stage.tscn):** Full gameplay scene unifying streaming, landmarks, traffic, weather/exposure, 12/8-car AI grids, 5-light start, physics, audio, replay, HUD, and 11-view camera.

### Key Keyboard Controls
| Key | Action |
| :--- | :--- |
| `W`/`A`/`S`/`D` or Arrows | Throttle / Steer / Brake-Reverse |
| `Space` | Handbrake |
| `N` (or `JOY_BUTTON_A`) | Activate **Nitrous (`N2O`)** |
| `H` | Toggle Low Beam / High Beam + Rally Pod |
| `C` | Cycle **11 Camera Views** (`Chase Near`, `Chase Far`, `Hood`, `Bumper`, `Cockpit`, `Cinematic TV`, `Dash/T-Cam`, `Front`, `Rear`, `Side Orbit`, `Helicopter`) |
| `M` | Toggle Automatic / Manual-Sequential Gearbox |
| `E` / `Q` | Shift Up / Shift Down (manual mode) |
| `[` / `]` | Adjust live Front/Rear Brake Bias (`±2%`) |
| `P` | Toggle **30 s Instant Replay** |

---

## 8. Tracks & Urban Cities (`13` Playable Events)

- **Natural / Rural Rally (`10` events):** Forest Gravel Open, Alpine Tarmac Cup, Desert Canyon Raid, Nordic Snow Masters, Volcanic Ash Rally (`time_of_day_hour=15.6`, calibrated pumice albedo & `+0.22` exposure bias, level graded start-line service-park apron), Tropical Rainforest Rally, Coastal Cliff Rally, Autumn Highland Rally, Night Mountain Rally (deep indigo sky, starfield, moon rim, `0.272` ambient floor, dual-beam headlights, `165–175 m` retroreflectors, warm lit rural service garage), Savannah Dirt Rally.
- **Urban Grand Prix Circuits (`3` events, `default_laps = 3`, `16.0–16.8 m` avenues, `12`-car Desktop / `8`-car Mobile grids):**
  - **`new_york_city_gp` (`4.8 km` × 3 laps):** 8 distinct Manhattan building archetypes (`artdeco`, `glass`, `brownstone`, `corner_plaza`, `soho_loft`, `tenement`, `flatiron`, `financial`), `bridge_nyc_suspension_01`, double-yellow markings, continuous spline-extruded concrete curbs/sidewalks w/ ADA curb cuts, `MultiLevelFlyoversMMI` (`7.4 m`), fire hydrants/bus shelters/newsstands/sagging cables, maple foliage cards, animated pedestrians, cross-street traffic & parked cars clear of sidewalks.
  - **`desert_city_mirage` (`5.2 km` × 3 laps):** 8 desert/oasis archetypes (`spire`, `windtower`, `souk_arcade`, `arch_gate`, `mashrabiya`, `courtyard_villa`, `hotel`, `emirate_tower`), oasis lagoons, palm foliage cards, desert heat shimmer, dune outskirts, cross-street traffic & parked cars clear of sidewalks.
  - **`russian_city_winter_gp` (`5.4 km` × 3 laps):** 7+ winter/imperial archetypes (`sister_tower`, `neoclassical`, `cathedral`, `avenue_gate`, `winter_palace`, `imperial_arcade`, `constructivist`, `moscow_tower`), linear snow albedo clamped `<= 0.78`, ploughed snowbanks, frozen riverbanks, frosted birch foliage cards, cross-street traffic & parked cars clear of sidewalks.

---

## 9. Blender Asset Pipeline (`tools/blender/`)

All bespoke assets are authored headlessly inside Podman (`localhost/ultimaterally-blender:latest`, Blender `3.4.1`) with shared `consolidate_scene_materials(max_slots=3)` and `bake_vertex_ao()` in [blender_pipeline.py](file:///h:/rally/tools/blender/blender_pipeline.py):

- **Rural Architecture, Bridges, Tunnels & Utilities:** `build_buildings.py`, `build_bridges.py`, `build_tunnels.py`, `build_utilities.py`, `decimate_boulder.py`
- **Urban Cities (24 Building Archetypes + Landmark Spans):** `build_nyc_architecture.py`, `build_desert_city_architecture.py`, `build_russian_city_architecture.py`, `build_city_microdetail_archetypes.py` (12 microdetail archetypes with recessed shopfronts, signage, awnings, fire escapes, mashrabiya, pilasters, HVAC & water towers)
- **Zero-Icosphere Urban Foliage & Street Props:** `build_urban_props.py` (tapered bark maple/palm/birch trees with alpha-scissor leaf/frond cards, cantilevered traffic lights, benches, `20.6 m` GP race arch)

**Asset Totals:** **`61` 3D model files** (`58` `.glb` + `3` `.gltf`), **`58/58` `.glb` ground-validated**, **`125` asset files / `126` manifest entries** in [LICENSES.json](file:///h:/rally/game/assets/LICENSES.json).

---

## 10. Verified Quality, Performance & Perceptual Audit Results

| Verification Gate | Command | Verified Result |
| :--- | :--- | :--- |
| Full Regression Test Suite | `python scripts/run_tests.py` | **`247 passed, 0 failed`** (`31` unit, `8` integration, `exit 0`) |
| GLB Geometry & Grounding | `python scripts/validate_glb.py --check-ground <58 GLBs>` | **`58 / 58 PASS`** (`exit 0`) |
| Asset License Manifest | `python scripts/validate_assets.py` | **`125` files / `126` entries PASS** (`exit 0`) |
| Security & Secret Audit | `python scripts/security_audit.py` | **`359` files scanned, `0` secrets, `0` unapproved telemetry** (`exit 0`) |
| Antigravity Framework | `python scripts/validate_antigravity_framework.py` | **`skills=30, rules=8, workflows=17, subphases=159, 0 conflicts`** (`exit 0`) |
| Realism Overhaul Tracker | `python scripts/manage_realism_tracker.py --status` | **`56 / 56 VERIFIED` (`IN_PROGRESS=NONE`)** |
| CPU / Streaming Benchmark | `python scripts/run_benchmark.py` | `chunk_gen_mean=8.73 ms`, **`chunk_gen_p95=11.73 ms`** (`<= 14 ms`), `physics_mean=114.6 us` (`p95=161.0 us`, `p99=307.0 us`), **`soak_25km_delta=0.46 MB`** (`<= 1.0 MB`), `pool_reuses=248`, `static_mem_peak=132.97 MB` |
| OpenGL 3.3 GPU Profiler | `scripts/profile_gpu.gd` (`Intel Arc 130T`) | `draw_calls=476`, `objects=704`, `primitives=945,544`, **`vram_mb=151.38 MB`** |
| Full-Lap Perceptual Audit | `capture_full_lap_audit.gd` + `audit_frame_metrics.py` | **`82 / 82 PASS` (`0` violations)** — `max_dc=626 <= 650`, `max_wc=0.22% <= 5%`, `18/18` urban checkpoints `hud=TARMAC` |
| Windows Release Export | `python scripts/build_windows.py` | **`BOOT_OK \| ShadersPrewarmed: 11`** ([UltimateRally.exe](file:///h:/rally/builds/windows/UltimateRally.exe)) |

---

## 11. Developer Quickstart

```powershell
# Run full automated test suite (247 tests)
python scripts/run_tests.py

# Validate assets, security, Antigravity framework, and tracker state
python scripts/validate_assets.py
python scripts/security_audit.py
python scripts/validate_antigravity_framework.py
python scripts/manage_realism_tracker.py --status

# Benchmark CPU physics & 25km streaming soak
python scripts/run_benchmark.py

# Full 82-frame OpenGL 3.3 capture & perceptual frame-metric audit
$godot = "C:\Users\dayan\AppData\Local\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe"
& $godot --rendering-driver opengl3 --resolution 1280x720 --path game --script res://../scripts/capture_full_lap_audit.gd -- --out=docs/visual_checks/full_lap_audit_latest
python scripts/audit_frame_metrics.py --manifest docs/visual_checks/full_lap_audit_latest/audit_manifest.json --report-only

# Export & smoke-test Windows x86_64 release binary
python scripts/build_windows.py
```

---

## 12. Honest Disclosures & External Boundaries

- **Physical Android `iQOO 10R` (`UNVERIFIED`):** `ADB_NOT_FOUND` on this Windows host (`BLK-ANDROID-001`). Physical OpenGL ES 3.0 FPS, thermals, and battery metrics require running with an attached device.
- **macOS / iOS Signing & Runtime (`UNVERIFIED`):** Handled via [.github/workflows/ci-release.yml](file:///h:/rally/.github/workflows/ci-release.yml) (`BLK-MULTI-OS-001`).
- **Outer-Grid AI Proxy Optimization:** On 12-car GP grids, AI vehicles at slot `i >= 2` use 1-draw-call `far_lod_proxy` silhouettes (`RallyVehicleRig.enable_compact_grid_proxy()`) to remain strictly within the `<= 650` draw-call budget (`new_york_city_gp@cp00% dc=616`).
- **Benign Pre-Existing Log Noise:** `test_vehicle_rig_animation.gd` emits a null-instance `visibility_range_end` log line plus harmless shutdown `ObjectDB` leaks (`run_tests.py` exits `0` with `247 passed, 0 failed`), and `profile_gpu.gd` logs a benign shader cache mismatch notice (`exit 0`).

---

## 13. Key Documentation Index

- [FINAL_ACCEPTANCE_REPORT.md](file:///h:/rally/docs/FINAL_ACCEPTANCE_REPORT.md) — Part A (`SG`–`S8` Realism Overhaul) & Part B (`S1`–`S11` Urban Reconstruction)
- [REALISM_OVERHAUL_TRACKER.md](file:///h:/rally/docs/REALISM_OVERHAUL_TRACKER.md) / [.json](file:///h:/rally/docs/REALISM_OVERHAUL_TRACKER.json) — `56 / 56 VERIFIED`
- [IMPLEMENTATION_TRACKER.md](file:///h:/rally/docs/IMPLEMENTATION_TRACKER.md) / [.json](file:///h:/rally/docs/IMPLEMENTATION_TRACKER.json) — `159 / 159 VERIFIED`
- [08_1_1_performance_benchmark.md](file:///h:/rally/docs/benchmarks/08_1_1_performance_benchmark.md) — Latest CPU/memory/soak benchmark
- [ENGINEERING_CONTRACTS.md](file:///h:/rally/docs/ENGINEERING_CONTRACTS.md) (`EC-01`–`EC-16`) & [QUALITY_GATES.md](file:///h:/rally/docs/QUALITY_GATES.md) (`QG-01`–`QG-18`)
- [CHANGELOG.md](file:///h:/rally/CHANGELOG.md) & [TODO.md](file:///h:/rally/TODO.md)
- [BLOCKERS.md](file:///h:/rally/docs/BLOCKERS.md) — External hardware/platform verification boundaries

---

## 14. All-Track & All-Vehicle Upgrade Overhaul (`S0`–`S5` — `25 / 25 VERIFIED`)

Following the Realism Overhaul (`SG`–`S8`, `56 / 56 VERIFIED`), the repository completed the **25-subphase All-Track & All-Vehicle Upgrade Overhaul** ([UPGRADE_OVERHAUL_TRACKER.md](file:///h:/rally/docs/UPGRADE_OVERHAUL_TRACKER.md)):

- **Stage 0 (`S0.1.1`–`S0.1.5`) — Governance & Tracker Bootstrap:** Added `asset-material-parity.md`, `corridor-set-dressing.md`, `upgrade-subphase`, `audit-corridor-density`, `vehicle-glb-swap`, `tier-benchmark`, `EC-17`–`EC-20`, `QG-19`–`QG-22`, and `scripts/manage_upgrade_tracker.py`.
- **Stage 1 (`S1.1.1`–`S1.1.3`) — Hygiene & Desktop High/Ultra Tier:** Fixed `test_vehicle_rig_animation.gd` `ObjectDB` leaks (`894 -> 0`), eliminated stray 4-car rural proxy wedge & volcanic shrubs, and added optional `gl_compatibility` `desktop_high` (`<= 850` DC, `1024`, aniso `4`) and `desktop_ultra` (`<= 950` DC, `2048`, aniso `4`) presets while keeping Baseline/Mobile at `<= 650` DC.
- **Stage 2 (`S2.1.1`–`S2.1.5`) — All 23 Vehicles Overhaul:** Exported 14 sculpted Blender `3.4.1` widebody GLBs (`wb_rally_*`, `3` material slots, baked AO), added bounded rocker/diffuser/wheel-well dirt/mud/snow wear masking (`compat_hdri_reflection.gdshader`), replaced flat outer-grid proxies with textured ground-hugging 1-DC LOD2 proxies (`lod2_car_proxy.gdshader`, `294` verts), separated 4 PBR cockpit materials & fixed sunken/flipped digital cluster facing driver, and upgraded cracked glass + grounded debris + `CPUParticles3D` sparks.
- **Stage 3 (`S3.1.1`–`S3.1.4`) — 3 Urban GP Circuits:** Upgraded urban atlases (`1024×1024` Desktop / `512×512` Mobile + tangent-space normals + organic detail maps), widened continuous sidewalk aprons to `16.50 m` flush to building podiums, seated furniture & parked cars at `y=0.16 m`, and added NYC orange/white barriers & USPS mailboxes, Russian pedestrian railings / trolleybus catenary / riveted girder overpasses / Cyrillic `ПРОДУКТЫ` signs, and Desert fabric market canopies / ornate lamps / sand drifts / oasis reeds.
- **Stage 4 (`S4.1.1`–`S4.1.4`) — 10 Natural & Rural Rally Stages:** Upgraded the shared rural start-line service park apron (tents, tire stacks, tool chests, generator trailers, sponsor flags, steel barricades, rally tape, cheering animated spectators, corrugated rust patina), deepened Tropical/Coastal/Forest/Autumn/Alpine/Savannah/Desert Canyon/Nordic/Volcanic/Night corridors with real alpha-scissor vegetation, organic feathered road-normal-aligned puddles (`roughness=0.08`), weathered concrete drainage culverts (fixing inverted CCW winding in `_append_vcol_box()`), strict `NORDIC_SNOW <= 0.78` linear clamping, WRC snow stakes, and `172 m` Night Mountain retroreflectors preserving the `0.272` night ambient floor.
- **Stage 5 (`S5.1.1`–`S5.1.4`) — Final Verification, Release & Docs:**

| Final Gate (`S5.1.1`–`S5.1.4`) | Result |
|---|---|
| Headless Test Suite (`python scripts/run_tests.py`) | **`259 passed, 0 failed`** (`0` errors, `0` warnings, `0` leaks) |
| GLB Geometry & Ground (`validate_glb.py --check-ground`) | **`72 / 72 PASS`** (`0` FAIL) |
| Asset Manifest (`validate_assets.py`) | **`139` files / `140` entries OK** |
| Security Audit (`security_audit.py`) | **`380` files, `0` secrets, `100%` licenses valid** |
| Governance Framework (`validate_antigravity_framework.py`) | **`skills=34, rules=10, workflows=21, subphases=159, 0 conflicts`** |
| OpenGL 3.3 GPU Profiles (`profile_gpu.gd`) | `default` **`583/650`**, `desktop_high` **`583/850`**, `desktop_ultra` **`583/950`** (`150.57–170.73 MB` VRAM) |
| CPU / 25 km Soak (`run_benchmark.py`, AC power) | `soak_25km=0.46 MB <= 1.0 MB`; **`chunk_gen_mean=7.12 ms`**, **`chunk_gen_p95=8.96 ms <= 14.0 ms`**, `physics_mean=113.6 us` (`p95=145.0 us`, `p99=296.0 us`) |
| Full-Lap OpenGL 3.3 Audit (`s513_verified_82`) | **`82 / 82 PASS` (`0` violations, `max_dc=627 <= 650`, `18/18` urban `hud=TARMAC`)** + 4 before/after contact sheets |
| Windows Release Export (`python scripts/build_windows.py`) | **`BOOT_OK \| ShadersPrewarmed: 12`** ([UltimateRally.exe](file:///h:/rally/builds/windows/UltimateRally.exe)) |

> External platform boundaries (`iQOO 10R` Android `ADB_NOT_FOUND`, macOS/iOS signing & runtime) remain honestly marked `UNVERIFIED` in [BLOCKERS.md](file:///h:/rally/docs/BLOCKERS.md).
