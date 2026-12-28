#!/usr/bin/env python3
"""Update a subphase in the 6 persistent state JSON files and sync docs/SUBPHASE_TRACKER.md."""

from __future__ import annotations

import argparse
import json
from datetime import datetime, timezone, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STATE_DIR = ROOT / "state"
TRACKER_MD = ROOT / "docs" / "SUBPHASE_TRACKER.md"


def now_ist() -> str:
    ist = timezone(timedelta(hours=5, minutes=30))
    return datetime.now(ist).isoformat(timespec="seconds")


def sync_tracker_md(progress: dict) -> None:
    subphases = progress["subphases"]
    counts: dict[str, int] = {}
    for sp in subphases:
        counts[sp["status"]] = counts.get(sp["status"], 0) + 1

    active_id = progress.get("active_subphase")
    active_sp = next((s for s in subphases if s["subphase_id"] == active_id), None)
    active_desc = (
        f"`{active_id}` (`{active_sp['status']}` / `{active_sp['approval_status']}`)"
        if active_sp
        else "None"
    )

    lines = [
        "# Ultimate Rally: Infinite Horizons — Revised Subphase Tracker (R00–R15)",
        "",
        f"**Last Updated:** `{progress['last_updated']}`  ",
        f"**Active Subphase:** {active_desc}  ",
        f"**Total Subphases:** `{len(subphases)}` across `{len(progress['stages'])}` Stages  ",
        "**Status Summary:** " + ", ".join(f"{k}: {v}" for k, v in sorted(counts.items())),
        "",
        "> Managed by `scripts/update_state.py` & `state/project-progress.json`. Never edit manually.",
        "",
    ]

    by_stage: dict[str, list[dict]] = {}
    for sp in subphases:
        by_stage.setdefault(sp["stage_id"], []).append(sp)

    for stage_id, stage_title in progress["stages"].items():
        lines.append(f"## {stage_id}: {stage_title}")
        lines.append("")
        lines.append("| Subphase | Phase | Title | Owner | Complexity | Status | Approval |")
        lines.append("| :--- | :--- | :--- | :--- | :---: | :---: | :---: |")
        for sp in by_stage.get(stage_id, []):
            owner = sp["assigned_agents"][0] if sp.get("assigned_agents") else ""
            lines.append(
                f"| `{sp['subphase_id']}` | `{sp['phase_id']}` | {sp['title']} | {owner} | {sp['complexity']} | `{sp['status']}` | `{sp['approval_status']}` |"
            )
        lines.append("")

    TRACKER_MD.write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--approve", help="Subphase ID to mark APPROVED")
    ap.add_argument("--complete", help="Subphase ID to mark COMPLETED (PENDING_USER_APPROVAL)")
    ap.add_argument("--actual-time", default="~6 minutes")
    ap.add_argument("--files", nargs="*", default=[])
    ap.add_argument("--tests", nargs="*", default=[])
    ap.add_argument("--test-results", default="PASS")
    ap.add_argument("--evidence", nargs="*", default=[])
    ap.add_argument("--check-summary", default="")
    args = ap.parse_args()

    ts = now_ist()
    prog = json.loads((STATE_DIR / "project-progress.json").read_text(encoding="utf-8"))
    approvals = json.loads((STATE_DIR / "approval-history.json").read_text(encoding="utf-8"))
    budget = json.loads((STATE_DIR / "budget-tracking.json").read_text(encoding="utf-8"))
    val = json.loads((STATE_DIR / "validation-results.json").read_text(encoding="utf-8"))

    sub_by_id = {sp["subphase_id"]: sp for sp in prog["subphases"]}
    sub_ids = [sp["subphase_id"] for sp in prog["subphases"]]

    if args.approve and args.approve in sub_by_id:
        sp = sub_by_id[args.approve]
        sp["status"] = "APPROVED"
        sp["approval_status"] = "APPROVED"
        sp["next_permitted_action"] = "Completed and approved."
        for rec in approvals.get("revised_roadmap_approvals", []):
            if rec["subphase_id"] == args.approve:
                rec["status"] = "APPROVED"
                rec["approved_at"] = ts

    if args.complete and args.complete in sub_by_id:
        sp = sub_by_id[args.complete]
        idx = sub_ids.index(args.complete)
        next_id = sub_ids[idx + 1] if idx + 1 < len(sub_ids) else None
        sp["status"] = "COMPLETED"
        sp["approval_status"] = "PENDING_USER_APPROVAL"
        sp["actual_time"] = args.actual_time
        sp["actual_tokens"] = "Not measurable"
        if args.files:
            sp["files_changed"] = args.files
        if args.tests:
            sp["tests_executed"] = args.tests
        sp["test_results"] = args.test_results
        if args.evidence:
            sp["completion_evidence"] = args.evidence
        sp["next_permitted_action"] = (
            f"Await explicit user approval of {args.complete} before starting {next_id}."
            if next_id
            else "All subphases completed."
        )
        prog["active_subphase"] = args.complete

        active = {
            "stage_id": sp["stage_id"],
            "phase_id": sp["phase_id"],
            "subphase_id": sp["subphase_id"],
            "title": sp["title"],
            "status": "COMPLETED",
            "approval_status": "PENDING_USER_APPROVAL",
            "assigned_agents": sp["assigned_agents"],
            "next_subphase": next_id,
            "updated_at": ts,
        }
        (STATE_DIR / "active-subphase.json").write_text(json.dumps(active, indent=2) + "\n", encoding="utf-8")

        approvals.setdefault("revised_roadmap_approvals", []).append({
            "subphase_id": args.complete,
            "status": "PENDING_USER_APPROVAL",
            "submitted_at": ts,
            "approved_at": None,
        })
        budget.setdefault("entries", []).append({
            "subphase_id": args.complete,
            "complexity": sp["complexity"],
            "estimated_time": sp["estimated_time"],
            "actual_time": args.actual_time,
            "token_budget": sp["estimated_tokens"],
            "tokens_used": "Not measurable",
        })
        val.setdefault("runs", []).append({
            "subphase_id": args.complete,
            "timestamp": ts,
            "summary": args.check_summary or args.test_results,
            "tests": args.tests,
        })

    prog["last_updated"] = ts
    approvals["last_updated"] = ts
    budget["last_updated"] = ts
    val["last_updated"] = ts

    (STATE_DIR / "project-progress.json").write_text(json.dumps(prog, indent=2) + "\n", encoding="utf-8")
    (STATE_DIR / "progress.json").write_text(json.dumps(prog, indent=2) + "\n", encoding="utf-8")
    (STATE_DIR / "approval-history.json").write_text(json.dumps(approvals, indent=2) + "\n", encoding="utf-8")
    (STATE_DIR / "budget-tracking.json").write_text(json.dumps(budget, indent=2) + "\n", encoding="utf-8")
    (STATE_DIR / "validation-results.json").write_text(json.dumps(val, indent=2) + "\n", encoding="utf-8")

    sync_tracker_md(prog)
    print(f"OK: Updated state trackers (approved={args.approve}, completed={args.complete}) and synced SUBPHASE_TRACKER.md.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
