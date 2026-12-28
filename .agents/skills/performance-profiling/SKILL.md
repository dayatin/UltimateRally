---
name: performance-profiling
description: >-
  Measure and analyze CPU frame time, GPU frame time, physics step time, draw calls, and RAM/VRAM consumption.
---

# Skill: `performance-profiling`

## Purpose
Provide factual telemetry before and after optimizations and enforce frame-pacing budgets.

## Trigger Conditions
Executing `/profile-performance`, hitting frame-rate regressions, or validating stage performance gates.

## Required Inputs
Target performance budgets (e.g., 60 FPS desktop High, 30/60 FPS mobile), profiler scripts/monitors.

## Execution Procedure
1. Run standardized benchmark route (fixed seed, fixed duration, AI + weather + dust active).
2. Record p50/p95/p99 frame time, physics step time, draw calls, peak RAM, and peak VRAM.
3. Identify top 3 bottlenecks with quantitative evidence before proposing code changes.

## Expected Outputs
Structured benchmark report in `docs/benchmarks/`.

## Validation Criteria
Metrics collected from real execution; zero estimated or fabricated numbers.

## Failure Handling
If budgets are exceeded, open targeted optimization tasks assigned to `AGENT 10` + domain engineer.

## Completion Criteria
Benchmark report archived and performance gate pass/fail recorded.
