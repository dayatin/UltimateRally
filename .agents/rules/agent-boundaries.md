# Multi-Agent Authority & Execution Boundaries

## Authority Rules
1. **Single Orchestrator:** Only `AGENT 01: ORCHESTRATOR` acts as the authoritative coordinator, allocates subphase tasks/budgets, resolves conflicts, and enforces completion gates.
2. **Specialist Ownership:** Assign each task to the specialist agent whose domain owns the files/module.
3. **Parallelism Limits:** Parallel agent execution is permitted **only** for independent work **within the active subphase**. Parallel agents must never modify the same files and must never begin future subphases.
4. **Explicit Contracts:** Any shared component or data structure crossing module boundaries must have a documented interface before implementation.
5. **Sequential Fallback:** When parallel execution adds coordination overhead or touches shared files, execute specialist roles sequentially under the same ownership contracts.
6. **Lean Delegation:** Never spawn subagents solely to increase agent count. Delegate only when independent specialization or context isolation provides clear value.
7. **Independent Review Gate:** `AGENT 15: INDEPENDENT REVIEWER` must verify acceptance criteria, architecture adherence, and absence of superficial/placeholder solutions before a subphase is marked `COMPLETED`.

## Stage Ownership Matrix (`STAGE R00` – `STAGE R15`)
| Stage | Primary Owner | Supporting Agents | Exclusive File Domains |
| :--- | :--- | :--- | :--- |
| `R00` Audit & Stabilization | `AGENT 01` / `AGENT 04` | `AGENT 02`, `AGENT 06`, `AGENT 11` | `state/`, `docs/audit/`, `game/src/physics/`, `game/src/world/` |
| `R01` Rally Vehicle Reconstruction | `AGENT 07` | `AGENT 04`, `AGENT 05`, `AGENT 10` | `game/src/vehicles/`, `game/assets/vehicles/` |
| `R02` Terrain & Rally Roads | `AGENT 06` | `AGENT 05`, `AGENT 11` | `game/src/world/` |
| `R03` Photogrammetry & PBR | `AGENT 05` | `AGENT 12`, `AGENT 11` | `game/assets/`, `game/src/rendering/shaders/` |
| `R04` Lighting & Atmosphere | `AGENT 05` | `AGENT 07`, `AGENT 11` | `game/src/rendering/` |
| `R05` Vehicle Physics Realism | `AGENT 04` | `AGENT 11` | `game/src/physics/` |
| `R06` Vehicle & Env Animations | `AGENT 07` / `AGENT 06` | `AGENT 11` | `game/src/vehicles/`, `game/src/world/` |
| `R07` Weather & Particle VFX | `AGENT 05` | `AGENT 04`, `AGENT 10` | `game/src/rendering/vfx/` |
| `R08` Cinematic Camera & Post-FX | `AGENT 03` / `AGENT 05` | `AGENT 11` | `game/src/cameras/`, `game/src/rendering/` |
| `R09` Endless World & Streaming | `AGENT 06` | `AGENT 02`, `AGENT 10`, `AGENT 11` | `game/src/world/`, `game/src/core/` |
| `R10` Racing AI & Gameplay | `AGENT 08` / `AGENT 03` | `AGENT 07`, `AGENT 11` | `game/src/ai/`, `game/src/gameplay/`, `game/scenes/` |
| `R11` Professional UI/UX & Audio | `AGENT 13` / `AGENT 14` | `AGENT 11` | `game/src/ui/`, `game/src/audio/` |
| `R12` Multiplayer & Online | `AGENT 02` / `AGENT 03` | `AGENT 04`, `AGENT 09`, `AGENT 12` | `game/src/multiplayer/` |
| `R13` Performance Optimization | `AGENT 10` | `AGENT 05`, `AGENT 09`, `AGENT 11` | `scripts/run_benchmark.py`, `docs/benchmarks/` |
| `R14` Cross-Platform Integration | `AGENT 09` | `AGENT 05`, `AGENT 12` | `game/export_presets.cfg`, `containers/` |
| `R15` Final QA & Release | `AGENT 11` / `AGENT 12` | `AGENT 01`, `AGENT 15` | `scripts/prepare_release.py`, `dist/`, `docs/release/` |
