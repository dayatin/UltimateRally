# Initial Project Audit & Verified Baseline

**Project:** Ultimate Rally: Infinite Horizons
**Stage / Phase / Subphase:** `STAGE 00 / PHASE 00.1 / SUBPHASE 00.1.1`
**Audit Date:** 2026-12-27
**Workspace Root:** `H:\rally`
**Status:** Verified Baseline Established (Greenfield Repository)

---

## 1. Repository Assessment

- **Repository State:** `H:\rally` was completely empty at audit start (0 files, 0 directories, no `.git` directory).
- **Existing Code / Assets / Tests / CI:** None.
- **Working Functionality & User Data to Preserve:** None pre-existing in `H:\rally`.
- **Workspace Antigravity Configuration:** None pre-existing in `H:\rally` (no `.agents/`, `GEMINI.md`, or `AGENTS.md`).
- **Global Antigravity Configuration (`C:\Users\dayan\.gemini\config`):**
  - `config.json`, `mcp_config.json`, `projects/` metadata, and 1 installed global plugin (`cloudflare`).
  - Native Antigravity workspace discovery supports `.agents/rules/*.md`, `.agents/skills/*/SKILL.md`, `GEMINI.md`, `AGENTS.md`, `hooks.json`, and `mcp_config.json`, resolving up to the `.git` repository root.
- **Baseline Foundation Created in `00.1.1`:**
  - Initialized Git repository (`H:\rally\.git`) to anchor VCS and Antigravity workspace discovery.
  - Created baseline `.gitignore`.
  - Created machine-readable progress state (`state/progress.json`).
  - Created this verified baseline audit (`docs/audit/00_1_1_initial_project_audit.md`).

---

## 2. Architecture Assessment

Because the repository is greenfield, no architecture is locked in yet. However, the verified local environment strongly informs the recommended architecture (to be formally ratified via ADR in `STAGE 00 / PHASE 00.2`):

- **Primary Engine Candidate — Godot 4.7.2-stable (Pre-Installed):**
  - Verified locally at `C:\Users\dayan\AppData\Local\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe` (`4.7.2.stable.official.ed1daf0bf`).
  - **All 5 target platform export templates** (Windows, Linux, macOS, Android, iOS) plus Web are already installed at `%APPDATA%\Godot\export_templates\4.7.2.stable\`.
  - Supports Forward+ (Vulkan/D3D12 for desktop photorealistic PBR, HDRI, volumetric fog, SDFGI/SSIL/SSR, shadows) and Mobile/Compatibility renderers (Vulkan Mobile / GLES3 for Android/iOS).
  - Supports GDScript for rapid gameplay/UI iteration and **GDExtension (Rust or C++)** for high-performance deterministic rally vehicle physics, procedural terrain generation, and streaming — both Rust (`rustc 1.100.1`, `cargo 1.100.1`) and C/C++ (`gcc 16.1.0`, `cmake 4.4.1`) toolchains are already installed locally.
  - Note: `.NET SDK` is **not** installed, so Godot Standard (GDScript + optional Rust/C++ GDExtension) is immediately viable without adding C#/.NET overhead.
- **Alternative Engine Candidates (Not Installed):**
  - Unity, Unreal Engine, and Flutter/Dart are not installed on this workstation.

---

## 3. Feature Gap Analysis

All 17 authoritative product specification pillars are currently **MISSING (0% implemented)** due to greenfield status:

| # | Requirement Area | Current Status | Notes |
|---|---|---|---|
| 1 | Landscape-first, expansive gameplay | Missing | Requires landscape orientation lock & responsive HUD/camera architecture |
| 2 | Realistic rally vehicle physics | Missing | Suspension, Pacejka/brush tyre dynamics, AWD/RWD/FWD drivetrain, surface grip |
| 3 | Photogrammetry-based environments | Missing | Asset pipeline, license-verified CC0/owned scans, LODs, PBR textures |
| 4 | High-detail vehicles and animations | Missing | Multi-part vehicle rigs, wheel/suspension/steering/interior animations |
| 5 | HDRI lighting & PBR rendering | Missing | Forward+ desktop / Mobile renderer parity, ACES tonemapping, IBL/HDRI |
| 6 | Volumetric smoke, dust, gravel & particles | Missing | GPU particles, surface-driven emission, pooled decals/vfx |
| 7 | Realistic tyre marks, drifting & surface interactions | Missing | Slip-angle skid decals, gravel/mud/snow/tarmac physics & visual feedback |
| 8 | Procedurally generated endless rally environments | Missing | Deterministic seed-based spline roads, chunked heightmaps, biome transitions |
| 9 | Dynamic weather & day-night simulation | Missing | Time-of-day sky/sun, rain/snow/fog, wet-surface grip & shader response |
| 10 | Advanced AI opponents | Missing | Spline/racing-line navigation, rubber-banding/difficulty, overtaking, hazard avoidance |
| 11 | Multiple racing modes & career progression | Missing | Endless, Time Trial, Stage Rally, Championship/Career, Ghost/Leaderboard |
| 12 | Vehicle damage, customization & tuning | Missing | Visual/mechanical damage, livery/parts, suspension/gearbox/diff tuning |
| 13 | Realistic audio & co-driver navigation | Missing | Layered RPM/turbo/exhaust, surface/collision audio, dynamic pace-note callouts |
| 14 | Cinematic cameras & visual effects | Missing | Hood, bumper, chase, cockpit, replay/drone cameras, motion blur/shake |
| 15 | Cross-platform input & graphics optimization | Missing | Gamepad, keyboard, touch/tilt controls; auto-quality presets & LOD/streaming |
| 16 | Persistent progression & save systems | Missing | Versioned, integrity-checked (checksum/HMAC) local saves + migration path |
| 17 | Production-ready, tested application builds | Missing | Automated unit/integration/visual/perf tests + reproducible multi-platform exports |

---

## 4. Dependency & Compatibility Assessment

### Verified Host Hardware & OS
- **OS:** Microsoft Windows 11 Home Single Language (64-bit, `10.0.26300`)
- **CPU:** Intel Core Ultra 5 225H (14 cores / 14 logical processors)
- **GPU:** Intel Arc 130T GPU (8 GB shared/dedicated, Driver `32.0.101.8132`) — supports Vulkan / D3D12
- **RAM:** 15.5 GB
- **Disk Space:** `H:\` 65.34 GB free / `C:\` 60.20 GB free (adequate for Godot project, moderate photogrammetry packs, and build artifacts; requires disciplined asset size budgets)

### Verified Installed Toolchains
| Tool | Version / Path | Status |
|---|---|---|
| Godot Engine | `4.7.2.stable.official.ed1daf0bf` (`C:\Users\dayan\AppData\Local\Programs\Godot\4.7.2-stable\`) | Installed (not on `PATH`) |
| Godot Export Templates | `4.7.2.stable` (Windows, Linux, macOS, Android, iOS, Web) | Installed |
| Git | `2.56.1.windows.2` | Installed |
| Rust / Cargo | `rustc 1.100.1` / `cargo 1.100.1` | Installed |
| GCC / CMake | `gcc 16.1.0` (MinGW-w64 UCRT) / `cmake 4.4.1` | Installed |
| Python | `3.11.9` | Installed |
| Node.js / npm | `v20.18.0` / `10.8.2` | Installed |
| .NET SDK | Not found (`dotnet.exe` host present without SDK) | Missing |
| Java (JDK) / Gradle / Android SDK (`adb`) | Not found | Missing (required for Android builds) |
| Blender | Not found | Missing (optional for 3D asset authoring/LOD baking) |

---

## 5. Platform Readiness Matrix

| Target Platform | Export Template | Local Build Tooling | Local Execution / Verification | Readiness Status | Blockers / Requirements |
|---|---|---|---|---|---|
| **Windows (x86_64)** | Ready (`4.7.2.stable`) | Ready (Godot + Rust/GCC) | Ready (native Windows 11 + Arc 130T) | **READY** | Add Godot CLI path to project scripts |
| **Linux (x86_64/arm64)** | Ready (`4.7.2.stable`) | Export pack ready; native GDExtension requires cross-compile/CI | Not locally runnable without WSL/VM/CI | **PARTIAL** | CI runner (GitHub Actions Linux) needed for runtime & native build verification |
| **macOS (Universal)** | Ready (`macos.zip`) | Export bundle ready; signing/notarization requires macOS | Not locally runnable | **PARTIAL** | macOS CI runner / Apple Developer certs for signing & verification |
| **Android (APK/AAB)** | Ready (`android_*.apk`, `android_source.zip`) | **Blocked locally** (missing JDK 17+, Android SDK, `adb`) | Requires Android device/emulator | **BLOCKED (Tooling)** | Install JDK 17+, Android SDK/NDK, or build via CI |
| **iOS (Xcode / IPA)** | Ready (`ios.zip`) | **Blocked locally** (Xcode requires macOS) | Requires macOS + iOS device/simulator | **BLOCKED (Host OS)** | macOS host or CI with Xcode + Apple signing certificates |

---

## 6. Technical Risk Register

| ID | Risk | Severity | Likelihood | Mitigation |
|---|---|---|---|---|
| R-01 | **Photogrammetry & PBR Asset Footprint vs. Disk/Mobile Memory:** 65 GB free on `H:\` and mobile RAM limits (3–4 GB on mid-range Android/iOS) can be exceeded by raw 4K/8K photogrammetry textures. | High | High | Enforce strict texture compression (VRAM/Basis Universal/ASTC/BC7), LOD chains, streaming chunk unloading, and per-biome asset budgets. |
| R-02 | **Photorealistic Visuals vs. Cross-Platform Frame Pacing:** Forward+ desktop features (volumetric fog, SDFGI, high-res shadows) do not map 1:1 to mobile GPUs. | High | High | Design tiered rendering profiles (`Ultra/High/Medium/Low` + Mobile Vulkan renderer) from Stage 01; establish frame-time budgets early. |
| R-03 | **Vehicle Physics Realism & Determinism:** Built-in `VehicleBody3D` in Godot has known limitations for high-speed rally drifting, suspension travel, and surface transitions. | High | Medium | Architect a custom raycast/multi-body rally vehicle physics model (GDScript prototype -> Rust/C++ GDExtension if CPU profiling warrants) with deterministic fixed-timestep tests. |
| R-04 | **Android & iOS Build Verification Gap:** No local Android SDK/JDK and Windows host cannot run Xcode for iOS compilation/signing. | Medium | High | Document exact platform verification boundaries honestly; add CI pipelines (Linux/Windows/Android/macOS) in Release/Platform stages; never claim unverified builds. |
| R-05 | **Asset Licensing Compliance:** Photogrammetry/3D vehicle/audio assets carry varying licenses (CC0, CC-BY, commercial). | Medium | Medium | Maintain an asset manifest (`assets/LICENSES.json`) and enforce automated license checks before merging third-party assets. |
| R-06 | **Godot 4.7.2 Ecosystem Compatibility:** Godot 4.7.2 is a very recent release; third-party addons/GDExtension bindings must match 4.7.x APIs. | Medium | Medium | Verify addon/GDExtension compatibility before adopting; prefer minimal, self-contained core modules. |

---

## 7. Recommended Development Sequence

Following the strict `STAGE -> PHASE -> SUBPHASE` hierarchy (one active subphase at a time, explicit user approval between subphases):

- **STAGE 00 — Project Foundation & Governance**
  - `00.1.1` Initial Project Audit & Verified Baseline *(Current — Completed, awaiting approval)*
  - `00.1.2` Antigravity Configuration & Multi-Agent Engineering System (`.agents/` rules, 25 skills, 17 workflows, 15 agent charters, progress/budget/course-correction templates)
  - `00.2.1` Architecture Decision Records (Engine ratification: Godot 4.7.2, rendering tiers, physics architecture, module boundaries, folder layout, save schema)
  - `00.2.2` Project Scaffold, CI/Test Harness & Verified Empty-App Boot (Godot 4.7.2 project, headless test runner, Windows smoke build)
- **STAGE 01 — Core Vehicle Physics & Input Foundation**
  - Custom rally vehicle physics (suspension, tyres, drivetrain, surface friction), cross-platform input abstraction (gamepad/keyboard/touch), test track & automated physics unit tests.
- **STAGE 02 — Procedural Endless World & Terrain Streaming**
  - Deterministic spline road generator, chunked terrain streaming, biome framework, surface data map (tarmac/gravel/mud/snow), LOD & memory pooling.
- **STAGE 03 — Photorealistic Rendering, Lighting, Weather & VFX**
  - PBR/photogrammetry asset pipeline, HDRI sky & dynamic day-night/weather simulation, volumetric dust/smoke/gravel particles, tyre skid/rut decals, graphics quality tiers.
- **STAGE 04 — Vehicles, Animations, Damage & Customization**
  - High-detail vehicle rigs, steering/suspension/wheel animations, visual + mechanical damage model, garage/tuning/customization system.
- **STAGE 05 — AI Opponents & Co-Driver Navigation**
  - Racing line & spline AI, overtaking/difficulty adaptation, procedural pace-note generator & co-driver callout system.
- **STAGE 06 — Audio Engine & Cinematic Cameras**
  - Dynamic RPM/turbo/exhaust & surface/environmental spatial audio, co-driver voice pipeline, multi-angle & replay cameras.
- **STAGE 07 — Gameplay Modes, Career, UI/UX & Persistent Save System**
  - Landscape-first HUD & menus, touch controls, Endless/Time Trial/Stage/Career modes, integrity-protected save system.
- **STAGE 08 — Cross-Platform Optimization, Verification & Release Packaging**
  - CPU/GPU profiling, mobile & desktop optimization, visual regression & full QA suite, security/license audit, multi-platform build & release packaging.
