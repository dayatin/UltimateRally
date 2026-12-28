# ADR-0001: Game Engine, Language Stack & Cross-Platform Runtime

- **Status:** Accepted
- **Date:** 2026-12-27
- **Stage / Subphase:** `STAGE 00 / 00.2.1`
- **Owner:** `AGENT 02: ARCHITECT`
- **Reviewers:** `AGENT 01: ORCHESTRATOR`, `AGENT 15: INDEPENDENT REVIEWER`

## Context
Ultimate Rally: Infinite Horizons must deliver photorealistic 3D visuals, deterministic rally vehicle physics, procedural endless worlds, and production builds across Windows, Linux, macOS, Android, and iOS. Our `00.1.1` audit verified that Godot `4.7.2-stable` (with export templates for all 5 target platforms), Rust `1.100.1`, GCC `16.1.0`, CMake `4.4.1`, Python `3.11.9`, and Podman `5.8.3` are installed locally, while Unity, Unreal, Flutter, and `.NET SDK` are absent.

## Decision
1. **Primary Engine:** Standard **Godot 4.7.2-stable** (non-Mono).
2. **Primary Gameplay / UI / Tooling Language:** **Strictly Typed GDScript** (`# warning-ignore` disallowed for untyped variables; explicit parameter and return types required across all scripts).
3. **Native Hot-Path Extension Strategy:** **Rust GDExtension (`gdext`)** is the approved native extension path if profiling in Stage 01/02/08 shows GDScript CPU bottlenecks in 120 Hz multi-car physics or procedural heightfield/mesh synthesis. Core interfaces remain engine-level contracts so modules can transparently swap GDScript -> Rust without breaking callers.
4. **No `.NET` / C# Dependency:** Avoids installing `.NET SDK` and avoids AOT/mobile packaging friction across Android/iOS.

## Alternatives Considered
1. **Godot + C# (.NET):** Requires installing `.NET SDK`, complicates Android/iOS AOT exports, and offers less raw control over zero-allocation native memory than Rust GDExtension. Rejected.
2. **Unreal Engine / Unity:** Not installed locally, heavy disk footprint (exceeding 65 GB free space budget on `H:\`), and slower headless CI iteration. Rejected.
3. **Custom Rust/C++ Engine (Bevy/wgpu):** High risk of spending months building editor/asset/export pipelines instead of shipping a complete photorealistic multi-platform rally game. Rejected.

## Consequences
- **Positive:** Immediate native Windows execution + all 5 Godot export templates already installed; rapid headless CLI testing (`Godot_v4.7.2-stable_win64_console.exe --headless`); clean path to Rust GDExtension for hot loops.
- **Trade-offs / Risks:** Godot 4.7.2 is recent, so third-party addons must be avoided or strictly verified against 4.7.2 APIs.
- **Platform Impact:** Full export support for Windows, Linux, macOS, Android, and iOS via Godot 4.7.2 templates.
- **Verification Criteria:** Headless project boot, unit tests, and Windows x86_64 export succeed in `00.2.2`.
