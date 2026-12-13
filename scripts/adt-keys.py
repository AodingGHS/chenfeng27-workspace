#!/usr/bin/env python3
"""List the /chosen-ish property names present in an ADT sidecar."""
import pathlib
import re
import sys

data = pathlib.Path(sys.argv[1]).read_bytes()
want = ("chip-id", "chip-rev", "board-id", "unique-chip-id", "security-domain",
        "certificate-security-mode", "certificate-production-status", "AMNM",
        "manifest-properties", "amfi-only-platform-code", "crypto-hash-method")
for key in want:
    print(f"{key:32} at {data.find(key.encode())}")
print()
tokens = sorted({m.group().decode() for m in re.finditer(rb"[a-z0-9][a-z0-9\-\.]{2,}", data)})
print("chip-ish tokens:", [t for t in tokens if "chip" in t or "rev" in t])
