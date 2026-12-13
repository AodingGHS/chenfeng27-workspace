#!/usr/bin/env python3
"""Compute the __TEXT_EXEC sha256 of the prelinked AMFI/PMGR for chenfeng."""
import hashlib
import json
import pathlib
import sys

HOME = pathlib.Path.home()
sys.path.insert(0, str(HOME / "UniXNU/out/chenfeng/tree/kits/XnuPrelink"))
from native_prelink import macho, backed_offset  # noqa: E402

report = json.loads((HOME / "UniXNU/out/chenfeng/kernel/kernel.json").read_text())
image = (HOME / "UniXNU/out/chenfeng/kernel/kernel.macho").read_bytes()
meta = macho(image)

for module in ("com.apple.driver.AppleMobileFileIntegrity", "com.apple.driver.ApplePMGR"):
    hits = [e for e in report["extents"] if e["module"] == module and e["segment"] == "__TEXT_EXEC"]
    if not hits:
        print(module, "has no __TEXT_EXEC extent")
        continue
    extent = hits[0]
    at = backed_offset(meta["segments"], extent["va"], extent["size"], len(image))
    digest = hashlib.sha256(image[at:at + extent["size"]]).hexdigest()
    print(f"{module}\n  va {extent['va']:#x} size {extent['size']:#x}\n  sha256 {digest}")
