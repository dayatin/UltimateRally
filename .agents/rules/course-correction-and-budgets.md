# AI Course-Correction & Token/Time Budget Rules

## Pre-Action Gate (Evaluate Before Every Substantial Action)
1. Does this directly support the active subphase?
2. Is this implementation necessary?
3. Does an existing solution already exist in the repository or engine?
4. Is the proposed approach compatible with the architecture?
5. Is the expected value worth the token/time cost?
6. Can the task be completed more simply without violating quality?
7. Does the change preserve working functionality?
8. How will completion be verified?

## Deviation Detection & Recovery
Stop immediately if any of the following occur: scope creep, architectural drift, repeated failed attempts (>2 tries on same root cause without new evidence), excessive token burn, overengineering, unrelated edits, unverified claims, or performance regressions.

When stopping, record:
- **Intended Objective**
- **Actual Deviation**
- **Root Cause**
- **Impact**
- **Corrective Action**

Return to approved scope; never silently introduce major architectural changes.

## Default Complexity Budgets (Planning Ranges)

| Complexity | Estimated Time | Token Budget |
|---|---|---|
| `TRIVIAL` | 15–30 min | 2,000–5,000 |
| `LOW` | 30–90 min | 5,000–12,000 |
| `MEDIUM` | 2–5 hours | 12,000–30,000 |
| `HIGH` | 5–12 hours | 30,000–70,000 |
| `VERY HIGH` | 12–24 hours | 70,000–140,000 |

- Reserve approximately **70%** implementation/integration, **20%** validation/debugging, **10%** planning/coordination.
- Prefer the smallest sufficient budget; calibrate using actual measurements.
- Avoid repeated full-repo scans, rewriting unchanged docs, duplicate investigations, and speculative code.
- Never bypass testing or acceptance criteria to meet a budget limit.
