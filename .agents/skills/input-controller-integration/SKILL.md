---
name: input-controller-integration
description: >-
  Implement unified cross-platform input abstraction for gamepad, keyboard, mouse, touch buttons, virtual steering, and tilt.
---

# Skill: `input-controller-integration`

## Purpose
Provide responsive, remappable, deadzone-calibrated controls across desktop and mobile platforms.

## Trigger Conditions
Configuring input actions, gamepad rumble/haptics, touch HUD controls, or control sensitivity.

## Required Inputs
Target control actions (steer, throttle, brake, handbrake, shift up/down, camera, pause, reset).

## Execution Procedure
1. Define platform-independent `InputState` contract with analog smoothing, speed-sensitive steering, and deadzones.
2. Map keyboard, XInput/DualSense/generic gamepads, and mobile landscape touch/tilt layouts.
3. Support runtime control remapping and persistence in user settings.
4. Validate input responsiveness and hot-plug gamepad detection.

## Expected Outputs
Input abstraction layer, touch overlay bindings, remapping config, and input unit tests.

## Validation Criteria
Analog curves, deadzones, and device switching work seamlessly without stuck inputs.

## Failure Handling
If mobile touch overlaps HUD elements, adjust responsive anchor margins for safe areas and aspect ratios.

## Completion Criteria
All control schemes verified and input unit tests pass.
