#!/usr/bin/env python3
"""Validate binary GLB (and JSON glTF 2.0) assets for Ultimate Rally pipeline compliance.

Checks:
  - glTF 2.0 container header, magic bytes, version, and chunk length integrity (.glb)
  - Valid JSON scene/nodes/meshes/materials structure
  - Presence of POSITION, NORMAL, TEXCOORD_0 attributes on mesh primitives
  - Triangle count budget (--max-tris)
  - Metric bounding box sanity & optional ground-contact pivot check (--check-ground)
  - Zero missing external buffer/image URI references

Usage:
  python scripts/validate_glb.py <path-to-glb-or-gltf> [...] [--max-tris 60000] [--check-ground] [--json]
"""

from __future__ import annotations

import argparse
import json
import struct
import sys
from pathlib import Path
from typing import Any

GLB_MAGIC = 0x46546C67  # b"glTF"
GLB_CHUNK_JSON = 0x4E4F534A  # b"JSON"
GLB_CHUNK_BIN = 0x004E4942  # b"BIN\0"


def _load_gltf_json(path: Path) -> tuple[dict[str, Any], int]:
    suffix = path.suffix.lower()
    raw = path.read_bytes()
    if suffix == ".gltf":
        doc = json.loads(raw.decode("utf-8"))
        return doc, len(raw)

    if suffix != ".glb":
        raise ValueError(f"Unsupported extension '{suffix}' (expected .glb or .gltf)")
    if len(raw) < 12:
        raise ValueError("GLB file too short (< 12-byte header)")
    magic, version, total_len = struct.unpack_from("<III", raw, 0)
    if magic != GLB_MAGIC:
        raise ValueError(f"Invalid GLB magic: 0x{magic:08x}")
    if version != 2:
        raise ValueError(f"Unsupported glTF version: {version} (expected 2)")
    if total_len != len(raw):
        raise ValueError(f"GLB length mismatch: header={total_len}, actual={len(raw)}")

    offset = 12
    json_doc: dict[str, Any] | None = None
    while offset < len(raw):
        if offset + 8 > len(raw):
            raise ValueError("Truncated GLB chunk header")
        chunk_len, chunk_type = struct.unpack_from("<II", raw, offset)
        offset += 8
        if offset + chunk_len > len(raw):
            raise ValueError("Truncated GLB chunk payload")
        payload = raw[offset : offset + chunk_len]
        offset += chunk_len
        if chunk_type == GLB_CHUNK_JSON:
            json_doc = json.loads(payload.decode("utf-8"))
        elif chunk_type == GLB_CHUNK_BIN:
            continue

    if json_doc is None:
        raise ValueError("GLB missing required JSON chunk")
    return json_doc, len(raw)


def _compute_bounds_and_tris(doc: dict[str, Any]) -> tuple[int, int, tuple[float, float, float] | None, tuple[float, float, float] | None]:
    accessors = doc.get("accessors", [])
    meshes = doc.get("meshes", [])
    tri_count = 0
    mesh_count = len(meshes)
    min_pt: list[float] | None = None
    max_pt: list[float] | None = None

    for mesh in meshes:
        for prim in mesh.get("primitives", []):
            indices_idx = prim.get("indices")
            pos_idx = prim.get("attributes", {}).get("POSITION")
            if indices_idx is not None and 0 <= indices_idx < len(accessors):
                tri_count += int(accessors[indices_idx].get("count", 0)) // 3
            elif pos_idx is not None and 0 <= pos_idx < len(accessors):
                tri_count += int(accessors[pos_idx].get("count", 0)) // 3

            if pos_idx is not None and 0 <= pos_idx < len(accessors):
                acc = accessors[pos_idx]
                lo = acc.get("min")
                hi = acc.get("max")
                if isinstance(lo, list) and len(lo) == 3 and isinstance(hi, list) and len(hi) == 3:
                    if min_pt is None:
                        min_pt = [float(v) for v in lo]
                        max_pt = [float(v) for v in hi]
                    else:
                        for i in range(3):
                            min_pt[i] = min(min_pt[i], float(lo[i]))
                            max_pt[i] = max(max_pt[i], float(hi[i]))

    return (
        mesh_count,
        tri_count,
        tuple(min_pt) if min_pt is not None else None,
        tuple(max_pt) if max_pt is not None else None,
    )


def validate_asset(path: Path, max_tris: int = 60000, check_ground: bool = False) -> dict[str, Any]:
    errors: list[str] = []
    warnings: list[str] = []

    if not path.exists():
        return {"path": str(path), "status": "FAIL", "errors": ["File does not exist"], "warnings": []}

    try:
        doc, file_bytes = _load_gltf_json(path)
    except Exception as exc:
        return {"path": str(path), "status": "FAIL", "errors": [str(exc)], "warnings": []}

    asset_info = doc.get("asset", {})
    gltf_ver = str(asset_info.get("version", ""))
    if not gltf_ver.startswith("2."):
        errors.append(f"glTF asset.version must be 2.x, got '{gltf_ver}'")

    mesh_count, tri_count, min_pt, max_pt = _compute_bounds_and_tris(doc)
    if mesh_count == 0 or tri_count == 0:
        errors.append(f"Asset has no triangle geometry (meshes={mesh_count}, tris={tri_count})")
    if tri_count > max_tris:
        errors.append(f"Triangle count {tri_count} exceeds budget {max_tris}")

    # Check required vertex attributes
    for m_idx, mesh in enumerate(doc.get("meshes", [])):
        for p_idx, prim in enumerate(mesh.get("primitives", [])):
            attrs = prim.get("attributes", {})
            if "POSITION" not in attrs:
                errors.append(f"mesh[{m_idx}].prim[{p_idx}] missing POSITION")
            if "NORMAL" not in attrs:
                warnings.append(f"mesh[{m_idx}].prim[{p_idx}] missing NORMAL")
            if "TEXCOORD_0" not in attrs:
                warnings.append(f"mesh[{m_idx}].prim[{p_idx}] missing TEXCOORD_0")

    # Check external buffer / image URIs exist on disk
    for buf in doc.get("buffers", []):
        uri = buf.get("uri")
        if isinstance(uri, str) and not uri.startswith("data:"):
            if not (path.parent / uri).exists():
                errors.append(f"Missing external buffer URI: {uri}")
    for img in doc.get("images", []):
        uri = img.get("uri")
        if isinstance(uri, str) and not uri.startswith("data:"):
            if not (path.parent / uri).exists():
                errors.append(f"Missing external image URI: {uri}")

    if check_ground and min_pt is not None:
        if abs(min_pt[1]) > 0.75:
            warnings.append(f"Ground pivot min_y={min_pt[1]:.3f}m (>0.75m from y=0)")

    dims = (
        round(max_pt[0] - min_pt[0], 3),
        round(max_pt[1] - min_pt[1], 3),
        round(max_pt[2] - min_pt[2], 3),
    ) if (min_pt and max_pt) else None

    return {
        "path": str(path),
        "status": "PASS" if not errors else "FAIL",
        "size_bytes": file_bytes,
        "meshes": mesh_count,
        "triangles": tri_count,
        "materials": len(doc.get("materials", [])),
        "dimensions_m": dims,
        "min_y_m": round(min_pt[1], 3) if min_pt else None,
        "errors": errors,
        "warnings": warnings,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate GLB/glTF 2.0 assets for Ultimate Rally.")
    parser.add_argument("paths", nargs="+", help="One or more .glb or .gltf files")
    parser.add_argument("--max-tris", type=int, default=60000, help="Maximum triangle budget per asset")
    parser.add_argument("--check-ground", action="store_true", help="Warn if min_y pivot is far from y=0")
    parser.add_argument("--json", action="store_true", help="Emit JSON output")
    args = parser.parse_args()

    results = [validate_asset(Path(p), max_tris=args.max_tris, check_ground=args.check_ground) for p in args.paths]
    failed = [r for r in results if r["status"] != "PASS"]

    if args.json:
        print(json.dumps(results, indent=2))
    else:
        for r in results:
            tag = "[PASS]" if r["status"] == "PASS" else "[FAIL]"
            dims = r.get("dimensions_m")
            print(
                f"  {tag} {r['path']} | tris={r.get('triangles', 0)} "
                f"meshes={r.get('meshes', 0)} mats={r.get('materials', 0)} dims={dims}"
            )
            for w in r["warnings"]:
                print(f"    WARN: {w}")
            for e in r["errors"]:
                print(f"    ERR : {e}")

    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
