# Global Engineering Contracts (S11.5)

| # | Contract | Enforcement / Gate |
| :--- | :--- | :--- |
| `EC-01` | **Architecture** | Strict modular separation (`world/`, `rendering/`, `physics/`, `gameplay/`, `vehicles/`, `ui/`, `ai/`, `audio/`). No monolithic rewrites. |
| `EC-02` | **Code Quality** | Strictly typed GDScript (`untyped_declaration=2`). Zero `SCRIPT ERROR` lines in test/runtime logs. |
| `EC-03` | **Asset Integrity** | 100% of models pass `scripts/validate_glb.py --check-ground` and `scripts/validate_assets.py` (`LICENSES.json`). |
| `EC-04` | **Visual Quality** | Zero floating buildings, zero rural props inside cities, zero stippled Moiré noise on skyscraper facades, distinct daylight per city verified by real rendered screenshots. |
| `EC-05` | **Physics & Collisions** | Every solid urban building, gate, and bridge pier has a matching `StaticBody3D` collider. Deterministic 120 Hz desktop / 60 Hz mobile physics. |
| `EC-06` | **Performance** | `chunk_gen_p95 <= 25 ms`, `physics_mean <= 2000 µs`, `soak_25km_mem_delta <= 5.0 MB`, draw calls & primitives bounded via instancing/LOD/visibility ranges. |
| `EC-07` | **Testing** | All unit + integration tests PASS (`python scripts/run_tests.py`). No skipped or fabricated checks. |
| `EC-08` | **Security** | `python scripts/security_audit.py` passes with `0` secrets, `0` unapproved telemetry, `100%` valid asset licenses. |
| `EC-09` | **Documentation** | Synchronized `IMPLEMENTATION_TRACKER.md`/`.json`, `GAP_ANALYSIS.md`, `ARCHITECTURE_DECISIONS.md`, `TEST_RESULTS.md`, `VISUAL_VALIDATION.md`, `PERFORMANCE_REPORT.md`, `BLOCKERS.md`, and `FINAL_ACCEPTANCE_REPORT.md`. |
| `EC-10` | **Release** | Reproducible Windows export (`BOOT_OK`) + git commit/tag checkpoints. Never mark `VERIFIED` without real evidence. |
| `EC-11` | **`VehicleBuildSpec` Single Source of Truth** | All vehicle selections, visual customizations (paint/finish/livery/plate/rims/calipers/tyres/aero/tint), and mechanical upgrades persist through `VehicleBuildSpec` + atomic SHA-256 `SaveManager` → `StageLaunchConfig` → `RallyVehicleRig` & `GlbVehicleAdapter` + `RallyVehicleBody` with zero silent fallback. |
| `EC-12` | **`gl_compatibility` Draw-Call Budget** | OpenGL 3.3 Desktop High `<= 650` draw calls; OpenGL ES 3.0 Mobile `<= 320` draw calls via chunk-scoped `MultiMeshInstance3D` batching, mipmapped atlases, and `2–3` material slots per modular building. |
| `EC-13` | **Full-Lap Population Continuity (`0%–100%`)** | Wrap-safe `fposmod(s, track_length)` streaming ensures `>= 28` urban props within `150 m` across `0%`, `15%`, `35%`, `55%`, `75%`, `90%` spline checkpoints and seamless `Lap 1 → Lap 2 → Lap 3` transitions. |
| `EC-14` | **Surface Physics Truth** | Per-wheel surface detection uses physics raycast metadata + exact spline road half-width (`DRY_TARMAC`, `WET_TARMAC`, `GRAVEL`, `DIRT`, `MUD`, `SAND`, `SNOW_PACK`, `SLUSH`, `ICE`, `VOLCANIC_ASH`, `WOOD_BRIDGE`, `SHALLOW_WATER`); VFX and HUD surface tags strictly match wheel contact. |
| `EC-15` | **Non-Rideable Deflection Barriers** | Continuous spline-extruded guardrail/barrier colliders (`height 1.1–1.4 m`, friction `0.08`) deflect vehicles smoothly inward without climbing or riding on top of beams (`test_guardrail_deflection.gd`). |
| `EC-16` | **Night Readability (`>= 120 m`)** | Deep indigo night sky, moon rim light, ambient floor `0.22–0.32`, dual-beam headlights (Low `55–65 m`, High/Rally Pod `115–145 m`), and retroreflective road markings/chevrons/guardrails legible at `>= 120 m` (`black-crush <= 35%`). |
