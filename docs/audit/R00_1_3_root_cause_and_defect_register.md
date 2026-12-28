# Ultimate Rally: Infinite Horizons — Root-Cause Analysis & Prioritized Defect Register (`R00.1.3`)

**Subphase:** `R00.1.3` — Root-Cause Analysis and Prioritized Defect Register  
**Date:** 2026-12-27  
**Lead Agent:** `AGENT 01: ORCHESTRATOR` (reviewed by `AGENT 02: ARCHITECT`, `AGENT 15: INDEPENDENT REVIEWER`)

---

## 1. Confirmed Root Causes vs. Hypotheses

| ID | Defect | Classification | Confirmed Root Cause | Evidence |
| :--- | :--- | :---: | :--- | :--- |
| **ISS-001** | Vehicle falling through terrain (`P0-CRITICAL`) | **CONFIRMED** | (1) Pre-fix build had inverted CCW `collision_faces` on `ConcavePolygonShape3D` (`backface_collision = false`), causing physics rays & rigidbodies to pass straight through the roadbed. (2) Current HEAD fixes winding order, **but** still leaves `backface_collision = false`, lacks a below-terrain recovery guard, and lacks high-speed multi-chunk jump/seam containment tests. | User screenshot `media_1798380930706_3da5750b.jpg`; `terrain_chunk_data.gd`; `R00.1.2` 600-tick probe (`fell_below = 0` at 45 km/h) |
| **ISS-008** | Sluggish WRC acceleration: `0–45 km/h` in `5.0 s` (`P1-HIGH`) | **CONFIRMED** | Measured empirically during `R00.1.2` 600-tick live driving probe (`throttle = 0.85` on gravel reached only `45.0 km/h` at `t = 5.0 s`). Likely root cause (*hypothesis to verify in `R00.2.2` / `R05.1.1`*): `DrivetrainModel` gear/torque scaling or `TyreModel` longitudinal slip-force capping on gravel (`mu ~ 0.65`) limits peak launch traction to `~2.5 m/s²`. | `R00.1.2` probe output (`T=599 spd=45.0kmh`) |
| **ISS-005** | `3` ObjectDB instances leaked at scene exit (`P2-MEDIUM`) | **CONFIRMED** | Non-RefCounted Godot `Object`/`Node` instances (likely temporary `PhysicsRayQueryParameters3D` or detached UI/rig child objects) not freed on `rally_stage.tscn` `queue_free()`. | `R00.1.1` & `R00.1.2` headless probe stderr |
| **ISS-002** | Procedural vehicle loft vs. AAA rally car (`P1-HIGH`) | **CONFIRMED** | `RallyCarMeshBuilder` constructs an 11-station lofted `ArrayMesh` rather than importing a licensed multi-part `.glb` rally vehicle with panel seams, recessed light buckets, interior cockpit/driver, and LODs. | `rally_car_mesh_builder.gd`, `LICENSES.json` (`0` `.glb` files) |
| **ISS-003** | Single-layer FBM terrain ribbon without banking/erosion (`P1-HIGH`) | **CONFIRMED** | `TerrainChunkBuilder` uses a 19-column ribbon (`±76 m`) with 1-layer Simplex FBM, zero corner super-elevation/banking, no hydraulic erosion gullies, and no distant mountain range backdrop. | `terrain_chunk_builder.gd`, `road_spline_generator.gd` |
| **ISS-004** | Zero external 3D photogrammetry `.glb` environment meshes (`P1-HIGH`) | **CONFIRMED** | All `30` licensed assets are 2D textures/HDRIs; trees, rocks, shrubs, and roadside markers are generated procedurally in `EnvironmentPropMeshBuilder`. | `game/assets/LICENSES.json` |
| **ISS-006** | Multiplayer & online systems unimplemented (`P2-MEDIUM`) | **CONFIRMED** | No networking, session manager, state sync, or online leaderboard modules exist in `game/src/`. | Repository inventory (`R00.1.1`) |
| **ISS-007** | Non-Windows target runtimes unverified (`P2-MEDIUM`) | **CONFIRMED** | Only Windows x86_64 has been runtime-tested locally; Linux/macOS were exported without native GPU execution; Android/iOS require containerized SDK / macOS+Xcode. | `R00.1.1` host environment audit |

---

## 2. Prioritized Execution Queue (Remediation Order)

1. **P0 — Immediate Stability Gate (`PHASE R00.2` & `PHASE R00.3`):**
   - `R00.2.1`: Enable `ConcavePolygonShape3D.backface_collision = true`, add terrain collision safety margin & automatic below-terrain respawn/recovery guard in `rally_stage.gd` / `RallyVehicleBody`, and fix the `3` ObjectDB exit leaks (`ISS-001`, `ISS-005`).
   - `R00.2.2`: Validate & calibrate spawn height, suspension raycast start offset (inside chassis to prevent ground-poke tunneling), and verify launch/drivetrain responsiveness (`ISS-001`, `ISS-008`).
   - `R00.2.3`: Validate multi-chunk high-speed driving, jump landing, and chunk-seam collision alignment across `> 300 m` with automated regression assertions.
   - `R00.3.1`–`R00.3.3`: Finalize updated governance contracts, skills/workflows, and lock in the green stability regression baseline.
2. **P1 — Core AAA Visual & Driving Reconstruction (`STAGE R01` – `STAGE R08`):**
   - Vehicle reconstruction (`R01`), Terrain/Road/Banking/Erosion (`R02`), Photogrammetry & PBR (`R03`), Lighting & Atmosphere (`R04`), Physics calibration (`R05`), Animations (`R06`), Dynamic Weather & VFX (`R07`), Cinematic Camera & Post-FX (`R08`).
3. **P2 — Endless Streaming, Gameplay Modes, UI/Audio & Online (`STAGE R09` – `STAGE R12`):**
   - Endless streaming hardening (`R09`), AI & Modes (`R10`), UI/Audio (`R11`), Multiplayer (`R12`).
4. **P3 — Performance, Cross-Platform & Final Release (`STAGE R13` – `STAGE R15`):**
   - Profiling/Optimization (`R13`), 5-platform verification (`R14`), Final QA & Release (`R15`).
