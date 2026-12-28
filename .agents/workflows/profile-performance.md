# Workflow: `/profile-performance`

- **Logical Identifier:** `/profile-performance`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/profile-performance.md`) invoked by agent/user via `/profile-performance` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Run `performance-profiling` skill against standardized benchmark scene and compare to budgets.

## Inputs
Runnable build + benchmark scene

## Outputs
Quantitative benchmark report in `docs/benchmarks/`

## Execution Boundaries
Measurement first; no blind optimization.

## Failure Behavior
Record exact failure/bottleneck if budget exceeded.
