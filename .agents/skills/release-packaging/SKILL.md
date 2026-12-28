---
name: release-packaging
description: >-
  Assemble, sign (where host/CI supports), checksum, and validate reproducible release artifacts for target platforms.
---

# Skill: `release-packaging`

## Purpose
Deliver clean, versioned, reproducible builds ready for distribution.

## Trigger Conditions
Executing `/prepare-release` at stage milestones or final release.

## Required Inputs
Verified passing test suite, version tag, export presets, release checklist.

## Execution Procedure
1. Verify clean git working tree, passing tests, security audit, and license check.
2. Export release builds for all supported targets and generate SHA-256 checksums.
3. Bundle release notes, credits/licenses, and platform verification report.
4. Run smoke test on packaged binaries.

## Expected Outputs
Versioned artifacts in `builds/release/`, `SHA256SUMS.txt`, and release report.

## Validation Criteria
All packaged builds match version metadata, pass smoke tests, and have verified checksums.

## Failure Handling
Halt release if any mandatory gate fails; never ship partial or broken artifacts.

## Completion Criteria
Release package verified and ready for user sign-off.
