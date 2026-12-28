# Ultimate Rally: Infinite Horizons — Revised Audit (`STAGE R00 / R00.1.1`)

**Subphase:** `R00.1.1` — Repository, Engine, Architecture, and Asset Audit  
**Date:** 2026-12-27  
**Auditors:** `AGENT 02: ARCHITECT`, `AGENT 01: ORCHESTRATOR`, `AGENT 11: QA ENGINEER`

---

## 1. Repository & Codebase Inventory (Verified from Disk)

- **Godot Scripts (`.gd`):** `100` strictly typed GDScript files (`untyped_declaration=2` error-enforced in `game/project.godot`).
- **Scenes (`.tscn`):** `6` (`boot.tscn`, `main_menu.tscn`, `career_menu.tscn`, `garage_menu.tscn`, `proving_ground.tscn`, `rally_stage.tscn`).
- **Shaders (`.gdshader`):** `1` (`game/src/rendering/shaders/pbr_terrain.gdshader`).
- **Assets (`game/assets/`):** `30` files (`21` 1K Poly Haven CC0-1.0 PBR texture maps across 7 materials, `3` 2K Poly Haven CC0-1.0 `.hdr` sky panoramas, `6` generated utility textures for dust/skids/rain/tyre-tread/pine-foliage). **Zero** external `.glb`/`.gltf` 3D mesh assets exist yet.
- **Automated Tests (`game/tests/`):** `24` unit test suites + `4` integration test suites (`76` total test cases).
- **Automation & Containers:** `10` Python scripts under `scripts/`, `3` Podman Containerfiles under `containers/` (`asset-tools`, `android-builder`, `linux-runner`), CI workflow `.github/workflows/ci-release.yml`.

---

## 2. Engine & Configuration Audit (`game/project.godot`)

- **Engine Binary:** Godot `4.7.2-stable` official (`4.7.2.stable.official.ed1daf0bf`) installed at `C:\Users\dayan\AppData\Local\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe`.
- **Rendering:** `forward_plus` (desktop), `mobile` (mobile), `ETC2/ASTC` + `S3TC/BPTC` VRAM compression enabled; landscape-first `1920×1080` (`canvas_items` + `expand`, `handheld/orientation=0`).
- **Physics:** Fixed `120 Hz` (`physics_ticks_per_second=120`, `max_physics_steps_per_frame=8`).
- **Autoloads:** `WorldOrigin` (`world_origin_controller.gd`), `RallyInput` (`input_manager.gd`).

---

## 3. Architecture & Runtime Findings (Read-Only Diagnostic)

### Critical Observation — Vehicle Falling Through Terrain (`ISS-001`)
- The user-provided screenshot (`media_1798380930706_3da5750b.jpg`) showed the vehicle falling below the terrain at `125 km/h` (`00:43.4`, `POS 1/1`, old `BoxMesh` vehicle & old `ProgressBar` HUD) — captured from an earlier build where `TerrainChunkBuilder` emitted inverted CCW `collision_faces` on a single-sided `ConcavePolygonShape3D`.
- A read-only 240-tick headless probe on current HEAD (`rally_stage.tscn`) confirmed:
  - `F=0`: `player_y = 0.899 m`, `spline_y = 0.000 m`, `grounded = 0`
  - `F=30`: `player_y = 0.640 m`, `grounded = 4/4`
  - `F=239`: `player_y = 0.666 m`, `grounded = 4/4`, `ai0_y = 0.654 m`
- **Remaining P0 Stability Gaps (deferred to `R00.2.1`–`R00.2.3`):**
  1. `TerrainChunkData.build_collision_shape()` leaves `ConcavePolygonShape3D.backface_collision = false`, leaving thin single-sided terrain vulnerable to tunneling during high-speed impacts, jumps, or chunk-boundary transitions.
  2. No automatic out-of-bounds / below-terrain respawn recovery guard exists in `rally_stage.gd` or `RallyVehicleBody`.
  3. Headless probe logged `WARNING: 3 ObjectDB instances were leaked at exit` (`ISS-005`).

### Subsystem Readiness vs. Revised AAA Roadmap (`STAGE R00` – `STAGE R15`)

| Stage | Current State | Reconciled Status | Key Gap |
| :--- | :--- | :---: | :--- |
| **R00** Audit & Stability | Audit `R00.1.1` done; spawn settles at rest | `R00.1.1 COMPLETED`, `R00.2.* REOPENED` | Need `backface_collision`, fall-through recovery & multi-chunk driving test |
| **R01** Realistic Rally Vehicle | Procedural 11-station lofted `ArrayMesh` | `REOPENED` / `NOT_STARTED` | No licensed AAA `.glb` car asset, recessed lights, cockpit interior, or LODs |
| **R02** Terrain & Rally Roads | 19-col ribbon (`±76 m`), 1-layer FBM | `REOPENED` / `NOT_STARTED` | No ridged mountain ranges, erosion/gullies, banked turns, or guardrails |
| **R03** Photogrammetry & PBR | 30 licensed textures/HDRIs (`LICENSES.json` PASS) | `REOPENED` | 0 external 3D photogrammetry `.glb` meshes; UV/texel density audit pending |
| **R04** Lighting & Atmosphere | 3 Poly Haven `.hdr` skies + ACES + shadows | `REOPENED` | Needs reflection probes, sky/cloud scattering, and full time/weather validation |
| **R05** Vehicle Physics | 120 Hz Pacejka + AWD/RWD/FWD + suspension | `REOPENED` | Needs ABS/TC assists, weight-transfer & jump/slope validation |
| **R06** Animations | Wheels, steer, wipers, lights, tilt damage | `REOPENED` / `NOT_STARTED` | Missing driver/interior animation, exhaust/engine vibration, wind vegetation |
| **R07** Weather & Particles | Billboard dust, skid decals, rain/snow particles | `REOPENED` / `NOT_STARTED` | Needs mud splashes/water spray, volumetric smoke, dust storms |
| **R08** Cinematic Camera | 6 camera modes + FOV + shake | `REOPENED` / `NOT_STARTED` | Needs terrain collision avoidance & motion blur |
| **R09** Endless Streaming | 25 km soak verified (`0.16 MB` delta) | `REOPENED` / `NOT_STARTED` | Needs seamless biome blending & extended live driving containment check |
| **R10** AI & Gameplay | 3 live AI cars, Career Menu, Ghost, Garage | `REOPENED` / `NOT_STARTED` | Missing Free Roam, Drift, Hill Climb modes & achievements |
| **R11** UI/UX & Audio | Arc tachometer, minimap, pause menu, live synth | `REOPENED` / `NOT_STARTED` | Missing audio/control settings tabs & spoken co-driver voice clips |
| **R12** Multiplayer & Online | None | `NOT_STARTED` | 0% implemented |
| **R13** Performance | CPU/soak benchmarked (`60.1 µs` physics) | `REOPENED` / `NOT_STARTED` | GPU profiler pass & adaptive resolution pending |
| **R14** Cross-Platform | Windows verified; Linux/macOS exported | `NOT_STARTED` / `REOPENED` | Android/iOS/Linux/macOS target runtime validation pending |
| **R15** Final QA & Release | Previous `v0.1.0-alpha` built | `NOT_STARTED` | Full revised roadmap sign-off pending |

---

## 4. Governance & Tracking Reconciliation

All 6 required persistent tracking files have been created and synchronized under `state/`:
- `state/project-progress.json` (`165` subphases across `16` stages `R00`–`R15`)
- `state/active-subphase.json` (strictly single active subphase: `R00.1.1`)
- `state/approval-history.json` (preserves historical track approvals + `R00.1.1` pending)
- `state/budget-tracking.json` (calibrated complexity ranges & `R00.1.1` record)
- `state/known-issues.json` (`ISS-001` through `ISS-007`)
- `state/validation-results.json` (verified `R00.1.1` command outputs)
