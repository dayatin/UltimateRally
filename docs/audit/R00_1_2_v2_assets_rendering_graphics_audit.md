# R00.1.2 — Assets, Rendering & Graphics Audit (AAA Overhaul `R00`–`R16`)

- **Date:** 2026-12-28
- **Scope:** `STAGE R00` / `PHASE R00.1` / `SUBPHASE R00.1.2` — Audit assets, rendering, and graphics
- **Evidence Source:** Direct disk inspection of `game/assets/`, `game/src/rendering/`, `game/src/vehicles/rally_car_mesh_builder.gd`, and `game/src/rendering/shaders/pbr_terrain.gdshader`.

## 1. Asset Inventory (`43` files, `41/41` CC0-validated in `LICENSES.json`)

| Category | Verified Assets on Disk | Gap vs. AAA Target |
|---|---|---|
| HDRI Skies (`3`) | `day_clear.hdr` (`5.3 MB`), `dusk_mountain.hdr` (`6.8 MB`), `overcast_rain.hdr` (`4.5 MB`) | Missing desert/golden-hour, arctic overcast, volcanic smoke, coastal mist, autumn highland, and night/starry HDRIs (`R06.1.1`, `R10`). |
| Photogrammetry `.gltf` (`2`) | `fern_02_1k.gltf` (`172 KB` bin), `rock_07_1k.gltf` (`458 KB` bin) | Insufficient biome variety — only 1 rock and 1 fern mesh across all biomes; no scanned boulders, logs, cliffs, shrubs, cacti, volcanic basalt, or palm/tropical ferns (`R03.1.1`, `R05`). |
| PBR Surface Sets (`8`) | `bark`, `grass`, `gravel`, `mud`, `rock`, `sand`, `snow`, `tarmac` (`albedo`, `normal`, `orm` PNGs; `~1–2.6 MB` each) | Missing volcanic ash/basalt, wet moss, autumn leaf litter, coastal wet cliff, and red canyon sandstone (`R03.2`, `R10`). |
| Props (`1`) | `pine_foliage_albedo.png` (`111 KB`) | Single conifer foliage texture across entire game — no deciduous, autumn, birch, palm, acacia, or dead-wood species (`R05.1.1`). |
| Vehicle Textures (`2`) | `tyre_tread_albedo.png`, `tyre_tread_normal.png` | No tyre sidewall lettering, brake disc/rotor texture, carbon fiber weave, livery decals, or wear/rust/mud masks (`R02.2`). |
| VFX Textures (`3`) | `dust_puff.png`, `rain_streak.png`, `skid_mark.png` | No multi-frame animated smoke flipbook, water splash sprite, or loose stone/debris texture set (`R08`). |
| Audio | **0 audio files** on disk (synthesized procedurally in `VehicleAudioSynthesizer`) | No recorded engine/turbo/gravel/rain/ambient samples (`R12.3`). |

## 2. Rendering Pipeline & Shader Audit (`game/src/rendering/`)

- **Shaders (`4`):** `pbr_terrain.gdshader`, `dynamic_rally_sky.gdshader`, `foliage_wind.gdshader`, `speed_motion_blur.gdshader`.
- **`pbr_terrain.gdshader` Gaps:**
  - Uses dual-scale UV rotation (`rot_uv`) + macro value noise + triplanar rock projection, **but** lacks true stochastic/hex-tiling breakup, micro-pebble close-up detail normal layer, parallax/displacement depth, geological strata banding on cliffs, and wetness puddle masking (`R03.2.3`, `R03.3`, `R04.1.3`).
- **Vehicle Geometry (`rally_car_mesh_builder.gd`, `941` lines):**
  - Procedural 29-station Catmull-Rom lofted shell. Despite wheel-arch cutouts and flares, rear fascia, spoilers, panel gaps, mirrors, wiper blades, interior dash, and suspension geometry remain visibly simpler than high-poly licensed rally assets (`R02.1`).
- **VFX (`surface_vfx_controller.gd`, `492` lines):**
  - Has `GPUParticles3D` wheel dust/gravel/spray/smoke/weather emitters + `SkidMarkPool(1200)`, **but** gravel chips read as small boxy solids in screenshots and dust lacks true 3D sunlit volumetric smoke scattering (`R08.1.2`, `R08.2.1`).
- **Shadows & Lighting:**
  - `LightingAndQualityManager` cleanly configures ACES Filmic, color grading, and `gl_compatibility` warning gating, **but** distant `HorizonMountainRing` is smooth/untextured and lacks geological rock faces & crisp atmospheric perspective layering (`R04.1.3`, `R06.3`).
  - `Forward+` Vulkan crashes windowed runs on this host's Intel Arc driver `32.0.101.8132`, so local captures use OpenGL3 Compatibility (limiting `volumetric_fog`, `screen_space_aa`, and `TAA` locally).

## 3. Next Permitted Action

Awaiting explicit user approval before activating **`STAGE R00 / PHASE R00.1 / SUBPHASE R00.1.3 — Audit gameplay, physics, and track selection`**.
