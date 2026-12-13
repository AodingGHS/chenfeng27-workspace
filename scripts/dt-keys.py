#!/usr/bin/env python3
"""Unwrap DeviceTree.d22ap.im4p and list the keys the real device tree carries."""
import pathlib
import re
import struct
import sys

src = pathlib.Path.home() / "UniXNU/out/ipsw/20H392/DeviceTree.d22ap.im4p"
data = src.read_bytes()
print("im4p", len(data), data[:16].hex())

# reuse the DER walk: SEQUENCE { IA5 "IM4P", IA5 type, IA5 version, OCTET STRING }
def der(data, at):
    tag = data[at]
    size = data[at + 1]
    at += 2
    if size & 0x80:
        n = size & 0x7F
        size = int.from_bytes(data[at:at + n], "big")
        at += n
    return tag, data[at:at + size], at + size

tag, seq, _ = der(data, 0)
fields, at = [], 0
while at < len(seq):
    kind, value, at = der(seq, at)
    fields.append((kind, value))
print("fields:", [(hex(k), v[:6]) for k, v in fields])
body = fields[3][1]
print("dtb", len(body), body[:4])
out = pathlib.Path("/tmp/d22ap.dtb")
out.write_bytes(body)
print("wrote", out)

for key in (b"chip-rev", b"chip-id", b"board-id", b"unique-chip-id", b"manifest-properties",
            b"AMNM", b"security-domain", b"certificate-security-mode", b"target-type",
            b"amfi-only-platform-code", b"crypto-hash-method", b"effective-security-mode"):
    print(f"{key.decode():32} {body.find(key)}")
