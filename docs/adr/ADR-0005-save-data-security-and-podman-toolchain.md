# ADR-0005: Save-Data Integrity & Podman Containerized Toolchain Policy

- **Status:** Accepted
- **Date:** 2026-12-27
- **Stage / Subphase:** `STAGE 00 / 00.2.1`
- **Owner:** `AGENT 02: ARCHITECT`, `AGENT 09: PLATFORM ENGINEER`, `AGENT 12: SECURITY AND RELEASE ENGINEER`
- **Reviewers:** `AGENT 01: ORCHESTRATOR`, `AGENT 15: INDEPENDENT REVIEWER`

## Context
1. Persistent career, tuning, unlocks, settings, and ghost/leaderboard records must survive crashes and resist tampering or corruption across all 5 platforms.
2. Local host auditing (`00.1.1` + `00.2.1`) verified **Podman `5.8.3`** (with an active WSL machine `podman-machine-default`, 7 CPUs, 2 GiB RAM, 30 GiB disk) is installed, while Android SDK/JDK 17, Linux runtime, and optional asset-processing tools (e.g. Blender/KTX2/FFmpeg) are not installed on the Windows host.

## Decision
### Part A — Save-Data Architecture & Security
1. **Format & Versioning:** UTF-8 JSON envelope (`schema_version`, `saved_at_utc`, `payload`, `sha256_integrity`) stored under Godot `user://saves/`.
2. **Atomic Writes & Backup Rotation:** Write to `profile.json.tmp`, flush, verify checksum, rotate previous good save to `profile.json.bak`, then atomically rename.
3. **Corruption Recovery:** On load, verify schema version and integrity hash; if corrupted, fall back to `.bak` and notify the player cleanly without crashing.
4. **Zero Embedded Secrets / Zero Unapproved Telemetry:** No hardcoded API keys or external analytics endpoints.

### Part B — Podman Containerized Toolchain Policy
1. **Container-First for Missing Tools:** Any additional software, SDKs, or build/test packages not already installed on the host **must be provisioned inside version-controlled Podman Containerfiles** under `containers/` rather than installing unmanaged global packages onto the Windows host.
2. **Planned Container Profiles (added when their respective stages begin):**
   - `containers/android-builder/Containerfile` — OpenJDK 17 + Android Command-Line Tools / SDK / Build-Tools + Godot Linux headless export runner for reproducible `.apk` / `.aab` builds.
   - `containers/linux-runner/Containerfile` — Linux x86_64 headless Godot + Rust cross-check environment for Linux build/test verification.
   - `containers/asset-tools/Containerfile` — Headless asset optimization tools (e.g., Python Pillow/Basis/KTX2/FFmpeg/Blender if needed in Stage 03/04).
3. **Honest Host Boundaries:** iOS `.ipa` compilation and macOS notarization still require macOS + Xcode (cannot be executed in a Linux Podman container) and must be verified via macOS CI runners when available.

## Alternatives Considered
1. **Install JDK, Android SDK, Blender, and Linux tools directly onto Windows host:** Pollutes host OS, consumes scarce C:/H: space unpredictably, and hurts build reproducibility. Rejected per user directive.
2. **Unverified Raw Save Files:** Prone to corruption on mobile app kill or power loss. Rejected.

## Consequences
- **Positive:** Reproducible, isolated toolchains via Podman; unlocks local Android APK/AAB and Linux verification right on this Windows workstation; bulletproof save persistence.
- **Trade-offs / Risks:** `podman-machine-default` currently has 2 GiB RAM allocated; heavy Android Gradle builds or Blender bakes may require increasing Podman machine memory or using lightweight CLI flags.
- **Verification Criteria:** Save round-trip/corruption tests pass in Stage 07; Podman container builds verified when introduced in Stage 00.2.2 / Stage 08.
