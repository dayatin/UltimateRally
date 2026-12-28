---
name: audio-integration
description: >-
  Design and integrate layered engine RPM/turbo audio, surface/skid/collision sounds, spatial environment audio, and co-driver speech.
---

# Skill: `audio-integration`

## Purpose
Deliver immersive, telemetry-driven rally audio with zero clipping or voice starvation.

## Trigger Conditions
Building audio buses, engine sound synthesizers/loops, surface/weather ambience, or co-driver voice queues.

## Required Inputs
Vehicle telemetry (RPM, load, boost, gear, wheel slip, surface type), co-driver event queue.

## Execution Procedure
1. Configure structured audio bus layout (`Master`, `Engine`, `Surface`, `SFX`, `Ambience`, `CoDriver`, `UI`) with ducking.
2. Drive multi-layer engine/exhaust/turbo pitch and crossfades from real-time physics RPM and throttle load.
3. Trigger surface-specific gravel/mud/tarmac/skid and impact sounds with velocity scaling.
4. Implement prioritized, non-overlapping co-driver speech queue with subtitle synchronization.

## Expected Outputs
Audio manager, bus layout, telemetry-to-audio bindings, and audio queue tests.

## Validation Criteria
Zero audio clipping, clean pause/resume muting, prioritized co-driver callouts never overlap.

## Failure Handling
If voice pool saturates, enforce voice limits and distance attenuation.

## Completion Criteria
Audio buses, telemetry bindings, and co-driver queue verified.
