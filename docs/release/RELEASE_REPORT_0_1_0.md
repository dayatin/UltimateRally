# Ultimate Rally: Infinite Horizons — Release Report `0.1.0`

- **Date:** 2026-12-28
- **Engine:** Godot `4.7.2-stable`
- **Build Host:** Windows x86_64

## Release Artifacts & SHA-256 Checksums (`builds/release/SHA256SUMS.txt`)

| Target | Artifact | Size | SHA-256 | Verification Status |
|---|---|---:|---|---|
| Windows x86_64 | `windows/UltimateRally.exe` | `104.21 MB` | `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562` | Exported + headless smoke-tested |
| Windows x86_64 | `windows/UltimateRally.pck` | `67.71 MB` | `1e3a95e91d9d18473342d6a0c85646c2eae5d79de3a0fe45178aa65a66d938d5` | Bit-identical to Linux PCK |
| Linux x86_64 | `linux/UltimateRally.x86_64` | `70.11 MB` | `d9f79ab89b5ae369aeed11c6052d402e8218cd503bf85b4a235f9c30c46a7c63` | Exported (runtime unverified — `ISS-007`) |
| Linux x86_64 | `linux/UltimateRally.pck` | `67.71 MB` | `1e3a95e91d9d18473342d6a0c85646c2eae5d79de3a0fe45178aa65a66d938d5` | Bit-identical to Windows PCK |
| macOS Universal | `macos/UltimateRally_macOS.zip` | `113.04 MB` | `189495c8ae6320024d11e53e4f0dc42bf971bd40daa407eff52dc75fd63948b6` | Exported unsigned (signing/runtime require macOS — `ISS-007`) |

*Android (`android_check.pck`, `67.71 MB`) and iOS (`ios_check.pck`, `67.71 MB`) resource export packs were validated in `R14.1.1`/`R14.1.2`. Full APK/AAB signing requires JDK 17+ / Android SDK; full IPA/Xcode signing requires macOS/Xcode.*

## Quality Gates Summary

- **Automated & Integration Tests (`scripts/run_tests.py`):** `174 passed, 0 failed` (`0` script/parse errors)
- **Visual Regression (`scripts/run_visual_regression.py`):** `PASS` (`day_clear = 0.442`, `dusk_rain = 0.150`, `proving_ground = 0.534`)
- **Asset Licensing (`scripts/validate_assets.py`):** `41/41` valid
- **Security Audit (`scripts/security_audit.py`):** `244` files scanned, `0` secrets, `0` unapproved telemetry
- **Performance (`R13`):** `116.46 MB` static RAM (`-19.4%`), `2.98 ms` physics (`120 Hz`), `382.73–417.63 MB` VRAM across all 6 presets (`0` OpenGL3 fallback warnings after `R14.3.3`)
- **Open Defects (`state/known-issues.json`):** `0` `P0-CRITICAL` / `P1-HIGH`; `ISS-005` (`P2-MEDIUM`) & `ISS-007` (`P2-MEDIUM`) documented openly
