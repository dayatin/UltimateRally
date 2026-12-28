---
name: procedural-world-generation
description: >-
  Generate deterministic endless rally routes, splines, heightfields, surface maps, and biome transitions.
---

# Skill: `procedural-world-generation`

## Purpose
Build an endless, varied, drivable rally world from deterministic seeds with realistic road camber, elevation, and corners.

## Trigger Conditions
Building or modifying spline road generation, terrain synthesis, biome blending, or prop placement.

## Required Inputs
World seed, biome parameters, road width/grade/curvature constraints, surface distribution rules.

## Execution Procedure
1. Generate continuous C1/C2 spline road centerline with elevation, banking/camber, and curvature metadata (for co-driver & AI).
2. Carve roadbed smoothly into procedural heightfield terrain with shoulder/verge blending.
3. Assign surface types (tarmac, gravel, mud, snow) and scatter biome props respecting clearance corridors.
4. Test determinism: identical seed must yield identical spline and chunk geometry.

## Expected Outputs
Deterministic road/terrain generator modules, biome configs, and headless generator tests.

## Validation Criteria
Zero impassable grades, zero terrain seam cracks, deterministic repeatability verified by automated test.

## Failure Handling
If road self-intersects or terrain clips roadbed, tighten curvature/slope constraints and add a seed regression test.

## Completion Criteria
Generator produces verified endless chunks with clean drivable geometry and valid curvature metadata.
