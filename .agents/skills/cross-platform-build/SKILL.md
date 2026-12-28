---
name: cross-platform-build
description: >-
  Configure, execute, and verify builds and export presets for Windows, Linux, macOS, Android, and iOS.
---

# Skill: `cross-platform-build`

## Purpose
Produce reproducible builds and accurately report platform verification coverage across all 5 target platforms.

## Trigger Conditions
Adding export presets, testing builds per subphase, or executing `/verify-platforms`.

## Required Inputs
Godot project (`project.godot`), `export_presets.cfg`, verified export templates, platform SDKs/CI.

## Execution Procedure
1. Confirm installed Godot version and matching export templates.
2. Run headless export for locally supported targets (Windows x86_64) and verify exit code and artifacts.
3. Check native GDExtension targets (if present) and CI workflows for Linux/macOS/Android/iOS.
4. Run smoke launch test on locally runnable artifacts.

## Expected Outputs
Build artifacts in `builds/`, build logs, and updated platform verification status.

## Validation Criteria
Zero export errors; artifact launches cleanly on verified host; unverified platforms explicitly labeled.

## Failure Handling
If export fails or SDK is missing, capture exact stderr, mark platform `BLOCKED` or `FAILED`, and do not claim success.

## Completion Criteria
All locally buildable targets pass smoke checks and platform matrix reflects reality.
