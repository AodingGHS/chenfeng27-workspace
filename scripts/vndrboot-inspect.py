import struct, sys, pathlib

p = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else r"E:\新建文件夹 (2)\out\vendor_boot.img")
b = p.read_bytes()
print("file        ", p.name, len(b), hex(len(b)))
print("magic       ", b[:8])
hv, page = struct.unpack_from("<II", b, 8)
kernel_addr, ramdisk_addr, ramdisk_size = struct.unpack_from("<III", b, 16)
cmdline = b[28:28 + 2048].split(b"\x00")[0]
tags_addr, = struct.unpack_from("<I", b, 2076)
name = b[2080:2096].split(b"\x00")[0]
header_size, dtb_size = struct.unpack_from("<II", b, 2096)
dtb_addr, = struct.unpack_from("<Q", b, 2104)
print("header_ver  ", hv)
print("page_size   ", page, hex(page))
print("kernel_addr ", hex(kernel_addr))
print("ramdisk_addr", hex(ramdisk_addr), "size", ramdisk_size, hex(ramdisk_size))
print("dtb_addr    ", hex(dtb_addr), "size", dtb_size)
print("header_size ", header_size)
print("name        ", name)
print("cmdline[:80]", cmdline[:80])
print("tail 64 byte:", b[-64:].hex())
print("AVB footer? ", b[-64:-60] == b"AVBf")

ram_off = page
dtb_off = ram_off + ((ramdisk_size + page - 1) // page) * page
print("ramdisk @   ", hex(ram_off), "->", hex(ram_off + ramdisk_size))
print("ramdisk head", b[ram_off:ram_off + 16].hex())
print("dtb @       ", hex(dtb_off), "->", hex(dtb_off + dtb_size))
print("dtb head    ", b[dtb_off:dtb_off + 8].hex())
print("payload     ", len(b) - (dtb_off + dtb_size), "bytes after dtb")
