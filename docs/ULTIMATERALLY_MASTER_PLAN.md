# Ultimate Rally: Infinite Horizons — AAA Master Engineering Plan

**Engine:** Godot `4.7.2-stable` (`gl_compatibility` / OpenGL 3.3 / OpenGL ES 3.0)  
**Baseline Commit (Rollback Point):** `7d1a475` (`main`)  
**Execution Contract:** Strictly `Stage -> Phase -> ONE Subphase -> Inspect -> Root Cause -> Baseline -> Implement -> Test -> Measure -> Regression Check -> Document -> PASS -> Next Subphase`  
**Active Subphase:** `10.3.3` (**COMPLETED** — **ALL `87 / 87` MASTER PLAN SUBPHASES COMPLETE**) | Release Candidate Verified (`205/205 PASS`, Security Audit Clean, Windows `BOOT_OK`)

---

## Core Objectives

1. Fix inverted house roofs (`bldg_nordic_cabin_01.glb` observed in runtime screenshot) and all geometry/normal/UV/rendering defects.
2. Improve micro-level realism of props, buildings, terrain, roads, vehicles, materials, lighting, animations, and physics using Blender (`ultimaterally-blender` Podman container).
3. Add expansive, visually unique **New York City**, **Desert City**, and **Russian City** tracks with wide avenues, distinctive massive architecture, and detailed urban props.
4. Fix sluggish full-throttle acceleration, low top speeds, overtaking balance, and verify garage selection -> spawn consistency across all vehicles, tracks, and modes.
5. Eliminate Android stuttering, poor frame pacing, and dull graphics on 60/90/120Hz devices (including target iQOO 10R 120Hz profile).
6. Maintain regression-free cross-platform support (Windows, Linux, macOS, Android, iOS) with maximum visual quality per unit of CPU/GPU/RAM/power.

---

## Subphase 1.1.1 — Verified Architecture & Dependency Inventory

### Engine & Runtime Configuration (`game/project.godot`)
- **Engine Version:** Godot `4.7.2.stable.official.ed1daf0bf`
- **Features:** `4.7`, `GL Compatibility`
- **Main Scene:** `res://scenes/boot/boot.tscn`
- **Autoload Singletons:**
  - `WorldOrigin` -> `res://src/core/world_origin_controller.gd`
  - `RallyInput` -> `res://src/input/input_manager.gd`
- **Display & Stretch:** `1280x720`, `stretch/mode="canvas_items"`, `stretch/aspect="expand"`, `handheld/orientation=0` (landscape)
- **Physics:** `physics_ticks_per_second=120` (runtime overridden to `60` on mobile in `rally_stage.gd`), `max_physics_steps_per_frame=6`, `physics_interpolation=true`
- **Rendering:** `renderer/rendering_method="gl_compatibility"`, `renderer/rendering_method.mobile="gl_compatibility"`, `import_etc2_astc=true`, `import_s3tc_bptc=true`
- **GDScript Strict Typing:** `untyped_declaration=2` (error), `inferred_declaration=1`, `unsafe_property_access=1`, `unsafe_method_access=1`

### Module Inventory (`game/src/` — 72 GDScript modules)
| Domain Folder | File Count | Primary Responsibility |
| :--- | ---: | :--- |
| `ai` | 5 | Spline-following AI, overtaking, hazard avoidance, recovery, race coordinator |
| `audio` | 3 | Physics-driven layered engine/surface/spatial audio & co-driver queue |
| `cameras` | 1 | Chase, wide, hood, bumper, cockpit, drone camera controller |
| `contracts` | 7 | Shared enums, `InputState`, `VehicleTelemetry`, `DamageState`, interfaces |
| `core` | 2 | Floating-origin controller & core runtime utilities |
| `gameplay` | 7 | Career manager, modes, lap/checkpoint controller, save/load, ghost recorder |
| `input` | 3 | Unified cross-platform input abstraction (keyboard/gamepad/touch/tilt) |
| `net` | 6 | Protocol, session manager, interpolation, anti-cheat, leaderboard store |
| `physics` | 6 | `RallyVehicleBody`, `DrivetrainModel`, `TyreModel`, `SuspensionWheel`, surface table |
| `rendering` | 8 | PBR material factory, day/night/weather, LOD chain, quality & adaptive resolution |
| `ui` | 5 | `RallyHUD`, `RallyMinimap`, `TachometerDial`, `PauseSettingsOverlay`, `TouchControlsOverlay` |
| `vehicles` | 6 | `VehicleRoster` (23 cars), `GlbVehicleAdapter`, `RallyVehicleRig`, tuning, damage |
| `vfx` | 2 | Particle/surface VFX & skid-mark ring buffer pool |
| `world` | 11 | `RoadSplineGenerator`, `TerrainChunkBuilder`, `WorldStreamer`, `PropScatterGenerator`, `TrackLandmarkLibrary` |
| **Total** | **72** | Strictly typed GDScript modules |

### Scene Inventory (`game/scenes/` — 6 scenes)
- `boot/boot.tscn` (`boot.gd`)
- `main_menu/main_menu.tscn` (`main_menu.gd`)
- `career/career_menu.tscn` (`career_menu.gd`)
- `garage/garage_menu.tscn` (`garage_menu.gd`)
- `proving_ground/proving_ground.tscn` (`proving_ground.gd`)
- `rally_stage/rally_stage.tscn` (`rally_stage.gd`)

### Asset, Shader, Tooling & Test Inventory
- **Shaders:** 1 shader file under `game/shaders/` (foliage wind sway).
- **3D Models & Media (`game/assets/`):** 27 `.glb`, 3 `.gltf`, 3 `.hdr`, 52 `.png`, 9 `.jpg`.
- **Automated Tests (`game/tests/`):** 35 `.gd` files (27 unit test files + 4 integration test files + 4 runners/benchmarks/visual capture scripts); 194 test cases currently passing on Windows headless.
- **Blender Pipeline (`tools/blender/`):** `build_bridges.py`, `build_buildings.py`, `build_tunnels.py`, `build_utilities.py`, `decimate_boulder.py` (executed inside Podman `localhost/ultimaterally-blender:latest`, Blender `3.4.1`).
- **Build & QA Scripts (`scripts/`):** 20 scripts covering testing, benchmarking, security audit, license/GLB validation, Windows export, profiling, and CI sync.
- **CI/CD:** `.github/workflows/ci-release.yml` (5-platform build & artifact upload: Windows, Linux, Android, macOS, iOS).

### Export Presets (`game/export_presets.cfg`)
| Preset | Platform | Architecture | Texture Format | Output Path |
| :--- | :--- | :--- | :--- | :--- |
| `preset.0` | Windows Desktop | `x86_64` | `s3tc_bptc` | `../builds/release/windows/UltimateRally.exe` |
| `preset.1` | Linux | `x86_64` | `s3tc_bptc` | `../builds/release/linux/UltimateRally.x86_64` |
| `preset.2` | macOS | `universal` | `s3tc_bptc` | `../builds/release/macos/UltimateRally_macOS.zip` |
| `preset.3` | Android | `armeabi-v7a`, `arm64-v8a` | `etc2_astc` | `../builds/release/android/UltimateRally.apk` |
| `preset.4` | iOS | ARM64 | `etc2_astc` | `../builds/release/ios/UltimateRally.ipa` |

### Early Defects Flagged for Upcoming Audit Subphases (Not Modified in 1.1.1 / 1.1.2)
- **DEF-ROOF-001 (High, target `1.1.3` / `3.1.1`):** Inverted V-shaped roof observed on `bldg_nordic_cabin_01.glb` in user runtime screenshot (`media_1798480664271_82d20349.jpg`).
- **DEF-SPEED-001 (High, target `2.2.1`):** User reports sluggish full-throttle acceleration / low speed (`68 km/h` at `01:26.6`, POS 4/4 in screenshot).
- **DEF-GARAGE-001 (High, target `2.1.1`):** Confirmed root-cause lead in `garage_menu.gd:716-719` & `save_profile_data.gd:12`: `save_current_setup()` only updates `profile.active_vehicle_id` if `selected_vehicle_id in profile.unlocked_vehicles`. Fresh profiles only unlock `rally_fwd_junior`; clicking a free `0 Cr` CC0 car and pressing `RACE NOW` silently leaves `active_vehicle_id = &"rally_fwd_junior"`.

---

## Subphase 1.1.2 — Feature & System Classification Audit

Classification legend: **`working`** (verified in code + tests) | **`partial`** (functional with documented gaps/defects) | **`broken`** (confirmed defect blocking expected behavior) | **`untested`** (requires live hardware/runtime verification).

| System | Feature | Status | Evidence / Root Cause Notes |
| :--- | :--- | :--- | :--- |
| **Garage** | 3D turntable, liveries, wheel/tyre/aero & tuning persistence | `working` | Covered by `test_garage_menu.gd` + `SaveManager` atomic SHA-256 JSON saves |
| **Garage** | Clicking car -> `RACE NOW` spawning selected car | `broken` | **`DEF-GARAGE-001`:** `garage_menu.gd:717` silently ignores `selected_vehicle_id` unless already in `profile.unlocked_vehicles` |
| **Garage** | Career vehicle dropdown selection | `partial` | `career_menu.gd` disables unowned cars (`set_item_disabled(i, not owned)`); free `0 Cr` cars not auto-unlocked |
| **Vehicles** | 23-car roster (14 procedural + 9 CC0 external GLBs) | `working` | `VehicleRoster.get_all_vehicles()`, `GlbVehicleAdapter.update_from_telemetry()` wired in `rally_stage.gd:459,487` |
| **Vehicles** | Vehicle audio & animations (wheels/steering/lights/wipers) | `working` | Covered by `test_vehicle_rig_animation.gd` & `test_spatial_audio.gd` |
| **Tracks** | 10 Career closed-loop circuits & biome separation | `working` | Covered by `test_closed_loop_circuits.gd` & `test_full_rally_stage_and_ui.gd` |
| **Tracks** | New York City / Desert City / Russian City tracks | `untested` | Not yet implemented (scheduled for Stage `5`) |
| **Tracks** | Landmark buildings & roofs (`bldg_nordic_cabin_01.glb`) | `broken` | **`DEF-ROOF-001`:** Inverted roof visible in Nordic Snow runtime screenshot |
| **AI** | Spline following, overtaking, hazard avoidance, recovery | `working` | Covered by `test_ai_overtaking_and_recovery.gd` & `test_racing_ai.gd` |
| **AI** | Live competitive overtaking parity vs player at high speed | `partial` | Tuned in `1a45f38`, pending live validation in `2.2.3` |
| **Controls** | Keyboard/gamepad/touch/tilt abstraction & smoothing | `working` | Covered by `test_input_abstraction.gd` |
| **Controls** | Full-screen Android touch zones (L/Center/R + BRK/HB) | `untested` | Implemented in `871392d`; requires live Android device test |
| **Modes** | Endless, Stage Rally, Time Trial, Drift, Hill Climb, Free Roam | `working` | Covered by `test_racing_modes.gd` & `StageLaunchConfig` |
| **Physics** | Fixed-timestep suspension, Pacejka-style tyre, LSD, AWD/RWD/FWD | `working` | Covered by `test_vehicle_physics_core.gd` & `test_physics_proving_ground.gd` |
| **Physics** | Full-throttle acceleration & 300 km/h real-world pacing | `partial` | **`DEF-SPEED-001`:** Overdrive `0.72` ratio pushed in `871392d`; live runtime speed curve audit pending `2.2.1` |
| **Graphics** | HDRI sky IBL, PBR materials, day/night/weather, foliage wind | `working` | Covered by `test_day_night_weather.gd` & `test_rendering_pipeline.gd` |
| **Graphics** | Responsive desktop/mobile UI (Main, Career, Garage) | `working` | Fixed in `7d1a475` (`194/194 PASS`, Windows `BOOT_OK`) |
| **Graphics** | Android 120Hz frame pacing & adaptive visual clarity | `untested` | Pending live iQOO 10R profiling (`1.2.2` / Stage `8`) |

---

## Subphase 1.1.3 — Mesh, Normal, Transform, UV, Shader & Lighting Defect Audit

**Automated Scan:** `scripts/validate_glb.py` ran against **30/30** `.glb`/`.gltf` assets in `game/assets/` -> `0` failures (`Failed: []`).  
**Shader Inventory:** `1` custom shader under `game/shaders/` (foliage wind sway).  
**Confirmed Reproducible Geometry Defects (Exact Code Root Causes):**

| Defect ID | Asset / File | Severity | Exact Root Cause | Target Fix |
| :--- | :--- | :--- | :--- | :--- |
| **`DEF-ROOF-001`** | `bldg_nordic_cabin_01.glb` (`tools/blender/build_buildings.py:303-305`) | **Critical** | Right-hand rule sign inverted on `rot_x`: `y=-1.95, rot_x=-0.50` and `y=+1.95, rot_x=+0.50` lift outer edges UP and drop center ridge DOWN, creating an **inverted V-shaped butterfly roof**. Porch roof (`y=-4.05, rot_x=-0.22`) also slopes backwards toward the wall. Missing gable end triangular walls. | `3.1.1` / `3.2.2` |
| **`DEF-ROOF-002`** | `bldg_alpine_chalet_01.glb` (`tools/blender/build_buildings.py:234-235`) | **Critical** | Same inverted `rot_x` sign: `y=-2.25, rot_x=-0.46` and `y=+2.25, rot_x=+0.46` form an **inverted V-shaped roof** with no gable wall triangles filling the ridge gap. | `3.1.1` / `3.2.2` |
| **`DEF-ROOF-003`** | `bldg_service_garage_01.glb` (`tools/blender/build_buildings.py:119`) | **High** | Front awning (`y=-5.2, rot_x=-0.10`) tilts UP away from the garage wall instead of downward for rain drainage. | `3.1.1` / `3.2.2` |
| **`DEF-ROOF-004`** | `bldg_grandstand_01.glb` (`tools/blender/build_buildings.py:199`) | **Medium** | Canopy roof pitch vs strut heights (`z=6.2`, front `y=0.2` vs back `y=5.6`) requires visual cross-check and sign verification in Blender (`3.1.1`). | `3.1.1` |
| **`DEF-VAL-001`** | `scripts/validate_glb.py` | **Medium** | Validator checks triangle budget and basic glTF structure (`30/30 PASS`), but does **not** detect inverted roof slopes, missing winding/normal checks, or UV stretch. | `3.1.3` |
| **`DEF-MAT-001`** | `tools/blender/build_buildings.py:26-44` | **Medium** | Bespoke buildings use flat scalar Principled BSDF colors with procedural box UVs (`co * 0.25`) rather than textured albedo/normal/roughness PBR maps. | `3.2.2` / `3.3.2` |

---

## Subphase 2.1.1 — Garage Selection -> Spawn End-to-End Trace (`DEF-GARAGE-001`)

1. **`SaveProfileData` (`game/src/gameplay/save_profile_data.gd:12`):** Initializes `unlocked_vehicles = [&"rally_fwd_junior"]` only. The 9 free CC0 GLB cars (`cost == 0` in `vehicle_roster.gd:35-43`) are **not** unlocked by default.
2. **`GarageMenu.select_vehicle_preview()` (`game/scenes/garage/garage_menu.gd:638`):** Updates in-memory `selected_vehicle_id` and displays the 3D preview, but does **not** persist `profile.active_vehicle_id`.
3. **`GarageMenu.save_current_setup()` (`game/scenes/garage/garage_menu.gd:716-719`):** Guards `profile.active_vehicle_id = selected_vehicle_id` behind `if selected_vehicle_id in profile.unlocked_vehicles:`. Clicking any free `0 Cr` CC0 car (or any non-owned car) and clicking `RACE NOW` or `BACK TO MENU` **silently drops the selection** and saves the old `active_vehicle_id` (`&"rally_fwd_junior"`).
4. **`CareerMenu.vehicle_picker` (`game/scenes/career/career_menu.gd:96-103`):** Disables every car not in `profile.unlocked_vehicles`, blocking all 9 free `0 Cr` CC0 cars in Career until manually bought.
5. **`RallyStage._ready()` (`game/scenes/rally_stage/rally_stage.gd:105-106`):** Reads `SaveManager.load_profile()["profile"].active_vehicle_id` — which is still `&"rally_fwd_junior"`, faithfully spawning the default car.

**Fix Plan (Subphase `2.1.2`):** Ensure all `cost <= 0` vehicles are auto-unlocked on profile creation/load, persist `active_vehicle_id` immediately when selecting an owned/free vehicle in Garage & `RACE NOW`, and add automated persistence tests across Career/Garage/Stage.

---

## Subphase 2.2.1 — Measured 15 s Full-Throttle Acceleration Diagnostic (`DEF-SPEED-001`)

Measured via real 120 Hz Godot PhysicsServer (`WorldBoundaryShape3D` flat test pad, `throttle = 1.0`):

| Vehicle | Surface | 1 s | 3 s | 5 s | 10 s | 15 s | Bottleneck |
| :--- | :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| `rally_fwd_junior` (FWD, 580 Nm) | TARMAC | `13` (`g1,8600`) | `36` (`g1,8600`) | `54` (`g1,8600`) | `85` (`g2,8600`) | **`102 km/h`** (`g3,8600`) | Pegged at 8600 RPM limiter + 2WD traction cap |
| `rally_fwd_junior` (FWD, 580 Nm) | GRAVEL | `12` (`g1,8600`) | `32` (`g1,8600`) | `48` (`g1,8600`) | `74` (`g2,8600`) | **`89 km/h`** (`g2,8600`) | Same |
| `rally_fwd_junior` (FWD, 580 Nm) | SNOW | `10` (`g1,8600`) | `26` (`g1,8600`) | `39` (`g1,8600`) | `61` (`g1,8600`) | **`73 km/h`** (`g2,8600`) | Matches user's `68 km/h` screenshot! |
| `rally_awd_wrc` (AWD, 700 Nm) | TARMAC | `31` (`g1,8600`) | `83` (`g2,8530`) | `126` (`g3,8283`) | `179` (`g5,5672`) | **`195 km/h`** (`g5,6214`) | Drag/redline taper caps top end |
| `rally_awd_wrc` (AWD, 700 Nm) | SNOW | `21` (`g1,8600`) | `57` (`g1,8600`) | `85` (`g2,8600`) | `134` (`g4,8509`) | **`162 km/h`** (`g4,8505`) | 100% traction-limited (`mu_long = 0.70`) |
| `rally_dune_raider` (AWD, 980 Nm) | TARMAC | `30` (`g1,8600`) | `81` (`g2,8510`) | `124` (`g3,8508`) | `194` (`g5,5559`) | **`215 km/h`** (`g5,6176`) | Identical to 700 Nm below 150 km/h! |
| `rally_dune_raider` (AWD, 980 Nm) | SNOW | `21` (`g1,8600`) | `57` (`g1,8600`) | `85` (`g2,8600`) | `133` (`g3,8514`) | **`162 km/h`** (`g4,8514`) | Identical to `rally_awd_wrc`! |

### 4 Confirmed Root Causes
1. **Severe Traction Starvation (FWD & AWD):** On snow/gravel/even tarmac, `peak_fx` caps force well below engine output — `rally_fwd_junior` only pushes 2 unloaded front wheels (`~2.9 m/s^2`, `0–100 km/h` in `~15–20 s`!), and `rally_dune_raider` (980 Nm) accelerates **identically** to `rally_awd_wrc` (700 Nm) up to `162 km/h`!
2. **Redline Limiter / `road_rpm` Upshift Trap (`drivetrain_model.gd:96-97, 157-161`):** Engine cuts torque by **55%** at `8600 RPM` while `_update_automatic_gearbox()` checks `road_rpm` (ignores wheelspin), trapping cars in 1st/2nd gear at full rev limiter.
3. **Excess Reflected Wheel Inertia & Plowing Drag (`tyre_model.gd:59, 117-125`):** `wheel_inertia + 2.2 = 3.25 kg*m^2` per wheel (`~2.5x` realistic) plus `viscous_drag` / `rolling_res` subtracted every tick.
4. **High-RPM Torque Taper & Aero Drag (`vehicle_config.gd:65-75`):** `22%` torque taper above `88%` RPM + drag prevents reaching `260–300+ km/h` cleanly.

---

## Subphase 2.2.2 — Verified Before/After Acceleration & Top-Speed Results

Fixes applied in `tyre_model.gd`, `surface_physics_table.gd`, `drivetrain_model.gd`, and `vehicle_config.gd`:
- Lowered reflected wheel inertia (`wheel_inertia + 2.2 -> + 0.85`).
- Extended post-peak `0.92` wheelspin thrust floor to all surfaces including `TARMAC`.
- Raised rally longitudinal/lateral grip while keeping hierarchy `TARMAC > GRAVEL > SAND > VOLCANIC_ASH > MUD > GRASS > SNOW > ICE (0.56)`.
- Eliminated `55%` rev-limiter torque cliff (`0.45 -> 0.78`) and added redline-spin upshift fallback (`>= 96%` redline & `>= 55%` shift road RPM).
- Reduced high-RPM torque taper (`0.78 -> 0.94`), raised boost factor (`0.32 -> 0.36`), lowered drag (`0.28 -> 0.22`).

| Vehicle | Surface | BEFORE (5 s / 15 s) | AFTER (5 s / 15 s) | Delta (15 s) |
| :--- | :--- | :--- | :--- | :--- |
| `rally_fwd_junior` | TARMAC | `54 / 102 km/h` (`g3`) | **`76 / 144 km/h` (`g6`)** | **`+42 km/h` (+41%)** |
| `rally_fwd_junior` | GRAVEL | `48 / 89 km/h` (`g2`) | **`66 / 124 km/h` (`g5`)** | **`+35 km/h` (+39%)** |
| `rally_fwd_junior` | SNOW | `39 / 73 km/h` (`g2`) | **`55 / 104 km/h` (`g4`)** | **`+31 km/h` (+42%)** |
| `rally_awd_wrc` | TARMAC | `126 / 195 km/h` | **`150 / 213 km/h` (`0–106 in 3 s`)** | **`+18 km/h`** |
| `rally_awd_wrc` | SNOW | `85 / 162 km/h` | **`121 / 202 km/h`** | **`+40 km/h` (+25%)** |
| `rally_dune_raider` | TARMAC | `124 / 215 km/h` | **`163 / 233 km/h` (`0–111 in 3 s`)** | **`+18 km/h` (+39 @ 5 s)** |
| `rally_dune_raider` | SNOW | `85 / 162 km/h` (tied WRC) | **`123 / 219 km/h`** (`+17 vs WRC`) | **`+57 km/h` (+35%)** |

**Note:** `rally_dune_raider` is still accelerating in `g5` at `233 km/h` at 15 s (top-end runway test for `300 km/h` queued with AI/overtaking validation).
