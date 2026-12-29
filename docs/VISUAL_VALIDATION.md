# Visual Validation Report — Urban Cities Reconstruction (S10.2)

**Renderer:** Godot `4.7.2-stable`, `gl_compatibility` OpenGL 3.3.0, **Intel(R) Arc(TM) 130T GPU (8GB)**, `1280×720`  
**Captured By:** `scripts/capture_city_screenshots.gd`

## Before vs. After Evidence

| City | Before (User Screenshots) | After (Real Rendered Captures) | Status |
| :--- | :--- | :--- | :--- |
| **New York City** | `media_1798534545450_31e7cd0f.jpg`: Brownstone & glass tower floating ~2–3 m; giant pine trees, driftwood logs, dark boulders, white rally bollards, grey mountains; `LAP 1/1`; stippled facade noise. | [new_york_city_gp.png](file:///h:/rally/docs/visual_checks/new_york_city_gp.png): Zero floating buildings (5-pt seating + 6 m foundation plinth + `StaticBody3D` collider); zero pine trees/logs/boulders/bollards/mountains; crisp double-yellow lane lines & concrete curbs; 3-row Manhattan skyline; clean curtain-wall glass; `LAP 1/3`. | `VERIFIED` |
| **Desert City** | `media_1798534905127_b299b24f.jpg`: Conifer pine trees & dark wet boulders on sand; blown-out sky overexposure; 3 boxy untextured towers; `LAP 1/1`. | [desert_city_mirage.png](file:///h:/rally/docs/visual_checks/desert_city_mirage.png): Zero pine trees/dark boulders; balanced daylight exposure (`-0.14`); reflective blue curtain-wall glass towers + turquoise-domed sandstone souks & windtowers; white boulevard dashes & sandstone curbs; 3-row skyline; `LAP 1/3`. | `VERIFIED` |
| **Russian City** | `media_1798534946687_f6816e18.jpg`: Severe white/grey stippled Moiré noise on Sister Towers; flat pastel boxes; driftwood logs & bollards; `LAP 1/1`. | [russian_city_winter_gp.png](file:///h:/rally/docs/visual_checks/russian_city_winter_gp.png): Zero Moiré noise; crisp Sister Towers w/ metallic gold spires; crimson & cobalt-domed cathedrals; cream/mint neoclassical colonnades; white winter lane lines & concrete curbs; silver birch avenue trees; 3-row skyline; `LAP 1/3`. | `VERIFIED` |

## Multi-Point Mid-Avenue Captures (`~260 m` Down-Course)
- **New York City Mid-Avenue:** [new_york_city_gp_mid.png](file:///h:/rally/docs/visual_checks/new_york_city_gp_mid.png) — Double-yellow lanes, brick brownstones, blue curtain-wall glass towers, Art Deco skyline, leafy Blender maple trees, concrete curbs, zero floating geometry.
- **Desert City Mid-Avenue:** [desert_city_mirage_mid.png](file:///h:/rally/docs/visual_checks/desert_city_mirage_mid.png) — Arching multi-frond Blender date palms, cantilevered traffic lights, sandstone curbs, shaded souks & reflective spires, balanced golden daylight.
- **Russian City Mid-Avenue:** [russian_city_winter_gp_mid.png](file:///h:/rally/docs/visual_checks/russian_city_winter_gp_mid.png) — Twin-trunk frosted silver birches, golden-spired Sister Towers (0 Moiré noise), neoclassical colonnades, crimson cathedrals, snowy curbs.

## Honest Visual Polish Backlog (Caught by Live Inspection)
- **Fixed in Cycle 4:** Replaced boxy `UrbanParkedTraffic` rectangles with real CC0 Kenney parked sedan/SUV GLB models (`prop_parked_sedan_01`, `prop_parked_suv_01`) and verified clean mid-avenue views in all 3 cities.
- Ambient moving cross-traffic & walking pedestrian limb animations remain unimplemented beyond static/instanced sidewalk crowds and animated green/amber/red traffic signals.
