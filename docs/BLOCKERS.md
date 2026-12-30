# Blockers & External Verification Boundaries

| ID | Status | Scope | Description | Mitigation / Resolution |
| :--- | :--- | :--- | :--- | :--- |
| `BLK-ANDROID-001` | `OPEN (EXTERNAL)` | Live Android `iQOO 10R` | `adb` is not installed (`ADB_NOT_FOUND`) on this Windows host; live 120 Hz device FPS, thermals, and power draw cannot be measured directly here. | Desktop OpenGL 3.3 proxy profiling (`profile_gpu.gd`) + unit-verified `60/90/120 Hz` modes & hysteresis. Keep live hardware status honestly marked `UNVERIFIED` until device is attached. |
| `BLK-MULTI-OS-001` | `OPEN (EXTERNAL)` | macOS / iOS / Linux local runtime | Signing and runtime execution for macOS/iOS require macOS/Xcode. | `.github/workflows/ci-release.yml` builds all 5 platforms on tagged releases (`v0.1.0-alpha`). Keep macOS/iOS status honestly marked `UNVERIFIED` until built/run on macOS/Xcode. |
| `BLK-BENCH-AC-001` | `OPEN (HOST)` | AC-power CPU `chunk_gen_p95_ms <= 14.0 ms` re-check | `S5.1.2` benchmark ran while host laptop was unplugged at **22% battery** (`Balanced` mode, ~2.2× CPU clock throttle: `physics_step_mean=255.5 us`, `chunk_gen_p95_ms=17.91 ms`, passing `< 25 ms` script budget vs AC baseline `11.73 ms`). | Re-run `python scripts/run_benchmark.py` on AC power to re-confirm raw `chunk_gen_p95_ms <= 14.0 ms`. |
