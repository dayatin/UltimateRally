# Ultimate Rally: Infinite Horizons — Final Remediation Sign-Off (`R04.1.1`)

**Date:** 2026-12-27  
**Engine:** Godot `4.7.2-stable` (strictly typed GDScript, 120 Hz deterministic physics)  
**Host Verification Hardware:** Windows 11 x86_64, Intel Core Ultra 5 225H, Intel Arc 130T GPU (8 GB, Driver `32.0.101.8132`), 15.5 GB RAM  
**Capture Resolution:** `1920×1080` (OpenGL3 Compatibility GPU capture on Intel Arc 130T)

---

## 1. Before vs. After Visual Remediation Summary

| Subsystem | Initial Baseline (`R00.1.1`) | Final Remediated State (`R04.1.1`) | Evidence |
| :--- | :--- | :--- | :--- |
| **Vehicle Geometry & Materials** | Red `BoxMesh` slab with plain black cylinders | 11-station lofted beveled WRC Rally1 widebody, glossy clearcoat paint, tinted reflective greenhouse glass, carbon aero, swan-neck wing, twin exhausts, treaded tyres + 10-spoke rims + brake calipers | `docs/visual_baselines/proving_ground.png` (1920×1080) |
| **Rally Road & Terrain** | Inverted winding order back-face culled entire terrain; flat untextured procedural colors | Fixed outward CW winding + analytic tangents; 4-layer Poly Haven 1K PBR Albedo/Normal/ORM terrain shader (`gravel`, `tarmac`, `mud`, `snow`, `grass`, `rock`) with dual-scale anti-tiling, compacted dual tyre tracks, road-edge contrast, and wet puddles | `docs/visual_baselines/rally_stage_day_clear.png` (1920×1080) |
| **Environment Props** | 6-sided green cones & grey spheres floating on slopes | Multi-surface layered conifer trees (Poly Haven bark rooted `-0.75 m` + 5 scalloped alpha-scissored pine bough tiers), displaced triplanar angular boulders, roadside shrub tufts, and 2-surface rally corner markers | `docs/visual_baselines/rally_stage_day_clear.png` (1920×1080) |
| **Lighting, Sky & Headlights** | Plain procedural gradient sky; pitch-black dusk void; no live wetness sync | 3 real 2K Poly Haven `.hdr` HDRI skies (`day_clear`, `dusk_mountain`, `overcast_rain`) with Sky IBL, calibrated ACES Filmic exposure (`0.90`), live terrain wetness sync, and dual aimed `SpotLight3D` headlights | `docs/visual_baselines/rally_stage_dusk_rain.png` (1920×1080) |
| **VFX & Audio** | Primitive sphere dust, untextured skid quads, silent audio players | Camera-billboarded `dust_puff.png` plumes, textured `skid_mark.png` decals, 3D `rain_streak.png` / snow `GPUParticles3D` precipitation, and live `.play()` on `VehicleAudioSynthesizer` | `docs/visual_baselines/rally_stage_dusk_rain.png` (1920×1080) |
| **UI / HUD & Pause Menu** | 1-line white debug label / plain text + stock `ProgressBar` | Vector circular arc `TachometerDial`, live heading-up spline `RallyMinimap`, dark-glass top-left motorsport card, severity-colored WRC pace-note cards, and `PauseSettingsOverlay` (`Esc`) | `docs/visual_baselines/rally_stage_day_clear.png` (1920×1080) |
| **AI, Career & Damage** | Solo car (`POS 1/1`), uncoupled damage modifiers, no career menu | 3 live AI WRC opponents (`AiRaceCoordinator`) with distinct liveries + minimap dots + live `POS X/4`, Time Trial Ghost Car, mechanical damage coupled into `RallyVehicleBody`, 4-event `career_menu.tscn`, and post-race podium/reward overlay | `docs/visual_baselines/rally_stage_day_clear.png` (1920×1080) |

---

## 2. Post-Remediation Performance Benchmark (`scripts/run_benchmark.py`)

| Metric | Measured Result | Target Budget | Status |
| :--- | :---: | :---: | :---: |
| Physics Step Mean (120 Hz) | **60.1 µs** | < 1,500 µs | **PASS** |
| Physics Step p95 / p99 | **83.0 µs / 166.0 µs** | < 2,500 µs | **PASS** |
| Terrain + Prop Chunk Gen Mean | **1.64 ms** | < 12.0 ms | **PASS** |
| Terrain + Prop Chunk Gen p95 | **1.77 ms** | < 16.0 ms | **PASS** |
| 25 km Endless Soak Memory Delta | **0.16 MB** | < 16.0 MB | **PASS** |
| Static Peak RAM (all 4 biomes prewarmed) | **92.11 MB** | < 512 MB | **PASS** |
| Chunk Pool Reuses (25 km soak) | **248 reuses** (7 active chunks) | Bounded | **PASS** |

*Optimization applied in `R04.1.1`:* Shared per-biome `ShaderMaterial` caching (`PbrMaterialFactory.get_shared_terrain_material`) and stage-init biome prewarming (`PbrMaterialFactory.prewarm_all_biomes`) eliminated an `18.3 MB` mid-run lazy-load delta down to **`0.16 MB`**.

---

## 3. Automated QA, Security, License & Release Verification

- **Headless QA Suite (`scripts/run_tests.py`):** **76 passed, 0 failed** (24 unit + 4 integration suites).
- **Asset License Audit (`scripts/validate_assets.py`):** **30/30** assets validated in `game/assets/LICENSES.json` (CC0-1.0 Poly Haven + owned).
- **Security Audit (`scripts/security_audit.py`):** **PASS** (184 files scanned, 0 secrets, 0 unapproved telemetry, 100% licenses valid).
- **Release Packaging (`scripts/prepare_release.py`):** **PASS** (`v0.1.0-alpha`, 5 artifacts + `SHA256SUMS.txt` + `docs/release/RELEASE_REPORT_0_1_0.md`, Windows `UltimateRally.exe` smoke launch verified: `BOOT_OK | Physics: 120Hz | OriginController: true`).

---

## 4. Platform Verification Matrix (Honest Boundaries)

| Platform | Export / Build | Runtime Verification | Notes |
| :--- | :---: | :---: | :--- |
| **Windows x86_64** | Built & checksummed (`UltimateRally.exe` + `.pck`) | **Verified locally** (smoke boot + 76 tests + 1080p GPU capture) | Intel Arc 130T OpenGL3 capture verified |
| **Linux x86_64** | Exported & checksummed (`UltimateRally.x86_64`) | Not executed on native Linux GPU here | Podman `containers/linux-runner` provided for CI |
| **macOS Universal** | Exported & checksummed (`UltimateRally_macOS.zip`) | Not executed (requires macOS/Xcode for signing & runtime) | Export template packaged cleanly |
| **Android (APK/AAB)** | Preset configured (`export_presets.cfg`) | Not signed locally (no host JDK/Android SDK) | Podman `containers/android-builder` + CI workflow provided |
| **iOS (IPA)** | Preset configured (`export_presets.cfg`) | Not built/signed (requires macOS + Xcode) | Export preset validated |
