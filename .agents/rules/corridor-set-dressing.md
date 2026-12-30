---
trigger: model_decision
description: Enforce Corridor-First Set Dressing (0-35 m roadside prop density, regional authenticity, zero bare horizon gaps, flush sidewalk/apron seating) when editing TrackLandmarkLibrary, PropScatterGenerator, or biome layouts.
---

# Rule: Corridor-First Set Dressing (`0–35 m`)

1. **Roadside Priority Zone (`0–35 m`):** Concentrate visual richness, silhouettes, and micro-detail props within the first `0–35 m` flanking the drivable roadbed (service garages, tents, barricades, crowds, poles, sagging cables, street signs, hydrants, mailboxes, shelters, parked vehicles, dense foliage cards) before spending instances on distant rows.
2. **Biome Authenticity & Zero Cross-Leakage:** Keep urban cities free of rural pine/boulder/driftwood scatter and match every rural biome's shoulder vegetation, puddles, and horizon silhouettes to its geography.
3. **Ground & Curb Clearance:** Seat every prop, vehicle, and barrier flush to its apron or road-side terrain (`0` floating bases, `0` curb clipping into `4.86 m` raised urban sidewalks, `0` blocking active racing lanes).
4. **Budgeted Batching:** Group repeated corridor props into chunk- or loop-scoped `MultiMeshInstance3D` pools to stay within `<= 650` DC (Baseline/Mobile) and `<= 950` DC (Desktop High/Ultra).
