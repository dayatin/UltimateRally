#!/usr/bin/env python3
"""Validate state/progress.json and regenerate docs/SUBPHASE_TRACKER.md."""

from __future__ import annotations

import json
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STATE_DIR = ROOT / "state"
PROGRESS_PATH = STATE_DIR / "project-progress.json"
TRACKER_PATH = ROOT / "docs" / "SUBPHASE_TRACKER.md"

REQUIRED_STATE_FILES = [
    "project-progress.json",
    "active-subphase.json",
    "approval-history.json",
    "budget-tracking.json",
    "known-issues.json",
    "validation-results.json",
]

VALID_STATUSES = {
    "NOT_STARTED",
    "READY",
    "IN_PROGRESS",
    "BLOCKED",
    "VALIDATING",
    "REVIEW_REQUIRED",
    "COMPLETED",
    "APPROVED",
    "DEFERRED",
    "REOPENED",
}

REQUIRED_SUBPHASE_FIELDS = [
    "stage_id",
    "phase_id",
    "subphase_id",
    "title",
    "description",
    "status",
    "dependencies",
    "assigned_agents",
    "complexity",
    "estimated_time",
    "actual_time",
    "estimated_tokens",
    "actual_tokens",
    "files_changed",
    "tests_executed",
    "test_results",
    "acceptance_criteria",
    "known_issues",
    "completion_evidence",
    "approval_status",
    "next_permitted_action",
]

STATUS_BADGE = {
    "APPROVED": "APPROVED",
    "COMPLETED": "COMPLETED (Awaiting Approval)",
    "IN_PROGRESS": "IN_PROGRESS",
    "VALIDATING": "VALIDATING",
    "REVIEW_REQUIRED": "REVIEW_REQUIRED",
    "READY": "READY",
    "BLOCKED": "BLOCKED",
    "DEFERRED": "DEFERRED",
    "REOPENED": "REOPENED",
    "NOT_STARTED": "NOT_STARTED",
}


def validate(data: dict) -> list[str]:
    errors: list[str] = []
    subphases = data.get("subphases")
    if not isinstance(subphases, list) or not subphases:
        return ["'subphases' must be a non-empty list."]

    seen_ids: set[str] = set()
    in_progress_ids: list[str] = []

    for idx, sp in enumerate(subphases):
        sid = sp.get("subphase_id", f"<index {idx}>")
        for field in REQUIRED_SUBPHASE_FIELDS:
            if field not in sp:
                errors.append(f"Subphase {sid} missing required field '{field}'.")
        status = sp.get("status")
        if status not in VALID_STATUSES:
            errors.append(f"Subphase {sid} has invalid status '{status}'.")
        if sid in seen_ids:
            errors.append(f"Duplicate subphase_id '{sid}'.")
        seen_ids.add(sid)
        if status in {"IN_PROGRESS", "VALIDATING", "REVIEW_REQUIRED"}:
            in_progress_ids.append(sid)

    if len(in_progress_ids) > 1:
        errors.append(f"Multiple active subphases detected: {in_progress_ids}. Only one may be active.")

    for sp in subphases:
        sid = sp.get("subphase_id")
        for dep in sp.get("dependencies", []):
            if dep not in seen_ids:
                errors.append(f"Subphase {sid} references unknown dependency '{dep}'.")

    active = data.get("active_subphase")
    if active and active not in seen_ids:
        errors.append(f"active_subphase '{active}' does not exist in subphases.")

    return errors


def render_markdown(data: dict) -> str:
    subphases = data["subphases"]
    counts = Counter(sp["status"] for sp in subphases)
    total = len(subphases)
    done_count = counts["APPROVED"] + counts["COMPLETED"]

    lines: list[str] = [
        "# Ultimate Rally: Infinite Horizons — Subphase Tracker",
        "",
        "> **Auto-generated from `state/progress.json` via `python scripts/sync_tracker.py`. Do not edit manually.**",
        "",
        f"- **Last Updated:** `{data.get('last_updated', 'unknown')}`",
        f"- **Active Subphase:** `{data.get('active_subphase', 'none')}`",
        f"- **Overall Progress:** `{done_count} / {total}` subphases completed/approved (`{counts['APPROVED']}` approved, `{counts['COMPLETED']}` awaiting approval, `{counts['IN_PROGRESS']}` in progress, `{counts['BLOCKED']}` blocked, `{counts['NOT_STARTED'] + counts['READY']}` remaining)",
        "",
        "## Status Summary",
        "",
        "| Status | Count |",
        "|---|---:|",
    ]
    for st in ["APPROVED", "COMPLETED", "IN_PROGRESS", "VALIDATING", "REVIEW_REQUIRED", "READY", "BLOCKED", "REOPENED", "NOT_STARTED", "DEFERRED"]:
        if counts[st] > 0 or st in {"APPROVED", "COMPLETED", "IN_PROGRESS", "REOPENED", "NOT_STARTED"}:
            lines.append(f"| `{st}` | {counts[st]} |")

    lines.append("")
    lines.append("## Complete Subphase Roadmap")
    lines.append("")

    current_stage = None
    for sp in subphases:
        stage = sp["stage_id"]
        if stage != current_stage:
            current_stage = stage
            stage_title = data.get("stages", {}).get(stage, stage)
            lines.append(f"### {stage} — {stage_title}")
            lines.append("")
            lines.append("| Subphase | Title | Status | Complexity | Est. Time | Approval | Dependencies |")
            lines.append("|---|---|---|---|---|---|---|")
        deps = ", ".join(sp["dependencies"]) if sp["dependencies"] else "—"
        status_label = STATUS_BADGE.get(sp["status"], sp["status"])
        lines.append(
            f"| `{sp['subphase_id']}` | {sp['title']} | **{status_label}** | `{sp['complexity']}` | {sp['estimated_time']} | `{sp['approval_status']}` | {deps} |"
        )
        lines.append("") if False else None

    # Re-format cleanly with blank lines between stage tables
    out: list[str] = []
    for i, line in enumerate(lines):
        if line.startswith("### ") and i > 0 and out[-1] != "":
            out.append("")
        out.append(line)
    out.append("")
    return "\n".join(out)


def main() -> int:
    for fname in REQUIRED_STATE_FILES:
        fpath = STATE_DIR / fname
        if not fpath.exists():
            print(f"ERROR: Missing required state file {fpath}", file=sys.stderr)
            return 1
        try:
            json.loads(fpath.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            print(f"ERROR: Invalid JSON in {fpath}: {exc}", file=sys.stderr)
            return 1
    data = json.loads(PROGRESS_PATH.read_text(encoding="utf-8"))
    errors = validate(data)
    if errors:
        print("VALIDATION FAILED:", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)
        return 1
    md = render_markdown(data)
    TRACKER_PATH.parent.mkdir(parents=True, exist_ok=True)
    TRACKER_PATH.write_text(md, encoding="utf-8")
    print(f"OK: Validated {len(data['subphases'])} subphases and synced {TRACKER_PATH}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
