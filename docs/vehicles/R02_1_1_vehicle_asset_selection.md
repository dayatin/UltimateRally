# R02.1.1 — Licensed Vehicle Asset Selection Audit

- **Date:** 2026-12-28
- **Scope:** `STAGE R02` / `PHASE R02.1` / `SUBPHASE R02.1.1`

## Candidate Evaluation (Strict Commercial License Filter)

| Source | License | Visual Fidelity | Decision |
|---|---|---|---|
| Kenney Car Kit / Racing Pack | CC0-1.0 | Low-poly stylized (regression vs. current procedural rally shell) | **Rejected** |
| Quaternius Vehicle Packs | CC0-1.0 | Low-poly stylized (regression vs. current procedural rally shell) | **Rejected** |
| Poly Haven | CC0-1.0 | Photorealistic rocks/foliage/HDRIs/textures; no high-poly rally car scan | **N/A for hero car** |
| Sketchfab / TurboSquid / CGTrader photoreal cars | Paid / `CC-BY-NC` / Editorial | High-poly photorealistic | **Not legally redistributable without purchased license** |
| **In-house Procedural `RallyCarMeshBuilder` (Upgraded)** | **100% Project-Owned** | High-detail WRC hatchback with beveled flares, recessed panel seams, real tread/sidewall wheels, rotors/calipers, cockpit | **Selected Baseline** |

## Execution Plan (`R02.1.2` – `R02.2.3`)

- **`R02.1.2`:** Upgrade body & panel geometry (sculpted rear diffuser fins, recessed taillights with LED rings, dual-element carbon rear wing, roof scoop slats, door/boot seam trim, wider aggressive mudflaps, front splitter/canards, fasteners).
- **`R02.1.3`:** Upgrade wheels, tread/sidewall tyres, multi-spoke alloys, slotted brake rotors, painted calipers & visible suspension arms.
- **`R02.2.1`–`R02.2.3`:** Automotive metallic clearcoat PBR, tinted/reflective glass, carbon fibre weave, rubber, and **dynamic edge wear / dust / mud / rust** shader coupling.
- **External Drop-In Readiness:** Keep `RallyVehicleRig` modular so a user-supplied licensed `.gltf` rally car can be swapped in later without touching physics.
