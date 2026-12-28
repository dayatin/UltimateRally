# Ultimate Rally: Infinite Horizons — Runtime Diagnostics & Screenshot Gap Analysis (`R00.1.2`)

**Subphase:** `R00.1.2` — Runtime Diagnostics and Screenshot Gap Analysis  
**Date:** 2026-12-27  
**Lead Agent:** `AGENT 11: QA ENGINEER` (assisted by `AGENT 04: PHYSICS ENGINEER`, `AGENT 05: GRAPHICS ENGINEER`)

---

## 1. Live Runtime Driving & Collision Telemetry (600 Ticks / 5.0 s at 120 Hz)

Executed via read-only headless probe (`rally_stage.tscn`, `RACING` state, `throttle = 0.85`, spline-following steering, 4 vehicles active: 1 player + 3 AI):

| Tick | Sim Time | Distance | Player Speed | `player_y - spline_y` | Grounded Wheels | Active Chunks |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `0` | `0.0 s` | `10.0 m` | `0.0 km/h` | `+0.899 m` | `0 / 4` | `6` |
| `120` | `1.0 s` | `11.4 m` | `10.9 km/h` | `+0.665 m` | `4 / 4` | `6` |
| `240` | `2.0 s` | `15.9 m` | `21.0 km/h` | `+0.665 m` | `4 / 4` | `6` |
| `360` | `3.0 s` | `23.0 m` | `30.0 km/h` | `+0.665 m` | `4 / 4` | `6` |
| `480` | `4.0 s` | `32.5 m` | `37.9 km/h` | `+0.665 m` | `4 / 4` | `6` |
| `599` | `5.0 s` | `43.9 m` | `45.0 km/h` | `+0.665 m` | `4 / 4` | `6` |

### Key Empirical Findings
1. **No Fall-Through on Current HEAD at Standard Speed:** `min_rel_y = +0.625 m`, `max_rel_y = +0.899 m`, `min_ai_rel_y = +0.598 m`, `fell_below = 0`. Both player and all 3 AI vehicles remained grounded on the CW-wound `ConcavePolygonShape3D` roadbed.
2. **Confirmed Vulnerability (Still Open for `R00.2.1`–`R00.2.3`):** `TerrainChunkData.build_collision_shape()` leaves `backface_collision = false` and has no below-terrain respawn/recovery guard; high-speed off-road jumps or chunk-seam impacts can still risk single-sided tunneling.
3. **NEW DEFECT DISCOVERED (`ISS-008` — Sluggish Acceleration):** At `85%` throttle on gravel, the WRC Rally1 AWD car only reached **`45.0 km/h` in `5.0 s`** (~`2.5 m/s²` mean acceleration) instead of an authentic WRC Rally1 launch (`~0–100 km/h` in `3.5–4.2 s`). Scheduled for investigation & calibration in `R00.2.2` / `R05.1.1`.
4. **ObjectDB Leak Confirmed (`ISS-005`):** Exit cleanly logged `WARNING: 3 ObjectDB instances were leaked at exit`.

---

## 2. Objective Screenshot Gap Analysis

Comparing **(A) User Failure Screenshot** (`media_1798380930706_3da5750b.jpg`, pre-fix build) vs. **(B) Current HEAD 1080p Captures** (`docs/visual_baselines/*.png`) vs. **(C) AAA Rally Target (`R01`–`R15`)**:

| Category | (A) User Failure Screenshot | (B) Current HEAD (`1920×1080`) | (C) Remaining Gap to AAA Target | Target Stage |
| :--- | :--- | :--- | :--- | :---: |
| **Terrain Containment** | Car fell below roadbed (`125 km/h` falling, underside of terrain visible above) | Car + 3 AI cars settle & drive on road (`+0.665 m`, `4/4` grounded) | Needs `backface_collision = true`, safety recovery guard, and multi-chunk jump stress test | `R00.2` |
| **Vehicle Model** | Primitive red `BoxMesh` + flat blue roof slab | Sculpted 11-station lofted WRC body, glass, carbon aero, swan-neck wing, treaded tyres | Still procedural loft; lacks true automotive `.glb` body panels, recessed headlights, panel seams, interior/driver, and LODs | `R01` |
| **Terrain & Road** | Underside ribbon only; flat untextured colors | Poly Haven 1K PBR gravel/mud/grass/rock with dual tyre tracks & `±76 m` hills | Lacks ridged mountain backdrop, hydraulic erosion/gullies, banked corners, and roadside guardrails/bridges | `R02` |
| **3D Props & Vegetation** | Primitive green cones floating above hills | Multi-tier conifer trees, angular boulders, roadside shrubs grounded on slopes | Still procedural `ArrayMesh`; lacks scanned `.glb` photogrammetry trees/rocks and wind-sway vertex shader | `R02` / `R03` / `R06` |
| **Lighting & Sky** | Flat procedural blue/brown gradient sky | 2K Poly Haven `.hdr` skies (`day_clear`, `dusk_mountain`, `overcast_rain`) + ACES + headlights | Needs reflection probes, volumetric clouds/scattering, and balanced night moonlight vs. headlight contrast | `R04` |
| **Particles & Weather** | None visible | Billboard dust plumes, textured skid decals, 3D rain streaks | Needs mud splashes, water spray, volumetric exhaust/dust smoke, and dynamic weather transitions | `R07` |
| **Camera & Post-FX** | Static chase view looking into void | 6 camera modes + FOV scaling + shake | Needs camera terrain-collision avoidance and subtle speed motion blur | `R08` |
| **HUD & Presentation** | Unstyled white text + grey `ProgressBar`, `POS 1/1` | Vector arc tachometer, live spline minimap, dark-glass telemetry card, `POS 4/4`, pause menu | Needs audio/control settings tabs, live drift/split popups, and spoken co-driver audio clips | `R11` |
