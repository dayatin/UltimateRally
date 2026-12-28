---
name: gameplay-systems
description: >-
  Implement racing modes, checkpoints, timing, scoring, career progression, economy, and save/load state.
---

# Skill: `gameplay-systems`

## Purpose
Deliver complete, replayable rally gameplay loops (Endless, Time Trial, Stage Rally, Career) with persistent integrity-checked saves.

## Trigger Conditions
Implementing race state machines, rules, progression unlocks, tuning garages, or save systems.

## Required Inputs
Product mode specs, vehicle/biome registries, save schema version.

## Execution Procedure
1. Implement explicit race state machine (`PRE_STAGE`, `COUNTDOWN`, `RACING`, `PAUSED`, `FINISHED`, `DNF`).
2. Implement mode-specific rules, split/sector timing, ghost recording, and career progression rewards.
3. Implement versioned JSON/binary save manager with atomic writes and SHA-256/HMAC integrity verification.
4. Write automated tests covering state transitions, reward calculation, save round-trip, and corruption recovery.

## Expected Outputs
Gameplay mode controllers, career progression manager, save system, and unit/integration tests.

## Validation Criteria
All mode flows complete cleanly; corrupted save files are safely detected and handled without crashes.

## Failure Handling
If a state transition deadlocks or leaks resources on restart, isolate cleanup in a deterministic reset method.

## Completion Criteria
Automated gameplay and save tests pass; full loop verified end-to-end.
