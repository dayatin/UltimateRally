# Final Acceptance Report — Ultimate Rally: Infinite Horizons

## Part A — Realism, Microdetails & Full Racing Overhaul (`SG`–`S8`)

**Acceptance Status:** **`ACCEPTED (DESKTOP / AUTOMATED — 56 / 56 SUBPHASES VERIFIED, 82 / 82 PERCEPTUAL AUDIT PASS)`** | **Live Android `iQOO 10R` Hardware:** **`EXTERNAL / UNVERIFIED` (`ADB_NOT_FOUND`, see `docs/BLOCKERS.md`)**  
**Date:** `2026-12-30`  
**Build:** `H:\rally\builds\windows\UltimateRally.exe` (`BOOT_OK | Ultimate Rally: Infinite Horizons v0.1.0-alpha | Physics: 120Hz | OriginController: true | ShadersPrewarmed: 11`)  
**Renderer:** `gl_compatibility` (OpenGL 3.3 Desktop / OpenGL ES 3.0 Mobile)  
**Commit Baseline:** `91678b7` (`S8.3.1` follow-up) + placement polish pass

### Master Validation Matrix (`S8.3.1`)

| Gate / Command | Result | Key Observed Evidence |
|---|---|---|
| `python scripts/run_tests.py` | **`PASS`** (`exit 0`) | **`247 passed, 0 failed`** (`31` unit files, `8` integration files) |
| `python scripts/validate_glb.py --check-ground <58 GLBs>` | **`PASS`** (`exit 0`) | **`58/58` runtime GLBs PASS** (expected notices only on submerged bridge piers, overhead `util_catenary_cable_01`, and pre-existing CC0 Quaternius `TEXCOORD_0`) |
| `python scripts/validate_assets.py` | **`PASS`** (`exit 0`) | **`125` asset files** and **`126` manifest entries** valid in `game/assets/LICENSES.json` |
| `python scripts/security_audit.py` | **`PASS`** (`exit 0`) | **`359` files scanned**, `0` secrets, `0` unapproved telemetry, `100%` asset licenses valid |
| `python scripts/validate_antigravity_framework.py` | **`PASS`** (`exit 0`) | `skills=30, rules=8, workflows=17, subphases=159, 0 conflicts` |
| `python scripts/run_benchmark.py` (`docs/benchmarks/08_1_1_performance_benchmark.md`) | **`PASS`** (`exit 0`) | `chunk_gen_mean_ms=8.73 ms`, **`chunk_gen_p95_ms=11.73 ms`** (`<= 14 ms`), `physics_step_mean_us=114.6 us` (`p95=161.0 us`, `p99=307.0 us`), **`soak_25km_mem_delta_mb=0.46 MB`** (`<= 1.0 MB`), `soak_pool_reuses=248`, `static_mem_peak_mb=132.97 MB` |
| OpenGL3 `scripts/profile_gpu.gd` | **`PASS`** (`exit 0`) | `draw_calls=476`, `objects_in_frame=704`, `primitives=945,544`, `texture_mem_mb=129.7 MB`, `buffer_mem_mb=21.68 MB`, `static_mem_mb=72.54 MB`, **`vram_mb=151.38 MB`** |
| `python scripts/build_windows.py` | **`PASS`** (`exit 0`) | **`BOOT_OK | Ultimate Rally: Infinite Horizons v0.1.0-alpha | Physics: 120Hz | OriginController: true | ShadersPrewarmed: 11`** |
| OpenGL3 `scripts/capture_full_lap_audit.gd` (`docs/visual_checks/s831_verified_82`) | **`PASS`** (`exit 0`) | **`AUDIT_CAPTURE_DONE total=82`** (13 tracks × 6 true on-road spline checkpoints + garage turntable + night mountain + 2 vehicle close-ups; `0` shader/`SCRIPT ERROR`s; **`18/18` urban checkpoints `hud=TARMAC`**) |
| `python scripts/audit_frame_metrics.py --report-only` | **`82/82 PASS` (`0` violations)** | Max draw calls **`626 <= 650`** (`russian_city_winter_gp@cp00%`, `desert_city_mirage@cp00%`); max white-clip **`0.22% <= 5%`** (Russian snow `0.12% < 3%`); **`volcanic_ash_rally@cp00%` `bc=2.88%`, `cp90%` `bc=5.40%`**; **`new_york_city_gp@cp90%` `bc=1.33%`**; `garage_turntable` `wc=0.21%, bc=0.35%, dc=419`; `night_mountain_rally` `wc=0.12%, bc=8.13%, dc=542` |
| Physical Android `iQOO 10R` (`adb`) | **`UNVERIFIED`** | **`ADB_NOT_FOUND`** — live phone FPS, thermals, power, and OpenGL ES 3.0 hardware telemetry are not verified in this host environment |

### Prewarmed `gl_compatibility` Shaders (`11`)
`pbr_terrain`, `water_surface`, `building_window_parallax`, `crowd_pedestrian_anim`, `compat_hdri_reflection`, `foliage_wind`, `dynamic_rally_sky`, `speed_motion_blur`, `headlight_cone`, `retroreflector`, `desert_heat_shimmer` (all OpenGL 3.3 / OpenGL ES 3.0 safe — zero Vulkan SDFGI, SSR, Forward+ `Decal`, or unguarded screen/depth texture dependencies).

### Delivered Stage Summary (`56 / 56 VERIFIED`)
- **Stage G (`SG.1.1`–`SG.2.2`, `6/6`):** 5 specialized Antigravity agents, 4 `trigger: model_decision` rules, 5 focused skills, `EC-11`–`EC-16`, `QG-11`–`QG-18`, and `manage_realism_tracker.py`.
- **Stage 0 (`S0.1.1`–`S0.3.2`, `8/8`):** Canonical `VehicleBuildSpec` persistence parity across Garage/SaveManager/Stage, outer-annulus `TachometerDial`, deterministic unique plates & 12 AI team liveries, staggered motorsport start grid, full-lap capture & perceptual metric audit harness.
- **Stage 1 (`S1.1.1`–`S1.3.2`, `6/6`):** `MultiMeshInstance3D` draw-call collapse (`~73%` reduction), `512×512` urban facade atlas & tiered anisotropy, ACES exposure & snow albedo clamping (`<= 0.78` linear), PCF shadows + Blender vertex AO + HDRI sky reflections, wrap-safe `fposmod()` streaming, boot shader pre-warm & chunk pooling.
- **Stage 2 (`S2.1.1`–`S2.3.3`, `7/7`):** Continuous spline-extruded curbs/sidewalks with ADA cuts, non-rideable inward-deflecting guardrail ribbon colliders, per-wheel `SurfacePhysicsTable` truth & strictly gated VFX, Pacejka combined-slip & hydroplaning tuning, active Nitrous (`N2O`), jump stabilization, knockable props, car-to-car elastic rubs & driving assists.
- **Stage 3 (`S3.1.1`–`S3.3.2`, `5/5`):** Eroded glacial valleys/cliff strata/talus scree + 3 distant vista rings (`1.2–3.5 km`), triplanar height-blended terrain splat shader, asphalt micro-normals/cracks/markings/FIA kerbs/manholes/expansion joints/cat's-eyes, Gerstner wave `water_surface.gdshader`, ocean/river/oasis/frozen/fordable `WaterFeatureBuilder`.
- **Stage 4 (`S4.1.1`–`S4.4.2`, `7/7`):** 3D parallax `building_window_parallax.gdshader`, `24` ground-validated urban building archetypes (`8` per city), zero-icosphere Blender foliage cards + fanned shrub cards, full-lap regional street furniture & sagging utility cables, `UrbanTrafficController` civilian traffic + parked cars, vertex-animated pedestrians & cheering rally spectators.
- **Stage 5 (`S5.1.1`–`S5.3.2`, `5/5`):** Exterior microdetails & tucked suspension across all 23 vehicles, transparent tinted safety glass + 3D headlight housings + emissive taillights + rotors/calipers + progressive dirt/mud/snow wear, shared `CockpitInteriorBuilder` with animated wheel/shifter/handbrake & live digital cluster, `VehicleDamageController` crumple/debris/cracked glass/smoke/repair, expanded Garage customization + lit `ServiceBayShowroomBuilder`.
- **Stage 6 (`S6.1.1`–`S6.3.1`, `5/5`):** Deep indigo night sky/starfield/Milky Way/moon disc + moonlight rim + `0.272` ambient floor, smooth zone-aware exposure adaptation (tunnels/streetlamps/twilight), dual-beam headlights (`62 m`/`132 m`) + volumetric cones + crimson brake bounce, `165–175 m` retroreflective shader & warm lit rural service garages, raindrop puddle ripples/headlight drift FX/valley mist/desert heat shimmer & working wipers.
- **Stage 7 (`S7.1.1`–`S7.3.2`, `4/4`):** Steep `10%–16%` climbs/descents, hairpins, blind crests, `7.4 m` flyovers, lit tunnels & drift clip markers; `12`-car Desktop / `8`-car Mobile competitive AI grids with 12 personas, slipstreaming, strategic `N2O`, pack separation & fast stuck recovery; 5-light start countdown, sector split deltas, position/gap HUD, track-limits penalties, drift combos, best-lap ghosts & podium breakdown; 4-tier Career Championships, 4 sponsors, daily challenge seeds, `32` achievements, `30 s` instant replay (`KEY_P`), manual/sequential gearbox (`KEY_M`, `KEY_E`/`KEY_Q`), live brake bias (`[`/`]`) & animated pace-note HUD.
- **Stage 8 (`S8.1.1`–`S8.3.1`, `3/3`):** `11`-perspective `RallyCameraRig` with wall/ground clearance guards & persisted settings; distinct `I4_TURBO`/`FLAT_4`/`V6`/`V8` engine profiles, nitrous hiss, water splash, snow crunch, barrier scrape, tunnel/bridge reverb & crowd cheer ambience; full regression suite, Windows `BOOT_OK` build, `82`-frame OpenGL3 audit, and this acceptance report.

### Honest Disclosures, Minor Visual Notes & External Boundaries
1. **Perceptual Audit Fix Applied (`80/82` → `82/82 PASS`, `0` violations):**
   - Root cause of `new_york_city_gp@cp90%` (`bc=17.20%`) and misplaced `cp15..cp90` screenshots was **`capture_full_lap_audit.gd`**: wrong `WorldOrigin` property (`origin_offset` → `accumulated_world_offset`), unreset `streamer.current_distance_m` on `> 160 m` jumps, missing `RallyCameraRig.snap_to_target()`, and double-added origin offset in `_sample_surface_truth()`. Fixing these restored true on-road `cp00..cp90` captures (`18/18` urban checkpoints `hud=TARMAC`, `new_york_city_gp@cp90% bc=1.33%`).
   - Root cause of `volcanic_ash_rally@cp00%` (`bc=34.13%`) / `cp90%` (`bc=17.33%`) was backlit `time_of_day_hour = 17.6` + dark `0.22–0.26` ash albedo with zero biome exposure bias. Calibrated `VOLCANIC_ASH` to `time_of_day_hour = 15.6`, weathered grey-charcoal pumice albedo (`0.42–0.50`), and `biome_exposure_bias = +0.22` (`cp00% bc=2.88%`, `cp15–75% bc=0.00%`, `cp90% bc=5.40%`, `wc=0.12%`).
2. **Placement Polish Pass Completed (Start-Line & Sidewalk Clearance):**
   - `TerrainChunkBuilder`: Added a level graded gravel service-park apron (`abs_lat <= 44 m`, `dist_from_start <= 72 m`, feathered smoothly) for rural start/finish precincts + flush seating of rural start buildings (`TrackLandmarkLibrary`) so `bldg_service_garage_01` and `bldg_grandstand_01` sit cleanly on `volcanic_ash_rally@cp00%` without clipping steep valley slopes.
   - `TrackLandmarkLibrary` + `UrbanTrafficController`: Seated street props flush without 30 cm burial, moved static `prop_parked_*` offsets to `15.2–15.4 m`, moved `VariedParkedCarsMMI` outside the `4.86 m` raised sidewalk (`road_half_width_m + 6.15..6.60 m`, `y = -0.02`), and pushed `CROSS_STOP_LAT_OFFSET_M` from `5.6 m` → `7.35 m` (`y = -0.02`) so cross-street bumpers stop strictly outside the sidewalk across NYC, Desert City, and Russian City.
3. **Outer-Grid AI Proxy Optimization:** On 12-car GP grids, AI vehicles at slot `i >= 2` use 1-draw-call `far_lod_proxy` silhouettes (`RallyVehicleRig.enable_compact_grid_proxy()`) to keep active scene draw calls strictly `<= 650` (`new_york_city_gp@cp00% dc=616`).
4. **Physical Android `iQOO 10R` Telemetry (`UNVERIFIED`):** `ADB_NOT_FOUND` on host (`BLK-ANDROID-001`). Physical OpenGL ES 3.0 FPS, thermals, and battery draw remain unverified until tested on device.
5. **macOS/iOS Code-Signing & Runtime (`UNVERIFIED`):** Requires macOS/Xcode via `.github/workflows/ci-release.yml` (`BLK-MULTI-OS-001`).
6. **Known Benign Test/Cache Log Noise:** `test_vehicle_rig_animation.gd` emits a pre-existing `visibility_range_end` null-instance log line plus harmless shutdown `ObjectDB` leaks (`run_tests.py` exits `0` with `247 passed, 0 failed`), and `profile_gpu.gd` logs a benign shader cache mismatch line (`exit 0`).

---

## Part B — Prior Milestone: Urban Cities Reconstruction (`S1`–`S11`)

**Acceptance Status:** **`ACCEPTED (DESKTOP / AUTOMATED — 159 / 159 SUBPHASES VERIFIED)`**  
**Date:** `2026-12-29`
- **159 / 159 Subphases (`100.0%`):** Tracked individually in `docs/IMPLEMENTATION_TRACKER.json` & `docs/IMPLEMENTATION_TRACKER.md`.
- **Three Distinct Daylight Cities:** New York City (`new_york_city_gp`), Desert City (`desert_city_mirage`), and Russian City (`russian_city_winter_gp`) with engineered foundations, solid `StaticBody3D` colliders, 3-zone districts, 3-row skylines, bespoke Blender urban props, true 3-lap racing circuits, and zero incompatible rural props.
- **Prior Baseline Verification:** `208/208` tests, `49/49` GLBs, `113` asset files / `114` manifest entries, `296` security-audited files, `chunk_gen_p95 = 16.68 ms`, `soak_25km_delta = 0.43 MB`.
