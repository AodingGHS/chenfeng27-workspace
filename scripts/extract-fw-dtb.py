import struct, pathlib, subprocess, sys

W = pathlib.Path(r"E:\新建文件夹 (2)")
src = W / "out" / "vendor_boot.img"
b = src.read_bytes()
page = struct.unpack_from("<I", b, 12)[0]
ramdisk_size = struct.unpack_from("<I", b, 24)[0]
dtb_size = struct.unpack_from("<I", b, 2100)[0]
dtb_off = page + ((ramdisk_size + page - 1) // page) * page
dtb = b[dtb_off:dtb_off + dtb_size]
out = W / "out" / "chenfeng-firmware.dtb"
out.write_bytes(dtb)
print("dtb bytes", len(dtb), "magic", dtb[:4].hex())
print("written", out)

# quick structural sanity without dtc: find strings in the strings block later; just report header fields
if dtb[:4] == b"\xd0\x0d\xfe\xed":
    totalsize, off_struct, off_strings, off_rsvmap, version, last_comp = struct.unpack_from(">IIIIII", dtb, 4)
    print("totalsize", totalsize, "version", version, "off_struct", off_struct, "off_strings", off_strings)
