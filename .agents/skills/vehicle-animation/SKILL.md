---
name: vehicle-animation
description: >-
  Rig and animate vehicle wheels, suspension arms, steering wheel, driver hands, wipers, lights, and damage deformation.
---

# Skill: `vehicle-animation`

## Purpose
Synchronize high-detail vehicle visual rigs accurately with real-time physics telemetry and damage state.

## Trigger Conditions
Building vehicle rigs, binding physics wheel/suspension outputs, or implementing visual damage/customization.

## Required Inputs
Vehicle 3D rig hierarchy, physics wheel/suspension telemetry interface, damage state model.

## Execution Procedure
1. Bind wheel spin, steering yaw, camber, and vertical suspension travel directly to physics wheel state.
2. Animate interior steering wheel, gauges, brake lights, reverse lights, and weather-reactive wipers.
3. Connect damage zones (bumper, hood, fenders, glass, lights) to mesh swaps, deformation shaders, and smoke/spark emitters.
4. Support modular customization parts and livery material overrides.

## Expected Outputs
Vehicle rig controller, animation bindings, damage visual system, and customization loader.

## Validation Criteria
Zero wheel/fender clipping at full compression/steer lock; animations update smoothly at render framerate.

## Failure Handling
If rig bones misalign, verify local axes and rest poses before applying runtime offsets.

## Completion Criteria
All vehicle animations and damage/customization states verified in test scene.
