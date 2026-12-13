#!/usr/bin/env python3
"""Resolve kernel VAs against the chenfeng prelink extents."""
import json
import pathlib

report = json.loads((pathlib.Path.home() / "UniXNU/out/chenfeng/kernel/kernel.json").read_text())
extents = report["extents"]
targets = [0xfffffff003e22653, 0xfffffff0046f122c, 0xfffffff0079ec6a0]

for t in targets:
    hits = [e for e in extents if e["va"] <= t < e["va"] + e["size"]]
    if hits:
        for e in hits:
            print(f"{t:#018x} -> {e['module']} {e['segment']} + {t - e['va']:#x} (size {e['size']:#x})")
    else:
        print(f"{t:#018x} -> outside every prelinked extent (native kernel)")

print()
print("modules:")
seen = {}
for e in extents:
    seen.setdefault(e["module"], e["va"])
for m, va in sorted(seen.items(), key=lambda kv: kv[1]):
    print(f"  {va:#018x}  {m}")
