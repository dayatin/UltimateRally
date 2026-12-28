# Subphase Execution Template

Use this checklist for every active subphase (`PROJECT -> STAGE -> PHASE -> SUBPHASE -> TASK`).

## 1. Pre-Start Gate
- [ ] Previous subphase is `APPROVED` by the user in `state/progress.json`.
- [ ] No other subphase is currently `IN_PROGRESS`.
- [ ] Dependencies verified on disk/git.
- [ ] Measurable acceptance criteria defined.
- [ ] Complexity rated (`TRIVIAL` / `LOW` / `MEDIUM` / `HIGH` / `VERY HIGH`) and time/token budget allocated (70% impl / 20% validation / 10% planning).
- [ ] Specialist agents assigned (`AGENT 01` coordinates; `AGENT 15` reviews).

## 2. Execution & Scope Guard
- [ ] Every edit maps directly to an active subphase acceptance criterion.
- [ ] No speculative features, no future-subphase work, no unapproved architectural changes.
- [ ] Existing working functionality and user data preserved.

## 3. Validation & Independent Review
- [ ] Relevant automated tests executed and passing (`0` fabricated results).
- [ ] Relevant platform/smoke verification executed and honestly reported.
- [ ] `AGENT 15: INDEPENDENT REVIEWER` verified architecture adherence and non-superficial implementation.
- [ ] `state/progress.json` updated and `python scripts/sync_tracker.py` executed to refresh `docs/SUBPHASE_TRACKER.md`.

## 4. Mandatory Completion Report Format

```text
SUBPHASE:
STATUS:
IMPLEMENTED:
FILES CHANGED:
TESTS PASSED:
TESTS FAILED:
PLATFORMS VERIFIED:
KNOWN ISSUES:
ESTIMATED TIME:
ACTUAL TIME:
TOKEN BUDGET:
TOKENS USED:
ACCEPTANCE CRITERIA:
NEXT SUBPHASE:

Subphase completed. Awaiting your confirmation before proceeding to the next subphase.
```
