# Ultimate Rally — Realism Overhaul Master Status Tracker

**Verified Progress:** **`20 / 56` (35.7%)**  
**Status Breakdown:** `VERIFIED`: 20 | `IN_PROGRESS`: 0 | `BLOCKED`: 0 | `TODO`: 36  
**Active Subphase:** `NONE` | **Next Queued:** `S2.1.1`

## Stage Summary
| Stage | Name | Verified | Total | Progress |
| :--- | :--- | ---: | ---: | ---: |
| `SG` | Antigravity IDE Governance & Best-Practices Bootstrap | 6 | 6 | 100.0% |
| `S0` | P0 Bug Fixes, Garage Persistence & Perceptual QA Harness | 8 | 8 | 100.0% |
| `S1` | gl_compatibility Render Pipeline, Instancing & Exposure | 6 | 6 | 100.0% |
| `S2` | Spline Road Kit, Colliders, Surface Truth & Vehicle Physics | 0 | 7 | 0.0% |
| `S3` | Terrain, Mountains, Water/Coasts & Microdetail Shaders | 0 | 5 | 0.0% |
| `S4` | Urban City Reconstruction, Foliage, Traffic & Full-Lap Population | 0 | 7 | 0.0% |
| `S5` | Vehicle Model Overhaul, Interiors, Damage & Customization | 0 | 5 | 0.0% |
| `S6` | Night Driving, Visibility, Lighting & Weather FX | 0 | 5 | 0.0% |
| `S7` | Tracks, Competitive AI & Complete Racing Gameplay | 0 | 4 | 0.0% |
| `S8` | 10-View Camera Rig, Audio Polish & Final Release Validation | 0 | 3 | 0.0% |

## All Subphases (56 Total)
| ID | Stage | Phase | Agent | Status | Task | Evidence / Blocker |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `SG.1.1` | `SG` | `G.1` | `perceptual-qa-auditor` | `VERIFIED` | Audit existing .agents/, AGENTS.md, GEMINI.md, and validate_antigravity_framework.py | docs/audit/SG_1_1_antigravity_governance_audit.md; validate_antigravity_framework.py exit 0 |
| `SG.1.2` | `SG` | `G.1` | `shader-compat-architect` | `VERIFIED` | Create/update specialized Antigravity agents in .agents/agents/<name>/agent.md and ROSTER.md | Created 5 .agents/agents/<name>/agent.md definitions + synced ROSTER.md; validator exit 0 |
| `SG.1.3` | `SG` | `G.1` | `shader-compat-architect` | `VERIFIED` | Create/update modular model_decision rules in .agents/rules/ | Created 4 model_decision rules in .agents/rules/; validator exit 0 (rules=8, 0 conflicts) |
| `SG.1.4` | `SG` | `G.1` | `perceptual-qa-auditor` | `VERIFIED` | Create/update 5 focused overhaul skills with progressive disclosure references/ and validate | Created 5 focused skills + references/ in .agents/skills/; validator exit 0 (skills=30, 0 conflicts) |
| `SG.2.1` | `SG` | `G.2` | `perceptual-qa-auditor` | `VERIFIED` | Append EC-11..EC-16 to ENGINEERING_CONTRACTS.md and QG-11..QG-18 to QUALITY_GATES.md | Appended EC-11..EC-16 to docs/ENGINEERING_CONTRACTS.md & QG-11..QG-18 to docs/QUALITY_GATES.md; validator exit 0 |
| `SG.2.2` | `SG` | `G.2` | `perceptual-qa-auditor` | `VERIFIED` | Create REALISM_OVERHAUL_TRACKER.json/.md, manage_realism_tracker.py CLI, CHANGELOG.md, TODO.md | Created REALISM_OVERHAUL_TRACKER.json/.md (56 subphases), manage_realism_tracker.py CLI, CHANGELOG.md, TODO.md; framework & security audits exit 0 |
| `S0.1.1` | `S0` | `0.1` | `vehicle-dynamics-engineer` | `VERIFIED` | Implement canonical VehicleBuildSpec (game/src/vehicles/vehicle_build_spec.gd) | Implemented game/src/vehicles/vehicle_build_spec.gd + test_vehicle_build_spec_roundtrip_sanitization_and_config_application; 209/209 PASS, 0 SCRIPT ERROR |
| `S0.1.2` | `S0` | `0.1` | `vehicle-dynamics-engineer` | `VERIFIED` | Wire SaveManager -> StageLaunchConfig -> rally_stage.gd for full VehicleBuildSpec parity | Wired VehicleBuildSpec across SaveProfileData/SaveManager (SHA-256), StageLaunchConfig, garage_menu.gd, RallyVehicleRig, GlbVehicleAdapter & rally_stage.gd; 209/209 PASS, 0 SCRIPT ERROR |
| `S0.1.3` | `S0` | `0.1` | `racing-ai-gameplay-engineer` | `VERIFIED` | Fix duplicate (CC0) labels, dynamic TrackConfig count, and live garage turntable sync | Removed duplicate (CC0) labels via VehicleRoster.format_vehicle_title(), replaced hardcoded 10 Global Tracks with dynamic TrackConfig count (13), synced live VehicleBuildSpec & CC0 GLB on Main Menu + Garage turntables; 209/209 PASS, 0 SCRIPT ERROR |
| `S0.2.1` | `S0` | `0.2` | `racing-ai-gameplay-engineer` | `VERIFIED` | Fix TachometerDial z-order/layout so RPM needle never overlaps KM/H or gear digits | Outer-annulus RPM pointer + protected inner digital hub bezel in tachometer_dial.gd + radius non-overlap assertion in test_full_rally_stage_and_ui.gd; 209/209 PASS, 0 SCRIPT ERROR |
| `S0.2.2` | `S0` | `0.2` | `vehicle-dynamics-engineer` | `VERIFIED` | Replace shared UR-07 plates with unique deterministic plates and distinct AI team liveries | Dynamic 5x7 bitmap plate & race-number textures in RallyCarMeshBuilder, AI_TEAM_LIVERIES (12 teams) + create_ai_team_spec() in VehicleBuildSpec, wired to RallyVehicleRig, GlbVehicleAdapter, and rally_stage.gd + test_unique_vehicle_plates_and_distinct_ai_team_liveries; 210/210 PASS, 0 SCRIPT ERROR |
| `S0.2.3` | `S0` | `0.2` | `racing-ai-gameplay-engineer` | `VERIFIED` | Fix AiRaceCoordinator start-grid spacing (>=6.5m longitudinal, >=3.8m lateral staggered) | Staggered start-grid generator in AiRaceCoordinator (7.5m longitudinal, 3.8m lateral, roadbed-clamped) + planner lane init + player/AI grid spawn in rally_stage.gd + test_start_grid_staggered_spacing_eliminates_bumper_rubbing; 211/211 PASS, 0 SCRIPT ERROR |
| `S0.3.1` | `S0` | `0.3` | `perceptual-qa-auditor` | `VERIFIED` | Create scripts/capture_full_lap_audit.gd capturing 0%/15%/35%/55%/75%/90% across all 13 tracks + garage/night | Created scripts/capture_full_lap_audit.gd (0/15/35/55/75/90% checkpoints across all 13 tracks + garage + night_mountain_rally headlight throw + vehicle close-ups + audit_manifest.json); verified live OpenGL3 capture (13/13 smoke frames in 11s, 0 SCRIPT ERROR, 0 leaks) |
| `S0.3.2` | `S0` | `0.3` | `perceptual-qa-auditor` | `VERIFIED` | Create scripts/audit_frame_metrics.py and add test_garage_stage_persistence.gd | Created scripts/audit_frame_metrics.py (verified on 13-frame OpenGL3 baseline manifest) + game/tests/integration/test_garage_stage_persistence.gd (caught & fixed StageLaunchConfig.player_build_spec override in rally_stage.gd); 212/212 PASS, 0 SCRIPT ERROR |
| `S1.1.1` | `S1` | `1.1` | `shader-compat-architect` | `VERIFIED` | Batch repeated props/curbs/trees/lights/benches/cars into MultiMeshInstance3D pools (<=650 High / <=320 Mobile) | GLB-to-MultiMesh extraction & material-grouped mesh merging in TrackLandmarkLibrary + meshless solid colliders + Mobile LOW tier in PropScatterData + static trim/wheel/shadow-caster batching in RallyVehicleRig; OpenGL3 draw calls collapsed ~73% (NYC 2346->628, Desert 2153->572, Russian 2295->592, Night 1868->521, Garage 1020->276; 13/13 <= 650); 212/212 PASS, 0 SCRIPT ERROR |
| `S1.1.2` | `S1` | `1.1` | `blender-microdetail-artist` | `VERIFIED` | Consolidate urban/prop textures into mipmapped anisotropic atlases (2-3 material slots/building) | Shared 512x512 mipmapped urban facade atlas in PbrMaterialFactory + 4x/8x/16x anisotropic filtering in project.godot and LightingAndQualityManager + consolidate_scene_materials(max_slots=3) in tools/blender/blender_pipeline.py + unit test; 213/213 PASS, 0 SCRIPT ERROR |
| `S1.2.1` | `S1` | `1.2` | `shader-compat-architect` | `VERIFIED` | Calibrate ACES tonemapping & per-biome exposure; fix Russian City snow white-clip <3% | Calibrated ACES tonemapping (exposure=0.96, white=6.5), Russian/Nordic snow linear albedo <= 0.78 with cool blue sky fill (clamp_snow_albedo), per-biome exposure biases, and Garage studio exposure; strict OpenGL3 audit 13/13 PASS 0 violations (Russian wc=0.12%, Garage wc=0.16%); 213/213 PASS, 0 SCRIPT ERROR |
| `S1.2.2` | `S1` | `1.2` | `shader-compat-architect` | `VERIFIED` | Tune cascaded PCF shadows, bake Blender vertex AO, and add HDRI sky reflection lookup | Tuned cascaded PCF shadows in LightingAndQualityManager + Blender bake_vertex_ao() & export_colors=True in blender_pipeline.py + vertex_color_use_as_albedo & create_hdri_reflection_material() in PbrMaterialFactory + compat_hdri_reflection.gdshader + wet-tarmac Fresnel sky reflection in pbr_terrain.gdshader; OpenGL 3.3 shader compile OK (dc=637), 214/214 PASS, 0 SCRIPT ERROR |
| `S1.3.1` | `S1` | `1.3` | `racing-ai-gameplay-engineer` | `VERIFIED` | Fix modular spline wrap fposmod(s, track_length) in WorldStreamer/TrackLandmarkLibrary across laps | Removed mid-lap index caps & 60m seam gaps across NYC/Desert/Russian in TrackLandmarkLibrary + fposmod wrap on closed-loop landmarks/pedestrians + closed-loop prune guard & get_wrapped_distance_m() in WorldStreamer + test_wrap_safe_urban_population_continuity_across_full_lap; 215/215 PASS, 0 SCRIPT ERROR |
| `S1.3.2` | `S1` | `1.3` | `shader-compat-architect` | `VERIFIED` | Add boot/load shader pre-warm and MultiMesh/particle pool recycling (chunk_p95<=14ms, mem<=1.0MB) | Boot shader prewarm (PbrMaterialFactory.prewarm_shaders() -> ShadersPrewarmed: 5) + MultiMeshInstance3D pool recycling in TerrainChunkNode/PropScatterData + hoisted row-level biome lookahead in TerrainChunkBuilder; benchmark chunk_gen_p95_ms=8.26ms (<=14ms), soak_25km_mem_delta_mb=0.46MB (<=1.0MB), 216/216 PASS, 0 SCRIPT ERROR |
| `S2.1.1` | `S2` | `2.1` | `shader-compat-architect` | `TODO` | Replace segmented curb bricks with continuous spline-extruded cambered road, gutter, bevelled curb & 3-5m sidewalk | — |
| `S2.1.2` | `S2` | `2.1` | `vehicle-dynamics-engineer` | `TODO` | Replace rideable guardrail boxes with continuous inward-deflecting ribbon colliders + test_guardrail_deflection.gd | — |
| `S2.2.1` | `S2` | `2.2` | `vehicle-dynamics-engineer` | `TODO` | Fix SurfacePhysicsTable per-wheel surface detection via physics raycast metadata + spline road half-width | — |
| `S2.2.2` | `S2` | `2.2` | `vehicle-dynamics-engineer` | `TODO` | Gate dust/sand/snow/water/smoke/skids strictly to per-wheel contact tag + test_surface_truth_on_all_tracks.gd | — |
| `S2.3.1` | `S2` | `2.3` | `vehicle-dynamics-engineer` | `TODO` | Tune Pacejka combined-slip, load transfer, anti-roll, gravel/snow power-slide & hydroplaning drag | — |
| `S2.3.2` | `S2` | `2.3` | `vehicle-dynamics-engineer` | `TODO` | Implement active Nitrous (N2O) system (earn via drifts/near-misses/slipstream/airtime, surge, flames, FOV, cooldown) | — |
| `S2.3.3` | `S2` | `2.3` | `vehicle-dynamics-engineer` | `TODO` | Add jump bump-stop damping/sparks, knockable props, car-to-car scrapes, assists + test_nitrous_drift_jump_physics.gd | — |
| `S3.1.1` | `S3` | `3.1` | `shader-compat-architect` | `TODO` | Upgrade TerrainChunkBuilder to domain-warped fBM + eroded glacial valleys, cliff strata >42 deg & vista rings | — |
| `S3.1.2` | `S3` | `3.1` | `shader-compat-architect` | `TODO` | Implement gl_compatibility height-blended triplanar terrain splat shader with macro noise breakup | — |
| `S3.2.1` | `S3` | `3.2` | `shader-compat-architect` | `TODO` | Upgrade road shader with aggregate micro-normals, racing-line wear, cracks, puddles, kerbs, drains & cat's-eyes | — |
| `S3.3.1` | `S3` | `3.3` | `shader-compat-architect` | `TODO` | Build gl_compatibility Gerstner wave + Fresnel + vertex-depth shoreline foam water_surface.gdshader | — |
| `S3.3.2` | `S3` | `3.3` | `shader-compat-architect` | `TODO` | Integrate ocean coastline, rivers beneath bridges, oasis lagoons, frozen riverbanks & fordable water crossings | — |
| `S4.1.1` | `S4` | `4.1` | `shader-compat-architect` | `TODO` | Implement building_window_parallax.gdshader (3D recessed rooms, blinds, sky reflections, night lighting) | — |
| `S4.1.2` | `S4` | `4.1` | `blender-microdetail-artist` | `TODO` | Rebuild NYC/Desert/Russian buildings with shopfronts, cornices, fire escapes, mashrabiya, onion domes (>=8/city) | — |
| `S4.2.1` | `S4` | `4.2` | `blender-microdetail-artist` | `TODO` | Eliminate icosphere trees; rebuild birch, maple, palm, pine, oak & tropical trees with alpha-scissor leaf cards | — |
| `S4.2.2` | `S4` | `4.2` | `blender-microdetail-artist` | `TODO` | Replace moss pillow blobs with MultiMesh grass tufts, shrubs, ferns, wildflowers, desert scrub & scree | — |
| `S4.3.1` | `S4` | `4.3` | `racing-ai-gameplay-engineer` | `TODO` | Populate 0%-100% of all tracks with regional street furniture, rally chevrons & cables + test_urban_lap_wrap_density.gd | — |
| `S4.4.1` | `S4` | `4.4` | `racing-ai-gameplay-engineer` | `TODO` | Build UrbanTrafficController (active spline-lane civilian traffic synced to signals + varied parked cars) | — |
| `S4.4.2` | `S4` | `4.4` | `blender-microdetail-artist` | `TODO` | Upgrade sidewalks and rally hairpins with vertex-animated pedestrians/spectators behind curbs/barriers | — |
| `S5.1.1` | `S5` | `5.1` | `blender-microdetail-artist` | `TODO` | Upgrade all 23 vehicles with smooth normals, panel gaps, splitters, mirrors, wipers, exhausts & tucked suspension | — |
| `S5.1.2` | `S5` | `5.1` | `blender-microdetail-artist` | `TODO` | Add multi-spoke rims, brake rotors/calipers, transparent tinted glass, 3D headlights/taillights & dirt/snow masks | — |
| `S5.2.1` | `S5` | `5.2` | `blender-microdetail-artist` | `TODO` | Add shared class-matched cockpit interiors (dash, roll-cage, seats, animated wheel, live digital gauge, mirror) | — |
| `S5.3.1` | `S5` | `5.3` | `vehicle-dynamics-engineer` | `TODO` | Wire VehicleDamageController to mesh crumple/debris, cracked glass, broken lights, engine smoke & garage repair | — |
| `S5.3.2` | `S5` | `5.3` | `racing-ai-gameplay-engineer` | `TODO` | Expand Garage UI customization and replace dark turntable void with a lit motorsport service bay showroom | — |
| `S6.1.1` | `S6` | `6.1` | `shader-compat-architect` | `TODO` | Replace pitch-black night void with deep indigo sky, starfield, moon rim light & ambient floor 0.22-0.32 | — |
| `S6.1.2` | `S6` | `6.1` | `shader-compat-architect` | `TODO` | Add smooth zone-aware exposure adaptation for tunnels, streetlamps & twilight transitions | — |
| `S6.2.1` | `S6` | `6.2` | `shader-compat-architect` | `TODO` | Implement dual-beam headlights (Low 55-65m, High/Rally Pod 115-145m), compat light cones & brake bounce | — |
| `S6.2.2` | `S6` | `6.2` | `shader-compat-architect` | `TODO` | Add retroreflective spatial shader (>=120m legibility) on markings/chevrons/guardrails + lit service garages | — |
| `S6.3.1` | `S6` | `6.3` | `shader-compat-architect` | `TODO` | Add rain streaks + working cockpit wipers, blowing snow/sand drift, puddle ripples, mist & heat shimmer | — |
| `S7.1.1` | `S7` | `7.1` | `racing-ai-gameplay-engineer` | `TODO` | Upgrade tracks with hairpins, 10-16% grades, blind crests, flyovers (>=6.5m), lit tunnels, fords & GP chicanes | — |
| `S7.2.1` | `S7` | `7.2` | `racing-ai-gameplay-engineer` | `TODO` | Scale GP/Circuit grids to 12 cars (8 Mobile) with distinct AI profiles, slipstreaming, nitrous + test_ai_full_grid_race.gd | — |
| `S7.3.1` | `S7` | `7.3` | `racing-ai-gameplay-engineer` | `TODO` | Implement 5-light start countdown, sector deltas, position/gap HUD, penalties, drift combos, ghosts & podium | — |
| `S7.3.2` | `S7` | `7.3` | `racing-ai-gameplay-engineer` | `TODO` | Build tiered Career Championships, rival standings, sponsors, daily seeds, >=30 achievements, replay & manual gearbox | — |
| `S8.1.1` | `S8` | `8.1` | `racing-ai-gameplay-engineer` | `TODO` | Implement all 10 RallyCameraRig views + wall collision avoidance, shake & persisted FOV + test_camera_rig_all_views.gd | — |
| `S8.2.1` | `S8` | `8.2` | `racing-ai-gameplay-engineer` | `TODO` | Add distinct engine profiles, straight-cut whine, BOV/anti-lag pops, nitrous hiss, surface audio, reverb & crowds | — |
| `S8.3.1` | `S8` | `8.3` | `perceptual-qa-auditor` | `TODO` | Run full regression, perceptual audit, GPU/CPU benchmarks, Windows BOOT_OK build & FINAL_ACCEPTANCE_REPORT.md | — |
