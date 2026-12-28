---
name: automated-testing
description: >-
  Write, execute, and maintain unit, integration, and headless gameplay test suites.
---

# Skill: `automated-testing`

## Purpose
Guarantee deterministic correctness and prevent regressions across physics, world gen, AI, saves, and gameplay.

## Trigger Conditions
Every implementation subphase, bug fix, or `/validate-subphase` execution.

## Required Inputs
Target module under test, Godot headless CLI / Python / Rust test runners.

## Execution Procedure
1. Write focused unit tests covering core logic, edge cases, and failure paths.
2. Write integration tests verifying cross-module contracts (e.g., physics + terrain + input).
3. Execute full relevant test suite via headless CLI and capture exact pass/fail counts.
4. Verify exit codes and zero unhandled runtime errors or warnings.

## Expected Outputs
Test files under `tests/`, execution logs, and factual pass/fail counts.

## Validation Criteria
100% of required tests pass with exit code 0; zero skipped critical assertions.

## Failure Handling
If any test fails, diagnose root cause, fix implementation (never weaken assertions without justification), and re-run.

## Completion Criteria
All tests executed and passing; results recorded in `state/progress.json`.
