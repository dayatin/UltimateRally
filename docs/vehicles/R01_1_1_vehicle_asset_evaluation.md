# Rally Vehicle Asset Evaluation & Selection (`STAGE R01 / R01.1.1`)

**Subphase:** `R01.1.1` — Evaluate and select licensed rally vehicle assets  
**Date:** 2026-12-27  
**Lead Agent:** `AGENT 07: VEHICLE AND ANIMATION ENGINEER` (reviewed by `AGENT 12: SECURITY AND RELEASE ENGINEER`)

---

## 1. Candidate Source Evaluation Matrix

| Source / Library | License | Commercial Safe | Photorealistic WRC Fit | Unbranded / Trademark Safe | Articulated Wheels & Interior | Decision |
| :--- | :--- | :---: | :---: | :---: | :---: | :--- |
| **Poly Haven Models API** (`api.polyhaven.com`) | `CC0-1.0` | Yes | N/A (only `covered_car` tarped static prop) | Yes | No | **Rejected for cars** *(selected for `R03` nature props: `fir_tree_01`, `fern_02`, `coast_rocks_01..05`)* |
| **KhronosGroup `glTF-Sample-Assets`** | `CC-BY-4.0` / mixed | Partial | Concept/toy proportions (`CarConcept`, `ToyCar`, `CesiumMilkTruck`) | Yes | No rally suspension rig | **Rejected as hero mesh** *(useful PBR reference: `ClearCoatCarPaint`, `CarbonFibre`)* |
| **Kenney / Quaternius / Grab3D** | `CC0-1.0` | Yes | **Low-poly / stylized** (below photorealistic target) | Yes | Basic | **Rejected** (art direction mismatch) |
| **Sketchfab Free Brand Models** | `CC-BY` / `CC-BY-NC` | Often No / Auth-gated | Mixed | **No** (real-world car brands/WRC trademarks) | Often fused/non-rigged | **Rejected** (trademark & NC risk) |
| **Proprietary High-Detail Parametric Pipeline (`RallyCarMeshBuilder` v2)** | `PROPRIETARY-OWNED` | **Yes (100%)** | **Yes** (high-density spline-lofted widebody + real wheel arches, recessed light buckets, roll cage, cockpit, PBR maps) | **Yes (100% original unbranded design)** | **Yes (native 4-wheel suspension, steering, brakes, wipers, lights, damage)** | **SELECTED** |

---

## 2. Selected Vehicle Reconstruction Architecture (`R01.1.2` – `R01.4.3`)

1. **Zero-Risk Original Design:** Four distinct unbranded rally silhouettes mapped to `VehicleRoster` (`Rally1 Pro`, `Group A AWD`, `Classic RWD`, `R2 Junior`), starting with the hero **Apex RS-4 Rally1** widebody hatchback.
2. **Mesh Fidelity Upgrade Targets:**
   - Replace the current 11-station × 8-point coarse loft with a **Catmull-Rom smooth multi-station widebody shell** with **sculpted flared wheel-arch cutouts** (no boxes sticking out of the side), real **A/B/C pillars** framing an open transparent greenhouse, and visible **interior cockpit (bucket seats, dashboard, tubular roll cage, steering wheel)**.
   - Separate articulated/beveled **front/rear bumpers, grille mesh with intercooler core, recessed headlight/taillight housings with clear lens covers, hood scoop/vents, roof intake, door mirrors, handles, tow hooks, mudflaps, twin titanium exhausts, and multi-plane swan-neck wing**.
   - High-detail **radial rally tyres** (toroidal curved sidewall profile, `tyre_tread_albedo.png` + `tyre_tread_normal.png`), **deep-dish 10-spoke alloy rims with center-lock/5-lug hub**, **cross-drilled ventilated rotors**, **6-piston painted calipers**, **wishbones & coilover struts**.
3. **Material & Texture Targets (`R01.3`):**
   - Automotive **metallic clearcoat PBR paint**, **panel-seam/rivet normal & AO overlay**, **racing livery decal texture** (number plate, sponsor-free motorsport stripes, class badge), **anodized carbon fiber weave**, **tinted clearcoat glass**, and **brushed metal/exhaust heat-tint**.
4. **Drop-In `.glb` Compatibility:**
   - `RallyVehicleRig` retains a clean socket contract (`WheelPivot_0..3`, `WheelSpindle_0..3`, `SuspensionArm_0..3`, `SteeringWheel`, `RearWing`) so any future externally commissioned `.glb` rally vehicle can be swapped in without touching `RallyVehicleBody` physics.

---

## 3. Verification Note on Environment Models
Live `api.polyhaven.com/assets?t=models` query also confirmed real CC0-1.0 photogrammetry 3D environment models available for `STAGE R02`/`R03`:
- `fir_tree_01`, `island_tree_01..03`, `jacaranda_tree`, `fern_02`, `dead_tree_trunk`, `dead_tree_trunk_02`
- `coast_rocks_01..05`, `coast_land_rocks_02..04`
