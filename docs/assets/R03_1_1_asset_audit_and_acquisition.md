# `R03.1.1` — Photogrammetry & PBR Asset Audit and Acquisition

**Date:** `2026-12-27`  
**Stage:** `STAGE R03` — Photogrammetry and PBR Materials  
**Manifest:** `game/assets/LICENSES.json` (`41 / 41` validated via `python scripts/validate_assets.py`)  
**Acquisition Script:** `scripts/fetch_r03_assets.py`

## 1. Pre-Existing Baseline Audit (`30` Assets)

- **7 PBR Texture Sets (1K, `CC0-1.0` Poly Haven):** `gravel` (`rocky_trail`), `tarmac` (`asphalt_02`), `mud` (`brown_mud_leaves_01`), `snow` (`snow_02`), `grass` (`leafy_grass`), `rock` (`aerial_rocks_02`), `bark` (`pine_bark`).
- **3 HDRI Skies (2K, `CC0-1.0` Poly Haven):** `day_clear.hdr` (`mud_road_puresky`), `dusk_mountain.hdr` (`lilienstein`), `overcast_rain.hdr` (`overcast_soil_puresky`).
- **6 Utility Textures (`PROPRIETARY-OWNED`):** `dust_puff.png`, `skid_mark.png`, `rain_streak.png`, `tyre_tread_albedo.png`, `tyre_tread_normal.png`, `pine_foliage_albedo.png`.
- **Gaps Identified:**
  1. Missing `sand` PBR texture set required by `R03.2.2`.
  2. Zero external 3D photogrammetry `.gltf`/`.glb` environment meshes (`ISS-004`).

## 2. Newly Acquired Verified `CC0-1.0` Assets (`+11` Registered Files → `41` Total)

| Asset | Source (CC0-1.0) | Local Path | Size | Optimization Flag for `R03.1.2` |
| :--- | :--- | :--- | :---: | :--- |
| `aerial_sand` (Albedo/Normal/ORM, 1K) | https://polyhaven.com/a/aerial_sand | `game/assets/textures/pbr/sand/` | `4.4 MB` total (3× PNG) | Ready for `R03.2.2` Desert Canyon material |
| `fern_02` (1K glTF + `.bin` + 3 textures) | https://polyhaven.com/a/fern_02 | `game/assets/models/photogrammetry/fern_02/` | `172 KB` `.bin` | Lightweight — ready for Godot import & MultiMesh |
| `coast_rocks_01` (1K glTF + `.bin` + 3 textures) | https://polyhaven.com/a/coast_rocks_01 | `game/assets/models/photogrammetry/coast_rocks_01/` | **`18.4 MB` `.bin`** | **Must optimize/decimate in `R03.1.2`** before runtime wiring |

## 3. License Compliance

- Every asset under `game/assets/` is registered in `game/assets/LICENSES.json` with an approved license (`CC0-1.0` or `PROPRIETARY-OWNED`) and verified source URL.
- `scripts/validate_assets.py`: **`41 / 41 PASS`**.
- Note: `.bin` sidecar files are referenced directly by the `.gltf` descriptors (tracked alongside `.gltf` + texture entries in `LICENSES.json`).
