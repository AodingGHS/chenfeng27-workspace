#!/usr/bin/env python3
"""Compare the stock chenfeng vendor_boot with the one we build, header v4."""
import pathlib
import struct

OUT = pathlib.Path(r"E:\新建文件夹 (2)\out")


def parse(path):
    data = path.read_bytes()
    head = data[:4096]
    magic = head[:8]
    version = struct.unpack_from("<I", head, 8)[0]
    page_size = struct.unpack_from("<I", head, 12)[0]
    # Android boot image v4 vendor_boot header layout
    vendor_ramdisk_size = struct.unpack_from("<I", head, 16)[0]
    cmdline = head[20:20 + 2048].split(b"\0")[0]
    tags_addr = struct.unpack_from("<Q", head, 2068)[0]
    name = head[2076:2076 + 16].split(b"\0")[0]
    header_size = struct.unpack_from("<I", head, 2092)[0]
    dtb_size = struct.unpack_from("<I", head, 2096)[0]
    dtb_addr = struct.unpack_from("<Q", head, 2100)[0]
    ramdisk_table_entry_num = struct.unpack_from("<I", head, 2108)[0]
    ramdisk_table_entry_size = struct.unpack_from("<I", head, 2112)[0]
    return {
        "path": path.name,
        "magic": magic,
        "version": version,
        "page_size": page_size,
        "vendor_ramdisk_size": vendor_ramdisk_size,
        "cmdline": cmdline,
        "tags_addr": tags_addr,
        "name": name,
        "header_size": header_size,
        "dtb_size": dtb_size,
        "dtb_addr": dtb_addr,
        "table_entries": ramdisk_table_entry_num,
        "table_entry_size": ramdisk_table_entry_size,
        "total": len(data),
    }


stock = parse(OUT / "vendor_boot.img")
ours = parse(OUT / "vendor_boot-chenfeng-xnu.img")

keys = ["magic", "version", "page_size", "vendor_ramdisk_size", "tags_addr",
        "name", "header_size", "dtb_size", "dtb_addr", "table_entries",
        "table_entry_size", "total"]
print(f"{'field':22} {'stock':>26} {'ours':>26}")
for key in keys:
    a, b = stock[key], ours[key]
    marker = "" if a == b else "   <-- differs"
    print(f"{key:22} {str(a):>26} {str(b):>26}{marker}")
print()
print("stock cmdline:", stock["cmdline"][:120])
print("our   cmdline:", ours["cmdline"][:120])

# the ramdisk table entries tell where the payload lands
for label, path in (("stock", OUT / "vendor_boot.img"), ("ours", OUT / "vendor_boot-chenfeng-xnu.img")):
    data = path.read_bytes()
    head = data[:4096]
    count = struct.unpack_from("<I", head, 2108)[0]
    entry_size = struct.unpack_from("<I", head, 2112)[0]
    table_off = 4096 + ((struct.unpack_from("<I", head, 2096)[0] + 4095) // 4096) * 4096
    print(f"\n{label}: {count} ramdisk table entries, size {entry_size}")
    for i in range(min(count, 6)):
        base = table_off + i * entry_size
        size = struct.unpack_from("<I", data, base)[0]
        offset = struct.unpack_from("<I", data, base + 4)[0]
        typ = struct.unpack_from("<I", data, base + 8)[0]
        addr = struct.unpack_from("<Q", data, base + 12)[0]
        print(f"   entry {i}: size {size:#x} offset {offset:#x} type {typ} addr {addr:#x}")
