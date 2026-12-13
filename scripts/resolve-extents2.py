#!/usr/bin/env python3
"""Resolve kernel VAs against the current chenfeng prelink extents."""
import json
import pathlib
import sys

report = json.loads((pathlib.Path.home() / "UniXNU/out/chenfeng/kernel/kernel.json").read_text())
targets = [int(value, 16) for value in sys.argv[1:]]
for target in targets:
    hits = [e for e in report["extents"] if e["va"] <= target < e["va"] + e["size"]]
    if hits:
        for e in hits:
            print(f"{target:#x} -> {e['module']} {e['segment']} + {target - e['va']:#x}")
    else:
        print(f"{target:#x} -> outside every prelinked extent (native kernel)")
