# -*- coding: utf-8 -*-
"""Check that a built recovery.img matches what the chenfeng bootloader expects.

Stock recovery on this device is a header-v4 Android boot image with
kernel_size == 0 (the kernel comes from the boot partition), ramdisk ~28 MB,
and an AVB footer at the end.
"""
import argparse
import hashlib
import struct

LZ4_LEGACY = bytes.fromhex("02214c18")
LZ4_FRAME = bytes.fromhex("04224d18")
GZIP = bytes.fromhex("1f8b08")
CPIO = b"070701"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("image")
    ap.add_argument("--stock", default=None)
    a = ap.parse_args()
    d = open(a.image, "rb").read()
    print("file      : %s" % a.image)
    print("size      : %d bytes (0x%x)" % (len(d), len(d)))
    print("magic     : %r" % d[:8])
    if d[:8] != b"ANDROID!":
        raise SystemExit("not an Android boot image")
    ksize, rsize, osver, hsize = struct.unpack_from("<IIII", d, 8)
    hv = struct.unpack_from("<I", d, 40)[0]
    print("header    : v%d, header_size %d, page 4096" % (hv, hsize))
    print("kernel    : %d bytes" % ksize)
    print("ramdisk   : %d bytes (%.2f MiB)" % (rsize, rsize / 1048576.0))
    page = 4096
    roff = ((hsize + page - 1) // page) * page + ((ksize + page - 1) // page) * page
    head = d[roff:roff + 8]
    kind = "unknown"
    if head.startswith(LZ4_LEGACY):
        kind = "lz4-legacy"
    elif head.startswith(LZ4_FRAME):
        kind = "lz4-frame"
    elif head.startswith(GZIP):
        kind = "gzip"
    print("ramdisk at: 0x%x, magic %s (%s)" % (roff, head.hex(), kind))
    print("AVBf at   : %s" % (d.rfind(b"AVBf") or "none"))
    print("sha256    : %s" % hashlib.sha256(d).hexdigest())
    if a.stock:
        s = open(a.stock, "rb").read()
        sks, srs = struct.unpack_from("<II", s, 8)
        print("stock     : size %d, kernel %d, ramdisk %d, sha256 %s"
              % (len(s), sks, srs, hashlib.sha256(s).hexdigest()))
        print("fits partition: %s (limit %d)" % (len(d) <= len(s), len(s)))


if __name__ == "__main__":
    main()
