# Performance Benchmark Report (`08.1.1`)

- **Measured At:** `2026-12-28 19:02:59`
- **Host:** Windows 11 x86_64 (Intel Core Ultra 5 225H, 15.5 GB RAM, Godot `4.7.2-stable` headless CPU/memory benchmark)
- **Seed:** `202608`
- **Gate Verdict:** `PASS`

## Measured Telemetry

| Metric | Measured Value | Budget | Status |
|---|---:|---:|---|
| 120 Hz Physics + AI + Co-Driver Step (mean) | `102.8 us` | `< 1000 us` | PASS |
| 120 Hz Physics + AI + Co-Driver Step (p95) | `118.0 us` | `< 2000 us` | `PASS` |
| 120 Hz Physics + AI + Co-Driver Step (p99) | `192.0 us` | `< 3000 us` | PASS |
| Procedural 100m Chunk + Prop Synthesis (mean) | `16.51 ms` | `< 15 ms` | PASS |
| Procedural 100m Chunk + Prop Synthesis (p95) | `17.18 ms` | `< 25 ms` | `PASS` |
| 25 km Endless Streaming Memory Delta | `0.45 MB` | `< 16 MB` | `PASS` |
| Peak Static Memory Usage | `133.06 MB` | `< 512 MB` | PASS |
| Active Chunks After 25 km | `7` | `<= 9` | PASS |
| Pooled Chunk Reuses Over 25 km | `248` | `>= 200` | PASS |
| Spline Cached Samples After 25 km | `221` | `<= 400` | PASS |

> **Honest Verification Note:** GPU fragment/shadow frame times across Low/Medium/High/Ultra tiers require interactive GPU rendering on target devices (Windows Intel Arc 130T, Android, iOS, macOS, Linux); this automated benchmark measures deterministic CPU physics, procedural synthesis, and memory stability headlessly.
