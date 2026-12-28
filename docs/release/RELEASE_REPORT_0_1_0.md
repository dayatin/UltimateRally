# Release Report — Ultimate Rally: Infinite Horizons `v0.1.0-alpha`

- **Built At:** `2026-12-28 17:32:10`
- **Source Commit:** `8fb4c4d` (14 cars, 7 body archetypes, Garage G09 complete, 10 tracks/biomes, stone portal arches, 0 ObjectDB leaks)
- **Engine:** Godot `4.7.2-stable` (`4.7.2.stable.official.ed1daf0bf`)
- **Quality Gates:** Security & License Audit `PASS` (257 files, 0 secrets, 100% valid licenses) | `181/181` Tests `PASS` | Benchmark `PASS` (`18.98 ms` chunk gen mean, `118.4 us` physics mean, `0.45 MB` 25 km soak delta)

## Checksummed Release Artifacts (`builds/release/SHA256SUMS.txt`)

| Artifact | Size | SHA-256 (prefix) |
|---|---:|---|
| `windows/UltimateRally.exe` | `104.21 MB` | `d34d36f3be1a6c49...` |
| `windows/UltimateRally.pck` | `107.68 MB` | `c0f9c7883914bff4...` |
| `linux/UltimateRally.x86_64` | `70.11 MB` | `d9f79ab89b5ae369...` |
| `linux/UltimateRally.pck` | `107.68 MB` | `c0f9c7883914bff4...` |
| `macos/UltimateRally_macOS.zip` | `152.98 MB` | `1e6e90c8320fd2f5...` |

## Mobile Validation PCKs

| Artifact | Size | SHA-256 (prefix) |
|---|---:|---|
| `builds/validation/android_check.pck` | `107.68 MB` | `c0f9c7883914bff4...` |
| `builds/validation/ios_check.pck` | `107.68 MB` | `fb2d0be644434499...` |

## Honest Multi-Platform Verification Matrix

| Platform | Export Preset | Local Export | Runtime Verification | Notes |
|---|---|---|---|---|
| **Windows (x86_64)** | Configured | **EXPORTED** | **VERIFIED (`BOOT_OK`)** | Tested & smoke-launched locally on Windows 11 + Intel Arc 130T (OpenGL3) |
| **Linux (x86_64)** | Configured | **EXPORTED** | **VERIFIED (`BOOT_OK`, headless Podman)** | Executed `UltimateRally.x86_64 --headless -- --smoke-test` in `debian:bookworm-slim` (`exit 0`); GPU runtime requires Linux GPU host |
| **macOS (Universal)** | Configured | **EXPORTED (Unsigned `.zip`)** | Requires macOS CI / Xcode | Signing & notarization require Apple Developer certs on macOS |
| **Android (APK/AAB)** | Configured | **PCK Exported** | Requires Android SDK/device | Containerfile in `containers/android-builder`; signed APK & real-device 60-min soak still external |
| **iOS (Xcode/IPA)** | Configured | **PCK Exported** | Requires macOS + Xcode | Configured in `export_presets.cfg` and `.github/workflows/ci-release.yml` |
