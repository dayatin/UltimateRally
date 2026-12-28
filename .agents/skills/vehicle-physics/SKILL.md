---
name: vehicle-physics
description: >-
  Implement, tune, and validate realistic deterministic rally vehicle physics including suspension, tyres, drivetrain, and surface grip.
---

# Skill: `vehicle-physics`

## Purpose
Deliver physically grounded rally handling (weight transfer, drifting, slip angles, suspension travel, multi-surface traction).

## Trigger Conditions
Implementing or tuning vehicle dynamics, suspension, tyre models, drivetrain, or surface interactions.

## Required Inputs
Vehicle specs (mass, wheelbase, CoM, torque curve, gear ratios), surface friction table, fixed-timestep loop.

## Execution Procedure
1. Implement decoupled fixed-timestep (`60Hz` or `120Hz`) vehicle simulation (raycast suspension + slip-based tyre forces + AWD/RWD/FWD differential).
2. Bind surface types (tarmac, gravel, mud, snow, wet) to longitudinal/lateral grip and rolling resistance.
3. Verify stability across bumps, jumps, handbrake turns, and high-speed braking.
4. Run headless deterministic physics unit tests (acceleration, braking distance, steady-state cornering, suspension recovery).

## Expected Outputs
Typed physics module, tunable vehicle data resources, and passing headless physics tests.

## Validation Criteria
No NaN/Inf explosions, deterministic repeatability on fixed seed/input, realistic slip & weight transfer.

## Failure Handling
If instability or oscillation occurs, clamp spring/damper impulses, reduce integration error, and add a regression test.

## Completion Criteria
All physics unit tests pass and interactive handling meets rally acceptance criteria.
