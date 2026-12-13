#!/usr/bin/env python3
"""Resolve addresses in the prelinked image against the prelink report extents."""
import json
import pathlib

report = json.loads((pathlib.Path.home() / "UniXNU/out/chenfeng/kernel/kernel.json").read_text())
extents = report["extents"]
targets = [0xfffffff0046f122c, 0xfffffff0079ded64, 0xfffffff806c5e000]

for t in targets:
    hits = [e for e in extents if e["va"] <= t < e["va"] + e["size"]]
    if hits:
        for e in hits:
            print(f"{t:#018x} -> {e['module']} {e['segment']} + {t - e['va']:#x} (size {e['size']:#x})")
    else:
        print(f"{t:#018x} -> outside every prelinked extent")

print()
print("modules and their text VAs:")
seen = {}
for e in extents:
    if e["segment"] == "__TEXT":
        seen.setdefault(e["module"], e["va"])
for m, va in sorted(seen.items(), key=lambda kv: kv[1]):
    print(f"  {va:#018x}  {m}")
