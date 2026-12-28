---
name: repository-audit
description: >-
  Inspect repository state, toolchains, platform readiness, and existing configurations to establish a verified baseline.
---

# Skill: `repository-audit`

## Purpose
Establish a factual, verified baseline of repository files, dependencies, hardware/toolchains, and Antigravity configs before making modifications.

## Trigger Conditions
Starting a new project, resuming after major external changes, or executing `/audit-project`.

## Required Inputs
Workspace path, host OS/toolchain access, existing `state/progress.json` (if any).

## Execution Procedure
1. Enumerate repository directory tree, git status, and recent commit history.
2. Detect installed engines, SDKs, compilers, export templates, and host hardware.
3. Audit existing `.agents/`, `AGENTS.md`, `GEMINI.md`, and global `~/.gemini/config/`.
4. Map feature gaps against the authoritative product specification.
5. Document platform readiness matrix, technical risk register, and recommended sequence.

## Expected Outputs
Verified audit report in `docs/audit/` and updated `state/progress.json`.

## Validation Criteria
All claims backed by actual command output; zero fabricated tool versions or platform statuses.

## Failure Handling
If a toolchain or SDK is missing, record it as `BLOCKED` or `MISSING` in the matrix and never assume availability.

## Completion Criteria
Audit document written, JSON state valid, and user presented with verified baseline.
