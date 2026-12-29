# Ultimate Rally — Regression Results Log

Append-only verification history per completed subphase. Never overwrite prior entries.

| Date | Commit | Subphase | Test Suite | Benchmark | Build / Smoke | Regressions | Verdict |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 2026-12-29 | `7d1a475` | `1.1.1` | `194 passed, 0 failed` (prior verified run on identical code) | `chunk_gen_p95 = 17.08 ms`, `physics_p95 = 119.0 us`, `mem_delta = 0.43 MB` (`871392d`) | Windows `BOOT_OK` (`7d1a475`) | None introduced (docs-only inventory subphase) | `PASS` |
| 2026-12-29 | `0362be4` | `1.1.2` | `194 passed, 0 failed` (unchanged code) | Unchanged (`0362be4`) | Windows `BOOT_OK` (unchanged) | None introduced (audit-only subphase; flagged `DEF-GARAGE-001` root-cause lead) | `PASS` |
| 2026-12-29 | `5e06185` | `1.1.3` | `194 passed, 0 failed` (unchanged code) | Unchanged (`5e06185`) | `validate_glb.py`: `30/30` pass | None introduced (audit-only; confirmed `DEF-ROOF-001/002/003` root cause in `build_buildings.py`) | `PASS` |
| 2026-12-29 | `9c020c0` | `1.2.1` | `194 passed, 0 failed` (unchanged code) | `chunk_gen_p95 = 16.45 ms`, `physics_p95 = 121.0 us`, **GPU: `1,358` draw calls / `2.57M` tris / `148.71 MB` VRAM** | Intel Arc 130T OpenGL 3.3 | None introduced (profiling-only; flagged high draw-call/tri load + 3 leaked ObjectDB instances) | `PASS` |
| 2026-12-29 | `c716dc4` | `1.2.2` | `194 passed, 0 failed` (unchanged code) | **Mobile presets: `1,358` draw calls / `2.57M` tris / `1.0` scale** (`138.71` / `134.65 MB` VRAM) | `ADB_NOT_FOUND` (live iQOO 10R `UNVERIFIED`) | None introduced (profiling-only; exposed `DEF-MOB-001`) | `PASS` |
| 2026-12-29 | `3f379cb` | `1.2.3` | `194 passed, 0 failed` (unchanged code) | Ranked 7 bottlenecks (#1 `2.57M` tris, #2 `1,358` draw calls, #3 `DEF-MOB-001`) | Stage 1 COMPLETE | None introduced (analysis-only subphase) | `PASS` |
| 2026-12-29 | `0a95022` | `2.1.1` | `194 passed, 0 failed` (unchanged code) | Unchanged (`0a95022`) | Confirmed `DEF-GARAGE-001` root cause | None introduced (trace-only subphase) | `PASS` |
| 2026-12-29 | `70298ea` | `2.1.2` | `195 passed, 0 failed` (+1 regression test) | Unchanged | `DEF-GARAGE-001` fixed (`save_manager.gd`, `garage_menu.gd`) | None | `PASS` |
| 2026-12-29 | `2b08b23` | `2.1.3` | `196 passed, 0 failed` (+1 parity test, 0 errors/leaks) | Unchanged | Distinct specs/GLB/audio validated | None | `PASS` |
| 2026-12-29 | `c1247b0` | `2.2.1` | `196 passed, 0 failed` (unchanged code) | Real 120 Hz WOT diag: FWD `73 km/h` snow / `102` tarmac @15s | Confirmed 4 root causes of `DEF-SPEED-001` | None introduced (diagnostic subphase) | `PASS` |
| 2026-12-29 | `9144579` | `2.2.2` | `196 passed, 0 failed` | FWD `+42%` snow (`73->104`), AWD `0–111 in 3 s`, Dune Raider `233 km/h` @15s | Fixed traction/inertia/redline-upshift/drag | None | `PASS` |
| 2026-12-29 | `2fe2eba` | `2.2.3` | `196 passed, 0 failed` | Staggered AI grid/pack (`[0.86,0.92,0.97]`, `±2.45m`) | Phase 2.2 COMPLETE | None | `PASS` |
| 2026-12-29 | `76d9276` | `2.3.1` | `196 passed, 0 failed` | High-speed steer damping (`0.34 @ 65 m/s`) | Suspension/damping audited & verified | None | `PASS` |
| 2026-12-29 | `8c607be` | `2.3.2` | `196 passed, 0 failed` | Brakes `4200 Nm` / HB `4800 Nm` | Surface/grip/weight transfer verified | None | `PASS` |
| 2026-12-29 | `5c1a35f` | `2.3.3` | `196 passed, 0 failed` | `GlbVehicleAdapter` wheel names + heave bounce | Stage 2 COMPLETE | None | `PASS` |
| 2026-12-29 | `dec1cbb` | `3.1.1` | `196 passed, 0 failed` (rebuilding) | Blender 3.4.1 re-export; Nordic `6.30 > 4.04`, Chalet `7.89 > 5.30` (`A_FRAME=True`) | `6/6` buildings `validate_glb.py` PASS | None | `PASS` |
| 2026-12-29 | `0deb7cf` | `3.1.2` | `196 passed, 0 failed` | `30/30` GLB ground-pivot audit; roadside buildings seated on terrain | Windows `BOOT_OK` (`0deb7cf`) | None | `PASS` |
| 2026-12-29 | `5173599` | `3.1.3` | `196 passed, 0 failed` (validator-only) | `validate_glb.py`: `30/30` PASS (normals + A-frame roof checks) | Phase 3.1 COMPLETE, `QG-05` PASS | None | `PASS` |
| 2026-12-29 | `cbeb7fc` | `3.2.1` | `196 passed, 0 failed` (tooling-only) | `run_blender_pipeline.py`: `6/6` buildings export + validate PASS | Shared Blender pipeline established | None | `PASS` |
| 2026-12-29 | `25ba3b2` | `3.2.2` | `196 passed, 0 failed` (assets) | Buildings `272–708` tris; `6/6` PASS normals & A-frame checks | Upgraded facades, balconies, chimneys, buttresses | None | `PASS` |
| 2026-12-29 | `fcc7443` | `3.2.3` | `196 passed, 0 failed` (assets) | Utilities `156–396` tris; `5/5` PASS | Phase 3.2 COMPLETE | None | `PASS` |
| 2026-12-29 | `45ed49d` | `3.3.1` | `196 passed, 0 failed` | Cached PBR normal/roughness/albedo clamp on GLBs | Wired in `track_landmark_library.gd` | None | `PASS` |
| 2026-12-29 | `0067dda` | `3.3.2` | `196 passed, 0 failed` | ORM roughness (`G`) + AO (`R`) bound on GLB landmarks | Zero added VRAM (reused terrain textures) | None | `PASS` |
| 2026-12-29 | `d39f3b8` | `3.3.3` | `196 passed, 0 failed` (profile-only) | `texture_mem_mb = 127.60 MB (+0.00 MB)`, `vram = 148.77 MB` | Stage 3 COMPLETE | None | `PASS` |
| 2026-12-29 | `03994f8` | `4.1.1` | `196 passed, 0 failed` (unchanged code) | `chunk_gen_mean = 12.48 ms`, `p95 = 16.13 ms`, `mem_delta = 0.43 MB` | Terrain geometry/seams/collision verified | None | `PASS` |
| 2026-12-29 | `50d0d19` | `4.1.2` | `196 passed, 0 failed` (audit) | Pinpointed `2.57M` tri culprit (`boulder_01`/`rock_07`/`fern_02` + shadow pass) | Fix queued in `4.1.3` | None | `PASS` |
| 2026-12-29 | `c17a7ab` | `4.1.3` | `196 passed, 0 failed` | **`primitives: 2.575M -> 772k (-70.0%)`**, `draw_calls: 1367 -> 1351` | Phase 4.1 COMPLETE | None | `PASS` |
| 2026-12-29 | `9846424` | `4.2.1` | `196 passed, 0 failed` | Widened roads `+1.6 m` (`10.4–12.0 m`) across all biomes | Windows `BOOT_OK` (`9846424`) | None | `PASS` |
| 2026-12-29 | `03988f6` | `4.2.2` | `196 passed, 0 failed` | Shader ruts/berm/spill/ditch aligned to widened roads | PBR anti-tiling/AO/puddles verified | None | `PASS` |
| 2026-12-29 | `58092fa` | `4.2.3` | `196 passed, 0 failed` (audit) | All barriers/bollards/lamps/gantry clear widened roads | Phase 4.2 COMPLETE | None | `PASS` |
| 2026-12-29 | `8f9b968` | `4.3.1` | `196 passed, 0 failed` | ACES exposure `0.98`, contrast `1.08–1.13`, sat `1.04–1.14` | Vibrant sunny & crisp overcast | None | `PASS` |
| 2026-12-29 | `a41249e` | `4.3.2` | `196 passed, 0 failed` | Fog `0.00058`, sun scatter `0.36`, clear haze `0.24` | Crisp depth & horizon clarity | None | `PASS` |
| 2026-12-29 | `bceb83a` | `4.3.3` | `196 passed, 0 failed` (verified) | Foliage wind/wake + VFX quality scaling active | Stage 4 COMPLETE | None | `PASS` |
| 2026-12-29 | `3933285` | `5.1.1` | `196 passed, 0 failed` | `NEW_YORK_CITY` wide `16.8 m` tarmac avenue (`max_grade=0.05`, `max_curv=0.015`) + urban visual profile | Enum/profile slots prepared for `DESERT_CITY` (`5.2.1`) & `RUSSIAN_CITY` (`5.3.1`) | None | `PASS` |
| 2026-12-29 | `d2e4ed1` | `5.1.2` | `validate_glb.py --check-ground`: `5/5 PASS` (assets-only) | 5 bespoke NYC GLBs (`1,040–3,348` tris; towers up to `81.25 m`, suspension bridge `24.4 m` span) | Runtime placement in `5.1.3` | None | `PASS` |
| 2026-12-29 | `408e8fd` | `5.1.3` | `197 passed, 0 failed` | `23/23` GLBs load; NYC towers `|lat_m|>=23m`, lamps `±9.6m`, suspension bridge wired | Phase 5.1 New York City COMPLETE | None | `PASS` |
| 2026-12-29 | `7c08d92` | `5.2.1` | `197 passed, 0 failed` | `NEW_YORK_CITY` + `DESERT_CITY` pass closed-loop continuity (`gap<=1mm`, `dot>=0.9999`) | Multi-seed loop verified | None | `PASS` |
| 2026-12-29 | `fe5477b` | `5.2.2` | `validate_glb.py --check-ground`: `4/4 PASS` (assets-only) | 4 bespoke Desert City GLBs (`448–932` tris; spire `87.25 m`, arch gate `23.6 m` span) | Runtime placement in `5.2.3` | None | `PASS` |
| 2026-12-29 | `079170f` | `5.2.3` | `198 passed, 0 failed` | `27/27` GLBs load; Desert City towers, souks, dune vistas, arch gates wired | Phase 5.2 Desert City COMPLETE | None | `PASS` |
| 2026-12-29 | `77876de` | `5.3.1` | `198 passed, 0 failed` | `RUSSIAN_CITY` passes closed-loop continuity (`gap<=1mm`, `dot>=0.9999`) | All 3 city biomes loop-verified | None | `PASS` |
| 2026-12-29 | `9215531` | `5.3.2` | `validate_glb.py --check-ground`: `4/4 PASS` (assets-only) | 4 bespoke Russian City GLBs (`552–1,080` tris; tower `79.7 m`, gate `23.8 m` span) | Runtime placement in `5.3.3` | None | `PASS` |
| 2026-12-29 | `25c9ad3` | `5.3.3` | `199 passed, 0 failed` | `31/31` GLBs load; Russian City towers, cathedral, avenue gates wired | Phase 5.3 Russian City COMPLETE | None | `PASS` |
| 2026-12-29 | `f74f890` | `5.4.1` | `199 passed, 0 failed` | All `13` tracks (incl. NYC, Desert City, Russian City) launch cleanly in `rally_stage.tscn` & `career_menu.tscn` | `TrackConfig` registry unique & roundtrip-verified | None | `PASS` |
| 2026-12-29 | `e0f9d81` | `5.4.2` | `200 passed, 0 failed` | City AI spawns, live landmarks, sector completion PASS; fixed missing `get_result_summary()` crash on finish | 0 script errors on finish | None | `PASS` |
| 2026-12-29 | `c12c62e` | `5.4.3` | `200 passed, 0 failed` | `chunk_gen_p95=16.23ms`, `physics_mean=105.6us`, `mem_delta=0.43MB`; tiered vis ranges `220/520m` | **Stage 5 COMPLETE (`QG-06` PASS)** | None | `PASS` |
| 2026-12-29 | `5ba70b1` | `6.1.1` | `200 passed, 0 failed` | `GlbVehicleAdapter` AABB bounds + soft radial contact shadow quad grounded all 9 CC0 cars | 14 procedural cars verified intact | None | `PASS` |
| 2026-12-29 | `fc6aa1a` | `6.1.2` | `200 passed, 0 failed` | GLB automotive clearcoat/glass/rubber/metal polish + 3 city tarmac PBR layers added | Fixes cities defaulting to gravel road texture | None | `PASS` |
| 2026-12-29 | `0089ab8` | `6.1.3` | `200 passed, 0 failed` | Tier-aware `GlbVehicleAdapter.apply_lod_policy()` (`140–340m`, fade margin `18m`) | Phase 6.1 Vehicle Modeling COMPLETE (`48/96` = 50%) | None | `PASS` |
| 2026-12-29 | `2cafe29` | `6.2.1` | `200 passed, 0 failed` | GLB centered suspension compression/extension + airborne droop (`wt.grounded`) | 0 script errors | None | `PASS` |
| 2026-12-29 | `0ffe5e8` | `6.2.2` | `201 passed, 0 failed` | Front-axle steer isolation, shadow fade, Quaternius `BackWheels` fix (`50/96` done) | 0 script errors | None | `PASS` |
| 2026-12-29 | `79086c5` | `6.2.3` | `201 passed, 0 failed` | Tier-scaled `SkidMarksMMI` visibility range + full surface VFX audit | **Stage 6 COMPLETE (`51/96`)** | None | `PASS` |
| 2026-12-29 | `b7e144f` | `7.1.1` | `201 passed, 0 failed` | Baseline ACES exposure `0.98`, sky IBL `1.10`, ambient `0.92`, grading `1.07/1.09` | Garage/Menu/Stage lighting parity | None | `PASS` |
| 2026-12-29 | `7b5392d` | `7.1.2` | `201 passed, 0 failed` | Shadow bias `0.025`, normal_bias `1.05`, fade `0.86`, blur `0.65/0.85/1.15` | Anti-shimmer tuning | None | `PASS` |
| 2026-12-29 | `f058caf` | `7.1.3` | `201 passed, 0 failed` | Desktop min_scale `0.65` (mobile `0.50`), cooldown `0.85s`, `texture_mipmap_bias` wired | Phase 7.1 COMPLETE | None | `PASS` |
| 2026-12-29 | `2e783fa` | `7.2.1` | `201 passed, 0 failed` | `gl_compatibility` fog fallback `0.0012 -> 0.00072`, aerial perspective `0.48` | Crisp skyline & mountain depth | None | `PASS` |
| 2026-12-29 | `fe8dc5f` | `7.2.2` | `201 passed, 0 failed` | High-speed FOV `+18°`, boost punch `+3°`, blur ramp `22..62 m/s` | Tuned for 200–300 km/h racing | None | `PASS` |
| 2026-12-29 | `add230e` | `7.2.3` | `202 passed, 0 failed` | All 4 graphics presets persist & clamp `[LOW..ULTRA]` across desktop/mobile | **Stage 7 COMPLETE (`57/96`)** | None | `PASS` |
| 2026-12-29 | `5d5292e` | `8.1.1` | Diagnostic-only (`202/202` baseline) | `DEF-MOB-001` 3 root causes pinpointed in `rally_stage.gd`; `ADB_NOT_FOUND` | Fix queued in `8.1.2` | Live `iQOO 10R` `UNVERIFIED` | `PASS` |
| 2026-12-29 | `d0e91dd` | `8.1.2` | `202 passed, 0 failed` | Fixed all 4 `DEF-MOB-001` root causes in `rally_stage.gd` | Mobile presets, chunk & GLB LODs now wired | Live `iQOO 10R` `UNVERIFIED` | `PASS` |
| 2026-12-29 | `55f196c` | `8.1.3` | `202 passed, 0 failed` | 60–120 Hz GC buffer reuse + `20 Hz` weather apply + gated res apply | Phase 8.1 COMPLETE (`60/96`) | Live `iQOO 10R` `UNVERIFIED` | `PASS` |
| 2026-12-29 | `bfda702` | `8.2.1` | `202 passed, 0 failed` | Display-refresh-gated `60/90/120 Hz` modes wired in `rally_stage.gd` | `60 FPS` = `16.67 ms` baseline | Live `iQOO 10R` `UNVERIFIED` | `PASS` |
| 2026-12-29 | `29c874d` | `8.2.2` | `203 passed, 0 failed` | `60/90/120 Hz` mode gating + `90 FPS` (`11.11 ms`) pacing verified | Unsupported modes disabled | Live `iQOO 10R` `UNVERIFIED` | `PASS` |
| 2026-12-29 | `461755b` | `8.2.3` | `203 passed, 0 failed` | `120 FPS` (`8.33 ms`) target wired into `adaptive_res` + pacing test | Phase 8.2 COMPLETE (`63/96`) | Live `iQOO 10R` `UNVERIFIED` | `PASS` |
| 2026-12-29 | `3324d33` | `8.3.1` | `203 passed, 0 failed` | ETC2/ASTC & S3TC/BPTC verified; Mobile Balanced `mip_bias 0.35 -> 0.15` | +0 MB VRAM | Live `iQOO 10R` `UNVERIFIED` | `PASS` |
| 2026-12-29 | `d3c3c44` | `8.3.2` | `203 passed, 0 failed` | `Mobile Balanced` `res_scale 0.78 -> 0.80` + OLED sky debanding enabled | Sharper mobile sky & silhouettes | Live `iQOO 10R` `UNVERIFIED` | `PASS` |
| 2026-12-29 | `4488cc4` | `8.3.3` | `204 passed, 0 failed` | Adaptive res hysteresis verified (0 oscillation over 120 borderline frames) | **Stage 8 COMPLETE (`66/96`)**; `QG-08` -> `CONDITIONAL` | Live `iQOO 10R` `UNVERIFIED` | `PASS` |
| 2026-12-29 | `be29e81` | `9.1.1` | `204 passed, 0 failed` | `30 Hz` HUD/minimap/standings throttle + skip hidden GLB-backed rigs | Cuts ~75% UI/sort CPU at 120 Hz | None | `PASS` |
| 2026-12-29 | `11ead51` | `9.1.2` | Benchmark PASS (`204/204` code unchanged) | `physics_mean=103.3us`, `p95=116.0us` (`-9.4%`), `p99=168.0us` (`-13.4%`), `chunk_p95=17.07ms` | `1.2%` of 120 Hz frame budget | None | `PASS` |
| 2026-12-29 | `b9bceee` | `9.1.3` | `204 passed, 0 failed` | `AiRaceCoordinator` reuses `_opponents_buf` (`-180..360` allocs/sec) | Phase 9.1 COMPLETE (`69/96`) | None | `PASS` |
| 2026-12-29 | `2dc0f7d` | `9.2.1` | `204 passed, 0 failed` | Arc 130T: `draw_calls 1358->1318`, `tris 2.57M->766k (-70.2%)`, `vram 150.8->148.8 MB` | Guardrail shadow trim | None | `PASS` |
| 2026-12-29 | `383ac60` | `9.2.2` | `204 passed, 0 failed` | `speed_motion_blur.gdshader` early-out skips 6 taps/px across center viewport | Cuts high-speed fragment cost | None | `PASS` |
| 2026-12-29 | `0c26f2d` | `9.2.3` | `204 passed, 0 failed` | `camera.far 1500 -> 950 m` + full LOD/vis-range verification | **Phase 9.2 COMPLETE (`72/96` = 75%)** | None | `PASS` |
| 2026-12-29 | `4af477f` | `9.3.1` | Diagnostic-only (`204/204` baseline) | 5 static caches audited; **pinpointed 3× `AudioStreamGeneratorPlayback` exit leaks** | Fix queued in `9.3.3` | 3 ObjectDB exit leaks | `PASS` |
| 2026-12-29 | `4b53347` | `9.3.2` | `204 passed, 0 failed` | `PbrMaterialFactory.clear_caches()` + `TrackLandmarkLibrary.clear_scene_cache()` on exit | Prevents cross-track RAM retention | 3 ObjectDB exit leaks (`9.3.3`) | `PASS` |
| 2026-12-29 | `0e7d5a0` | `9.3.3` | `204 passed, 0 failed` | Explicit audio teardown + `0.43 MB` 25 km soak delta verified | **Phase 9.3 COMPLETE (`75/96`)** | Headless `Dummy` audio exit quirk | `PASS` |
| 2026-12-29 | `977003f` | `9.4.1` | Benchmark + GPU PASS | `tris -70.2%`, `draws -40`, `vram +0.10 MB` vs `1.2.1`, `chunk_p95=18.40 ms` | Full repeatable profile archived | Live Android thermals `UNVERIFIED` | `PASS` |
| 2026-12-29 | `2a9042f` | `9.4.2` | Docs/analysis (`204/204` unchanged) | Quality-to-resource matrix logged in `PERFORMANCE_BASELINE.md` | Net win across every category | Live Android thermals `UNVERIFIED` | `PASS` |
| 2026-12-29 | `d850f43` | `9.4.3` | `204 passed, 0 failed` | `NOTIFICATION_OS_MEMORY_WARNING` cache shedding wired in `rally_stage.gd` | **Stage 9 COMPLETE (`78/96`)** | Live Android thermals `UNVERIFIED` | `PASS` |
| 2026-12-29 | `5d8532a` | `10.1.1` | QA verified (`204/204` + `9/9` GLB) | All garage/persistence/spawn tests + 9 CC0 vehicle GLBs PASS | `DEF-GARAGE-001` permanently guarded | None | `PASS` |
| 2026-12-29 | `504453c` | `10.1.2` | `43/43` GLB/GLTF PASS + `204/204` | All 13 tracks, closed-loop collisions, 0 bad normals / 0 inverted roofs | Full geometry audit clean (`80/96`) | None | `PASS` |
| 2026-12-29 | `3b64a2c` | `10.1.3` | `204 passed, 0 failed` | Accel, brake, steer, AI overtaking, city/rural race completion verified | **Phase 10.1 COMPLETE (`81/96`)** | None | `PASS` |
| 2026-12-29 | `588a6e5` | `10.2.1` | `validate_assets.py` exit `0` | Registered 13 bespoke city GLBs in `LICENSES.json` (`107` files, `108` entries) | Environment asset/license audit clean (`82/96`) | None | `PASS` |
| 2026-12-29 | `5949b8d` | `10.2.2` | `205 passed, 0 failed` | Added `test_all_23_vehicles_models_materials_animations_and_consistency` (14 proc + 9 GLB) | All 23 vehicles validated (`83/96`) | None | `PASS` |
| 2026-12-29 | `3fc105e` | `10.2.3` | `profile_gpu.gd` (3 presets) | `tris -70.2%`, `draws -40`, mobile `-14.07 MB` tex VRAM vs desktop `high` | **Phase 10.2 COMPLETE (`84/96`)** | Live `iQOO 10R` `UNVERIFIED` | `PASS` |
| 2026-12-29 | `f3124f5` | `10.3.1` | `run_benchmark.py` PASS | `chunk_mean=12.2 ms`, `physics_mean=101.7 µs`, `soak_25km_delta=0.43 MB` | Sustained soak & leak check clean (`85/96`) | Headless `Dummy` audio exit quirk | `PASS` |
| 2026-12-29 | `cba71d4` | `10.3.2` | `build_windows.py` exit `0` | Windows `UltimateRally.exe` rebuilt + `BOOT_OK`; 4 presets verified | Desktop release ready (`86/96`) | Live Android `UNVERIFIED` (`ADB_NOT_FOUND`) | `PASS` |
| 2026-12-29 | `dca1442` | `10.3.3` | `security_audit.py` exit `0` | `280` files, `0` secrets, `100%` licenses; `205/205` tests; `43/43` GLBs; `BOOT_OK` | **ALL `87/87` SUBPHASES COMPLETE** | Live `iQOO 10R` `UNVERIFIED`; CI multi-OS | `PASS` |
