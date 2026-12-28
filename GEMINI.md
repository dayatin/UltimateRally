---
description: Antigravity workspace entry instructions for Ultimate Rally Infinite Horizons.
---

# GEMINI.md — Antigravity Workspace Instructions

All Antigravity agents operating in `H:\rally` must follow `AGENTS.md` and the modular rules under `.agents/rules/`.

## Quick Startup Protocol

1. Check `state/project-progress.json`, `state/active-subphase.json`, and `state/known-issues.json` to identify the single active subphase and open defects.
2. Check `.agents/rules/course-correction-and-budgets.md` before substantial actions.
3. Load only the specific `.agents/skills/<name>/SKILL.md` and `.agents/workflows/<name>.md` files relevant to the active subphase to conserve context tokens.
4. After completing a subphase:
   - Run relevant automated checks/tests and full-res visual comparison (where applicable).
   - Perform an independent review (`AGENT 15` checklist).
   - Update all 6 `state/*.json` trackers via `python scripts/update_state.py` and validate via `python scripts/sync_tracker.py` to refresh `docs/SUBPHASE_TRACKER.md`.
   - Emit the standard Subphase Completion Report and **wait for explicit user confirmation**.

## Verified Host Environment Baseline

- **Engine (pre-installed):** Godot `4.7.2-stable` (`C:\Users\dayan\AppData\Local\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe`) with export templates for Windows, Linux, macOS, Android, iOS, and Web.
- **Native Toolchains:** Rust `1.100.1` / Cargo, GCC `16.1.0` / CMake `4.4.1`, Python `3.11.9`, Node `v20.18.0`, Git `2.56.1`, Podman `5.8.3` (active WSL machine `podman-machine-default`).
- **Containerized Toolchain Policy:** Provision any missing local tools/SDKs (e.g., JDK 17+, Android SDK, Linux headless runner, asset tools) inside Podman containers (`containers/`) rather than installing unmanaged host packages.
- **Platform Verification Boundaries:** Windows x86_64 is locally runnable; Linux & Android builds/checks can be containerized via Podman; iOS/macOS signing & runtime require macOS/Xcode. Never claim unverified platform compatibility.
