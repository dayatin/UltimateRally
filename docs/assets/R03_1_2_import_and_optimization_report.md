# `R03.1.2` — Asset Import & Optimization Report

**Date:** `2026-12-27`  
**Stage:** `STAGE R03` — Photogrammetry and PBR Materials  
**Engine Import:** Godot `4.7.2-stable --headless --import --quit` (**11 / 11 new assets imported, 0 errors**)

## 1. Optimization Action Taken

Inspecting `coast_rocks_01_1k.gltf` revealed a **`348,785` vertex / `679,936` triangle** cliffside slab (`19.3 MB` `.bin`, `59.5 m × 42.5 m`), which exceeds real-time mobile/MultiMesh budgets. It was removed and replaced with **`rock_07_1k.gltf`** (`CC0-1.0` Poly Haven):

| Metric | Removed `coast_rocks_01` | Optimized `rock_07` | Reduction |
| :--- | :---: | :---: | :---: |
| `.bin` Payload | `19.3 MB` | **`458 KB`** | **`42×` smaller** |
| Vertices | `348,785` | **`7,914`** | **`44×` fewer** |
| Triangles | `679,936` | **`14,844`** | **`46×` fewer** |

## 2. Verified Import Inventory & Native Bounds (Inputs for `R03.1.3`)

| Asset Path | Native Bounds (m) | Geometry | Status |
| :--- | :--- | :--- | :--- |
| `res://assets/models/photogrammetry/rock_07/rock_07_1k.gltf` | `0.17 × 0.14 × 0.32` | `1` mesh, `7,914` verts, `14,844` tris (`458 KB` `.bin`) | Imported cleanly (`arm`, `diff`, `nor_gl` 1K JPG) |
| `res://assets/models/photogrammetry/fern_02/fern_02_1k.gltf` | `~0.5–0.9 m` per clump | `4` sub-meshes (`fern_02_a..d`), `544–1,660` verts (`172 KB` `.bin`) | Imported cleanly (`MASK` alpha cutout + `arm`, `diff`, `nor_gl`) |
| `res://assets/textures/pbr/sand/sand_{albedo,normal,orm}.png` | `1024×1024` | 3× PNG (`4.4 MB` total) | Imported cleanly for `R03.2.2` Desert Canyon |

**Scale Calibration Notes for `R03.1.3`:**
- `rock_07`: scale `~6.0–8.5×` for trail boulders (`~1.2–2.2 m`) or `~0.8–1.5×` for roadside loose stones.
- `fern_02_a..d`: scale `~1.8–2.6×` for lush forest verge undergrowth clumps; ground anchor offset `-0.03 m`.

## 3. Manifest Validation

- `python scripts/validate_assets.py`: **`41 / 41 PASS`** (`game/assets/LICENSES.json`).
