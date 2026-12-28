# Quality Gates, Context Recovery & Budget Governance

## Mandatory Quality Gates

| Gate | Trigger | Mandatory Checks | Blocking Condition |
|---|---|---|---|
| **QG-1: Scope & Architecture** | Before editing code | Active subphase is `IN_PROGRESS`; edits map to acceptance criteria; ADR exists for structural decisions. | Any out-of-scope file or undocumented architectural change. |
| **QG-2: Automated Verification** | Before `REVIEW_REQUIRED` | Unit/integration tests pass; static/schema checks pass; zero unhandled runtime errors. | Any failing test or unexecuted required check. |
| **QG-3: Independent Review** | Before `COMPLETED` | `AGENT 15` verifies no hollow placeholders, no circular dependencies, honest platform reporting, and 100% acceptance criteria pass. | Any unresolved defect or superficial implementation. |
| **QG-4: User Approval** | Before next subphase | Completion report emitted; `state/progress.json` + `docs/SUBPHASE_TRACKER.md` synchronized; explicit user confirmation received. | Missing user approval. |
| **QG-5: Release Readiness** | Before release tags | Security audit (`dependency-security`), 100% `assets/LICENSES.json` coverage, visual regression & performance benchmarks pass, checksums generated. | Any failed security, license, perf, or build gate. |

## Context Recovery Procedure (`/resume-project`)
1. Read `state/progress.json` (never trust prior conversation summaries alone).
2. Run `git status -s` and verify files cited in the latest subphase's `completion_evidence` exist.
3. Read `docs/SUBPHASE_TRACKER.md` for global position.
4. Load only the specific skills/rules/files required for the active subphase.
5. Reconcile any discrepancy between `state/progress.json` and disk before proceeding.
