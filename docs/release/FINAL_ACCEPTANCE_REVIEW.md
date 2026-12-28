# Final Acceptance Review — Ultimate Rally: Infinite Horizons (`v0.1.0`)

- **Date:** 2026-12-28
- **Roadmap Scope:** `STAGE R00` – `STAGE R15` (**`165 / 165` subphases**)
- **Engine:** Godot `4.7.2-stable` (strictly typed GDScript, `120 Hz` fixed physics)
- **Overall Recommendation:** **READY FOR `v0.1.0` WINDOWS ACCEPTANCE** *(with non-Windows runtime/signing boundaries documented below)*

## Completed Stages Summary

| Stage | Focus | Status |
|---|---|---|
| `R00` | Audit, terrain collision fix & baseline | `APPROVED` |
| `R01` | Hero vehicle modeling, PBR paint & LOD | `APPROVED` |
| `R02` | `±140 m` ridged terrain & inward banking | `APPROVED` |
| `R03` | Photogrammetry & `41/41` CC0 asset pipeline | `APPROVED` |
| `R04` | HDRI sky, PSSM, SSAO & atmospheric haze | `APPROVED` |
| `R05` | `120 Hz` physics, LSD, assists & determinism | `APPROVED` |
| `R06` | Cockpit, driver, wipers & foliage animation | `APPROVED` |
| `R07` | Particles, skid marks & weather coupling | `APPROVED` |
| `R08` | Multi-mode cameras, motion blur & grading | `APPROVED` |
| `R09` | Endless `100 km` streaming & origin rebase | `APPROVED` |
| `R10` | AI opponents, modes, career & upgrades | `APPROVED` |
| `R11` | HUD, menus, garage & spatial audio | `APPROVED` |
| `R12` | ENet multiplayer, leaderboards & anti-cheat | `APPROVED` |
| `R13` | Performance, mobile/desktop presets & DRS | `APPROVED` |
| `R14` | Cross-platform exports, lifecycle & parity | `APPROVED` |
| `R15` | Final QA, audits, release builds & sign-off | `COMPLETED` (`R15.4.3` pending final user approval) |

## Verified Release Evidence

- **Automated & Integration Tests (`python scripts/run_tests.py`):** `174 passed, 0 failed` (`0` `SCRIPT ERROR` / `Parse Error`).
- **Visual Regression (`R15.1.1`, `1280×720`):** High-res inspected `day_clear` (`0.442`), `dusk_rain` (`0.150`), `proving_ground` (`0.534`) — zero regressions.
- **Asset Licensing (`python scripts/validate_assets.py`):** `41/41` valid in `game/assets/LICENSES.json`.
- **Security Audit (`python scripts/security_audit.py`):** `244` files scanned, `0` secrets, `0` unapproved telemetry.
- **Performance (`R13.4.3` / `R14.3.3`):** `120 Hz` locked (`8.28 ms` avg step, `2.98 ms` physics monitor), `116.46 MB` static RAM (`-19.4%`), `382.73–417.63 MB` VRAM across all 6 presets, `0` OpenGL3 fallback warnings.
- **Release Builds (`builds/release/SHA256SUMS.txt`):**
  - Windows: `UltimateRally.exe` (`104.21 MB`) + `UltimateRally.pck` (`67.71 MB`) — clean isolated install & startup verified (`EXIT_CODE=0`, `BOOT_OK`, empty `stderr`).
  - Linux: `UltimateRally.x86_64` (`70.11 MB`) + `UltimateRally.pck` (`67.71 MB`, **bit-for-bit identical SHA-256** to Windows PCK).
  - macOS: `UltimateRally_macOS.zip` (`113.04 MB`, unsigned).
  - Android / iOS PCK validation exports: `67.71 MB` each (`R14.1.1` / `R14.1.2`).

## Open Non-Blocking Items & Honest Boundaries

- **`ISS-005` (`P2-MEDIUM`):** Standalone `--script` probe exit reports `3 ObjectDB instances were leaked at exit` (`0` leaks inside `run_tests.py`).
- **`ISS-007` (`P2-MEDIUM`):** Non-Windows runtime execution & signing remain unverified on this Windows host (Linux ELF execution, macOS signing/notarization/Metal, Android JDK/SDK APK/AAB signing & device tests, iOS Xcode/TestFlight signing & device tests).
- **OpenGL3 Compatibility draw calls:** `2,413` draw calls observed on Compatibility backend (`R13.4.1`/`R13.4.2`); re-measure on `Vulkan Forward+` / `Mobile` / `Metal` hardware during target-device testing.
- **Minor UI observation (`R15.1.2`):** Proving ground minimap defaults to `"GRAVEL"` corner label on tarmac.
- **Online infrastructure:** External WAN/NAT/relay matchmaking server hosting is outside local workspace scope.
