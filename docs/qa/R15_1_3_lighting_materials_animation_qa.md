# R15.1.3 — Lighting, Materials & Animation Quality QA

- **Date:** 2026-12-28
- **Status:** **PASS**

## Lighting & Sky — PASS

- HDRI-backed dynamic sky (`day_clear.hdr`, `dusk_mountain.hdr`, `overcast_rain.hdr`) with ACES Filmic tonemapping, calibrated color grading, distance haze, and dynamic headlight/taillight activation at dusk/rain.
- `R14.3.3` renderer gating verified zero OpenGL3 Compatibility fallback warnings (`high`/`ultra`) while preserving `Forward+` and `Mobile` feature paths.
- Visual luma stability confirmed in `R15.1.1`: `day_clear = 0.442`, `dusk_rain = 0.150`, `proving_ground = 0.534`.

## PBR Materials — PASS

- All 8 terrain/road surface material sets (`gravel`, `dirt`, `mud`, `asphalt`, `snow`, `rock`, `grass`, `sand`) bind albedo, normal, AO, and roughness maps with physical roughness ordering and luminance clamping.
- Hero vehicle clearcoat paint reacts properly to sky IBL and rain wetness.

## Animation Quality — PASS

- Verified via `174/174` automated suite:
  - `test_vehicle_rig_animation.gd` (`11/11` PASS): wheel/suspension/steering sync, cockpit interior & driver hands, body roll/pitch/squat, wipers/lights/indicators, exhaust backfire, engine vibration, damage tilt/wear.
  - `test_cinematic_cameras.gd` (`9/9` PASS): chase/cockpit/hood/bumper/wide/drone cameras, framerate-independent smoothing, terrain clearance guard, boost FOV punch.
