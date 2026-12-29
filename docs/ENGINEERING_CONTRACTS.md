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
