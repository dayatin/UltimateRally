#!/usr/bin/env python3
"""Validate and ingest an externally downloaded CC0/commercial-use GLB rally vehicle.

Does NOT download assets behind browser modals or bypass site terms.
Once you download a verified CC0 .glb (e.g. from https://kenney.nl/assets/car-kit or
https://quaternius.com / https://poly.pizza), run:

    python scripts/import_external_car_glb.py <source.glb> \
        --id car_ext_kenney_rally_01 \
        --source-url https://kenney.nl/assets/car-kit \
        --author "Kenney" \
        --license CC0-1.0
"""

from __future__ import annotations

import argparse
import json
import shutil
import sys
from pathlib import Path

from validate_glb import validate_asset

ROOT = Path(__file__).resolve().parent.parent
OUT_ROOT = ROOT / "game" / "assets" / "models" / "vehicles"
REG_PATH = ROOT / "game" / "assets" / "asset_registry.json"
LIC_PATH = ROOT / "game" / "assets" / "LICENSES.json"


def main() -> int:
    parser = argparse.ArgumentParser(description="Ingest a verified CC0/commercial GLB vehicle into Ultimate Rally.")
    parser.add_argument("src", help="Path to local .glb file")
    parser.add_argument("--id", required=True, help="Asset ID (e.g. car_ext_rally_01)")
    parser.add_argument("--source-url", required=True, help="Official source page URL")
    parser.add_argument("--author", required=True, help="Creator/author name")
    parser.add_argument("--license", required=True, choices=["CC0-1.0", "MIT", "CC-BY-4.0"], help="Verified license")
    parser.add_argument("--max-tris", type=int, default=45000, help="Triangle budget")
    args = parser.parse_args()

    src = Path(args.src)
    report = validate_asset(src, max_tris=args.max_tris, check_ground=True)
    if report["status"] != "PASS":
        print(f"VALIDATION FAILED for {src}:")
        for e in report["errors"]:
            print(f"  ERR: {e}")
        return 1

    dest_dir = OUT_ROOT / args.id
    dest_dir.mkdir(parents=True, exist_ok=True)
    dest = dest_dir / f"{args.id}.glb"
    shutil.copy2(src, dest)

    reg = json.loads(REG_PATH.read_text(encoding="utf-8"))
    if not any(a["asset_id"] == args.id for a in reg["assets"]):
        reg["assets"].append({
            "asset_id": args.id,
            "category": "vehicle_external_glb",
            "source": args.source_url,
            "license": args.license,
            "authoring_source": "external_verified_glb",
            "glb_path": f"game/assets/models/vehicles/{args.id}/{args.id}.glb",
            "dependencies": [],
            "target_tracks": ["all"],
            "validation_status": "GLB_VALIDATED",
            "optimization_status": f"{report['triangles']}_TRIS_PENDING_ADAPTER_QA",
        })
        REG_PATH.write_text(json.dumps(reg, indent=2) + "\n", encoding="utf-8")

    lic = json.loads(LIC_PATH.read_text(encoding="utf-8"))
    rel_path = f"models/vehicles/{args.id}/{args.id}.glb"
    if not any(a.get("path") == rel_path for a in lic["assets"]):
        lic["assets"].append({
            "path": rel_path,
            "title": args.id,
            "author": args.author,
            "license": args.license,
            "source_url": args.source_url,
            "attribution_required": args.license == "CC-BY-4.0",
            "commercial_use": True,
        })
        LIC_PATH.write_text(json.dumps(lic, indent=2) + "\n", encoding="utf-8")

    print(f"INGESTED_OK: {dest} ({report['triangles']} tris, {report['materials']} mats)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
