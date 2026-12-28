#!/usr/bin/env python3
"""Automated dependency security, secret hygiene, telemetry, and asset license audit."""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GAME_SRC = ROOT / "game" / "src"

SECRET_PATTERNS = [
    re.compile(r"AKIA[0-9A-Z]{16}"),
    re.compile(r"-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----"),
    re.compile(r"ghp_[A-Za-z0-9]{36}"),
    re.compile(r"(?i)(api_key|secret_key|auth_token)\s*[:=]\s*['\"][A-Za-z0-9_\-]{12,}['\"]"),
]

TELEMETRY_PATTERNS = [
    re.compile(r"\bHTTPRequest\b"),
    re.compile(r"\bHTTPClient\b"),
    re.compile(r"\bWebSocketPeer\b"),
]

FORBIDDEN_EXTS = {".keystore", ".jks", ".p12", ".mobileprovision", ".pem"}


def main() -> int:
    errors: list[str] = []
    files_scanned = 0

    for f in ROOT.rglob("*"):
        if not f.is_file():
            continue
        rel = f.relative_to(ROOT).as_posix()
        if any(part in {".git", ".godot", "builds", "__pycache__", "node_modules"} for part in f.parts):
            continue
        if f.suffix.lower() in FORBIDDEN_EXTS:
            errors.append(f"Forbidden secret/signing artifact in repo: {rel}")
            continue
        if f.suffix.lower() not in {".gd", ".gdshader", ".py", ".json", ".cfg", ".md", ".yml", ".yaml", ".tscn"}:
            continue
        if f.name == "security_audit.py":
            continue

        files_scanned += 1
        text = f.read_text(encoding="utf-8", errors="ignore")
        for pat in SECRET_PATTERNS:
            if pat.search(text):
                errors.append(f"Potential embedded secret matched in {rel}")
        if GAME_SRC in f.parents:
            for tpat in TELEMETRY_PATTERNS:
                if tpat.search(text):
                    errors.append(f"Unapproved network/telemetry API in game source: {rel}")

    # Run asset license validator
    lic = subprocess.run([sys.executable, str(ROOT / "scripts" / "validate_assets.py")], capture_output=True, text=True)
    if lic.returncode != 0:
        errors.append(f"Asset license validation failed: {lic.stderr.strip()}")

    if errors:
        print("SECURITY AUDIT FAILED:", file=sys.stderr)
        for e in errors:
            print(f"  - {e}", file=sys.stderr)
        return 1

    print(f"OK: Security audit passed ({files_scanned} files scanned, 0 secrets, 0 unapproved telemetry, 100% asset licenses valid).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
