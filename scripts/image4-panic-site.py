#!/usr/bin/env python3
"""Disassemble around the Image4 crypto panic site and resolve the bindings."""
import json
import pathlib
import subprocess

HOME = pathlib.Path.home()
KERNEL = HOME / "UniXNU/out/chenfeng/kernel/kernel.macho"
REPORT = json.loads((HOME / "UniXNU/out/chenfeng/kernel/kernel.json").read_text())

image4_text = next(e for e in REPORT["extents"]
                   if e["module"] == "com.apple.security.AppleImage4" and e["segment"] == "__TEXT_EXEC")
panic_lr = image4_text["va"] + 0xD22C
start = panic_lr - 0x90

out = subprocess.run(["llvm-objdump", "-d", "--no-show-raw-insn",
                      f"--start-address={hex(start)}", f"--stop-address={hex(panic_lr + 0x10)}",
                      str(KERNEL)], capture_output=True, text=True)
print(out.stdout[-4000:])

print("== bindings whose site is in this window ==")
for b in REPORT["bindings"]:
    site = b["site"] & 0xFFFFFFFFFFFFFFFF
    if start <= site <= panic_lr + 0x10:
        target = b["target"] & 0xFFFFFFFFFFFFFFFF
        new_target = b["new_target"] & 0xFFFFFFFFFFFFFFFF
        print(f"  site {site:#x} -> target {target:#x} (new {new_target:#x}) kind {b['kind']} module {b.get('module')}")
