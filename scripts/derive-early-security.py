#!/usr/bin/env python3
"""Derive a chenfeng early_security_init candidate from the qemu reference offset."""
import json
import pathlib

HOME = pathlib.Path.home()
QEMU_HOOK = 0xfffffff005ab4ae0


def amfi_text(report_path):
    report = json.loads(report_path.read_text())
    hits = [e for e in report["extents"]
            if e["module"] == "com.apple.driver.AppleMobileFileIntegrity" and e["segment"] == "__TEXT"]
    return hits


qemu = amfi_text(HOME / "UniXNU/out/qemu/kernel/kernel.json")
chenfeng = amfi_text(HOME / "UniXNU/out/chenfeng/kernel/kernel.json")
print("qemu AMFI __TEXT:", [(hex(e["va"]), hex(e["size"])) for e in qemu])
print("chenfeng AMFI __TEXT:", [(hex(e["va"]), hex(e["size"])) for e in chenfeng])
if qemu and chenfeng:
    base = qemu[0]["va"]
    offset = QEMU_HOOK - base
    print(f"qemu hook offset inside AMFI __TEXT: {offset:#x}")
    candidate = chenfeng[0]["va"] + offset
    print(f"chenfeng candidate: {candidate:#x} (inside: {chenfeng[0]['va'] <= candidate < chenfeng[0]['va'] + chenfeng[0]['size']})")
