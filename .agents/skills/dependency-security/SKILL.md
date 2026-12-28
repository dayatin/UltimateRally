---
name: dependency-security
description: >-
  Audit third-party packages, addons, plugins, and build scripts for vulnerabilities, integrity, and secret hygiene.
---

# Skill: `dependency-security`

## Purpose
Keep dependencies minimal, pinned, vulnerability-free, and ensure zero embedded secrets.

## Trigger Conditions
Adding any dependency/addon, configuring CI/CD, or executing `/prepare-release`.

## Required Inputs
Dependency manifests, addon directories, git diff, secret-scan patterns.

## Execution Procedure
1. Verify every third-party dependency is necessary, actively maintained, and version-pinned.
2. Scan repository for accidental secrets, tokens, keystores, or unapproved telemetry endpoints.
3. Run ecosystem audit tools (`cargo audit`, `npm audit`, etc.) where applicable.

## Expected Outputs
Security audit checklist result and pinned dependency list.

## Validation Criteria
Zero critical/high vulnerabilities, zero leaked secrets, zero unapproved telemetry.

## Failure Handling
Block merge/release if any secret or critical vulnerability is found; remediate immediately.

## Completion Criteria
Security audit passes cleanly and is logged in subphase evidence.
