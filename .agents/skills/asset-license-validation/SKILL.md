---
name: asset-license-validation
description: >-
  Track and validate copyright, attribution, and commercial distribution rights for all 3D, texture, HDRI, font, and audio assets.
---

# Skill: `asset-license-validation`

## Purpose
Guarantee 100% legal compliance for multi-platform commercial release across all app stores.

## Trigger Conditions
Adding any third-party asset or executing `/prepare-release`.

## Required Inputs
`assets/` directory contents and `assets/LICENSES.json` manifest.

## Execution Procedure
1. Cross-check every non-generated asset file against `assets/LICENSES.json`.
2. Verify license type (CC0, CC-BY, MIT, Apache-2.0, custom commercial) permits commercial multi-platform distribution.
3. Ensure required attributions are included in the in-game Credits/Licenses screen.

## Expected Outputs
Validated `assets/LICENSES.json` and attribution text.

## Validation Criteria
Zero untracked third-party assets; zero non-commercial (NC) or incompatible licenses.

## Failure Handling
Quarantine or remove any asset lacking verifiable commercial distribution rights.

## Completion Criteria
Automated manifest check passes with 100% coverage.
