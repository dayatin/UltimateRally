---
name: realistic-3d-rendering
description: >-
  Configure PBR materials, HDRI lighting, shadows, tonemapping, and post-processing natively for photorealistic 3D rendering.
---

# Skill: `realistic-3d-rendering`

## Purpose
Achieve photorealistic visual fidelity using native engine rendering (adapting make-3d-look-real principles natively to Godot 4.7.2 Forward+ / Mobile).

## Trigger Conditions
Configuring world environment, HDRI skies, PBR shaders, shadows, or post-processing.

## Required Inputs
Target renderer profiles (Forward+ desktop, Mobile Vulkan), HDRI sky maps, PBR texture sets.

## Execution Procedure
1. Configure physical sky / HDRI IBL, ACES Filmic tonemapping, calibrated exposure, and directional sun shadows.
2. Enforce physically valid PBR material ranges (albedo luminance, roughness micro-detail, normal maps, AO).
3. Configure volumetric fog, grounded contact shadows, SSR/SSAO/SDFGI on desktop tiers and mobile-safe fallbacks.
4. Validate visual output across lighting conditions (day, dusk, night, rain/fog).

## Expected Outputs
Environment presets, PBR shader/material library, and tiered graphics configuration.

## Validation Criteria
No blown-out highlights, crushed blacks, or shader compilation errors; meets frame-time budget per tier.

## Failure Handling
If a desktop effect exceeds mobile GPU budgets, provide an explicit tier fallback rather than degrading desktop quality.

## Completion Criteria
All quality tiers render cleanly with verified frame pacing and visual review sign-off.
