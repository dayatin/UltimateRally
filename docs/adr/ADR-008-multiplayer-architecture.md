# ADR-008 — Multiplayer & Online Systems Architecture

**Status:** Accepted (`STAGE R12 / R12.1.1`)  
**Date:** 2026-12-28  
**Deciders:** Engineering Lead / Architect (`AGENT 02`)

## Context

*Ultimate Rally: Infinite Horizons* requires cross-platform multiplayer (Android, iOS, Windows, Linux, macOS) while remaining **100% offline-playable** with our deterministic `120 Hz` rally physics and endless procedural world (`STAGE R09`). Sending terrain geometry over the wire is infeasible, and client trust alone would compromise leaderboards.

## Decision

1. **Transport Abstraction:** Use Godot 4's built-in `ENetMultiplayerPeer` (reliable/unreliable UDP channels) for peer-to-host sessions behind clean pure-data protocol packets (`game/src/net/net_protocol.gd`).
2. **Deterministic World Parity:** On session start, the host broadcasts `(world_seed, world_digest, race_mode, stage_length_m, weather_preset, time_of_day)`. Clients generate the identical world locally and verify parity using `WorldStreamer.compute_world_digest()`.
3. **Authority & Snapshot Rate:**
   - Host owns session lifecycle, countdown clock, race state transitions, and final standings validation.
   - Vehicle snapshots are sent at **`20 Hz`** (`NetProtocol.SNAPSHOT_RATE_HZ = 20`) on an unreliable sequenced channel with client-side linear/cubic interpolation buffering (`100 ms` nominal jitter buffer).
   - Coordinate space uses **world-space coordinates** (reconstructed via `WorldOrigin.local_to_world()`) so independent floating-origin rebases across peers never desynchronize remote car positions!
4. **Recovery & Reconnection:** Peers retain their `player_id` session token for a `15 s` grace window during transient packet loss or disconnect.
5. **Basic Anti-Cheat Validation:** Host validates every incoming snapshot against max plausible speed (`<= 65 m/s`), max per-interval displacement, finite numbers, and monotonic checkpoint progression before accepting leaderboard times.
6. **Leaderboards & Privacy:** Local persistent leaderboards are stored offline in SHA-256 verified JSON; online submission uses an opt-in backend interface without blocking single-player gameplay.

## Consequences

- Zero terrain bandwidth: full endless rally stages sync with `< 128 bytes` at session start.
- Floating-origin safe across arbitrarily long (`100 km+`) multiplayer stages.
- Testable deterministically in headless CI without requiring live external servers.
