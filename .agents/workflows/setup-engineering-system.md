# Workflow: `/setup-engineering-system`

- **Logical Identifier:** `/setup-engineering-system`
- **Native Antigravity Mapping:** Repository workflow runbook (`.agents/workflows/setup-engineering-system.md`) invoked by agent/user via `/setup-engineering-system` and backed by `.agents/skills/` + `state/progress.json`.
- **Execution Mechanism:** Configure native Antigravity rules, skills, workflows, agent roster, templates, and tracker.

## Inputs
Audit baseline (`00.1.1`)

## Outputs
`.agents/` hierarchy, `AGENTS.md`, `GEMINI.md`, `state/progress.json`, `docs/SUBPHASE_TRACKER.md`

## Execution Boundaries
No gameplay code modifications.

## Failure Behavior
Validate all YAML frontmatter, JSON schemas, and script outputs; fix before completing.
