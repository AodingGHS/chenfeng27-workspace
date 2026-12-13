#!/usr/bin/env python3
"""Dump the first bytes of the payload and the vendor_boot ramdisk section."""
import struct
import pathlib

out = pathlib.Path("/mnt/e/新建文件夹 (2)/out")
payload = pathlib.Path.home() / "UniXNU/out/chenfeng/payload/payload.img"

if payload.is_file():
    data = payload.read_bytes()[:16]
    print("payload.img first 16:", data.hex(" "), repr(data))

for name in ("chenfeng-payload-xnu.img", "vendor_boot-chenfeng-xnu.img"):
    path = out / name
    if not path.is_file():
        continue
    head = path.read_bytes()[:4096]
    print(f"\n{name}: head magic {head[:8]!r}")
    # boot image header v3/v4
    (kernel_size, ramdisk_size) = struct.unpack("<II", head[8:16])
    print(f"  kernel_size={kernel_size} ramdisk_size={ramdisk_size}")
    if head[:8] == b"VNDRBOOT":
        hdr_version = struct.unpack("<I", head[8:12])[0]
        print(f"  header_version={hdr_version}")
        page = 4096
        # v4 header: kernel_addr(4) ramdisk_addr(4) vendor_ramdisk_size(4) cmdline(2048) tags_addr page_size(4) ...
        (ramdisk_addr, vramdisk_size) = struct.unpack("<II", head[16:24])
        page_size = struct.unpack("<I", head[16 + 4 + 4 + 2048 + 4:16 + 4 + 4 + 2048 + 8])[0]
        print(f"  ramdisk_addr={ramdisk_addr:#x} vendor_ramdisk_size={vramdisk_size} page_size={page_size}")
        if page_size and 0 < page_size <= 65536:
            header_pages = (2128 + page_size - 1) // page_size
            start = header_pages * page_size
            body = path.read_bytes()[start:start + 16]
            print(f"  body first 16 at {start:#x}: {body.hex(' ')} {body!r}")
