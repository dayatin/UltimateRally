#!/usr/bin/env python3
"""
Canonical status tracker CLI for the Ultimate Rally Realism, Microdetails & Full Racing Overhaul.
Manages docs/REALISM_OVERHAUL_TRACKER.json and auto-generates docs/REALISM_OVERHAUL_TRACKER.md.
Enforces strict one-subphase-at-a-time execution (TODO | IN_PROGRESS | BLOCKED | VERIFIED).
"""

import argparse
import json
import sys
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
JSON_PATH = ROOT / "docs" / "REALISM_OVERHAUL_TRACKER.json"
MD_PATH = ROOT / "docs" / "REALISM_OVERHAUL_TRACKER.md"
ALLOWED_STATUSES = {"TODO", "IN_PROGRESS", "BLOCKED", "VERIFIED"}

# Exact 10 Stages (G + S0..S8), 56 Subphases
SCHEMA: list[tuple[str, str, list[tuple[str, str, str, str]]]] = [
    ("SG", "Antigravity IDE Governance & Best-Practices Bootstrap", [
        ("SG.1.1", "G.1", "perceptual-qa-auditor", "Audit existing .agents/, AGENTS.md, GEMINI.md, and validate_antigravity_framework.py"),
        ("SG.1.2", "G.1", "shader-compat-architect", "Create/update specialized Antigravity agents in .agents/agents/<name>/agent.md and ROSTER.md"),
        ("SG.1.3", "G.1", "shader-compat-architect", "Create/update modular model_decision rules in .agents/rules/"),
        ("SG.1.4", "G.1", "perceptual-qa-auditor", "Create/update 5 focused overhaul skills with progressive disclosure references/ and validate"),
        ("SG.2.1", "G.2", "perceptual-qa-auditor", "Append EC-11..EC-16 to ENGINEERING_CONTRACTS.md and QG-11..QG-18 to QUALITY_GATES.md"),
        ("SG.2.2", "G.2", "perceptual-qa-auditor", "Create REALISM_OVERHAUL_TRACKER.json/.md, manage_realism_tracker.py CLI, CHANGELOG.md, TODO.md"),
    ]),
    ("S0", "P0 Bug Fixes, Garage Persistence & Perceptual QA Harness", [
        ("S0.1.1", "0.1", "vehicle-dynamics-engineer", "Implement canonical VehicleBuildSpec (game/src/vehicles/vehicle_build_spec.gd)"),
        ("S0.1.2", "0.1", "vehicle-dynamics-engineer", "Wire SaveManager -> StageLaunchConfig -> rally_stage.gd for full VehicleBuildSpec parity"),
        ("S0.1.3", "0.1", "racing-ai-gameplay-engineer", "Fix duplicate (CC0) labels, dynamic TrackConfig count, and live garage turntable sync"),
        ("S0.2.1", "0.2", "racing-ai-gameplay-engineer", "Fix TachometerDial z-order/layout so RPM needle never overlaps KM/H or gear digits"),
        ("S0.2.2", "0.2", "vehicle-dynamics-engineer", "Replace shared UR-07 plates with unique deterministic plates and distinct AI team liveries"),
        ("S0.2.3", "0.2", "racing-ai-gameplay-engineer", "Fix AiRaceCoordinator start-grid spacing (>=6.5m longitudinal, >=3.8m lateral staggered)"),
        ("S0.3.1", "0.3", "perceptual-qa-auditor", "Create scripts/capture_full_lap_audit.gd capturing 0%/15%/35%/55%/75%/90% across all 13 tracks + garage/night"),
        ("S0.3.2", "0.3", "perceptual-qa-auditor", "Create scripts/audit_frame_metrics.py and add test_garage_stage_persistence.gd"),
    ]),
    ("S1", "gl_compatibility Render Pipeline, Instancing & Exposure", [
        ("S1.1.1", "1.1", "shader-compat-architect", "Batch repeated props/curbs/trees/lights/benches/cars into MultiMeshInstance3D pools (<=650 High / <=320 Mobile)"),
        ("S1.1.2", "1.1", "blender-microdetail-artist", "Consolidate urban/prop textures into mipmapped anisotropic atlases (2-3 material slots/building)"),
        ("S1.2.1", "1.2", "shader-compat-architect", "Calibrate ACES tonemapping & per-biome exposure; fix Russian City snow white-clip <3%"),
        ("S1.2.2", "1.2", "shader-compat-architect", "Tune cascaded PCF shadows, bake Blender vertex AO, and add HDRI sky reflection lookup"),
        ("S1.3.1", "1.3", "racing-ai-gameplay-engineer", "Fix modular spline wrap fposmod(s, track_length) in WorldStreamer/TrackLandmarkLibrary across laps"),
        ("S1.3.2", "1.3", "shader-compat-architect", "Add boot/load shader pre-warm and MultiMesh/particle pool recycling (chunk_p95<=14ms, mem<=1.0MB)"),
    ]),
    ("S2", "Spline Road Kit, Colliders, Surface Truth & Vehicle Physics", [
        ("S2.1.1", "2.1", "shader-compat-architect", "Replace segmented curb bricks with continuous spline-extruded cambered road, gutter, bevelled curb & 3-5m sidewalk"),
        ("S2.1.2", "2.1", "vehicle-dynamics-engineer", "Replace rideable guardrail boxes with continuous inward-deflecting ribbon colliders + test_guardrail_deflection.gd"),
        ("S2.2.1", "2.2", "vehicle-dynamics-engineer", "Fix SurfacePhysicsTable per-wheel surface detection via physics raycast metadata + spline road half-width"),
        ("S2.2.2", "2.2", "vehicle-dynamics-engineer", "Gate dust/sand/snow/water/smoke/skids strictly to per-wheel contact tag + test_surface_truth_on_all_tracks.gd"),
        ("S2.3.1", "2.3", "vehicle-dynamics-engineer", "Tune Pacejka combined-slip, load transfer, anti-roll, gravel/snow power-slide & hydroplaning drag"),
        ("S2.3.2", "2.3", "vehicle-dynamics-engineer", "Implement active Nitrous (N2O) system (earn via drifts/near-misses/slipstream/airtime, surge, flames, FOV, cooldown)"),
        ("S2.3.3", "2.3", "vehicle-dynamics-engineer", "Add jump bump-stop damping/sparks, knockable props, car-to-car scrapes, assists + test_nitrous_drift_jump_physics.gd"),
    ]),
    ("S3", "Terrain, Mountains, Water/Coasts & Microdetail Shaders", [
        ("S3.1.1", "3.1", "shader-compat-architect", "Upgrade TerrainChunkBuilder to domain-warped fBM + eroded glacial valleys, cliff strata >42 deg & vista rings"),
        ("S3.1.2", "3.1", "shader-compat-architect", "Implement gl_compatibility height-blended triplanar terrain splat shader with macro noise breakup"),
        ("S3.2.1", "3.2", "shader-compat-architect", "Upgrade road shader with aggregate micro-normals, racing-line wear, cracks, puddles, kerbs, drains & cat's-eyes"),
        ("S3.3.1", "3.3", "shader-compat-architect", "Build gl_compatibility Gerstner wave + Fresnel + vertex-depth shoreline foam water_surface.gdshader"),
        ("S3.3.2", "3.3", "shader-compat-architect", "Integrate ocean coastline, rivers beneath bridges, oasis lagoons, frozen riverbanks & fordable water crossings"),
    ]),
    ("S4", "Urban City Reconstruction, Foliage, Traffic & Full-Lap Population", [
        ("S4.1.1", "4.1", "shader-compat-architect", "Implement building_window_parallax.gdshader (3D recessed rooms, blinds, sky reflections, night lighting)"),
        ("S4.1.2", "4.1", "blender-microdetail-artist", "Rebuild NYC/Desert/Russian buildings with shopfronts, cornices, fire escapes, mashrabiya, onion domes (>=8/city)"),
        ("S4.2.1", "4.2", "blender-microdetail-artist", "Eliminate icosphere trees; rebuild birch, maple, palm, pine, oak & tropical trees with alpha-scissor leaf cards"),
        ("S4.2.2", "4.2", "blender-microdetail-artist", "Replace moss pillow blobs with MultiMesh grass tufts, shrubs, ferns, wildflowers, desert scrub & scree"),
        ("S4.3.1", "4.3", "racing-ai-gameplay-engineer", "Populate 0%-100% of all tracks with regional street furniture, rally chevrons & cables + test_urban_lap_wrap_density.gd"),
        ("S4.4.1", "4.4", "racing-ai-gameplay-engineer", "Build UrbanTrafficController (active spline-lane civilian traffic synced to signals + varied parked cars)"),
        ("S4.4.2", "4.4", "blender-microdetail-artist", "Upgrade sidewalks and rally hairpins with vertex-animated pedestrians/spectators behind curbs/barriers"),
    ]),
    ("S5", "Vehicle Model Overhaul, Interiors, Damage & Customization", [
        ("S5.1.1", "5.1", "blender-microdetail-artist", "Upgrade all 23 vehicles with smooth normals, panel gaps, splitters, mirrors, wipers, exhausts & tucked suspension"),
        ("S5.1.2", "5.1", "blender-microdetail-artist", "Add multi-spoke rims, brake rotors/calipers, transparent tinted glass, 3D headlights/taillights & dirt/snow masks"),
        ("S5.2.1", "5.2", "blender-microdetail-artist", "Add shared class-matched cockpit interiors (dash, roll-cage, seats, animated wheel, live digital gauge, mirror)"),
        ("S5.3.1", "5.3", "vehicle-dynamics-engineer", "Wire VehicleDamageController to mesh crumple/debris, cracked glass, broken lights, engine smoke & garage repair"),
        ("S5.3.2", "5.3", "racing-ai-gameplay-engineer", "Expand Garage UI customization and replace dark turntable void with a lit motorsport service bay showroom"),
    ]),
    ("S6", "Night Driving, Visibility, Lighting & Weather FX", [
        ("S6.1.1", "6.1", "shader-compat-architect", "Replace pitch-black night void with deep indigo sky, starfield, moon rim light & ambient floor 0.22-0.32"),
        ("S6.1.2", "6.1", "shader-compat-architect", "Add smooth zone-aware exposure adaptation for tunnels, streetlamps & twilight transitions"),
        ("S6.2.1", "6.2", "shader-compat-architect", "Implement dual-beam headlights (Low 55-65m, High/Rally Pod 115-145m), compat light cones & brake bounce"),
        ("S6.2.2", "6.2", "shader-compat-architect", "Add retroreflective spatial shader (>=120m legibility) on markings/chevrons/guardrails + lit service garages"),
        ("S6.3.1", "6.3", "shader-compat-architect", "Add rain streaks + working cockpit wipers, blowing snow/sand drift, puddle ripples, mist & heat shimmer"),
    ]),
    ("S7", "Tracks, Competitive AI & Complete Racing Gameplay", [
        ("S7.1.1", "7.1", "racing-ai-gameplay-engineer", "Upgrade tracks with hairpins, 10-16% grades, blind crests, flyovers (>=6.5m), lit tunnels, fords & GP chicanes"),
        ("S7.2.1", "7.2", "racing-ai-gameplay-engineer", "Scale GP/Circuit grids to 12 cars (8 Mobile) with distinct AI profiles, slipstreaming, nitrous + test_ai_full_grid_race.gd"),
        ("S7.3.1", "7.3", "racing-ai-gameplay-engineer", "Implement 5-light start countdown, sector deltas, position/gap HUD, penalties, drift combos, ghosts & podium"),
        ("S7.3.2", "7.3", "racing-ai-gameplay-engineer", "Build tiered Career Championships, rival standings, sponsors, daily seeds, >=30 achievements, replay & manual gearbox"),
    ]),
    ("S8", "10-View Camera Rig, Audio Polish & Final Release Validation", [
        ("S8.1.1", "8.1", "racing-ai-gameplay-engineer", "Implement all 10 RallyCameraRig views + wall collision avoidance, shake & persisted FOV + test_camera_rig_all_views.gd"),
        ("S8.2.1", "8.2", "racing-ai-gameplay-engineer", "Add distinct engine profiles, straight-cut whine, BOV/anti-lag pops, nitrous hiss, surface audio, reverb & crowds"),
        ("S8.3.1", "8.3", "perceptual-qa-auditor", "Run full regression, perceptual audit, GPU/CPU benchmarks, Windows BOOT_OK build & FINAL_ACCEPTANCE_REPORT.md"),
    ]),
]

INITIAL_VERIFIED: dict[str, str] = {
    "SG.1.1": "docs/audit/SG_1_1_antigravity_governance_audit.md; validate_antigravity_framework.py exit 0",
    "SG.1.2": "Created 5 .agents/agents/<name>/agent.md definitions + synced ROSTER.md; validator exit 0",
    "SG.1.3": "Created 4 model_decision rules in .agents/rules/; validator exit 0 (rules=8, 0 conflicts)",
    "SG.1.4": "Created 5 focused skills + references/ in .agents/skills/; validator exit 0 (skills=30, 0 conflicts)",
    "SG.2.1": "Appended EC-11..EC-16 to docs/ENGINEERING_CONTRACTS.md & QG-11..QG-18 to docs/QUALITY_GATES.md; validator exit 0",
}


def now_iso() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def build_initial() -> dict[str, Any]:
    items: list[dict[str, Any]] = []
    for stage_id, stage_name, subs in SCHEMA:
        for sid, phase, agent, title in subs:
            ev = INITIAL_VERIFIED.get(sid, "")
            status = "VERIFIED" if ev else "TODO"
            items.append({
                "id": sid,
                "stage": stage_id,
                "stage_name": stage_name,
                "phase": phase,
                "agent": agent,
                "title": title,
                "status": status,
                "evidence": ev,
                "blocker_reason": "",
                "updated_at": now_iso(),
            })
    return {
        "program": "Ultimate Rally: Realism, Microdetails & Full Racing Overhaul",
        "total_subphases": len(items),
        "subphases": items,
    }


def render_md(data: dict[str, Any]) -> str:
    subs = data["subphases"]
    total = len(subs)
    counts = {k: sum(1 for s in subs if s["status"] == k) for k in ALLOWED_STATUSES}
    pct = round(counts["VERIFIED"] / total * 100.0, 1) if total else 0.0
    active = [s["id"] for s in subs if s["status"] == "IN_PROGRESS"]
    next_todo = next((s["id"] for s in subs if s["status"] == "TODO"), "NONE")

    lines = [
        "# Ultimate Rally — Realism Overhaul Master Status Tracker",
        "",
        f"**Verified Progress:** **`{counts['VERIFIED']} / {total}` ({pct}%)**  ",
        f"**Status Breakdown:** `VERIFIED`: {counts['VERIFIED']} | `IN_PROGRESS`: {counts['IN_PROGRESS']} | `BLOCKED`: {counts['BLOCKED']} | `TODO`: {counts['TODO']}  ",
        f"**Active Subphase:** `{active[0] if active else 'NONE'}` | **Next Queued:** `{next_todo}`",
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
        "## All Subphases (56 Total)",
        "| ID | Stage | Phase | Agent | Status | Task | Evidence / Blocker |",
        "| :--- | :--- | :--- | :--- | :--- | :--- | :--- |",
    ]
    for s in subs:
        note = s["evidence"] if s["status"] == "VERIFIED" else (s["blocker_reason"] if s["status"] == "BLOCKED" else "—")
        lines.append(
            f"| `{s['id']}` | `{s['stage']}` | `{s['phase']}` | `{s['agent']}` | `{s['status']}` | {s['title']} | {note} |"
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
    ap = argparse.ArgumentParser(description="Manage docs/REALISM_OVERHAUL_TRACKER.json and .md (strict one-subphase-at-a-time).")
    ap.add_argument("--status", action="store_true", help="Print current tracker progress and next queued subphase.")
    ap.add_argument("--start", metavar="ID", help="Transition subphase ID to IN_PROGRESS (fails if another is IN_PROGRESS).")
    ap.add_argument("--verify", metavar="ID", help="Transition subphase ID to VERIFIED (requires --evidence).")
    ap.add_argument("--evidence", default="", help="Verification evidence string for --verify.")
    ap.add_argument("--block", metavar="ID", help="Transition subphase ID to BLOCKED (requires --reason).")
    ap.add_argument("--reason", default="", help="Blocker explanation string for --block.")
    args = ap.parse_args()

    data = load_or_init()
    subs = data["subphases"]

    if args.start:
        active = [s["id"] for s in subs if s["status"] == "IN_PROGRESS" and s["id"] != args.start]
        if active:
            print(f"ERROR: Subphase {active[0]} is already IN_PROGRESS. Complete or block it before starting {args.start}.")
            return 1
        target = find_sub(data, args.start)
        target["status"] = "IN_PROGRESS"
        target["blocker_reason"] = ""
        target["updated_at"] = now_iso()
        save_all(data)
        print(f"OK: {args.start} -> IN_PROGRESS")

    elif args.verify:
        if not args.evidence.strip():
            print("ERROR: --verify requires non-empty --evidence")
            return 1
        target = find_sub(data, args.verify)
        target["status"] = "VERIFIED"
        target["evidence"] = args.evidence.strip()
        target["blocker_reason"] = ""
        target["updated_at"] = now_iso()
        save_all(data)
        print(f"OK: {args.verify} -> VERIFIED")

    elif args.block:
        if not args.reason.strip():
            print("ERROR: --block requires non-empty --reason")
            return 1
        target = find_sub(data, args.block)
        target["status"] = "BLOCKED"
        target["blocker_reason"] = args.reason.strip()
        target["updated_at"] = now_iso()
        save_all(data)
        print(f"OK: {args.block} -> BLOCKED")

    else:
        save_all(data)

    verified = sum(1 for s in subs if s["status"] == "VERIFIED")
    in_prog = [s["id"] for s in subs if s["status"] == "IN_PROGRESS"]
    next_todo = next((s["id"] for s in subs if s["status"] == "TODO"), "NONE")
    print(f"PROGRESS: {verified}/{len(subs)} VERIFIED | IN_PROGRESS={in_prog[0] if in_prog else 'NONE'} | NEXT={next_todo}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
