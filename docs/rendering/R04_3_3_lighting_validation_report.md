# STAGE R04 — Advanced Lighting & Atmosphere Validation Report (`R04.3.3`)

**Date:** 2026-12-27  
**Engine:** Godot `4.7.2-stable`  
**Renderer Verified Locally:** Windows x86_64 (`opengl3` Compatibility GPU captures + headless test suite)

## Summary of Completed Subphases (`STAGE R04`)
| Subphase | Deliverable | Verification |
|---|---|---|
| `R04.1.1` | Replaced storm-grey day HDRI with CC0 `kloofendal_48d_partly_cloudy_puresky` (`2K HDR`) + sky-matched ambient floor | `41/41` assets, `89/89` tests |
| `R04.1.2` | Matched `DirectionalLight3D` color, energy, shadow opacity, angular distance, and specular to solar elevation & cloud cover | `test_sunlight_matches_sky_conditions` |
| `R04.1.3` | Dynamic ACES auto-exposure (`0.94` clear → `1.34` twilight), contrast/saturation grading, matte vinyl roof plate fix | Dusk `mean_luma 0.021 → 0.086` |
| `R04.2.1` | Front-loaded 4-split PSSM cascades (`0.09/0.24/0.52`), `fade_start = 0.82`, `pancake_size = 24.0`, runtime shadow atlas scaling | `90/90` tests |
| `R04.2.2` | Tuned SSAO parameters + cross-platform height-synced `ContactShadowQuad` (`64×64` cached alpha footprint) | `90/90` tests + `1280×720` inspection |
| `R04.2.3` | Tier-scaled `sky.radiance_size` (`128/256/512`), `ULTRA` SSR calibration, shared `ReflectionProbe` helper (`garage_menu`, `rally_stage`) | `91/91` tests + `1280×720` inspection |
| `R04.3.1` | Cross-platform `dynamic_rally_sky.gdshader` blending HDRI panoramas with Rayleigh zenith lift, horizon haze, and 4-octave FBM clouds | `92/92` tests + `1280×720` inspection |
| `R04.3.2` | Cross-renderer exponential distance fog alongside volumetric fog, height mist, aerial perspective, and cloud-occluded sun disc | `93/93` tests + `1280×720` inspection |
| `R04.3.3` | 24-cell time (`00:00/06:00/12:00/18:00`) × weather (`CLEAR/OVERCAST/LIGHT_RAIN/HEAVY_RAIN/SNOWFALL/DENSE_FOG`) matrix validation | `94/94` tests + `41/41` assets |

## Verified Test & Visual Metrics
- **Automated Test Suite:** `94 passed, 0 failed` (`0` script errors, `0` leaks).
- **Asset License Audit:** `41 / 41` files and manifest entries valid in `game/assets/LICENSES.json`.
- **Visual Baselines (`1280×720`, `docs/visual_baselines/`):**
  - `rally_stage_day_clear.png`: `mean_luma = 0.415`, `luma_range = 1.000`
  - `rally_stage_dusk_rain.png`: `mean_luma = 0.126`, `luma_range = 1.000`
  - `proving_ground.png`: `mean_luma = 0.528`, `luma_range = 0.895`

## Remaining Non-Blocking Notes
- Runtime verification on **Vulkan Forward+**, **Linux**, **Android**, **iOS**, and **macOS** remains tracked under `ISS-007` (`STAGE R14`).
- `1K` photogrammetry texture peak memory (`+28.87 MB` from `STAGE R03`) remains scheduled for `STAGE R13` optimization.
- Starter FWD gravel launch acceleration (`ISS-008`) is next up in **`STAGE R05`**.
