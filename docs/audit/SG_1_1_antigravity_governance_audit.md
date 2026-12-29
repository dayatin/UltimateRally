# Subphase `SG.1.1` — Antigravity IDE Governance & Framework Audit

**Subphase:** `SG.1.1`  
**Date:** `2026-12-29`  
**Baseline Commit:** `9121ba5` (`main`)  
**Scope:** Read-only audit of `.agents/`, `AGENTS.md`, `GEMINI.md`, `scripts/validate_antigravity_framework.py`, and tracking/contract files against Antigravity IDE best practices and the Realism, Microdetails & Full Racing Overhaul plan.

---

## 1. Verified Current Inventory

| Category | Location | Observed Count / State |
| :--- | :--- | :--- |
| Root Rules | `AGENTS.md`, `GEMINI.md` | Present; both use valid YAML `description` frontmatter (`always_on` implicit at root). |
| Modular Rules | `.agents/rules/*.md` | `4` files (`agent-boundaries.md`, `course-correction-and-budgets.md`, `global-engineering-contract.md`, `project-rally-rules.md`). |
| Agents | `.agents/agents/` | `1` file only (`ROSTER.md` — 15 legacy `AGENT 01–15` + 10-row Urban Reconstruction table). **0** individual `.agents/agents/<name>/agent.md` definitions. |
| Skills | `.agents/skills/*/SKILL.md` | `25` skills, all with valid YAML `name` + `description` frontmatter. **0** `references/` subdirectories and **0** atomic `scripts/` subdirectories. |
| Workflows | `.agents/workflows/*.md` | `17` workflow runbooks (aligned to legacy `R00–R16` / `state/*.json`). |
| Templates | `.agents/templates/*.md` | `3` templates (`adr-template.md`, `quality-gates.md`, `subphase-execution-template.md`). |
| Validator | `scripts/validate_antigravity_framework.py` | Passes (`exit 0`: `skills=25, rules=4, workflows=17, subphases=159, 0 conflicts`). |
| Overhaul Trackers / Logs | `docs/REALISM_OVERHAUL_TRACKER.*`, `CHANGELOG.md`, `TODO.md` | **None exist yet** (`False` / `False` / `False`). |

---

## 2. Governance & Best-Practice Gaps Identified

| Gap ID | Area | Observed Deficit | Planned Subphase |
| :--- | :--- | :--- | :--- |
| `GOV-001` | **Custom Agent Definitions** | `.agents/agents/` contains only `ROSTER.md`; no dedicated `.agents/agents/<name>/agent.md` files exist for the 5 overhaul specialists (`shader-compat-architect`, `blender-microdetail-artist`, `vehicle-dynamics-engineer`, `perceptual-qa-auditor`, `racing-ai-gameplay-engineer`). | `SG.1.2` |
| `GOV-002` | **Rule Frontmatter & Progressive Disclosure** | None of the 4 existing `.agents/rules/*.md` files have YAML frontmatter (`trigger: model_decision` + `description`). No modular rules enforce `gl_compatibility` OpenGL 3.3 / ES 3.0 safety, `MultiMesh` draw-call budgets (`<= 650` Desktop / `<= 320` Mobile), `VehicleBuildSpec` persistence parity, or strict one-subphase-at-a-time gating. | `SG.1.3` |
| `GOV-003` | **Focused Overhaul Skills** | Existing 25 skills lack progressive-disclosure `references/` and black-box `--help` `scripts/` patterns, and none specifically cover `subphase-executor`, `perceptual-visual-audit`, `blender-microdetail-export`, `compat-shader-authoring`, or `garage-persistence-verifier`. | `SG.1.4` |
| `GOV-004` | **Contracts & Quality Gates** | `docs/ENGINEERING_CONTRACTS.md` ends at `EC-10` and `docs/QUALITY_GATES.md` ends at `QG-10`. Missing `EC-11`–`EC-16` (`VehicleBuildSpec` SSOT, Compat draw-call budget, full-lap `0%–100%` population, surface physics truth, non-rideable barriers, night readability `>= 120 m`) and `QG-11`–`QG-18`. | `SG.2.1` |
| `GOV-005` | **Overhaul Status Tracker & Logs** | `docs/REALISM_OVERHAUL_TRACKER.json`, `docs/REALISM_OVERHAUL_TRACKER.md`, `scripts/manage_realism_tracker.py`, `CHANGELOG.md`, and `TODO.md` do not exist yet. | `SG.2.2` |
| `GOV-006` | **Validator Backward Compatibility** | `scripts/validate_antigravity_framework.py` enforces `>= 10` skills (all starting with `---`), `>= 4` rules, `>= 10` workflows, `ROSTER.md` keywords, and `159` subphases in `docs/IMPLEMENTATION_TRACKER.json`. All new Stage G additions must preserve 100% compatibility so `validate_antigravity_framework.py` continues to exit `0`. | `SG.1.2`–`SG.2.2` |

---

## 3. Live Screenshot Defect Cross-Reference (For Upcoming Stages `S0`–`S6`)

Confirmed from the 5 newly uploaded runtime captures (`2026-12-29`):
- **Main Menu (`media_1798552588982_c04a4f13.jpg`):** Duplicate `Q-Dakar 4x4 (CC0) (CC0 4x4)` label (`S0.1.3`), hardcoded `10 Global Tracks` (`S0.1.3`), opaque black glass & high-clearance clipping (`S5.1.1`–`S5.1.2`), dark turntable void (`S5.3.2`).
- **Night Mountain (`media_1798552589110_8b1e4c22.jpg`):** Pitch-black night horizon (`S6.1.1`), bumper-to-bumper AI spawn overlap (`S0.2.3`), shared `UR-07` plates (`S0.2.2`), RPM needle overlapping `15 KM/H` (`S0.2.1`).
- **Russian City (`media_1798552589135_48fa5828.jpg`):** Faceted icosphere birch trees (`S4.2.1`), overexposed snow (`S1.2.1`), segmented curb bricks (`S2.1.1`), RPM needle overlapping `75 KM/H` (`S0.2.1`).
- **Desert City (`media_1798552589027_c9788504.jpg`):** `SAND` surface tag & sand dust spraying on asphalt tarmac (`S2.2.1`–`S2.2.2`), raw sand touching segmented curbs (`S2.1.1`), opaque black rear window (`S5.1.2`).
- **Alpine Tarmac (`media_1798552589068_0a37b180.jpg`):** Car riding on top of flat guardrail beam (`S2.1.2`), spiky cone mountains (`S3.1.1`), moss pillow blobs (`S4.2.2`), blocky rear glass (`S5.1.2`).
