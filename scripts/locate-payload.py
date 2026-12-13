#!/usr/bin/env python3
"""Locate the payload volume and its kernel inside the vendor_boot image."""
import hashlib
import pathlib

OUT = pathlib.Path(r"E:\新建文件夹 (2)\out")
img = (OUT / "vendor_boot-chenfeng-xnu.img").read_bytes()
stock = (OUT / "vendor_boot.img").read_bytes()

label = b"CHENFENG"
print("ours  contains volume label:", img.find(label))
print("stock contains volume label:", stock.find(label))

# the kernel inside the payload: find the Mach-O magic 0xfeedfacf near the payload
magic = b"\xcf\xfa\xed\xfe"
hits = []
start = 0
while True:
    at = img.find(magic, start)
    if at < 0:
        break
    hits.append(at)
    start = at + 4
print("macho magics at:", [hex(h) for h in hits[:10]])

kernel = pathlib.Path.home() / "UniXNU/out/chenfeng/kernel/kernel.macho"
print("build kernel sha256:", hashlib.sha256(kernel.read_bytes()).hexdigest()[:32])

payload = (pathlib.Path.home() / "UniXNU/out/chenfeng/payload/payload.img")
print("payload size:", payload.stat().st_size)
print("payload in image:", img.find(payload.read_bytes()[:64]) >= 0)
