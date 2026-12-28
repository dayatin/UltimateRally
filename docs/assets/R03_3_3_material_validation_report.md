# STAGE R03 Validation Report — `R03.3.3`

**Date:** `2026-12-27`  
**Stage:** `STAGE R03` — Photogrammetry and PBR Materials (`R03.1.1` – `R03.3.3`)  
**Platform Verified:** Windows 11 x86_64 · Intel Core Ultra 5 225H · Intel Arc 130T GPU (8 GB, Driver `32.0.101.8132`) · Godot `4.7.2-stable` (OpenGL3 Compatibility for windowed captures)

## 1. Deliverables Verified Across `STAGE R03`

- **Asset Pipeline (`R03.1`):** Audited 30 baseline assets, acquired `CC0-1.0` Poly Haven `aerial_sand` (1K PBR), `fern_02_1k.gltf` (`172 KB`), and replaced bloated `19.3 MB` / `680K`-tri `coast_rocks_01` with compact `458 KB` / `14.8K`-tri `rock_07_1k.gltf` (`42×` smaller). Normalized scale/pivots and wired into runtime `MultiMesh` scatter (`ISS-004` resolved).
- **Terrain Materials (`R03.2`):** Unified `PbrMaterialFactory.create_surface_pbr_material()` across all 8 surfaces (`gravel`, `dirt`, `mud`, `asphalt`, `snow`, `rock`, `grass`, `sand`) with full albedo/normal/ORM calibration; switched Desert Canyon to real `sand` distinct from cliff `rock`; upgraded `pbr_terrain.gdshader` to locked dual-scale anti-tiling across albedo/normal/ORM, height/AO + noise-modulated splat edges, and altitude scree blending.
- **Material Quality (`R03.3`):** Distance-aware normal relief (`1.42` close → `0.62` far), micro-height crevice AO darkening (`AO_LIGHT_AFFECT = 0.42`), biome-calibrated roughness uniforms, triplanar cliff/gully rock UV projection (eliminating vertical stretching), and prime non-integer anti-tiling ratios (`0.57`/`0.63`/`0.61`).

## 2. Automated Verification

| Check | Result |
| :--- | :--- |
| Full Automated Test Suite (`python scripts/run_tests.py`) | **89 / 89 PASS**, 0 failed, 0 warnings / 0 leaks |
| Asset & License Manifest (`python scripts/validate_assets.py`) | **41 / 41 PASS** (`game/assets/LICENSES.json`) |

## 3. Performance Benchmark Comparison (`R02.4.3` vs `R03.3.3`)

| Metric | `R02.4.3` Baseline | `R03.3.3` Measured | Delta |
| :--- | :---: | :---: | :---: |
| Physics step mean | `65.0 µs` | `64.9 µs` | `-0.1 µs` |
| Physics step p95 / p99 | `91.0 / 195.0 µs` | `88.0 / 167.0 µs` | Improved |
| Chunk generation mean | `3.98 ms` | `4.26 ms` | `+0.28 ms` (`FernsMMI` + `rock_07`) |
| Chunk generation p95 | `4.61 ms` | `4.93 ms` | Offloaded to worker threads |
| 25 km soak memory delta | `0.24 MB` | `0.37 MB` | Bounded (7 active chunks, 248 reuses) |
| Static memory peak | `92.72 MB` | `121.59 MB` | `+28.87 MB` (new 1K photogrammetry sets; revisit in `STAGE R13`) |

## 4. Visual Lighting-Condition Review (`1280×720`, OpenGL3 GPU)

| Capture | Mean Luma | Luma Range | Notes |
| :--- | :---: | :---: | :--- |
| `rally_stage_day_clear.png` | `0.448` | `1.000` | Crisp tactile gravel & crevice AO, ragged stone-to-grass splat edges, zero vertical cliff UV stretch, alpha-cutout `fern_02`, embedded `rock_07` boulders |
| `rally_stage_dusk_rain.png` | `0.021` | `1.000` | Wet gravel specular response under headlights with luminous orange-amber bollards. *(Very dark ambient fill & roof-decal specular hotspot queued for **`STAGE R04`**.)* |
| `proving_ground.png` | `0.472` | `0.849` | Sharp ORM-calibrated asphalt aggregate & crack detail, clean shadow contact |
