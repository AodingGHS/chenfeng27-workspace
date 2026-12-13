#!/usr/bin/env python3
"""List the modules and their segments in the current chenfeng prelink plan."""
import json
import pathlib

report = json.loads((pathlib.Path.home() / "UniXNU/out/chenfeng/kernel/kernel.json").read_text())
modules = {}
for e in report["extents"]:
    modules.setdefault(e["module"], []).append((e["segment"], hex(e["va"]), hex(e["size"])))
for name, segs in sorted(modules.items()):
    print(name)
    for seg in segs:
        print("   ", seg)
