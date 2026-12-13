#!/usr/bin/env python3
"""Print the strings at two kernel VAs using the Mach-O segment table."""
import pathlib
import sys

ROOT = pathlib.Path.home() / "UniXNU/out/chenfeng/tree"
sys.path.insert(0, str(ROOT / "kits/XnuPrelink"))
from native_prelink import macho, backed_offset  # noqa: E402

kernel = pathlib.Path.home() / "UniXNU/out/chenfeng/kernel/kernel.macho"
data = kernel.read_bytes()
m = macho(data)

for va in (0xfffffff007055eff, 0xfffffff007082226):
    at = backed_offset(m["segments"], va, 200, len(data))
    raw = data[at:at + 200].split(b"\0")[0]
    print(f"{va:#x}: {raw!r}")
