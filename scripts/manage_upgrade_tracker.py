#!/usr/bin/env python3
"""
Canonical status tracker CLI for Ultimate Rally: All-Track & All-Vehicle Upgrade Overhaul (S0-S5).
Manages docs/UPGRADE_OVERHAUL_TRACKER.json and auto-generates docs/UPGRADE_OVERHAUL_TRACKER.md.
Enforces strict one-subphase-at-a-time execution:
  PENDING | IN_PROGRESS | VERIFIED | FAILED | BLOCKED | UNVERIFIED
"""

from __future__ import annotations

import argparse
import json
import sys
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
JSON_PATH = ROOT / "docs" / "UPGRADE_OVERHAUL_TRACKER.json"
MD_PATH = ROOT / "docs" / "UPGRADE_OVERHAUL_TRACKER.md"
ALLOWED_STATUSES = {"PENDING", "IN_PROGRESS", "VERIFIED", "FAILED", "BLOCKED", "UNVERIFIED"}

# Exact 6 Stages (S0..S5), 25 Subphases
SCHEMA: list[tuple[str, str, list[tuple[str, str, str, str, str]]]] = [
    ("S0", "Antigravity IDE Governance & Tracker Bootstrap", [
        ("S0.1.1", "0.1", "perceptual-qa-auditor", "Audit existing governance (.agents/, EC-01..16, QG-01..18, manage_realism_tracker.py)", "python scripts/validate_antigravity_framework.py"),
        ("S0.1.2", "0.1", "shader-compat-architect", "Update/add Asset & Material Parity and Corridor-First Set Dressing rules & specialist agents", "python scripts/validate_antigravity_framework.py"),
        ("S0.1.3", "0.1", "perceptual-qa-auditor", "Add upgrade-subphase, audit-corridor-density, vehicle-glb-swap & tier-benchmark skills/workflows", "python scripts/validate_antigravity_framework.py"),
        ("S0.1.4", "0.1", "perceptual-qa-auditor", "Append EC-17..EC-20 to ENGINEERING_CONTRACTS.md and QG-19..QG-22 to QUALITY_GATES.md", "python scripts/validate_antigravity_framework.py"),
        ("S0.1.5", "0.1", "perceptual-qa-auditor", "Create manage_upgrade_tracker.py, seed UPGRADE_OVERHAUL_TRACKER.{json,md}, validate framework", "python scripts/validate_antigravity_framework.py"),
    ]),
    ("S1", "Baseline Hygiene, Log Cleanup & Desktop High/Ultra Tier", [
        ("S1.1.1", "1.1", "perceptual-qa-auditor", "Fix benign visibility_range_end null log, ObjectDB leaks in test_vehicle_rig_animation.gd & profile_gpu.gd cache notice", "python scripts/run_tests.py"),
        ("S1.1.2", "1.1", "blender-microdetail-artist", "Audit & remove any floating purple/green debug wedges or stray placeholder meshes across all 13 tracks", "scripts/capture_full_lap_audit.gd + scripts/audit_frame_metrics.py"),
        ("S1.1.3", "1.1", "shader-compat-architect", "Add Desktop High/Ultra GraphicsQualityProfile (<=950 DC, 1024/2048 atlases, zero Vulkan flags) keeping Baseline <=650 DC", "scripts/profile_gpu.gd --preset=default & --preset=high"),
    ]),
    ("S2", "All 23 Vehicles Overhaul (Exterior, Interior, Shaders & LODs)", [
        ("S2.1.1", "2.1", "blender-microdetail-artist", "Upgrade first 7 procedural RallyVehicleRig models to sculpted widebody GLB silhouettes", "python scripts/validate_glb.py --check-ground"),
        ("S2.1.2", "2.1", "blender-microdetail-artist", "Upgrade remaining 7 procedural RallyVehicleRig models & validate all 23 vehicles", "python scripts/validate_glb.py --check-ground && python scripts/validate_assets.py"),
        ("S2.1.3", "2.1", "shader-compat-architect", "Upgrade compat_hdri_reflection.gdshader & bounded rocker/diffuser/wheel-well dirt/mud/snow wear masks", "python scripts/run_tests.py"),
        ("S2.1.4", "2.1", "blender-microdetail-artist", "Upgrade enable_compact_grid_proxy() to textured ground-hugging LOD2 proxy w/ lights (<=650 DC)", "scripts/capture_full_lap_audit.gd --tracks=new_york_city_gp"),
        ("S2.1.5", "2.1", "vehicle-dynamics-engineer", "Refine CockpitInteriorBuilder material separation & verify VehicleDamageController crumple/glass/sparks/debris", "python scripts/run_tests.py"),
    ]),
    ("S3", "3 Urban Grand Prix Circuits (NYC, Desert, Russian)", [
        ("S3.1.1", "3.1", "shader-compat-architect", "Upgrade urban texture atlases (1024x1024 Desktop / 512x512 Mobile: brick, mortar normal, pavers, cracks, salt curbs)", "python scripts/run_tests.py"),
        ("S3.1.2", "3.1", "blender-microdetail-artist", "new_york_city_gp (4.8 km) corridor set-dressing (water towers, fire escapes, awnings, blades, hydrants, mailboxes, cabs, maples)", "scripts/capture_full_lap_audit.gd --tracks=new_york_city_gp"),
        ("S3.1.3", "3.1", "blender-microdetail-artist", "russian_city_winter_gp (5.4 km) corridor set-dressing (girder bridges, trolley wires, Cyrillic signs, balconies, shelters, birches, snow<=0.78)", "scripts/capture_full_lap_audit.gd --tracks=russian_city_winter_gp"),
        ("S3.1.4", "3.1", "blender-microdetail-artist", "desert_city_mirage (5.2 km) corridor set-dressing (sandstone normals, market canopies, lamps, oasis reeds, SUVs, dune-to-curb blends)", "scripts/capture_full_lap_audit.gd --tracks=desert_city_mirage"),
    ]),
    ("S4", "10 Natural & Rural Rally Stages", [
        ("S4.1.1", "4.1", "blender-microdetail-artist", "Upgrade shared start-line service-park apron (weathered garages, tents, tire stacks, tool chests, generators, banners, poles, crowds)", "scripts/capture_full_lap_audit.gd"),
        ("S4.1.2", "4.1", "blender-microdetail-artist", "Upgrade Tropical Rainforest & Coastal Cliff (layered palms/banana/ferns/grass, mossy rocks, wet laterite mud puddles roughness<=0.12)", "scripts/capture_full_lap_audit.gd --tracks=tropical_rainforest_rally,coastal_cliff_rally"),
        ("S4.1.3", "4.1", "blender-microdetail-artist", "Deepen Forest Gravel, Autumn Highland, Alpine Tarmac & Savannah shoulder foliage, ruts, culverts, puddles & horizon ridges", "scripts/capture_full_lap_audit.gd --tracks=club_forest_rally,autumn_highland_rally,alpine_tarmac_cup,savannah_dirt_rally"),
        ("S4.1.4", "4.1", "shader-compat-architect", "Refine Desert Canyon, Nordic Snow, Volcanic Ash & Night Mountain splatmaps, 165-175m retroreflectors & 0.272 ambient floor", "scripts/capture_full_lap_audit.gd --tracks=desert_canyon_raid,nordic_ice_masters,volcanic_ash_rally,night_mountain_rally"),
    ]),
    ("S5", "Full Verification, Benchmarking, Release & Docs", [
        ("S5.1.1", "5.1", "perceptual-qa-auditor", "Run full static, GLB, asset license, security, framework & >=247 headless test suite with spotless logs", "python scripts/run_tests.py && python scripts/validate_assets.py && python scripts/security_audit.py"),
        ("S5.1.2", "5.1", "shader-compat-architect", "Run CPU/streaming benchmarks & GPU profiling on Baseline (<=650 DC) and Desktop High (<=950 DC)", "python scripts/run_benchmark.py && scripts/profile_gpu.gd"),
        ("S5.1.3", "5.1", "perceptual-qa-auditor", "Run 82-frame+ OpenGL 3.3 perceptual audit (0 violations) & before/after contact sheets", "scripts/capture_full_lap_audit.gd && python scripts/audit_frame_metrics.py"),
        ("S5.1.4", "5.1", "perceptual-qa-auditor", "Build Windows BOOT_OK exe, update walkthrough/CHANGELOG/TODO/BLOCKERS (external hardware honestly UNVERIFIED)", "python scripts/build_windows.py"),
    ]),
]

INITIAL_SEED: dict[str, dict[str, Any]] = {
    "S0.1.1": {
        "status": "VERIFIED",
        "files_touched": [],
        "measured_metrics": "Audited 5 agents, 8 rules, 30 skills, 17 workflows, EC-01..16, QG-01..18; found Vulkan flags & 1100/1600 DC budgets in graphics_quality_profile.gd",
        "evidence_path": "docs/UPGRADE_OVERHAUL_TRACKER.md#S0.1.1",
        "commit_sha": "1f2215b",
    },
    "S0.1.2": {
        "status": "VERIFIED",
        "files_touched": [
            ".agents/agents/ROSTER.md",
            ".agents/agents/blender-microdetail-artist/agent.md",
            ".agents/agents/shader-compat-architect/agent.md",
            ".agents/rules/asset-material-parity.md",
            ".agents/rules/corridor-set-dressing.md",
            ".agents/rules/multimesh-draw-call-budget.md",
            ".agents/rules/one-subphase-gating.md",
        ],
        "measured_metrics": "validate_antigravity_framework.py exit 0 (skills=30, rules=10, workflows=17, subphases=159, 0 conflicts)",
        "evidence_path": ".agents/rules/asset-material-parity.md",
        "commit_sha": "bf292d2",
    },
    "S0.1.3": {
        "status": "VERIFIED",
        "files_touched": [
            ".agents/skills/upgrade-subphase/SKILL.md",
            ".agents/skills/audit-corridor-density/SKILL.md",
            ".agents/skills/vehicle-glb-swap/SKILL.md",
            ".agents/skills/tier-benchmark/SKILL.md",
            ".agents/workflows/upgrade-subphase.md",
            ".agents/workflows/audit-corridor-density.md",
            ".agents/workflows/vehicle-glb-swap.md",
            ".agents/workflows/tier-benchmark.md",
        ],
        "measured_metrics": "validate_antigravity_framework.py exit 0 (skills=34, rules=10, workflows=21, subphases=159, 0 conflicts)",
        "evidence_path": ".agents/workflows/upgrade-subphase.md",
        "commit_sha": "4390502",
    },
    "S0.1.4": {
        "status": "VERIFIED",
        "files_touched": [
            "docs/ENGINEERING_CONTRACTS.md",
            "docs/QUALITY_GATES.md",
        ],
        "measured_metrics": "Appended EC-17..EC-20 and QG-19..QG-22; synced QG-11..QG-18 PASS; validator exit 0",
        "evidence_path": "docs/ENGINEERING_CONTRACTS.md",
        "commit_sha": "c179c90",
    },
}


def now_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def build_initial() -> dict[str, Any]:
    items: list[dict[str, Any]] = []
    for stage_id, stage_name, subs in SCHEMA:
        for sid, phase, owner_agent, title, ver_cmd in subs:
            seed = INITIAL_SEED.get(sid, {})
            items.append({
                "id": sid,
                "stage": stage_id,
                "stage_name": stage_name,
                "phase": phase,
                "title": title,
                "owner_agent": owner_agent,
                "status": seed.get("status", "PENDING"),
                "files_touched": seed.get("files_touched", []),
                "verification_command": ver_cmd,
                "measured_metrics": seed.get("measured_metrics", ""),
                "evidence_path": seed.get("evidence_path", ""),
                "commit_sha": seed.get("commit_sha", ""),
                "updated_at": now_iso(),
            })
    return {
        "program": "Ultimate Rally: All-Track & All-Vehicle Upgrade Overhaul (S0-S5)",
        "baseline_sha": "1f2215b",
        "total_subphases": len(items),
        "subphases": items,
    }


def render_md(data: dict[str, Any]) -> str:
    subs = data["subphases"]
    total = len(subs)
    counts = {k: sum(1 for s in subs if s["status"] == k) for k in ("VERIFIED", "IN_PROGRESS", "BLOCKED", "FAILED", "UNVERIFIED", "PENDING")}
    pct = round(counts["VERIFIED"] / total * 100.0, 1) if total else 0.0
    active = [s["id"] for s in subs if s["status"] == "IN_PROGRESS"]
    next_pending = next((s["id"] for s in subs if s["status"] == "PENDING"), "NONE")

    lines = [
        "# Ultimate Rally — Upgrade Overhaul Master Status Tracker (`S0`–`S5`)",
        "",
        f"**Verified Progress:** **`{counts['VERIFIED']} / {total}` ({pct}%)**  ",
        f"**Baseline SHA:** `{data.get('baseline_sha', '1f2215b')}`  ",
        f"**Status Breakdown:** `VERIFIED`: {counts['VERIFIED']} | `IN_PROGRESS`: {counts['IN_PROGRESS']} | `PENDING`: {counts['PENDING']} | `BLOCKED`: {counts['BLOCKED']} | `FAILED`: {counts['FAILED']} | `UNVERIFIED`: {counts['UNVERIFIED']}  ",
        f"**Active Subphase:** `{active[0] if active else 'NONE'}` | **Next Queued:** `{next_pending}`",
        "",
        "## Stage Summary",
        "| Stage | Name | Verified | Total | Progress |",
        "| :--- | :--- | ---: | ---: | ---: |",
    ]
    stage_order: list[str] = []
    stage_map: dict[str, dict[str, Any]] = {}
    for s in subs:
        st = s["stage"]
        if st not in stage_map:
            stage_order.append(st)
            stage_map[st] = {"name": s["stage_name"], "verified": 0, "total": 0}
        stage_map[st]["total"] += 1
        if s["status"] == "VERIFIED":
            stage_map[st]["verified"] += 1
    for st in stage_order:
        info = stage_map[st]
        spct = round(info["verified"] / info["total"] * 100.0, 1)
        lines.append(f"| `{st}` | {info['name']} | {info['verified']} | {info['total']} | {spct}% |")

    lines += [
        "",
        f"## All Subphases ({total} Total)",
        "| ID | Stage | Phase | Owner Agent | Status | Commit | Title | Metrics / Evidence |",
        "| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |",
    ]
    for s in subs:
        note = s["measured_metrics"] or s["evidence_path"] or "—"
        sha = f"`{s['commit_sha']}`" if s["commit_sha"] else "—"
        lines.append(
            f"| `{s['id']}` | `{s['stage']}` | `{s['phase']}` | `{s['owner_agent']}` | `{s['status']}` | {sha} | {s['title']} | {note} |"
        )
    lines.append("")
    return "\n".join(lines)


def save_all(data: dict[str, Any]) -> None:
    JSON_PATH.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    MD_PATH.write_text(render_md(data), encoding="utf-8")


def load_or_init() -> dict[str, Any]:
    if JSON_PATH.exists():
        return json.loads(JSON_PATH.read_text(encoding="utf-8"))
    data = build_initial()
    save_all(data)
    return data


def find_sub(data: dict[str, Any], sid: str) -> dict[str, Any]:
    for s in data["subphases"]:
        if s["id"] == sid:
            return s
    raise SystemExit(f"ERROR: Unknown subphase ID '{sid}'")


def main() -> int:
    ap = argparse.ArgumentParser(description="Manage docs/UPGRADE_OVERHAUL_TRACKER.json and .md (one subphase at a time).")
    ap.add_argument("--status", action="store_true", help="Print current tracker progress and next queued subphase.")
    ap.add_argument("--start", metavar="ID", help="Set subphase ID to IN_PROGRESS (fails if another is IN_PROGRESS).")
    ap.add_argument("--verify", metavar="ID", help="Set subphase ID to VERIFIED (requires --evidence and --metrics).")
    ap.add_argument("--evidence", default="", help="Evidence path/reference for --verify.")
    ap.add_argument("--metrics", default="", help="Measured metrics summary for --verify.")
    ap.add_argument("--commit", default="", help="Commit SHA for --verify.")
    ap.add_argument("--files", default="", help="Comma-separated list of touched files for --verify.")
    ap.add_argument("--block", metavar="ID", help="Set subphase ID to BLOCKED (requires --reason).")
    ap.add_argument("--fail", metavar="ID", help="Set subphase ID to FAILED (requires --reason).")
    ap.add_argument("--reason", default="", help="Explanation for --block or --fail.")
    args = ap.parse_args()

    data = load_or_init()
    subs = data["subphases"]

    if args.start:
        active = [s["id"] for s in subs if s["status"] == "IN_PROGRESS" and s["id"] != args.start]
        if active:
            print(f"ERROR: Subphase {active[0]} is already IN_PROGRESS. Finish or block it before starting {args.start}.")
            return 1
        target = find_sub(data, args.start)
        target["status"] = "IN_PROGRESS"
        target["updated_at"] = now_iso()
        save_all(data)
        print(f"OK: {args.start} -> IN_PROGRESS")
    elif args.verify:
        if not args.evidence.strip():
            print("ERROR: --verify requires non-empty --evidence")
            return 1
        target = find_sub(data, args.verify)
        target["status"] = "VERIFIED"
        target["evidence_path"] = args.evidence.strip()
        if args.metrics.strip():
            target["measured_metrics"] = args.metrics.strip()
        if args.commit.strip():
            target["commit_sha"] = args.commit.strip()
        if args.files.strip():
            target["files_touched"] = [f.strip() for f in args.files.split(",") if f.strip()]
        target["updated_at"] = now_iso()
        save_all(data)
        print(f"OK: {args.verify} -> VERIFIED")
    elif args.block or args.fail:
        tid = args.block or args.fail
        new_st = "BLOCKED" if args.block else "FAILED"
        if not args.reason.strip():
            print(f"ERROR: --{new_st.lower()} requires non-empty --reason")
            return 1
        target = find_sub(data, tid)
        target["status"] = new_st
        target["measured_metrics"] = f"{new_st}: {args.reason.strip()}"
        target["updated_at"] = now_iso()
        save_all(data)
        print(f"OK: {tid} -> {new_st}")
    else:
        save_all(data)

    verified = sum(1 for s in subs if s["status"] == "VERIFIED")
    in_prog = [s["id"] for s in subs if s["status"] == "IN_PROGRESS"]
    next_p = next((s["id"] for s in subs if s["status"] == "PENDING"), "NONE")
    print(f"PROGRESS: {verified}/{len(subs)} VERIFIED | IN_PROGRESS={in_prog[0] if in_prog else 'NONE'} | NEXT={next_p}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
