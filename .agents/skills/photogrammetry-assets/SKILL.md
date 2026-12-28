---
name: photogrammetry-assets
description: >-
  Ingest, optimize, compress, and validate photogrammetry-based 3D environment and surface assets with strict license tracking.
---

# Skill: `photogrammetry-assets`

## Purpose
Integrate photorealistic scanned rocks, foliage, road surfaces, and props within strict disk and VRAM budgets.

## Trigger Conditions
Importing or optimizing scanned 3D meshes, PBR terrain textures, or biome prop kits.

## Required Inputs
Source asset files, license metadata, target polycount/VRAM budgets per LOD.

## Execution Procedure
1. Verify asset license compatibility and log provenance in `assets/LICENSES.json`.
2. Generate or validate LOD0-LOD3 mesh chains and collision shapes.
3. Configure VRAM texture compression (BC7/BPTC for desktop, ASTC/ETC2 for mobile) and mipmaps.
4. Verify scale, pivot alignment, and PBR channel packing (ORM: Occlusion/Roughness/Metallic).

## Expected Outputs
Engine-ready `.glb`/`.tscn`/material assets and updated `assets/LICENSES.json`.

## Validation Criteria
Every imported asset has a recorded license, valid LODs, and fits within biome memory budgets.

## Failure Handling
Reject any asset with unclear licensing or unoptimized raw 8K uncompressed textures.

## Completion Criteria
Assets load cleanly with zero import warnings and pass `asset-license-validation`.
