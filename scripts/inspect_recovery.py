import struct

P = r"E:\新建文件夹 (2)\out\recovery_stock.img"
d = open(P, "rb").read()
print("size", len(d))
magic = d[:8]
print("magic", magic)
if magic == b"ANDROID!":
    ksize, rsize, osver, hsize = struct.unpack_from("<IIII", d, 8)
    hv = struct.unpack_from("<I", d, 40)[0]
    print("kernel_size", ksize, "ramdisk_size", rsize, "os_version", hex(osver),
          "header_size", hsize, "header_version", hv)
    page = 4096
    off = (hsize + page - 1) // page * page
    print("kernel at 0x%x first8=%s" % (off, d[off:off + 8].hex()))
    roff = off + (ksize + page - 1) // page * page
    print("ramdisk at 0x%x first16=%s" % (roff, d[roff:roff + 16].hex()))
    tail = d.rfind(b"AVBf")
    print("AVBf footer at", tail)
print("--- strings ---")
for pat in (b"recovery", b"init.rc", b"sepolicy", b"system/bin/recovery", b"twrp"):
    print(pat, d.find(pat))
