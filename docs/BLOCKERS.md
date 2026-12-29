# Blockers & External Verification Boundaries

| ID | Status | Scope | Description | Mitigation / Resolution |
| :--- | :--- | :--- | :--- | :--- |
| `BLK-ANDROID-001` | `OPEN (EXTERNAL)` | Live Android `iQOO 10R` | `adb` is not installed (`ADB_NOT_FOUND`) on this Windows host; live 120 Hz device FPS, thermals, and power draw cannot be measured directly here. | Desktop OpenGL 3.3 proxy profiling (`profile_gpu.gd`) + unit-verified `60/90/120 Hz` modes & hysteresis. Keep live hardware status honestly marked `UNVERIFIED` until device is attached. |
| `BLK-MULTI-OS-001` | `OPEN (EXTERNAL)` | macOS / iOS / Linux local runtime | Signing and runtime execution for macOS/iOS require macOS/Xcode. | `.github/workflows/ci-release.yml` builds all 5 platforms on tagged releases (`v0.1.0-alpha`). |
