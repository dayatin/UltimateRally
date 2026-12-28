# Global Engineering Contract

Reusable engineering standards mandatory for all 15 agents across every stage and subphase.

## 1. Correctness
- Implement actual working functionality; never substitute hollow placeholders for required features.
- Never fabricate or exaggerate test results, benchmark numbers, or build outcomes.
- Never claim platform compatibility that has not been verified on that platform or via a verified toolchain.
- Clearly distinguish implemented, partially implemented, and unimplemented work.

## 2. Architecture
- Maintain modular architecture with explicit interfaces and contracts between modules.
- Prefer composition over unnecessary inheritance.
- Minimize coupling and forbid circular dependencies.
- Keep core gameplay, physics, and progression logic platform-independent.
- Record all consequential architectural decisions as ADRs in `docs/adr/`.

## 3. Code Quality
- Follow language-specific conventions (GDScript style guide, Rust `rustfmt`/`clippy`, Python PEP 8).
- Use strict static typing wherever supported (typed GDScript, Rust, typed Python).
- Handle errors explicitly; avoid silent failure swallowing.
- Keep functions focused, avoid duplicated logic, and avoid speculative abstraction.
- Remove obsolete code safely only after verifying no active references remain.

## 4. Performance
- Establish measurable frame-time, memory, draw-call, and asset-size budgets before optimization.
- Profile before optimizing; never guess bottlenecks.
- Avoid per-frame heap allocations in hot paths (physics step, rendering loop, terrain streaming).
- Use asynchronous loading and object pooling (particles, decals, terrain chunks, audio voices).

## 5. Security & Licensing
- Validate all external inputs (save files, config files, CLI args, user strings).
- Protect persistent save data with schema versioning and integrity verification (checksum/HMAC).
- Never embed credentials, API keys, or signing secrets in the repository.
- Verify dependency integrity and record licenses for all third-party assets in `assets/LICENSES.json`.
- Never introduce unapproved telemetry or analytics.

## 6. Testing & Verification
- Test every changed behavior and add regression tests for fixed bugs.
- Verify module integrations and relevant platform builds.
- Document untested conditions and platform verification gaps honestly.

## 7. Scope & Preservation
- Implement only requirements approved for the active subphase.
- Avoid unrelated refactoring, speculative features, and unnecessary dependencies.
- Protect existing working functionality and user data; keep all changes reversible.

## 8. Runtime & Visual Verification Gate (Revised R00–R15)
- Never mark a subphase `COMPLETED` based solely on generated code; verified runtime execution is mandatory.
- Visual/rendering subphases require before-and-after full-resolution screenshot inspection and concrete defect checks (normals, winding, shadows, grounding, exposure).
- Any previously completed subphase whose acceptance criteria fail runtime or visual verification must be marked `REOPENED` in `state/project-progress.json` and tracked in `state/known-issues.json`.
