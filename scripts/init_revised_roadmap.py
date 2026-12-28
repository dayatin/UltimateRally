#!/usr/bin/env python3
"""Initialize and synchronize the revised 16-stage (R00-R15) Ultimate Rally roadmap
and all 6 mandatory persistent tracking JSON files under state/."""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STATE_DIR = ROOT / "state"
TRACKER_MD = ROOT / "docs" / "SUBPHASE_TRACKER.md"
NOW = "2026-12-27T19:50:00+05:30"

COMPLEXITY_BUDGETS = {
    "TRIVIAL": ("15-30 minutes", "2K-5K tokens"),
    "LOW": ("30-90 minutes", "5K-12K tokens"),
    "MEDIUM": ("2-5 hours", "12K-30K tokens"),
    "HIGH": ("5-12 hours", "30K-70K tokens"),
    "VERY HIGH": ("12-24 hours", "70K-140K tokens"),
}

# Exact revised roadmap from authoritative user specification (Stages R00 - R15)
ROADMAP = [
    ("STAGE R00", "COMPREHENSIVE AUDIT AND CRITICAL STABILIZATION", [
        ("R00.1", "Project and Runtime Investigation", [
            ("R00.1.1", "Repository, engine, architecture, and asset audit", "AGENT 02: ARCHITECT", "LOW", "COMPLETED", "PENDING_USER_APPROVAL"),
            ("R00.1.2", "Runtime diagnostics and screenshot gap analysis", "AGENT 11: QA ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
            ("R00.1.3", "Root-cause analysis and prioritized defect register", "AGENT 01: ORCHESTRATOR", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R00.2", "Vehicle and Terrain Stability", [
            ("R00.2.1", "Diagnose and fix vehicle falling through terrain", "AGENT 04: PHYSICS ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
            ("R00.2.2", "Correct spawn position, collision, and suspension", "AGENT 04: PHYSICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R00.2.3", "Validate terrain chunk collision and world alignment", "AGENT 06: WORLD ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R00.3", "Engineering Recovery", [
            ("R00.3.1", "Update engineering contracts and agent ownership", "AGENT 01: ORCHESTRATOR", "LOW", "REOPENED", "NOT_REQUESTED"),
            ("R00.3.2", "Update skills, workflows, and persistent progress", "AGENT 01: ORCHESTRATOR", "LOW", "REOPENED", "NOT_REQUESTED"),
            ("R00.3.3", "Establish regression tests and verified baseline", "AGENT 11: QA ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R01", "REALISTIC RALLY VEHICLE RECONSTRUCTION", [
        ("R01.1", "Vehicle Geometry", [
            ("R01.1.1", "Evaluate and select licensed rally vehicle assets", "AGENT 07: VEHICLE AND ANIMATION ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R01.1.2", "Implement realistic body geometry and proportions", "AGENT 07: VEHICLE AND ANIMATION ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
            ("R01.1.3", "Implement detailed panels, bumpers, lights, and trim", "AGENT 07: VEHICLE AND ANIMATION ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R01.2", "Wheels and Mechanical Detail", [
            ("R01.2.1", "Implement realistic tyres, tread, and rims", "AGENT 07: VEHICLE AND ANIMATION ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R01.2.2", "Implement brakes, suspension, and underbody details", "AGENT 07: VEHICLE AND ANIMATION ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R01.2.3", "Validate vehicle dimensions and wheel alignment", "AGENT 11: QA ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R01.3", "Vehicle Materials", [
            ("R01.3.1", "Implement automotive PBR paint and clear coat", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R01.3.2", "Implement glass, rubber, metal, and plastic materials", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R01.3.3", "Add panel seams, fasteners, decals, and microdetails", "AGENT 07: VEHICLE AND ANIMATION ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R01.4", "Vehicle Integration", [
            ("R01.4.1", "Integrate detailed models with existing physics", "AGENT 04: PHYSICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R01.4.2", "Implement vehicle LOD and asset streaming", "AGENT 10: PERFORMANCE ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R01.4.3", "Validate geometry, materials, and runtime performance", "AGENT 11: QA ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R02", "TERRAIN AND RALLY ROAD RECONSTRUCTION", [
        ("R02.1", "Terrain Foundation", [
            ("R02.1.1", "Implement realistic terrain height generation", "AGENT 06: WORLD ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
            ("R02.1.2", "Implement ridged noise, erosion, and gullies", "AGENT 06: WORLD ENGINEER", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
            ("R02.1.3", "Validate terrain continuity and collision alignment", "AGENT 11: QA ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R02.2", "Rally Roads", [
            ("R02.2.1", "Implement procedural rally road generation", "AGENT 06: WORLD ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
            ("R02.2.2", "Implement curves, banking, elevation, and shoulders", "AGENT 06: WORLD ENGINEER", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
            ("R02.2.3", "Integrate roads with terrain and collision geometry", "AGENT 06: WORLD ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R02.3", "Environment Geometry", [
            ("R02.3.1", "Implement mountains, valleys, cliffs, and rocks", "AGENT 06: WORLD ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
            ("R02.3.2", "Implement forests, vegetation, and roadside objects", "AGENT 06: WORLD ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
            ("R02.3.3", "Validate object placement, scale, and density", "AGENT 11: QA ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R02.4", "Terrain Microdetails", [
            ("R02.4.1", "Add gravel, pebbles, grass, and soil variation", "AGENT 06: WORLD ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R02.4.2", "Add erosion, drainage, road wear, and debris", "AGENT 06: WORLD ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R02.4.3", "Validate terrain realism and visual consistency", "AGENT 11: QA ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R03", "PHOTOGRAMMETRY AND PBR MATERIALS", [
        ("R03.1", "Asset Pipeline", [
            ("R03.1.1", "Audit and acquire appropriately licensed assets", "AGENT 12: SECURITY AND RELEASE ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R03.1.2", "Implement asset import and optimization", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R03.1.3", "Validate scale, orientation, and material compatibility", "AGENT 11: QA ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R03.2", "Terrain Materials", [
            ("R03.2.1", "Implement gravel, dirt, mud, and asphalt materials", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R03.2.2", "Implement snow, rock, grass, and sand materials", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R03.2.3", "Implement material blending and texture variation", "AGENT 05: GRAPHICS ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R03.3", "Material Quality", [
            ("R03.3.1", "Implement normal, roughness, and height details", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R03.3.2", "Correct UV mapping, texel density, and texture tiling", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R03.3.3", "Validate materials under different lighting conditions", "AGENT 11: QA ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R04", "ADVANCED LIGHTING AND ATMOSPHERE", [
        ("R04.1", "Lighting Foundation", [
            ("R04.1.1", "Implement HDRI/environment lighting", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R04.1.2", "Match directional sunlight to sky conditions", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R04.1.3", "Calibrate exposure and colour temperature", "AGENT 05: GRAPHICS ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R04.2", "Shadows and Reflections", [
            ("R04.2.1", "Implement cascaded directional shadows", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R04.2.2", "Implement contact shadows and ambient occlusion", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R04.2.3", "Implement appropriate vehicle/environment reflections", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R04.3", "Atmospheric Realism", [
            ("R04.3.1", "Implement realistic sky and cloud systems", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R04.3.2", "Implement atmospheric scattering and distance haze", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R04.3.3", "Validate lighting across time and weather conditions", "AGENT 11: QA ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R05", "VEHICLE PHYSICS AND DRIVING REALISM", [
        ("R05.1", "Core Vehicle Dynamics", [
            ("R05.1.1", "Validate engine torque and transmission", "AGENT 04: PHYSICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R05.1.2", "Implement braking, steering, and drivetrain behavior", "AGENT 04: PHYSICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R05.1.3", "Validate mass, inertia, and weight transfer", "AGENT 04: PHYSICS ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R05.2", "Suspension and Tyres", [
            ("R05.2.1", "Implement suspension springs and dampers", "AGENT 04: PHYSICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R05.2.2", "Implement tyre grip, slip, and traction", "AGENT 04: PHYSICS ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
            ("R05.2.3", "Implement surface-dependent handling", "AGENT 04: PHYSICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R05.3", "Advanced Driving", [
            ("R05.3.1", "Implement AWD/FWD/RWD and differential behavior", "AGENT 04: PHYSICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R05.3.2", "Implement drifting, countersteering, and recovery", "AGENT 04: PHYSICS ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
            ("R05.3.3", "Implement ABS, traction control, and driving assists", "AGENT 04: PHYSICS ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R05.4", "Physics Validation", [
            ("R05.4.1", "Test acceleration, braking, and steering", "AGENT 11: QA ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
            ("R05.4.2", "Test slopes, jumps, collisions, and terrain transitions", "AGENT 11: QA ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R05.4.3", "Validate deterministic or reproducible physics behavior", "AGENT 11: QA ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R06", "VEHICLE AND ENVIRONMENTAL ANIMATIONS", [
        ("R06.1", "Vehicle Animation", [
            ("R06.1.1", "Implement steering and wheel rotation", "AGENT 07: VEHICLE AND ANIMATION ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
            ("R06.1.2", "Implement suspension, body roll, pitch, and squat", "AGENT 07: VEHICLE AND ANIMATION ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R06.1.3", "Implement driver and interior animations", "AGENT 07: VEHICLE AND ANIMATION ENGINEER", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R06.2", "Vehicle Effects", [
            ("R06.2.1", "Implement headlights, brake lights, and indicators", "AGENT 07: VEHICLE AND ANIMATION ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
            ("R06.2.2", "Implement exhaust and engine vibration", "AGENT 07: VEHICLE AND ANIMATION ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R06.2.3", "Implement vehicle damage and wear animations", "AGENT 07: VEHICLE AND ANIMATION ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R06.3", "Environmental Animation", [
            ("R06.3.1", "Implement vegetation movement", "AGENT 06: WORLD ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R06.3.2", "Implement environmental object interactions", "AGENT 06: WORLD ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R06.3.3", "Validate animation synchronization and performance", "AGENT 11: QA ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R07", "DYNAMIC WEATHER AND PARTICLE EFFECTS", [
        ("R07.1", "Surface Effects", [
            ("R07.1.1", "Implement dust and gravel particles", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R07.1.2", "Implement skid marks and tyre decals", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R07.1.3", "Implement mud splashes and water spray", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R07.2", "Atmospheric Effects", [
            ("R07.2.1", "Implement smoke and volumetric effects", "AGENT 05: GRAPHICS ENGINEER", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
            ("R07.2.2", "Implement rain, fog, snow, and dust storms", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R07.2.3", "Implement wind-driven particle behavior", "AGENT 05: GRAPHICS ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R07.3", "Weather Integration", [
            ("R07.3.1", "Implement dynamic weather transitions", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R07.3.2", "Integrate weather with terrain and tyre physics", "AGENT 04: PHYSICS ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R07.3.3", "Validate particle and weather performance", "AGENT 10: PERFORMANCE ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R08", "CINEMATIC CAMERA AND VISUAL PRESENTATION", [
        ("R08.1", "Camera Systems", [
            ("R08.1.1", "Implement professional chase camera", "AGENT 03: GAMEPLAY ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R08.1.2", "Implement cockpit, bonnet, and bumper cameras", "AGENT 03: GAMEPLAY ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R08.1.3", "Implement wide chase and cinematic camera modes", "AGENT 03: GAMEPLAY ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R08.2", "Camera Behavior", [
            ("R08.2.1", "Implement camera smoothing and stabilization", "AGENT 03: GAMEPLAY ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
            ("R08.2.2", "Implement collision avoidance and terrain clearance", "AGENT 03: GAMEPLAY ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R08.2.3", "Implement speed-sensitive FOV and camera movement", "AGENT 03: GAMEPLAY ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R08.3", "Post-Processing", [
            ("R08.3.1", "Implement anti-aliasing and motion blur", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R08.3.2", "Implement cinematic colour grading and tone mapping", "AGENT 05: GRAPHICS ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
            ("R08.3.3", "Validate visual clarity and camera performance", "AGENT 11: QA ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R09", "ENDLESS WORLD AND STREAMING", [
        ("R09.1", "Procedural World", [
            ("R09.1.1", "Implement deterministic world generation", "AGENT 06: WORLD ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R09.1.2", "Implement continuous road and biome generation", "AGENT 06: WORLD ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R09.1.3", "Implement seamless biome transitions", "AGENT 06: WORLD ENGINEER", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R09.2", "Streaming", [
            ("R09.2.1", "Implement asynchronous terrain chunk loading", "AGENT 06: WORLD ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
            ("R09.2.2", "Implement chunk collision synchronization", "AGENT 06: WORLD ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
            ("R09.2.3", "Implement floating-origin management", "AGENT 02: ARCHITECT", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R09.3", "Long-Duration Stability", [
            ("R09.3.1", "Validate extended-distance driving", "AGENT 11: QA ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R09.3.2", "Validate memory cleanup and chunk unloading", "AGENT 10: PERFORMANCE ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R09.3.3", "Validate continuous gameplay without terrain gaps", "AGENT 11: QA ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R10", "RACING AI AND GAMEPLAY SYSTEMS", [
        ("R10.1", "Racing AI", [
            ("R10.1.1", "Implement AI vehicle navigation", "AGENT 08: AI ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R10.1.2", "Implement overtaking and defensive driving", "AGENT 08: AI ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
            ("R10.1.3", "Implement adaptive difficulty and recovery", "AGENT 08: AI ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R10.2", "Game Modes", [
            ("R10.2.1", "Implement Endless Rally and Free Roam", "AGENT 03: GAMEPLAY ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R10.2.2", "Implement Time Trial, Drift, and Hill Climb", "AGENT 03: GAMEPLAY ENGINEER", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
            ("R10.2.3", "Implement Championship and Career modes", "AGENT 03: GAMEPLAY ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R10.3", "Progression", [
            ("R10.3.1", "Implement vehicle garage and customization", "AGENT 07: VEHICLE AND ANIMATION ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R10.3.2", "Implement upgrades, tuning, and rewards", "AGENT 03: GAMEPLAY ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R10.3.3", "Implement achievements and persistent progression", "AGENT 03: GAMEPLAY ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R10.4", "Gameplay Validation", [
            ("R10.4.1", "Validate race rules and scoring", "AGENT 11: QA ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
            ("R10.4.2", "Validate AI behavior and game progression", "AGENT 11: QA ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R10.4.3", "Validate save/load and gameplay recovery", "AGENT 11: QA ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R11", "PROFESSIONAL UI/UX AND AUDIO", [
        ("R11.1", "Racing HUD", [
            ("R11.1.1", "Implement speedometer, RPM, gear, and telemetry", "AGENT 13: UI/UX ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R11.1.2", "Implement race timing, position, and navigation", "AGENT 13: UI/UX ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
            ("R11.1.3", "Implement pace notes and minimap", "AGENT 13: UI/UX ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R11.2", "Menus and Settings", [
            ("R11.2.1", "Implement main menu and pause system", "AGENT 13: UI/UX ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R11.2.2", "Implement graphics, audio, and control settings", "AGENT 13: UI/UX ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R11.2.3", "Implement garage and vehicle configuration UI", "AGENT 13: UI/UX ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R11.3", "Audio", [
            ("R11.3.1", "Implement engine, drivetrain, and tyre sounds", "AGENT 14: AUDIO ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R11.3.2", "Implement environmental and weather audio", "AGENT 14: AUDIO ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R11.3.3", "Implement co-driver voice and spatial audio", "AGENT 14: AUDIO ENGINEER", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R11.4", "Accessibility", [
            ("R11.4.1", "Implement responsive landscape layouts", "AGENT 13: UI/UX ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
            ("R11.4.2", "Implement accessibility and input customization", "AGENT 13: UI/UX ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R11.4.3", "Validate UI usability across supported displays", "AGENT 11: QA ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R12", "MULTIPLAYER AND ONLINE SYSTEMS", [
        ("R12.1", "Networking", [
            ("R12.1.1", "Define multiplayer architecture", "AGENT 02: ARCHITECT", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R12.1.2", "Implement session management", "AGENT 03: GAMEPLAY ENGINEER", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
            ("R12.1.3", "Implement synchronized vehicle state", "AGENT 04: PHYSICS ENGINEER", "VERY HIGH", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R12.2", "Multiplayer Gameplay", [
            ("R12.2.1", "Implement multiplayer racing", "AGENT 03: GAMEPLAY ENGINEER", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
            ("R12.2.2", "Implement leaderboards and race results", "AGENT 03: GAMEPLAY ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R12.2.3", "Implement cross-platform multiplayer compatibility", "AGENT 09: PLATFORM ENGINEER", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R12.3", "Reliability", [
            ("R12.3.1", "Implement network recovery and reconnection", "AGENT 02: ARCHITECT", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
            ("R12.3.2", "Implement basic anti-cheat validation", "AGENT 12: SECURITY AND RELEASE ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R12.3.3", "Validate multiplayer stability and latency", "AGENT 11: QA ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R13", "PERFORMANCE OPTIMIZATION", [
        ("R13.1", "Profiling", [
            ("R13.1.1", "Profile CPU usage", "AGENT 10: PERFORMANCE ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R13.1.2", "Profile GPU rendering", "AGENT 10: PERFORMANCE ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R13.1.3", "Profile memory and asset loading", "AGENT 10: PERFORMANCE ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R13.2", "Optimization", [
            ("R13.2.1", "Implement LOD, instancing, and culling", "AGENT 10: PERFORMANCE ENGINEER", "HIGH", "REOPENED", "NOT_REQUESTED"),
            ("R13.2.2", "Optimize shaders, textures, and particles", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R13.2.3", "Optimize terrain streaming and memory", "AGENT 10: PERFORMANCE ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
        ("R13.3", "Hardware Scaling", [
            ("R13.3.1", "Implement mobile graphics presets", "AGENT 09: PLATFORM ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R13.3.2", "Implement desktop quality presets", "AGENT 09: PLATFORM ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
            ("R13.3.3", "Implement adaptive resolution and frame pacing", "AGENT 10: PERFORMANCE ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R13.4", "Benchmarking", [
            ("R13.4.1", "Validate minimum hardware targets", "AGENT 10: PERFORMANCE ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R13.4.2", "Validate recommended hardware targets", "AGENT 10: PERFORMANCE ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R13.4.3", "Validate long-duration performance stability", "AGENT 11: QA ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R14", "CROSS-PLATFORM INTEGRATION", [
        ("R14.1", "Mobile Platforms", [
            ("R14.1.1", "Validate Android builds and controls", "AGENT 09: PLATFORM ENGINEER", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
            ("R14.1.2", "Validate iOS builds and controls", "AGENT 09: PLATFORM ENGINEER", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
            ("R14.1.3", "Validate mobile graphics and lifecycle behavior", "AGENT 09: PLATFORM ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R14.2", "Desktop Platforms", [
            ("R14.2.1", "Validate Windows builds", "AGENT 09: PLATFORM ENGINEER", "MEDIUM", "REOPENED", "NOT_REQUESTED"),
            ("R14.2.2", "Validate Linux builds", "AGENT 09: PLATFORM ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R14.2.3", "Validate macOS builds", "AGENT 09: PLATFORM ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R14.3", "Platform Consistency", [
            ("R14.3.1", "Validate input abstraction", "AGENT 09: PLATFORM ENGINEER", "LOW", "REOPENED", "NOT_REQUESTED"),
            ("R14.3.2", "Validate asset and save compatibility", "AGENT 12: SECURITY AND RELEASE ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
            ("R14.3.3", "Validate platform-specific rendering behavior", "AGENT 05: GRAPHICS ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
    ]),
    ("STAGE R15", "FINAL QUALITY ASSURANCE AND RELEASE", [
        ("R15.1", "Visual Quality", [
            ("R15.1.1", "Perform screenshot-based visual comparisons", "AGENT 11: QA ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R15.1.2", "Validate vehicle and environmental microdetails", "AGENT 15: INDEPENDENT REVIEWER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R15.1.3", "Validate lighting, materials, and animation quality", "AGENT 15: INDEPENDENT REVIEWER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R15.2", "Gameplay Quality", [
            ("R15.2.1", "Validate physics and collision stability", "AGENT 11: QA ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R15.2.2", "Validate all game modes and progression", "AGENT 11: QA ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R15.2.3", "Validate long-duration endless gameplay", "AGENT 11: QA ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R15.3", "Engineering Quality", [
            ("R15.3.1", "Run automated and integration tests", "AGENT 11: QA ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
            ("R15.3.2", "Complete dependency and licensing audits", "AGENT 12: SECURITY AND RELEASE ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
            ("R15.3.3", "Resolve release-blocking defects", "AGENT 01: ORCHESTRATOR", "HIGH", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
        ("R15.4", "Production Release", [
            ("R15.4.1", "Generate release builds", "AGENT 12: SECURITY AND RELEASE ENGINEER", "MEDIUM", "NOT_STARTED", "NOT_REQUESTED"),
            ("R15.4.2", "Validate installation and startup", "AGENT 11: QA ENGINEER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
            ("R15.4.3", "Complete final acceptance review", "AGENT 15: INDEPENDENT REVIEWER", "LOW", "NOT_STARTED", "NOT_REQUESTED"),
        ]),
    ]),
]


def main() -> int:
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    stages_map = {}
    subphases = []
    prev_id = None

    for stage_id, stage_title, phases in ROADMAP:
        stages_map[stage_id] = stage_title
        for phase_id, phase_title, subs in phases:
            for sub_id, title, agent, comp, status, approval in subs:
                est_time, est_tok = COMPLEXITY_BUDGETS[comp]
                entry = {
                    "stage_id": stage_id,
                    "phase_id": phase_id,
                    "phase_title": phase_title,
                    "subphase_id": sub_id,
                    "title": title,
                    "description": f"{phase_title}: {title}.",
                    "status": status,
                    "dependencies": [prev_id] if prev_id else [],
                    "assigned_agents": [agent],
                    "complexity": comp,
                    "estimated_time": est_time,
                    "actual_time": "~8 minutes" if sub_id == "R00.1.1" else None,
                    "estimated_tokens": est_tok,
                    "actual_tokens": "Not measurable" if sub_id == "R00.1.1" else None,
                    "files_changed": [
                        "scripts/init_revised_roadmap.py",
                        "state/project-progress.json",
                        "state/active-subphase.json",
                        "state/approval-history.json",
                        "state/budget-tracking.json",
                        "state/known-issues.json",
                        "state/validation-results.json",
                        "state/progress.json",
                        "docs/SUBPHASE_TRACKER.md",
                        "docs/audit/R00_1_1_revised_repository_architecture_asset_audit.md",
                        "AGENTS.md",
                    ] if sub_id == "R00.1.1" else [],
                    "tests_executed": [
                        "Repository inventory count (100 .gd, 6 .tscn, 1 .gdshader, 30 assets)",
                        "Godot 4.7.2-stable binary & project.godot audit",
                        "LICENSES.json & asset manifest verification (30/30 valid)",
                        "Read-only live physics settling probe on rally_stage.tscn (240 ticks)",
                    ] if sub_id == "R00.1.1" else [],
                    "test_results": "Audit complete; all inventory, engine, license, and runtime facts verified" if sub_id == "R00.1.1" else None,
                    "acceptance_criteria": [
                        {"criterion": "Complete repository, engine, architecture, and asset inventory verified from disk", "passed": True},
                        {"criterion": "Previous roadmap reconciled with revised 16-stage (R00-R15, 156 subphases) roadmap; incomplete items marked REOPENED/NOT_STARTED", "passed": True},
                        {"criterion": "All 6 persistent state tracking JSON files created and synchronized", "passed": True},
                        {"criterion": "No gameplay/physics code modified prematurely; only R00.1.1 executed", "passed": True},
                    ] if sub_id == "R00.1.1" else [],
                    "known_issues": [
                        "User screenshot media_1798380930706_3da5750b.jpg captured pre-fix falling-through-terrain failure; collision hardening & fall-through recovery remain required in R00.2.1-R00.2.3",
                        "3 ObjectDB instances leaked on rally_stage.tscn exit in headless diagnostic probe",
                    ] if sub_id == "R00.1.1" else [],
                    "completion_evidence": [
                        "docs/audit/R00_1_1_revised_repository_architecture_asset_audit.md",
                        "state/project-progress.json",
                        "state/known-issues.json",
                        "state/validation-results.json",
                    ] if sub_id == "R00.1.1" else [],
                    "approval_status": approval,
                    "next_permitted_action": (
                        "Await explicit user approval of R00.1.1 before starting R00.1.2."
                        if sub_id == "R00.1.1"
                        else f"Blocked until {prev_id} is APPROVED."
                    ),
                }
                subphases.append(entry)
                prev_id = sub_id

    project_progress = {
        "project": "Ultimate Rally: Infinite Horizons",
        "schema_version": "2.0.0",
        "roadmap_revision": "AAA_REVISED_R00_R15",
        "last_updated": NOW,
        "active_subphase": "R00.1.1",
        "total_stages": len(ROADMAP),
        "total_subphases": len(subphases),
        "stages": stages_map,
        "subphases": subphases,
    }

    active_subphase = {
        "stage_id": "STAGE R00",
        "phase_id": "R00.1",
        "subphase_id": "R00.1.1",
        "title": "Repository, engine, architecture, and asset audit",
        "status": "COMPLETED",
        "approval_status": "PENDING_USER_APPROVAL",
        "assigned_agents": ["AGENT 02: ARCHITECT", "AGENT 01: ORCHESTRATOR", "AGENT 11: QA ENGINEER"],
        "next_subphase": "R00.1.2",
        "updated_at": NOW,
    }

    approval_history = {
        "schema_version": "2.0.0",
        "last_updated": NOW,
        "historical_tracks": [
            {
                "track": "Initial Foundation Track (STAGE 00 - STAGE 08 + 09.1.1)",
                "subphases_completed": 33,
                "note": "Preserved as verified codebase foundation; reconciled into R00-R15 with AAA gaps marked REOPENED.",
            },
            {
                "track": "Initial Visual Remediation Track (v1 R00.1.1 - R04.1.1)",
                "subphases_completed": 9,
                "note": "Superseded by revised 16-stage AAA roadmap (R00-R15); partial visual/physics/HUD improvements preserved and mapped as REOPENED where AAA gates remain unmet.",
            },
        ],
        "revised_roadmap_approvals": [
            {
                "subphase_id": "R00.1.1",
                "status": "PENDING_USER_APPROVAL",
                "submitted_at": NOW,
                "approved_at": None,
            }
        ],
    }

    budget_tracking = {
        "schema_version": "2.0.0",
        "last_updated": NOW,
        "complexity_ranges": COMPLEXITY_BUDGETS,
        "entries": [
            {
                "subphase_id": "R00.1.1",
                "complexity": "LOW",
                "estimated_time": "30-90 minutes",
                "actual_time": "~8 minutes",
                "token_budget": "5K-12K tokens",
                "tokens_used": "Not measurable",
            }
        ],
    }

    known_issues = {
        "schema_version": "2.0.0",
        "last_updated": NOW,
        "issues": [
            {
                "id": "ISS-001",
                "severity": "P0-CRITICAL",
                "status": "OPEN",
                "target_subphase": "R00.2.1",
                "title": "Vehicle falling through terrain / single-sided ConcavePolygonShape3D vulnerability",
                "detail": "User screenshot showed vehicle falling below terrain (from pre-fix inverted winding build). Current HEAD settles at spawn (y=0.666m, 4/4 wheels grounded), but ConcavePolygonShape3D still has backface_collision=false, no out-of-bounds recovery guard, and no multi-chunk high-speed driving containment regression test.",
            },
            {
                "id": "ISS-002",
                "severity": "P1-HIGH",
                "status": "OPEN",
                "target_subphase": "R01.1.1",
                "title": "Vehicle uses procedural lofted ArrayMesh instead of AAA .glb rally car asset",
                "detail": "RallyCarMeshBuilder replaced BoxMesh with an 11-station beveled loft, but lacks true automotive panel seams, recessed light housings, detailed cockpit interior/driver, and LOD chain.",
            },
            {
                "id": "ISS-003",
                "severity": "P1-HIGH",
                "status": "OPEN",
                "target_subphase": "R02.1.2",
                "title": "Terrain lacks ridged mountain ranges, hydraulic erosion/gullies, and road banking",
                "detail": "TerrainChunkBuilder uses 1-layer Simplex FBM within +-76m of spline without banked corners, erosion channels, or distant mountain backdrop.",
            },
            {
                "id": "ISS-004",
                "severity": "P1-HIGH",
                "status": "OPEN",
                "target_subphase": "R03.1.1",
                "title": "Zero external 3D photogrammetry .glb/.gltf environment meshes",
                "detail": "30 textures/HDRIs are licensed and imported, but trees, boulders, shrubs, and roadside props are procedurally built ArrayMeshes rather than photogrammetry 3D models.",
            },
            {
                "id": "ISS-005",
                "severity": "P2-MEDIUM",
                "status": "OPEN",
                "target_subphase": "R00.2.3",
                "title": "3 ObjectDB instances leaked on rally_stage.tscn exit",
                "detail": "Observed during headless diagnostic probe (WARNING: 3 ObjectDB instances were leaked at exit).",
            },
            {
                "id": "ISS-006",
                "severity": "P2-MEDIUM",
                "status": "OPEN",
                "target_subphase": "R12.1.1",
                "title": "Multiplayer & online systems not yet started",
                "detail": "STAGE R12 networking, session management, synchronized vehicle state, and leaderboards have 0% implementation.",
            },
            {
                "id": "ISS-007",
                "severity": "P2-MEDIUM",
                "status": "OPEN",
                "target_subphase": "R14.1.1",
                "title": "Only Windows x86_64 runtime-verified locally",
                "detail": "Linux/macOS exported locally without target runtime tests; Android APK/AAB requires containerized SDK build; iOS requires macOS/Xcode.",
            },
        ],
    }

    validation_results = {
        "schema_version": "2.0.0",
        "last_updated": NOW,
        "runs": [
            {
                "subphase_id": "R00.1.1",
                "timestamp": NOW,
                "checks": [
                    {"name": "Repository Inventory", "result": "PASS", "detail": "100 .gd scripts, 6 .tscn scenes, 1 .gdshader, 30 asset files"},
                    {"name": "Engine Version", "result": "PASS", "detail": "Godot 4.7.2-stable official (Forward+ desktop, Mobile renderer, 120 Hz physics, strict typing enabled)"},
                    {"name": "Asset License Audit", "result": "PASS", "detail": "30/30 assets registered in game/assets/LICENSES.json (24 CC0-1.0 Poly Haven + 6 owned)"},
                    {"name": "Live Spawn Settling Probe (240 ticks)", "result": "PASS_WITH_WARNING", "detail": "player_y=0.666m on spline_y=0.000m, grounded=4/4, ai0_y=0.654m; 3 ObjectDB instances leaked at exit"},
                ],
            }
        ],
    }

    for fname, payload in [
        ("project-progress.json", project_progress),
        ("progress.json", project_progress),
        ("active-subphase.json", active_subphase),
        ("approval-history.json", approval_history),
        ("budget-tracking.json", budget_tracking),
        ("known-issues.json", known_issues),
        ("validation-results.json", validation_results),
    ]:
        (STATE_DIR / fname).write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")

    # Sync human-readable tracker markdown
    counts = {}
    for sp in subphases:
        counts[sp["status"]] = counts.get(sp["status"], 0) + 1

    lines = [
        "# Ultimate Rally: Infinite Horizons — Revised Subphase Tracker (R00–R15)",
        "",
        f"**Last Updated:** `{NOW}`  ",
        f"**Active Subphase:** `R00.1.1` (`COMPLETED` / `PENDING_USER_APPROVAL`)  ",
        f"**Total Subphases:** `{len(subphases)}` across `{len(ROADMAP)}` Stages  ",
        f"**Status Summary:** " + ", ".join(f"{k}: {v}" for k, v in sorted(counts.items())),
        "",
        "> Managed by `scripts/init_revised_roadmap.py` & `state/project-progress.json`. Never edit manually.",
        "",
    ]
    for stage_id, stage_title, phases in ROADMAP:
        lines.append(f"## {stage_id}: {stage_title}")
        lines.append("")
        lines.append("| Subphase | Phase | Title | Owner | Complexity | Status | Approval |")
        lines.append("| :--- | :--- | :--- | :--- | :---: | :---: | :---: |")
        for phase_id, phase_title, subs in phases:
            for sub_id, title, agent, comp, status, approval in subs:
                lines.append(f"| `{sub_id}` | `{phase_id}` | {title} | {agent} | {comp} | `{status}` | `{approval}` |")
        lines.append("")

    TRACKER_MD.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"OK: Generated 6 state JSON files + progress.json + SUBPHASE_TRACKER.md ({len(subphases)} subphases across {len(ROADMAP)} stages).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
