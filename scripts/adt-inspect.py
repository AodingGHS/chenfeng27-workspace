#!/usr/bin/env python3
"""Print the property names and nearby values of the QEMU ADT sidecar."""
import pathlib
import struct
import sys

path = pathlib.Path.home() / "qemu-esp/EFI/UniXNU/Payloads/kernel.macho.adt"
data = path.read_bytes()
print("size", len(data))
print("head", data[:32].hex())

names = []
i = 0
while i < len(data) - 4:
    if 0x20 <= data[i] < 0x7f:
        j = i
        while j < len(data) and 0x20 <= data[j] < 0x7f:
            j += 1
        if j - i >= 3:
            names.append((i, data[i:j].decode("ascii")))
        i = j
    else:
        i += 1

print("strings:")
for off, s in names[:60]:
    print(f"  {off:#06x} {s}")

for off, s in names:
    if s in ("dram-base", "dram-size", "memory-base", "memory-size", "chosen"):
        tail = data[off + len(s): off + len(s) + 24]
        print(f"\n{s} at {off:#x}: next bytes {tail.hex()}")
        for k in range(0, min(len(tail) - 8, 17)):
            v = struct.unpack_from("<Q", tail, k)[0]
            if 0x1000 <= v <= 0x10_0000_0000_0000:
                print(f"   candidate u64 +{k}: {v:#x}")
