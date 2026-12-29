#!/usr/bin/env python3
"""S0.3.2 — Automated Perceptual Frame-Metric & Telemetry Auditor.

Audits PNG screenshots and runtime telemetry recorded in audit_manifest.json
by scripts/capture_full_lap_audit.gd against Ultimate Rally Realism Overhaul
thresholds (EC-12, EC-13, EC-14, QG-12, QG-14):
  - White-clip % (RGB >= 252): <= 5.0% (< 3.0% for Russian City snow)
  - Black-crush % (RGB <= 6): <= 8.0% daytime (<= 35.0% night)
  - Urban prop count within 150 m: >= 28 across 0%-90% lap checkpoints
  - Surface-label accuracy: HUD surface label matches expected road surface
  - Draw-call ceiling: <= 650 Desktop High (<= 320 with --mobile)
  - Unique plates: zero 'UR-07' and zero duplicate plates on grid
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

from PIL import Image


def analyze_image(image_path: Path) -> dict[str, float | int]:
    """Compute perceptual white-clip, black-crush, and mean luminance metrics."""
    with Image.open(image_path) as im:
        rgb = im.convert("RGB")
        w, h = rgb.size
        data = rgb.tobytes()
    total = w * h
    if total == 0:
        return {"width": 0, "height": 0, "white_clip_pct": 0.0, "black_crush_pct": 0.0, "mean_luma": 0.0}

    white_clip = 0
    black_crush = 0
    luma_sum = 0.0
    # Step through packed RGB bytes (fast in pure Python)
    for i in range(0, len(data), 3):
        r = data[i]
        g = data[i + 1]
        b = data[i + 2]
        if r >= 252 and g >= 252 and b >= 252:
            white_clip += 1
        if r <= 6 and g <= 6 and b <= 6:
            black_crush += 1
        luma_sum += 0.2126 * r + 0.7152 * g + 0.0722 * b

    return {
        "width": w,
        "height": h,
        "white_clip_pct": round((white_clip / total) * 100.0, 3),
        "black_crush_pct": round((black_crush / total) * 100.0, 3),
        "mean_luma": round(luma_sum / total, 2),
    }


def audit_manifest(manifest_path: Path, max_draw_calls: int) -> dict[str, Any]:
    raw = json.loads(manifest_path.read_text(encoding="utf-8"))
    captures = raw.get("captures", [])
    results: list[dict[str, Any]] = []
    total_failures = 0

    for entry in captures:
        kind = str(entry.get("kind", "unknown"))
        event_id = str(entry.get("event_id", "unknown"))
        cp = entry.get("checkpoint_pct")
        label = f"{event_id}@cp{cp:02d}%" if cp is not None else event_id
        is_night = bool(entry.get("is_night", False))
        is_urban = bool(entry.get("is_urban", False))

        failures: list[str] = []
        img_metrics: dict[str, Any] = {}

        img_path_str = str(entry.get("image_path", ""))
        img_file = str(entry.get("image_file", ""))
        img_path: Path | None = None
        if img_path_str and Path(img_path_str).is_file():
            img_path = Path(img_path_str)
        elif img_file and (manifest_path.parent / img_file).is_file():
            img_path = manifest_path.parent / img_file

        if img_path is not None:
            img_metrics = analyze_image(img_path)
            wc = float(img_metrics["white_clip_pct"])
            bc = float(img_metrics["black_crush_pct"])
            wc_limit = 3.0 if event_id == "russian_city_winter_gp" else 5.0
            bc_limit = 35.0 if is_night else 8.0
            if wc > wc_limit:
                failures.append(f"white_clip={wc:.2f}% > {wc_limit:.1f}%")
            if bc > bc_limit:
                failures.append(f"black_crush={bc:.2f}% > {bc_limit:.1f}%")

        # Urban prop continuity check
        if is_urban and kind == "track_checkpoint":
            props = int(entry.get("urban_prop_count_150m", 0))
            if props < 28:
                failures.append(f"urban_props_150m={props} < 28")

        # Surface-label accuracy check
        if kind == "track_checkpoint":
            hud_s = str(entry.get("hud_surface_label", "UNKNOWN")).upper()
            exp_s = str(entry.get("expected_road_surface", "UNKNOWN")).upper()
            if exp_s != "UNKNOWN" and hud_s != exp_s:
                failures.append(f"surface_mismatch(hud={hud_s}, expected={exp_s})")

        # Draw-call budget check
        if "draw_calls" in entry:
            dc = int(entry["draw_calls"])
            if dc > max_draw_calls:
                failures.append(f"draw_calls={dc} > {max_draw_calls}")

        # Unique non-UR-07 plates check
        plates = entry.get("plates")
        if isinstance(plates, list) and len(plates) > 0:
            norm = [str(p).strip().upper() for p in plates]
            if any(p == "UR-07" or not p for p in norm):
                failures.append(f"invalid_or_legacy_plate({norm})")
            if len(set(norm)) != len(norm):
                failures.append(f"duplicate_plates({norm})")

        if failures:
            total_failures += len(failures)

        results.append({
            "label": label,
            "kind": kind,
            "event_id": event_id,
            "checkpoint_pct": cp,
            "is_urban": is_urban,
            "is_night": is_night,
            "draw_calls": entry.get("draw_calls"),
            "urban_prop_count_150m": entry.get("urban_prop_count_150m"),
            "hud_surface_label": entry.get("hud_surface_label"),
            "expected_road_surface": entry.get("expected_road_surface"),
            "plates": plates,
            "image_metrics": img_metrics,
            "status": "PASS" if not failures else "FAIL",
            "failures": failures,
        })

    passed_frames = sum(1 for r in results if r["status"] == "PASS")
    return {
        "manifest": str(manifest_path),
        "max_draw_calls": max_draw_calls,
        "total_frames": len(results),
        "passed_frames": passed_frames,
        "failed_frames": len(results) - passed_frames,
        "total_violations": total_failures,
        "results": results,
    }


def format_markdown(report: dict[str, Any]) -> str:
    lines = [
        "# Perceptual Frame-Metric Audit Report",
        "",
        f"- **Manifest:** `{report['manifest']}`",
        f"- **Draw-Call Ceiling:** `{report['max_draw_calls']}`",
        f"- **Frames:** `{report['passed_frames']} / {report['total_frames']} PASS` (`{report['total_violations']}` total violations)",
        "",
        "| Capture | Status | White Clip % | Black Crush % | Props 150m | Draw Calls | Surface (HUD / Exp) | Violations |",
        "| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- |",
    ]
    for r in report["results"]:
        im = r.get("image_metrics") or {}
        wc = f"{im['white_clip_pct']:.2f}%" if "white_clip_pct" in im else "-"
        bc = f"{im['black_crush_pct']:.2f}%" if "black_crush_pct" in im else "-"
        props = str(r["urban_prop_count_150m"]) if r["urban_prop_count_150m"] is not None else "-"
        dc = str(r["draw_calls"]) if r["draw_calls"] is not None else "-"
        surf = (
            f"{r['hud_surface_label']} / {r['expected_road_surface']}"
            if r.get("hud_surface_label") is not None
            else "-"
        )
        viol = "; ".join(r["failures"]) if r["failures"] else "None"
        lines.append(f"| `{r['label']}` | **{r['status']}** | {wc} | {bc} | {props} | {dc} | {surf} | {viol} |")
    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(description="Audit Ultimate Rally full-lap perceptual frame metrics.")
    parser.add_argument(
        "--manifest",
        type=Path,
        default=Path("docs/visual_checks/full_lap_audit/audit_manifest.json"),
        help="Path to audit_manifest.json emitted by scripts/capture_full_lap_audit.gd",
    )
    parser.add_argument("--mobile", action="store_true", help="Use Mobile draw-call ceiling (320 instead of 650)")
    parser.add_argument("--max-draw-calls", type=int, default=None, help="Override draw-call ceiling")
    parser.add_argument("--report-json", type=Path, default=None, help="Write JSON report to this path")
    parser.add_argument("--report-md", type=Path, default=None, help="Write Markdown report to this path")
    parser.add_argument(
        "--report-only",
        action="store_true",
        help="Exit 0 even when baseline violations exist (for baseline metric logging)",
    )
    args = parser.parse_args()

    if not args.manifest.is_file():
        print(f"ERROR: Manifest not found: {args.manifest}", file=sys.stderr)
        return 2

    max_dc = args.max_draw_calls if args.max_draw_calls is not None else (320 if args.mobile else 650)
    report = audit_manifest(args.manifest, max_dc)

    print(
        f"PERCEPTUAL_AUDIT frames={report['passed_frames']}/{report['total_frames']} PASS "
        f"violations={report['total_violations']} max_dc={max_dc}"
    )
    for r in report["results"]:
        im = r.get("image_metrics") or {}
        wc = f"wc={im['white_clip_pct']:.2f}%" if "white_clip_pct" in im else "wc=n/a"
        bc = f"bc={im['black_crush_pct']:.2f}%" if "black_crush_pct" in im else "bc=n/a"
        dc = f"dc={r['draw_calls']}" if r["draw_calls"] is not None else "dc=n/a"
        tail = f" -> {'; '.join(r['failures'])}" if r["failures"] else ""
        print(f"  [{r['status']}] {r['label']} ({wc}, {bc}, {dc}){tail}")

    if args.report_json is not None:
        args.report_json.parent.mkdir(parents=True, exist_ok=True)
        args.report_json.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    if args.report_md is not None:
        args.report_md.parent.mkdir(parents=True, exist_ok=True)
        args.report_md.write_text(format_markdown(report), encoding="utf-8")

    if report["total_violations"] > 0 and not args.report_only:
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
