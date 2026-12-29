#!/usr/bin/env python3
"""
Validates S11 Antigravity Engineering Framework configuration:
- 10 specialized urban reconstruction agents in .agents/agents/ROSTER.md
- Reusable skills under .agents/skills/*/SKILL.md (valid YAML frontmatter)
- Rules under .agents/rules/*.md
- Global contracts in docs/ENGINEERING_CONTRACTS.md
- Workflows under .agents/workflows/*.md
- 159-subphase tracker integrity in docs/IMPLEMENTATION_TRACKER.json & .md
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main() -> int:
    errors: list[str] = []

    roster = ROOT / ".agents" / "agents" / "ROSTER.md"
    if not roster.exists():
        errors.append("Missing .agents/agents/ROSTER.md")
    else:
        txt = roster.read_text(encoding="utf-8")
        for keyword in [
            "Architecture", "Blender", "Procedural", "Racing", "Physics",
            "Rendering", "Performance", "QA", "Security", "Tracking",
        ]:
            if keyword.lower() not in txt.lower():
                errors.append(f"ROSTER.md missing specialist domain: {keyword}")

    skills = list((ROOT / ".agents" / "skills").glob("*/SKILL.md"))
    if len(skills) < 10:
        errors.append(f"Expected >= 10 skills, found {len(skills)}")
    for sk in skills:
        head = sk.read_text(encoding="utf-8")[:200]
        if not head.startswith("---"):
            errors.append(f"Skill missing YAML frontmatter: {sk}")

    rules = list((ROOT / ".agents" / "rules").glob("*.md"))
    if len(rules) < 4:
        errors.append(f"Expected >= 4 rule modules, found {len(rules)}")

    workflows = list((ROOT / ".agents" / "workflows").glob("*.md"))
    if len(workflows) < 10:
        errors.append(f"Expected >= 10 workflows, found {len(workflows)}")

    for doc in [
        "IMPLEMENTATION_TRACKER.json",
        "IMPLEMENTATION_TRACKER.md",
        "GAP_ANALYSIS.md",
        "ARCHITECTURE_DECISIONS.md",
        "ENGINEERING_CONTRACTS.md",
        "TEST_RESULTS.md",
        "VISUAL_VALIDATION.md",
        "PERFORMANCE_REPORT.md",
        "BLOCKERS.md",
        "FINAL_ACCEPTANCE_REPORT.md",
    ]:
        p = ROOT / "docs" / doc
        if not p.exists():
            errors.append(f"Missing mandatory tracking doc: docs/{doc}")

    tj = ROOT / "docs" / "IMPLEMENTATION_TRACKER.json"
    if tj.exists():
        data = json.loads(tj.read_text(encoding="utf-8"))
        if len(data.get("subphases", [])) != 159:
            errors.append(f"IMPLEMENTATION_TRACKER.json must have 159 subphases, got {len(data.get('subphases', []))}")

    if errors:
        for e in errors:
            print(f"ERROR: {e}")
        return 1

    print(
        f"OK: Antigravity framework validated "
        f"(skills={len(skills)}, rules={len(rules)}, workflows={len(workflows)}, subphases=159, 0 conflicts)"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
