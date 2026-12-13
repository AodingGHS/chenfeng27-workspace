#!/usr/bin/env python3
"""Unwrap an IM4P 'trst' container into the raw trust cache bundle DarwinBoot reads."""
import pathlib
import sys


def der_element(data, offset):
    tag = data[offset]
    length_byte = data[offset + 1]
    index = offset + 2
    if length_byte & 0x80:
        count = length_byte & 0x7F
        length = int.from_bytes(data[index:index + count], "big")
        index += count
    else:
        length = length_byte
    return tag, index, length


source = pathlib.Path(sys.argv[1])
target = pathlib.Path(sys.argv[2])
data = source.read_bytes()
print("input", source.name, len(data), "bytes")

tag, offset, length = der_element(data, 0)
print(f"outer tag {tag:#x} length {length:#x}")
if tag != 0x30:
    raise SystemExit("not a DER SEQUENCE")

tag, off, size = der_element(data, offset)
print(f"  magic tag {tag:#x} size {size}: {data[off:off+size]!r}")
tag, off, size = der_element(data, off + size)
print(f"  type  tag {tag:#x} size {size}: {data[off:off+size]!r}")
tag, off, size = der_element(data, off + size)
print(f"  vers  tag {tag:#x} size {size}: {data[off:off+size]!r}")
tag, off, size = der_element(data, off + size)
print(f"  body  tag {tag:#x} size {size:#x}")
if tag != 0x04:
    raise SystemExit("body is not an OCTET STRING")
bundle = data[off:off + size]
target.write_bytes(bundle)
print("bundle", target, len(bundle), "bytes, first u32:", int.from_bytes(bundle[:4], "little"))
