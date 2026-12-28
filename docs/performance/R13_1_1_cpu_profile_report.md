# R13.1.1 — CPU Profile Report

**Date:** 2026-12-28  
**Scene:** `res://scenes/rally_stage/rally_stage.tscn` (`120 Hz` fixed physics)  
**Engine:** Godot `4.7.2-stable` (Windows x86_64 headless)  
**Probe:** [profile_cpu.gd](file:///h:/rally/scripts/profile_cpu.gd) (`30` warmup + `120` measured physics frames)

## Measured Baseline

| Metric | Measured Value | Target Budget | Status |
| :--- | :---: | :---: | :---: |
| `perf_time_physics_ms` | **`2.98 ms`** | `<= 8.33 ms` (`120 Hz`) | `PASS` (`35.8%` budget) |
| `perf_time_process_ms` | **`0.03 ms`** | `<= 4.00 ms` | `PASS` |
| `avg_wall_step_ms` | **`8.28 ms`** | `~8.33 ms` (`120 Hz` pacing) | `PASS` |
| `max_wall_step_ms` | **`14.04 ms`** | `<= 16.67 ms` (`60 FPS`) | `PASS` (chunk attach spike candidate) |
| `memory_static_mb` | **`144.58 MB`** | `<= 512 MB` mobile | `PASS` (baseline for `R13.1.3`) |
| `node_count` | **`1268`** | `<= 2500` | `PASS` |

## Optimization Candidates Identified

1. **Chunk attach spikes (`14.04 ms` max):** Review `max_attachments_per_frame` / time-sliced collision shape construction in `R13.2.3`.
2. **Static memory (`144.58 MB`):** Audit texture mip/compression & shared mesh cache in `R13.1.3` / `R13.2.2`.
3. **Standalone probe exit leaks (`ISS-005`):** 3 ObjectDB instances leaked on standalone `--script` exit (0 leaks in `run_tests.py`).
