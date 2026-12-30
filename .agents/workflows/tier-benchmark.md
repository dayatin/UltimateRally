---
description: Benchmark CPU physics, 25km streaming soak, and OpenGL 3.3 GPU metrics across Baseline (<= 650 DC) and Desktop High/Ultra (<= 950 DC) tiers.
---

# Workflow: `/tier-benchmark`

1. Read skill `.agents/skills/tier-benchmark/SKILL.md`.
2. Run `python scripts/run_benchmark.py` (`chunk_gen_p95 <= 14.0 ms`, `soak_25km_delta <= 1.0 MB`).
3. Run `scripts/profile_gpu.gd` on Baseline (`default`, `<= 650` DC) and Desktop High/Ultra (`high`/`ultra`, `<= 950` DC).
4. Record exact draw calls, primitives, VRAM, and frame metrics; mark unattached mobile hardware `UNVERIFIED`.
