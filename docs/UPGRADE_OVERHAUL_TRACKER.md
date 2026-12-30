# Ultimate Rally — Upgrade Overhaul Master Status Tracker (`S0`–`S5`)

**Verified Progress:** **`19 / 25` (76.0%)**  
**Baseline SHA:** `1f2215b`  
**Status Breakdown:** `VERIFIED`: 19 | `IN_PROGRESS`: 0 | `PENDING`: 6 | `BLOCKED`: 0 | `FAILED`: 0 | `UNVERIFIED`: 0  
**Active Subphase:** `NONE` | **Next Queued:** `S4.1.3`

## Stage Summary
| Stage | Name | Verified | Total | Progress |
| :--- | :--- | ---: | ---: | ---: |
| `S0` | Antigravity IDE Governance & Tracker Bootstrap | 5 | 5 | 100.0% |
| `S1` | Baseline Hygiene, Log Cleanup & Desktop High/Ultra Tier | 3 | 3 | 100.0% |
| `S2` | All 23 Vehicles Overhaul (Exterior, Interior, Shaders & LODs) | 5 | 5 | 100.0% |
| `S3` | 3 Urban Grand Prix Circuits (NYC, Desert, Russian) | 4 | 4 | 100.0% |
| `S4` | 10 Natural & Rural Rally Stages | 2 | 4 | 50.0% |
| `S5` | Full Verification, Benchmarking, Release & Docs | 0 | 4 | 0.0% |

## All Subphases (25 Total)
| ID | Stage | Phase | Owner Agent | Status | Commit | Title | Metrics / Evidence |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `S0.1.1` | `S0` | `0.1` | `perceptual-qa-auditor` | `VERIFIED` | `1f2215b` | Audit existing governance (.agents/, EC-01..16, QG-01..18, manage_realism_tracker.py) | Audited 5 agents, 8 rules, 30 skills, 17 workflows, EC-01..16, QG-01..18; found Vulkan flags & 1100/1600 DC budgets in graphics_quality_profile.gd |
| `S0.1.2` | `S0` | `0.1` | `shader-compat-architect` | `VERIFIED` | `bf292d2` | Update/add Asset & Material Parity and Corridor-First Set Dressing rules & specialist agents | validate_antigravity_framework.py exit 0 (skills=30, rules=10, workflows=17, subphases=159, 0 conflicts) |
| `S0.1.3` | `S0` | `0.1` | `perceptual-qa-auditor` | `VERIFIED` | `4390502` | Add upgrade-subphase, audit-corridor-density, vehicle-glb-swap & tier-benchmark skills/workflows | validate_antigravity_framework.py exit 0 (skills=34, rules=10, workflows=21, subphases=159, 0 conflicts) |
| `S0.1.4` | `S0` | `0.1` | `perceptual-qa-auditor` | `VERIFIED` | `c179c90` | Append EC-17..EC-20 to ENGINEERING_CONTRACTS.md and QG-19..QG-22 to QUALITY_GATES.md | Appended EC-17..EC-20 and QG-19..QG-22; synced QG-11..QG-18 PASS; validator exit 0 |
| `S0.1.5` | `S0` | `0.1` | `perceptual-qa-auditor` | `VERIFIED` | — | Create manage_upgrade_tracker.py, seed UPGRADE_OVERHAUL_TRACKER.{json,md}, validate framework | Seeded 25 subphases (S0-S5); validate_antigravity_framework.py exit 0 (skills=34, rules=10, workflows=21, subphases=159, 0 conflicts) |
| `S1.1.1` | `S1` | `1.1` | `perceptual-qa-auditor` | `VERIFIED` | — | Fix benign visibility_range_end null log, ObjectDB leaks in test_vehicle_rig_animation.gd & profile_gpu.gd cache notice | 247/247 PASS, TOTAL_LINES=251, 0 SCRIPT ERROR, 0 ObjectDB/resource leaks; profile_gpu.gd clean (dc=452, vram_mb=155.37 MB, 0 cache notices) |
| `S1.1.2` | `S1` | `1.1` | `blender-microdetail-artist` | `VERIFIED` | — | Audit & remove any floating purple/green debug wedges or stray placeholder meshes across all 13 tracks | OpenGL3 8/8 PASS (0 violations, max_dc=599<=650, tropical cp00 dc=578, alpine cp00 dc=599, volcanic cp00 dc=559, volcanic cp90 bc=5.83% 0 shrubs); 247/247 tests spotless (0 errors, 0 leaks) |
| `S1.1.3` | `S1` | `1.1` | `shader-compat-architect` | `VERIFIED` | — | Add Desktop High/Ultra GraphicsQualityProfile (<=950 DC, 1024/2048 atlases, zero Vulkan flags) keeping Baseline <=650 DC | OpenGL3 NYC: default dc=592/650 atlas=512 aniso=2 vram=133.87MB, desktop_high dc=592/850 atlas=1024 aniso=4 vram=133.87MB, desktop_ultra dc=592/950 atlas=2048 aniso=4 vram=149.97MB; 248/248 tests spotless (0 errors, 0 leaks) |
| `S2.1.1` | `S2` | `2.1` | `blender-microdetail-artist` | `VERIFIED` | — | Upgrade first 7 procedural RallyVehicleRig models to sculpted widebody GLB silhouettes | 7/7 widebody GLBs PASS (3 mats, baked AO, 34deg crease split, 1452-1488 tris); 132 assets/133 manifest entries; 365 files security PASS; 248/248 tests spotless (0 errors, 0 leaks); 3 OpenGL3 rear 3/4 renders visually verified |
| `S2.1.2` | `S2` | `2.1` | `blender-microdetail-artist` | `VERIFIED` | — | Upgrade remaining 7 procedural RallyVehicleRig models & validate all 23 vehicles | All 23/23 vehicle GLBs PASS (14 widebody 3 mats + 9 CC0 external); 139 assets/140 manifest entries; 366 files security PASS; wb_rally_outback_v8 bed louver fix verified; 248/248 tests spotless (0 errors, 0 leaks) |
| `S2.1.3` | `S2` | `2.1` | `shader-compat-architect` | `VERIFIED` | — | Upgrade compat_hdri_reflection.gdshader & bounded rocker/diffuser/wheel-well dirt/mud/snow wear masks | tests=249/249_PASS,TOTAL_LINES=253,errors=0,leaks=0,samplers=1,snow_lin_max<=0.78,roof_wear=0.0,diffuser_wear>=0.85,rocker_wear>=0.80,visual=3/3_OK |
| `S2.1.4` | `S2` | `2.1` | `blender-microdetail-artist` | `VERIFIED` | — | Upgrade enable_compact_grid_proxy() to textured ground-hugging LOD2 proxy w/ lights (<=650 DC) | tests=250/250_PASS,TOTAL_LINES=254,errors=0,leaks=0,nyc_12car_dc=569/650,vram_mb=151.54,proxy_verts=294,proxy_surfaces=1,min_y=-0.56,shaders_prewarmed=12,visual=2/2_OK |
| `S2.1.5` | `S2` | `2.1` | `vehicle-dynamics-engineer` | `VERIFIED` | — | Refine CockpitInteriorBuilder material separation & verify VehicleDamageController crumple/glass/sparks/debris | tests=251/251_PASS,TOTAL_LINES=255,errors=0,leaks=0,cockpit_materials=4_distinct,digital_dash_flipped=fixed,damage_sparks=CPUParticles3D,debris_ground_clamp=OK,visual=2/2_OK |
| `S3.1.1` | `S3` | `3.1` | `shader-compat-architect` | `VERIFIED` | — | Upgrade urban texture atlases (1024x1024 Desktop / 512x512 Mobile: brick, mortar normal, pavers, cracks, salt curbs) | tests=252/252_PASS,TOTAL_LINES=256,errors=0,leaks=0,nyc_default_dc=576/650,nyc_desktop_high_dc=576/850,atlas_dsk=1024,atlas_mob=512,salt_snow_lin<=0.78,textures=5/5_OK |
| `S3.1.2` | `S3` | `3.1` | `blender-microdetail-artist` | `VERIFIED` | — | new_york_city_gp (4.8 km) corridor set-dressing (water towers, fire escapes, awnings, blades, hydrants, mailboxes, cabs, maples) | tests=253/253_PASS,TOTAL_LINES=257,errors=0,leaks=0,audit=4/4_PASS,violations=0,props150m=216..224,dc_start=599/650,dc_lap=337..341,wc=0.12%,bc=2.35..4.48% |
| `S3.1.3` | `S3` | `3.1` | `blender-microdetail-artist` | `VERIFIED` | — | russian_city_winter_gp (5.4 km) corridor set-dressing (girder bridges, trolley wires, Cyrillic signs, balconies, shelters, birches, snow<=0.78) | tests=254/254_PASS,TOTAL_LINES=258,errors=0,leaks=0,audit=5/5_PASS,violations=0,props150m=216..230,dc_start=612/650,dc_lap=340..358,wc=0.12%,bc=2.75..4.56% |
| `S3.1.4` | `S3` | `3.1` | `blender-microdetail-artist` | `VERIFIED` | — | desert_city_mirage (5.2 km) corridor set-dressing (sandstone normals, market canopies, lamps, oasis reeds, SUVs, dune-to-curb blends) | tests=255/255_PASS,TOTAL_LINES=259,errors=0,leaks=0,audit=4/4_PASS,violations=0,props150m=175..191,dc_start=612/650,dc_lap=344..356,wc=0.12%,bc=3.00..4.99% |
| `S4.1.1` | `S4` | `4.1` | `blender-microdetail-artist` | `VERIFIED` | — | Upgrade shared start-line service-park apron (weathered garages, tents, tire stacks, tool chests, generators, banners, poles, crowds) | tests=256/256_PASS,TOTAL_LINES=260,errors=0,leaks=0,forest_dc=619/650,tropical_dc=588/650,tropical_props150m=1052,wc=0.12%,bc=2.74..4.40%,violations=0 |
| `S4.1.2` | `S4` | `4.1` | `blender-microdetail-artist` | `VERIFIED` | — | Upgrade Tropical Rainforest & Coastal Cliff (layered palms/banana/ferns/grass, mossy rocks, wet laterite mud puddles roughness<=0.12) | tests=257/257_PASS,TOTAL_LINES=261,errors=0,leaks=0,audit=4/4_PASS,violations=0,trop_props150m=1325..1343,trop_dc=596/300,coast_props150m=717..796,coast_dc=609/275,puddle_roughness=0.08,wc=0.12% |
| `S4.1.3` | `S4` | `4.1` | `blender-microdetail-artist` | `PENDING` | — | Deepen Forest Gravel, Autumn Highland, Alpine Tarmac & Savannah shoulder foliage, ruts, culverts, puddles & horizon ridges | — |
| `S4.1.4` | `S4` | `4.1` | `shader-compat-architect` | `PENDING` | — | Refine Desert Canyon, Nordic Snow, Volcanic Ash & Night Mountain splatmaps, 165-175m retroreflectors & 0.272 ambient floor | — |
| `S5.1.1` | `S5` | `5.1` | `perceptual-qa-auditor` | `PENDING` | — | Run full static, GLB, asset license, security, framework & >=247 headless test suite with spotless logs | — |
| `S5.1.2` | `S5` | `5.1` | `shader-compat-architect` | `PENDING` | — | Run CPU/streaming benchmarks & GPU profiling on Baseline (<=650 DC) and Desktop High (<=950 DC) | — |
| `S5.1.3` | `S5` | `5.1` | `perceptual-qa-auditor` | `PENDING` | — | Run 82-frame+ OpenGL 3.3 perceptual audit (0 violations) & before/after contact sheets | — |
| `S5.1.4` | `S5` | `5.1` | `perceptual-qa-auditor` | `PENDING` | — | Build Windows BOOT_OK exe, update walkthrough/CHANGELOG/TODO/BLOCKERS (external hardware honestly UNVERIFIED) | — |
