---
name: racing-ai
description: >-
  Build competitive spline-following AI rally opponents with overtaking, hazard avoidance, difficulty scaling, and co-driver pace notes.
---

# Skill: `racing-ai`

## Purpose
Create believable, fair, non-cheating AI rally competitors and accurate procedural co-driver navigation callouts.

## Trigger Conditions
Implementing AI drivers, racing-line solvers, difficulty adaptation, or co-driver pace-note generation.

## Required Inputs
Procedural spline curvature/elevation/surface data, vehicle physics interface, difficulty profiles.

## Execution Procedure
1. Compute curvature-aware target speeds and racing lines from upcoming road spline segments.
2. Implement pure-pursuit / Stanley steering and throttle/brake/handbrake control using the same physics limits as the player.
3. Add lateral overtaking offsets, obstacle/opponent avoidance, and smooth difficulty adaptation.
4. Generate lookahead co-driver pace notes (severity 1-6, crest, jump, surface change, hazard) timed to vehicle speed.

## Expected Outputs
AI driver controller, racing-line analyzer, co-driver pace-note generator, and headless simulation tests.

## Validation Criteria
AI completes generated stages without getting stuck; pace notes fire accurately ahead of corners at all speeds.

## Failure Handling
If AI spins out or gets stuck off-road, add recovery steering/reset logic and tune corner entry speed margins.

## Completion Criteria
Headless AI soak test and co-driver callout accuracy tests pass.
