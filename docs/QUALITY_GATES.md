# Ultimate Rally — Quality Gates

**Statuses:** `PASS` | `CONDITIONAL` | `FAIL` | `UNVERIFIED`

| Gate | Requirement | Measurable Threshold | Current Status | Evidence / Blocker |
| :--- | :--- | :--- | :--- | :--- |
| `QG-01` | Architecture & Inventory Accuracy | All engine settings, modules, scenes, assets, and presets mapped to real files | `PASS` | Verified in Subphase `1.1.1` (`docs/ULTIMATERALLY_MASTER_PLAN.md`) |
| `QG-02` | Automated Regression Suite | `0` failed unit/integration tests | `PASS` | **`205 passed, 0 failed`**, `0` script errors (`3fc105e`) |
| `QG-03` | Garage Selection Persistence | 100% selected vehicle -> spawn parity across tracks & modes | `PASS` | `DEF-GARAGE-001` fixed & distinct model/spec/audio parity verified (`196/196 PASS`, 0 script errors) |
| `QG-04` | High-Speed Acceleration & Overtaking | Targets met per vehicle class; fair competitive overtaking | `PASS` | `2.2.2` accel/speed gains (`+39–42%` FWD, `0–111 in 3 s` AWD) + `2.2.3` staggered AI pack & passing corridor verified (`196/196 PASS`) |
| `QG-05` | 3D Geometry & Normal Integrity | 0 inverted roofs/normals, 0 floating/clipping props, automated GLB check | `PASS` | `DEF-ROOF-001..004` fixed, roadside buildings terrain-seated (`3.1.2`), and upgraded `validate_glb.py` passes **`43/43`** models (`0` bad normals / `0` inverted roofs); `validate_assets.py` passes `107` files / `108` entries (`5949b8d`) |
| `QG-06` | Expansive Unique City Tracks | New York City, Desert City, and Russian City playable with unique assets | `PASS` | 13 bespoke city GLBs (`31/31` loaded), 3 wide closed-loop tracks (`16.0–16.8 m`) in Career/UI, live AI/landmarks/finish verified (`200/200 PASS`, `chunk_gen_p95=16.23 ms`, `mem_delta=0.43 MB`) |
| `QG-07` | Desktop Frame Budget | >= 60 FPS, P95 frame time <= 16.67 ms, chunk gen P95 <= 25 ms | `CONDITIONAL` | Chunk gen P95 `17.24 ms` (`<= 25 ms`), physics mean `101.7 µs`, GPU `primitives: 2.57M -> 766,266 (-70.2%)`, `draw_calls: 1,358 -> 1,318 (-40)`, `vram: 148.81 MB`; live uncapped desktop FPS not separately logged |
| `QG-08` | Android High Refresh Pacing | >= 95% frames within budget (16.67 / 11.11 / 8.33 ms for 60/90/120Hz) | `CONDITIONAL` | `DEF-MOB-001` fixed in `8.1.2` + `8.1.3` GC elimination + `8.2.x` 60/90/120Hz gating + `8.3.3` hysteresis verified (`204/204 PASS`). Live `iQOO 10R` 120Hz hardware pacing remains `UNVERIFIED` (`ADB_NOT_FOUND`). |
| `QG-09` | Memory Stability | No sustained memory leaks across repeated transitions & 25 km soak | `PASS` | `soak_25km_mem_delta_mb = 0.43 MB`, peak static `132.22 MB` (`cba71d4`); `OS_MEMORY_WARNING` cache shedding wired (`9.4.3`) |
| `QG-10` | Cross-Platform Builds | Reproducible exports for Windows, Linux, macOS, Android, iOS | `CONDITIONAL` | Windows `BOOT_OK` verified locally; Linux/Android/macOS/iOS via CI |
