#!/usr/bin/env python3
"""Print the AMFI/PMGR entrypoints in hex and the pre-slide values."""
import json
import pathlib

report = json.loads((pathlib.Path.home() / "UniXNU/out/chenfeng/kernel/kernel.json").read_text())
slide = report["slide"]
print("slide:", slide)
for module in ("com.apple.driver.AppleMobileFileIntegrity", "com.apple.driver.ApplePMGR"):
    entry = report["module_entrypoints"].get(module)
    if not entry:
        print(module, "missing")
        continue
    start = entry["start_va"]
    print(f"{module}: start {start:#x}  pre-slide {start - slide:#x}  stop {entry['stop_va']:#x}")
