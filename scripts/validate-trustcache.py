#!/usr/bin/env python3
"""Re-implement DarwinBoot's ValidTrustCaches and explain the failure."""
import pathlib
import struct

import sys
path = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path.home() / "UniXNU/out/ipsw/20H392/087-86698-044.dmg.trustcache"
data = path.read_bytes()
size = len(data)
print("bundle", path.name, size, "bytes")


def u32(off):
    return struct.unpack_from("<I", data, off)[0]


count = u32(0)
print("module count:", count)
if size < 8:
    raise SystemExit("size < 8")
if count == 0 or count > 128 or count > (size - 4) // 4:
    raise SystemExit(f"count rejected: {count}")

for index in range(count):
    start = u32(4 + index * 4)
    end = u32(8 + index * 4) if index + 1 < count else size
    print(f"module {index}: start {start:#x} end {end:#x}")
    if start < 4 + count * 4:
        raise SystemExit("start below the offset table")
    if start & 3:
        raise SystemExit("start not aligned")
    if end > size or end < start:
        raise SystemExit("end out of range")
    if end - start < 24:
        raise SystemExit("module shorter than its header")
    version = u32(start)
    if version != 2:
        raise SystemExit(f"module version {version} != 2")
    entries = u32(start + 20)
    print(f"  version {version}, entries {entries}")
    if entries > (end - start - 24) // 24:
        raise SystemExit("entry count exceeds the module")
    if end - start != 24 + entries * 24:
        raise SystemExit(f"module size {end - start:#x} != 24 + {entries}*24")
    previous = None
    for entry in range(entries):
        h = data[start + 24 + entry * 24: start + 24 + entry * 24 + 24]
        hash_type = h[20]
        if hash_type < 1 or hash_type > 4:
            raise SystemExit(f"entry {entry}: hash type {hash_type} outside 1..4")
        if previous is not None and previous >= h[:20]:
            raise SystemExit(f"entry {entry}: hashes not strictly ascending")
        previous = h[:20]
print("bundle passes ValidTrustCaches")
