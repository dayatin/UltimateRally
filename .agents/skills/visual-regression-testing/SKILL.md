---
name: visual-regression-testing
description: >-
  Capture, compare, and validate deterministic rendered frames across scenes, biomes, weather, and quality tiers.
---

# Skill: `visual-regression-testing`

## Purpose
Detect unintended shader, lighting, UI layout, or rendering regressions automatically.

## Trigger Conditions
Modifying shaders, lighting, weather, cameras, UI layouts, or executing pre-release verification.

## Required Inputs
Deterministic camera viewpoints, seeded scenes, baseline reference screenshots, diff threshold.

## Execution Procedure
1. Render fixed-seed deterministic viewpoints (day/night/rain, cockpit/chase, HUD resolutions).
2. Compare captured frames against approved baseline images using pixel/SSIM diff thresholds.
3. Flag diffs exceeding threshold for visual inspection and document intentional visual upgrades.

## Expected Outputs
Captured test frames, diff metrics report, and updated baselines (when approved).

## Validation Criteria
All deterministic views match baselines within threshold or have documented intentional changes.

## Failure Handling
If headless GPU rendering is unavailable in a given environment, document the limitation explicitly and run on local GPU host.

## Completion Criteria
Visual regression suite passes with zero unexplained visual artifacts.
