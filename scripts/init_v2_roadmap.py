#!/usr/bin/env python3
"""Initialize the updated 17-stage (R00-R16, 153 subphases) AAA overhaul roadmap while preserving verified history."""

from __future__ import annotations

import json
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STATE_DIR = ROOT / "state"
NOW = datetime.now().astimezone().isoformat(timespec="seconds")

ROADMAP: list[tuple[str, str, list[tuple[str, str, list[tuple[str, str, str, str]]]]]] = [
    ("STAGE R00", "PROJECT AUDIT AND BASELINE", [
        ("R00.1", "Repository Assessment", [
            ("R00.1.1", "Audit architecture and dependencies", "LOW", "AGENT 02: ARCHITECT"),
            ("R00.1.2", "Audit assets, rendering, and graphics", "LOW", "AGENT 03: GRAPHICS ENGINEER"),
            ("R00.1.3", "Audit gameplay, physics, and track selection", "LOW", "AGENT 08: GAMEPLAY ENGINEER"),
        ]),
        ("R00.2", "Gap Analysis", [
            ("R00.2.1", "Compare current visuals with expectations", "LOW", "AGENT 04: TECHNICAL ARTIST"),
            ("R00.2.2", "Identify root causes and missing features", "MEDIUM", "AGENT 02: ARCHITECT"),
            ("R00.2.3", "Create prioritized remediation backlog", "LOW", "AGENT 01: ORCHESTRATOR"),
        ]),
        ("R00.3", "Engineering Governance", [
            ("R00.3.1", "Update agents, skills, and workflows", "LOW", "AGENT 01: ORCHESTRATOR"),
            ("R00.3.2", "Update engineering contracts and quality gates", "LOW", "AGENT 02: ARCHITECT"),
            ("R00.3.3", "Update persistent progress and budgets", "LOW", "AGENT 01: ORCHESTRATOR"),
        ]),
    ]),
    ("STAGE R01", "TRACK SELECTION AND CONFIGURATION", [
        ("R01.1", "Event Architecture", [
            ("R01.1.1", "Audit event selection and stage loading", "LOW", "AGENT 08: GAMEPLAY ENGINEER"),
            ("R01.1.2", "Implement data-driven track configurations", "MEDIUM", "AGENT 02: ARCHITECT"),
            ("R01.1.3", "Fix event-to-track mapping", "MEDIUM", "AGENT 08: GAMEPLAY ENGINEER"),
        ]),
        ("R01.2", "Track Identity", [
            ("R01.2.1", "Implement biome-specific terrain generation", "MEDIUM", "AGENT 06: TERRAIN ENGINEER"),
            ("R01.2.2", "Implement unique road and surface profiles", "MEDIUM", "AGENT 06: TERRAIN ENGINEER"),
            ("R01.2.3", "Implement weather and lighting profiles", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
        ]),
        ("R01.3", "Validation", [
            ("R01.3.1", "Validate all four original tracks", "MEDIUM", "AGENT 11: QA ENGINEER"),
            ("R01.3.2", "Verify event-specific physics and gameplay", "MEDIUM", "AGENT 05: PHYSICS ENGINEER"),
            ("R01.3.3", "Capture comparative track screenshots", "LOW", "AGENT 11: QA ENGINEER"),
        ]),
    ]),
    ("STAGE R02", "VEHICLE VISUAL RECONSTRUCTION", [
        ("R02.1", "Geometry", [
            ("R02.1.1", "Select detailed licensed vehicle assets", "HIGH", "AGENT 04: TECHNICAL ARTIST"),
            ("R02.1.2", "Implement realistic body and panel geometry", "HIGH", "AGENT 04: TECHNICAL ARTIST"),
            ("R02.1.3", "Implement wheels, suspension, and mechanical detail", "HIGH", "AGENT 04: TECHNICAL ARTIST"),
        ]),
        ("R02.2", "Materials", [
            ("R02.2.1", "Implement automotive PBR materials", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R02.2.2", "Implement glass, rubber, metal, and clear coat", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R02.2.3", "Implement wear, dirt, rust, and paint damage", "MEDIUM", "AGENT 04: TECHNICAL ARTIST"),
        ]),
        ("R02.3", "Integration", [
            ("R02.3.1", "Integrate vehicle models with physics", "MEDIUM", "AGENT 05: PHYSICS ENGINEER"),
            ("R02.3.2", "Implement vehicle LOD", "MEDIUM", "AGENT 10: PERFORMANCE ENGINEER"),
            ("R02.3.3", "Validate vehicle visual quality and performance", "LOW", "AGENT 11: QA ENGINEER"),
        ]),
    ]),
    ("STAGE R03", "PHOTOGRAMMETRY AND MATERIALS", [
        ("R03.1", "Asset Pipeline", [
            ("R03.1.1", "Acquire licensed photogrammetry assets", "MEDIUM", "AGENT 04: TECHNICAL ARTIST"),
            ("R03.1.2", "Implement import and optimization", "MEDIUM", "AGENT 04: TECHNICAL ARTIST"),
            ("R03.1.3", "Validate asset scale and compatibility", "LOW", "AGENT 11: QA ENGINEER"),
        ]),
        ("R03.2", "Terrain Materials", [
            ("R03.2.1", "Implement gravel, dirt, and rock", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R03.2.2", "Implement asphalt, sand, snow, and mud", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R03.2.3", "Implement texture blending and variation", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
        ]),
        ("R03.3", "Microdetails", [
            ("R03.3.1", "Implement normal and roughness detail", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R03.3.2", "Implement displacement and surface wear", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R03.3.3", "Validate material realism", "LOW", "AGENT 11: QA ENGINEER"),
        ]),
    ]),
    ("STAGE R04", "TERRAIN AND ROAD RECONSTRUCTION", [
        ("R04.1", "Terrain Geometry", [
            ("R04.1.1", "Implement ridged noise", "MEDIUM", "AGENT 06: TERRAIN ENGINEER"),
            ("R04.1.2", "Implement erosion and gullies", "HIGH", "AGENT 06: TERRAIN ENGINEER"),
            ("R04.1.3", "Implement geological formations", "HIGH", "AGENT 06: TERRAIN ENGINEER"),
        ]),
        ("R04.2", "Roads", [
            ("R04.2.1", "Implement realistic road profiles", "MEDIUM", "AGENT 06: TERRAIN ENGINEER"),
            ("R04.2.2", "Implement banking, shoulders, and ruts", "MEDIUM", "AGENT 06: TERRAIN ENGINEER"),
            ("R04.2.3", "Implement road-terrain blending", "MEDIUM", "AGENT 06: TERRAIN ENGINEER"),
        ]),
        ("R04.3", "Terrain Validation", [
            ("R04.3.1", "Validate terrain continuity", "LOW", "AGENT 11: QA ENGINEER"),
            ("R04.3.2", "Validate collision alignment", "LOW", "AGENT 05: PHYSICS ENGINEER"),
            ("R04.3.3", "Validate terrain microdetails", "LOW", "AGENT 11: QA ENGINEER"),
        ]),
    ]),
    ("STAGE R05", "ENVIRONMENT AND BIOME DETAILING", [
        ("R05.1", "Vegetation", [
            ("R05.1.1", "Implement biome-specific vegetation", "MEDIUM", "AGENT 04: TECHNICAL ARTIST"),
            ("R05.1.2", "Implement natural distribution", "MEDIUM", "AGENT 06: TERRAIN ENGINEER"),
            ("R05.1.3", "Implement vegetation LOD and animation", "MEDIUM", "AGENT 10: PERFORMANCE ENGINEER"),
        ]),
        ("R05.2", "Environmental Assets", [
            ("R05.2.1", "Implement rocks and roadside props", "MEDIUM", "AGENT 04: TECHNICAL ARTIST"),
            ("R05.2.2", "Implement bridges, tunnels, and barriers", "HIGH", "AGENT 04: TECHNICAL ARTIST"),
            ("R05.2.3", "Implement environmental microdetails", "MEDIUM", "AGENT 04: TECHNICAL ARTIST"),
        ]),
        ("R05.3", "Environment Validation", [
            ("R05.3.1", "Validate biome identity", "LOW", "AGENT 11: QA ENGINEER"),
            ("R05.3.2", "Validate object scale and placement", "LOW", "AGENT 11: QA ENGINEER"),
            ("R05.3.3", "Validate environmental performance", "LOW", "AGENT 10: PERFORMANCE ENGINEER"),
        ]),
    ]),
    ("STAGE R06", "LIGHTING AND ATMOSPHERE", [
        ("R06.1", "HDRI Lighting", [
            ("R06.1.1", "Implement realistic HDRI skies", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R06.1.2", "Match sunlight to sky", "LOW", "AGENT 03: GRAPHICS ENGINEER"),
            ("R06.1.3", "Calibrate exposure and colour temperature", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
        ]),
        ("R06.2", "Shadows", [
            ("R06.2.1", "Implement directional shadows", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R06.2.2", "Implement contact shadows", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R06.2.3", "Optimize shadow quality", "MEDIUM", "AGENT 10: PERFORMANCE ENGINEER"),
        ]),
        ("R06.3", "Atmosphere", [
            ("R06.3.1", "Implement atmospheric scattering", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R06.3.2", "Implement clouds and distance haze", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R06.3.3", "Validate day-night lighting", "LOW", "AGENT 11: QA ENGINEER"),
        ]),
    ]),
    ("STAGE R07", "VEHICLE PHYSICS AND ANIMATION", [
        ("R07.1", "Physics", [
            ("R07.1.1", "Validate drivetrain and steering", "MEDIUM", "AGENT 05: PHYSICS ENGINEER"),
            ("R07.1.2", "Validate suspension and tyre grip", "MEDIUM", "AGENT 05: PHYSICS ENGINEER"),
            ("R07.1.3", "Validate surface-dependent handling", "MEDIUM", "AGENT 05: PHYSICS ENGINEER"),
        ]),
        ("R07.2", "Animation", [
            ("R07.2.1", "Implement wheel and steering animations", "MEDIUM", "AGENT 04: TECHNICAL ARTIST"),
            ("R07.2.2", "Implement suspension and body movement", "MEDIUM", "AGENT 05: PHYSICS ENGINEER"),
            ("R07.2.3", "Implement driver and mechanical animations", "MEDIUM", "AGENT 04: TECHNICAL ARTIST"),
        ]),
        ("R07.3", "Validation", [
            ("R07.3.1", "Validate vehicle-ground interaction", "LOW", "AGENT 11: QA ENGINEER"),
            ("R07.3.2", "Validate drifting and collisions", "LOW", "AGENT 11: QA ENGINEER"),
            ("R07.3.3", "Validate animation synchronization", "LOW", "AGENT 11: QA ENGINEER"),
        ]),
    ]),
    ("STAGE R08", "PARTICLES AND SURFACE EFFECTS", [
        ("R08.1", "Tyre Effects", [
            ("R08.1.1", "Implement skid decals", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R08.1.2", "Implement gravel and soil particles", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R08.1.3", "Implement dust and mud effects", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
        ]),
        ("R08.2", "Atmospheric Effects", [
            ("R08.2.1", "Implement volumetric smoke", "HIGH", "AGENT 03: GRAPHICS ENGINEER"),
            ("R08.2.2", "Implement wind interaction", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R08.2.3", "Implement weather particles", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
        ]),
        ("R08.3", "Optimization", [
            ("R08.3.1", "Implement GPU instancing", "MEDIUM", "AGENT 10: PERFORMANCE ENGINEER"),
            ("R08.3.2", "Implement particle LOD", "MEDIUM", "AGENT 10: PERFORMANCE ENGINEER"),
            ("R08.3.3", "Validate visual effects performance", "LOW", "AGENT 11: QA ENGINEER"),
        ]),
    ]),
    ("STAGE R09", "CINEMATIC RENDERING AND CAMERA", [
        ("R09.1", "Camera", [
            ("R09.1.1", "Improve chase camera", "MEDIUM", "AGENT 08: GAMEPLAY ENGINEER"),
            ("R09.1.2", "Implement cockpit and cinematic cameras", "MEDIUM", "AGENT 08: GAMEPLAY ENGINEER"),
            ("R09.1.3", "Implement camera collision avoidance", "MEDIUM", "AGENT 08: GAMEPLAY ENGINEER"),
        ]),
        ("R09.2", "Post-Processing", [
            ("R09.2.1", "Implement motion blur", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R09.2.2", "Implement filmic colour grading", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
            ("R09.2.3", "Implement anti-aliasing and tone mapping", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
        ]),
        ("R09.3", "Visual Validation", [
            ("R09.3.1", "Compare before-and-after screenshots", "LOW", "AGENT 11: QA ENGINEER"),
            ("R09.3.2", "Validate camera stability", "LOW", "AGENT 11: QA ENGINEER"),
            ("R09.3.3", "Validate visual quality across devices", "MEDIUM", "AGENT 11: QA ENGINEER"),
        ]),
    ]),
    ("STAGE R10", "ADDITIONAL TRACKS", [
        ("R10.1", "New Environments", [
            ("R10.1.1", "Implement Volcanic Ash Rally", "HIGH", "AGENT 06: TERRAIN ENGINEER"),
            ("R10.1.2", "Implement Tropical Rainforest Rally", "HIGH", "AGENT 06: TERRAIN ENGINEER"),
            ("R10.1.3", "Implement Coastal Cliff Rally", "HIGH", "AGENT 06: TERRAIN ENGINEER"),
        ]),
        ("R10.2", "Additional Biomes", [
            ("R10.2.1", "Implement Autumn Highland Rally", "HIGH", "AGENT 06: TERRAIN ENGINEER"),
            ("R10.2.2", "Implement Night Mountain Rally", "HIGH", "AGENT 06: TERRAIN ENGINEER"),
            ("R10.2.3", "Implement Savannah Dirt Rally", "HIGH", "AGENT 06: TERRAIN ENGINEER"),
        ]),
        ("R10.3", "Integration", [
            ("R10.3.1", "Integrate tracks with championship selection", "MEDIUM", "AGENT 08: GAMEPLAY ENGINEER"),
            ("R10.3.2", "Implement track-specific physics and weather", "MEDIUM", "AGENT 05: PHYSICS ENGINEER"),
            ("R10.3.3", "Validate all ten tracks", "MEDIUM", "AGENT 11: QA ENGINEER"),
        ]),
    ]),
    ("STAGE R11", "GAMEPLAY AND RACING AI", [
        ("R11.1", "AI", [
            ("R11.1.1", "Implement AI navigation", "MEDIUM", "AGENT 07: AI ENGINEER"),
            ("R11.1.2", "Implement overtaking and defensive driving", "MEDIUM", "AGENT 07: AI ENGINEER"),
            ("R11.1.3", "Implement adaptive difficulty", "MEDIUM", "AGENT 07: AI ENGINEER"),
        ]),
        ("R11.2", "Gameplay", [
            ("R11.2.1", "Improve Endless Rally", "MEDIUM", "AGENT 08: GAMEPLAY ENGINEER"),
            ("R11.2.2", "Implement Time Trial and Drift", "MEDIUM", "AGENT 08: GAMEPLAY ENGINEER"),
            ("R11.2.3", "Implement Career and Championship progression", "MEDIUM", "AGENT 08: GAMEPLAY ENGINEER"),
        ]),
        ("R11.3", "Progression", [
            ("R11.3.1", "Implement garage and customization", "MEDIUM", "AGENT 08: GAMEPLAY ENGINEER"),
            ("R11.3.2", "Implement upgrades and rewards", "MEDIUM", "AGENT 08: GAMEPLAY ENGINEER"),
            ("R11.3.3", "Validate save/load and progression", "LOW", "AGENT 11: QA ENGINEER"),
        ]),
    ]),
    ("STAGE R12", "UI/UX AND AUDIO", [
        ("R12.1", "Championship UI", [
            ("R12.1.1", "Redesign event cards", "MEDIUM", "AGENT 12: UI/UX ENGINEER"),
            ("R12.1.2", "Add real track previews", "MEDIUM", "AGENT 12: UI/UX ENGINEER"),
            ("R12.1.3", "Add event information and progress", "MEDIUM", "AGENT 12: UI/UX ENGINEER"),
        ]),
        ("R12.2", "Racing HUD", [
            ("R12.2.1", "Improve speedometer and telemetry", "MEDIUM", "AGENT 12: UI/UX ENGINEER"),
            ("R12.2.2", "Improve minimap and navigation", "MEDIUM", "AGENT 12: UI/UX ENGINEER"),
            ("R12.2.3", "Improve responsive landscape layout", "LOW", "AGENT 12: UI/UX ENGINEER"),
        ]),
        ("R12.3", "Audio", [
            ("R12.3.1", "Implement realistic engine audio", "MEDIUM", "AGENT 13: AUDIO ENGINEER"),
            ("R12.3.2", "Implement terrain and weather audio", "MEDIUM", "AGENT 13: AUDIO ENGINEER"),
            ("R12.3.3", "Implement co-driver and spatial audio", "MEDIUM", "AGENT 13: AUDIO ENGINEER"),
        ]),
    ]),
    ("STAGE R13", "ENDLESS WORLD AND STREAMING", [
        ("R13.1", "Procedural Generation", [
            ("R13.1.1", "Implement deterministic terrain generation", "MEDIUM", "AGENT 06: TERRAIN ENGINEER"),
            ("R13.1.2", "Implement endless roads", "MEDIUM", "AGENT 06: TERRAIN ENGINEER"),
            ("R13.1.3", "Implement biome transitions", "MEDIUM", "AGENT 06: TERRAIN ENGINEER"),
        ]),
        ("R13.2", "Streaming", [
            ("R13.2.1", "Implement asynchronous terrain loading", "MEDIUM", "AGENT 10: PERFORMANCE ENGINEER"),
            ("R13.2.2", "Implement collision synchronization", "MEDIUM", "AGENT 05: PHYSICS ENGINEER"),
            ("R13.2.3", "Implement floating-origin management", "LOW", "AGENT 06: TERRAIN ENGINEER"),
        ]),
        ("R13.3", "Stability", [
            ("R13.3.1", "Validate extended-distance driving", "MEDIUM", "AGENT 11: QA ENGINEER"),
            ("R13.3.2", "Validate memory cleanup", "LOW", "AGENT 10: PERFORMANCE ENGINEER"),
            ("R13.3.3", "Validate world continuity", "LOW", "AGENT 11: QA ENGINEER"),
        ]),
    ]),
    ("STAGE R14", "PERFORMANCE OPTIMIZATION", [
        ("R14.1", "Profiling", [
            ("R14.1.1", "Profile CPU", "LOW", "AGENT 10: PERFORMANCE ENGINEER"),
            ("R14.1.2", "Profile GPU", "LOW", "AGENT 10: PERFORMANCE ENGINEER"),
            ("R14.1.3", "Profile memory", "LOW", "AGENT 10: PERFORMANCE ENGINEER"),
        ]),
        ("R14.2", "Optimization", [
            ("R14.2.1", "Optimize LOD and instancing", "MEDIUM", "AGENT 10: PERFORMANCE ENGINEER"),
            ("R14.2.2", "Optimize shaders and textures", "MEDIUM", "AGENT 10: PERFORMANCE ENGINEER"),
            ("R14.2.3", "Optimize streaming and particles", "MEDIUM", "AGENT 10: PERFORMANCE ENGINEER"),
        ]),
        ("R14.3", "Quality Scaling", [
            ("R14.3.1", "Implement mobile presets", "MEDIUM", "AGENT 09: PLATFORM ENGINEER"),
            ("R14.3.2", "Implement desktop presets", "LOW", "AGENT 09: PLATFORM ENGINEER"),
            ("R14.3.3", "Validate frame pacing and performance", "MEDIUM", "AGENT 10: PERFORMANCE ENGINEER"),
        ]),
    ]),
    ("STAGE R15", "CROSS-PLATFORM VALIDATION", [
        ("R15.1", "Mobile", [
            ("R15.1.1", "Validate Android", "HIGH", "AGENT 09: PLATFORM ENGINEER"),
            ("R15.1.2", "Validate iOS", "HIGH", "AGENT 09: PLATFORM ENGINEER"),
            ("R15.1.3", "Validate mobile controls and lifecycle", "MEDIUM", "AGENT 09: PLATFORM ENGINEER"),
        ]),
        ("R15.2", "Desktop", [
            ("R15.2.1", "Validate Windows", "MEDIUM", "AGENT 09: PLATFORM ENGINEER"),
            ("R15.2.2", "Validate Linux", "MEDIUM", "AGENT 09: PLATFORM ENGINEER"),
            ("R15.2.3", "Validate macOS", "MEDIUM", "AGENT 09: PLATFORM ENGINEER"),
        ]),
        ("R15.3", "Integration", [
            ("R15.3.1", "Validate cross-platform input", "LOW", "AGENT 09: PLATFORM ENGINEER"),
            ("R15.3.2", "Validate save and asset compatibility", "LOW", "AGENT 09: PLATFORM ENGINEER"),
            ("R15.3.3", "Validate rendering consistency", "MEDIUM", "AGENT 03: GRAPHICS ENGINEER"),
        ]),
    ]),
    ("STAGE R16", "FINAL QA AND RELEASE", [
        ("R16.1", "Visual Quality", [
            ("R16.1.1", "Validate vehicle realism", "MEDIUM", "AGENT 11: QA ENGINEER"),
            ("R16.1.2", "Validate environment realism", "MEDIUM", "AGENT 11: QA ENGINEER"),
            ("R16.1.3", "Validate lighting and visual effects", "MEDIUM", "AGENT 11: QA ENGINEER"),
        ]),
        ("R16.2", "Gameplay Quality", [
            ("R16.2.1", "Validate physics and controls", "MEDIUM", "AGENT 11: QA ENGINEER"),
            ("R16.2.2", "Validate all tracks and modes", "MEDIUM", "AGENT 11: QA ENGINEER"),
            ("R16.2.3", "Validate extended gameplay stability", "MEDIUM", "AGENT 11: QA ENGINEER"),
        ]),
        ("R16.3", "Production", [
            ("R16.3.1", "Complete automated testing", "LOW", "AGENT 11: QA ENGINEER"),
            ("R16.3.2", "Complete licensing and security audits", "LOW", "AGENT 14: SECURITY AUDITOR"),
            ("R16.3.3", "Generate and validate release builds", "MEDIUM", "AGENT 09: PLATFORM ENGINEER"),
        ]),
    ]),
]

TIME_MAP = {"LOW": "30-90 minutes", "MEDIUM": "2-5 hours", "HIGH": "5-12 hours", "VERY HIGH": "12-24 hours"}
TOKEN_MAP = {"LOW": "5K-12K tokens", "MEDIUM": "12K-30K tokens", "HIGH": "30K-70K tokens", "VERY HIGH": "70K-140K tokens"}


def main() -> None:
    stages: dict[str, str] = {}
    subphases: list[dict] = []
    prev_id: str | None = None

    for stage_id, stage_title, phases in ROADMAP:
        stages[stage_id] = stage_title
        for phase_id, phase_title, subs in phases:
            for sid, title, cx, agent in subs:
                is_first = sid == "R00.1.1"
                subphases.append({
                    "stage_id": stage_id,
                    "phase_id": phase_id,
                    "phase_title": phase_title,
                    "subphase_id": sid,
                    "title": title,
                    "description": f"{phase_title}: {title}.",
                    "status": "COMPLETED" if is_first else "NOT_STARTED",
                    "dependencies": [] if prev_id is None else [prev_id],
                    "assigned_agents": [agent],
                    "complexity": cx,
                    "estimated_time": TIME_MAP[cx],
                    "actual_time": "~6 minutes" if is_first else "",
                    "estimated_tokens": TOKEN_MAP[cx],
                    "actual_tokens": "Not measurable",
                    "files_changed": [
                        "docs/audit/R00_1_1_v2_architecture_dependencies_audit.md",
                        "scripts/init_v2_roadmap.py",
                    ] if is_first else [],
                    "tests_executed": [
                        "Direct disk inventory (108 .gd, 6 .tscn, 4 .gdshader, 43 files in assets)",
                        "Traced CareerMenu -> StageLaunchConfig -> rally_stage.gd -> WorldStreamer -> RoadSplineGenerator",
                    ] if is_first else [],
                    "test_results": "Audit complete; confirmed P0 track-selection defect (ISS-009) and menu/realism gaps (ISS-010..012)" if is_first else "",
                    "acceptance_criteria": [
                        {"criterion": "Architecture, dependencies, and scene flow audited from disk", "passed": True},
                        {"criterion": "P0 championship track-selection root cause confirmed", "passed": True},
                        {"criterion": "Updated 17-stage (R00-R16, 153 subphases) roadmap synchronized", "passed": True},
                    ] if is_first else [],
                    "known_issues": ["ISS-009 (P0)", "ISS-010 (P1)", "ISS-011 (P1)", "ISS-012 (P1)"] if is_first else [],
                    "completion_evidence": ["docs/audit/R00_1_1_v2_architecture_dependencies_audit.md"] if is_first else [],
                    "approval_status": "PENDING_USER_APPROVAL" if is_first else "NOT_REQUESTED",
                    "next_permitted_action": "Await explicit user approval before activating R00.1.2." if is_first else "",
                })
                prev_id = sid

    prog = {
        "project": "Ultimate Rally: Infinite Horizons",
        "schema_version": "2.0.0",
        "roadmap_revision": "AAA_OVERHAUL_R00_R16",
        "last_updated": NOW,
        "active_subphase": "R00.1.1",
        "total_stages": len(stages),
        "total_subphases": len(subphases),
        "stages": stages,
        "subphases": subphases,
    }
    (STATE_DIR / "project-progress.json").write_text(json.dumps(prog, indent=2) + "\n", encoding="utf-8")

    active = {
        "stage_id": "STAGE R00",
        "phase_id": "R00.1",
        "subphase_id": "R00.1.1",
        "title": "Audit architecture and dependencies",
        "status": "COMPLETED",
        "approval_status": "PENDING_USER_APPROVAL",
        "assigned_agents": ["AGENT 02: ARCHITECT"],
        "next_subphase": "R00.1.2",
        "updated_at": NOW,
    }
    (STATE_DIR / "active-subphase.json").write_text(json.dumps(active, indent=2) + "\n", encoding="utf-8")

    known_path = STATE_DIR / "known-issues.json"
    known = json.loads(known_path.read_text(encoding="utf-8"))
    existing_ids = {i["id"] for i in known.get("issues", [])}
    new_issues = [
        {
            "id": "ISS-009",
            "severity": "P0-CRITICAL",
            "status": "OPEN",
            "target_subphase": "R01.1.3",
            "title": "All 4 championship events launch the same FOREST_GRAVEL track",
            "detail": "StageLaunchConfig drops ev['biome'], rally_stage.gd passes no biome to WorldStreamer, and RoadSplineGenerator defaults to BiomeDefinition.get_all_defaults()[0] (FOREST_GRAVEL).",
        },
        {
            "id": "ISS-010",
            "severity": "P1-HIGH",
            "status": "OPEN",
            "target_subphase": "R12.1.1",
            "title": "Championship event cards contain ~75% empty space",
            "detail": "career_menu.gd expands 2x2 cards vertically with only 3 short labels and 1 button; missing real track previews and event metadata.",
        },
        {
            "id": "ISS-011",
            "severity": "P1-HIGH",
            "status": "OPEN",
            "target_subphase": "R10.1.1",
            "title": "Missing 6 additional rally tracks (Volcanic Ash, Rainforest, Coastal Cliff, Autumn Highland, Night Mountain, Savannah Dirt)",
            "detail": "BiomeDefinition only defines 4 biomes; 10 distinct tracks are required.",
        },
        {
            "id": "ISS-012",
            "severity": "P1-HIGH",
            "status": "OPEN",
            "target_subphase": "R02.1.1",
            "title": "Visual realism gaps observed in live Windows screenshots",
            "detail": "Hero car geometry/materials read basic, gravel road texture repeats, vegetation clusters look uniform, distant mountains lack geological strata, and dust/gravel particles look boxy.",
        },
    ]
    for issue in new_issues:
        if issue["id"] not in existing_ids:
            known["issues"].append(issue)
    known["last_updated"] = NOW
    known_path.write_text(json.dumps(known, indent=2) + "\n", encoding="utf-8")

    # Preserve historical record inside approval-history.json
    ah_path = STATE_DIR / "approval-history.json"
    ah = json.loads(ah_path.read_text(encoding="utf-8")) if ah_path.exists() else {"approvals": []}
    ah.setdefault("roadmap_transitions", []).append({
        "timestamp": NOW,
        "from_revision": "AAA_REVISED_R00_R15",
        "to_revision": "AAA_OVERHAUL_R00_R16",
        "note": "Prior 165/165 subphases archived as verified baseline; reopened under 17-stage (153-subphase) AAA overhaul per user directive.",
    })
    ah_path.write_text(json.dumps(ah, indent=2) + "\n", encoding="utf-8")

    print(f"OK: Initialized AAA_OVERHAUL_R00_R16 ({len(stages)} stages, {len(subphases)} subphases); R00.1.1 COMPLETED (PENDING_USER_APPROVAL).")


if __name__ == "__main__":
    main()
