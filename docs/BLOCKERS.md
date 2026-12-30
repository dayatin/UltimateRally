# Blockers & External Verification Boundaries

| ID | Status | Scope | Description | Mitigation / Resolution |
| :--- | :--- | :--- | :--- | :--- |
| `BLK-ANDROID-001` | `OPEN (EXTERNAL)` | Live Android `iQOO 10R` | `adb` is not installed (`ADB_NOT_FOUND`) on this Windows host; live 120 Hz device FPS, thermals, and power draw cannot be measured directly here. | Desktop OpenGL 3.3 proxy profiling (`profile_gpu.gd`) + unit-verified `60/90/120 Hz` modes & hysteresis. Keep live hardware status honestly marked `UNVERIFIED` until device is attached. |
| `BLK-MULTI-OS-001` | `OPEN (EXTERNAL)` | macOS / iOS / Linux local runtime | Signing and runtime execution for macOS/iOS require macOS/Xcode. | `.github/workflows/ci-release.yml` builds all 5 platforms on tagged releases (`v0.1.0-alpha`). Keep macOS/iOS status honestly marked `UNVERIFIED` until built/run on macOS/Xcode. |
| `BLK-BENCH-AC-001` | `CLOSED` | AC-power CPU `chunk_gen_p95_ms <= 14.0 ms` re-check | Re-ran `python scripts/run_benchmark.py` on AC power (`BatteryStatus=2`): **`chunk_gen_mean_ms=7.12 ms`**, **`chunk_gen_p95_ms=8.96 ms <= 14.0 ms`**, `physics_step_mean_us=113.6 us` (`p95=145.0 us`, `p99=296.0 us`), **`soak_25km_mem_delta_mb=0.46 MB <= 1.0 MB`**. | Resolved — raw AC-power budget passed with `5.04 ms` headroom (`08_1_1_performance_benchmark.md`). |
