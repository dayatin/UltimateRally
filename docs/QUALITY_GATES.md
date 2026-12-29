# Ultimate Rally — Quality Gates

**Statuses:** `PASS` | `CONDITIONAL` | `FAIL` | `UNVERIFIED`

| Gate | Requirement | Measurable Threshold | Current Status | Evidence / Blocker |
| :--- | :--- | :--- | :--- | :--- |
| `QG-01` | Architecture & Inventory Accuracy | All engine settings, modules, scenes, assets, and presets mapped to real files | `PASS` | Verified in Subphase `1.1.1` (`docs/ULTIMATERALLY_MASTER_PLAN.md`) |
| `QG-02` | Automated Regression Suite | `0` failed unit/integration tests | `PASS` | `194 passed, 0 failed` (`7d1a475`) |
| `QG-03` | Garage Selection Persistence | 100% selected vehicle -> spawn parity across tracks & modes | `PASS` | `DEF-GARAGE-001` fixed & distinct model/spec/audio parity verified (`196/196 PASS`, 0 script errors) |
| `QG-04` | High-Speed Acceleration & Overtaking | Targets met per vehicle class; fair competitive overtaking | `FAIL` | Diagnosed in `2.2.1`: `rally_fwd_junior` only `73 km/h` snow / `102 km/h` tarmac at 15 s WOT; AWD cars traction-capped identically (`162 km/h` snow). Fix queued in `2.2.2`. |
| `QG-05` | 3D Geometry & Normal Integrity | 0 inverted roofs/normals, 0 floating/clipping props, automated GLB check | `FAIL` | Confirmed inverted `rot_x` in `build_buildings.py` (`DEF-ROOF-001/002/003`); `30/30` pass basic `validate_glb.py` (`DEF-VAL-001`) |
| `QG-06` | Expansive Unique City Tracks | New York City, Desert City, and Russian City playable with unique assets | `UNVERIFIED` | Pending Stage `5` |
| `QG-07` | Desktop Frame Budget | >= 60 FPS, P95 frame time <= 16.67 ms, chunk gen P95 <= 25 ms | `CONDITIONAL` | Headless chunk gen P95 `16.45 ms` PASS; live GPU baseline shows `1,358` draw calls / `2.57M` tris/frame (optimization target in Stage `9`) |
| `QG-08` | Android High Refresh Pacing | >= 95% frames within budget (16.67 / 11.11 / 8.33 ms for 60/90/120Hz) | `FAIL` | Proxy profile proves `mobile_balanced`/`mobile_battery` still emit `1,358` draw calls & `2.57M` tris/frame (`DEF-MOB-001`); live iQOO 10R `UNVERIFIED` (`ADB_NOT_FOUND`) |
| `QG-09` | Memory Stability | No sustained memory leaks across repeated transitions & 25 km soak | `PASS` | `soak_25km_mem_delta_mb = 0.43 MB`, peak static `132.17 MB` |
| `QG-10` | Cross-Platform Builds | Reproducible exports for Windows, Linux, macOS, Android, iOS | `CONDITIONAL` | Windows `BOOT_OK` verified locally; Linux/Android/macOS/iOS via CI |
