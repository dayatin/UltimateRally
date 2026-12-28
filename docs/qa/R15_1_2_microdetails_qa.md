# R15.1.2 — Vehicle & Environmental Microdetails QA

- **Date:** 2026-12-28
- **Basis:** High-resolution (`1280×720`) inspection of `R15.1.1` captures (`rally_stage_day_clear.png`, `rally_stage_dusk_rain.png`, `proving_ground.png`) plus `174/174` automated rig/prop/photogrammetry tests.

## Vehicle Microdetails — PASS

- Rear wing & side endplates, dual exhaust tips, central diffuser/rain light, `UR-07` license plate, taillight clusters, roof intake/number panel, antenna, side mirrors, tinted rear glass, grounded contact shadow.
- Automated rig checks verified: `test_vehicle_dimensions_and_wheel_alignment`, `test_cockpit_interior_and_driver_animations`, `test_indicators_rain_fog_and_emergency_brake_lights`, `test_exhaust_backfire_and_engine_vibration`, `test_damage_tilt_clearcoat_wear_and_repair`.

## Environmental Microdetails — PASS

- Photogrammetry fern (`fern_02`) & rock (`rock_07`) scatter, layered pine trees, reflective roadside bollards, gravel PBR roadbed transitioning to grass shoulders, ridged outer hillsides, atmospheric mountain haze, dusk rain streaks & wet specular response.
- Automated checks verified: `test_prop_roadbed_clearance_guarantee`, `test_gltf_photogrammetry_scale_orientation_and_materials`, `test_lod_chain_scaling_and_visibility_ranges`.

## Minor Cosmetic Observation (Non-Blocking)

- In `proving_ground.png`, the minimap corner badge displays `"GRAVEL"` as its default label while driving on the tarmac proving ground.
