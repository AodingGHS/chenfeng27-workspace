"""Check the standalone application and the boot image containing its firmware volume."""
import lzma
from pathlib import Path
import struct
import sys
import zlib

version = sys.argv[3] if len(sys.argv)==4 else "2"
assert version in ("2","3") and len(sys.argv) in (3,4)
efi, image = (Path(p).read_bytes() for p in sys.argv[1:3])
assert efi.startswith(b"MZ") and image[:8]==b"ANDROID!"
length, = struct.unpack_from("<I",image,8)
assert struct.unpack_from("<I",image,40)[0]==4 and length+4096<=len(image)
fd = zlib.decompress(image[4096:4096+length],31)
assert b"_FVH" in fd
markers = [v.encode("utf-16le") for v in ("MR2 CHENFENG", "MR2 END", "MENU IN 120s", "AND-TA","DEMURA")]
if version=="3":
    markers = [v.encode("utf-16le") for v in ("MR3 CHENFENG","MR3 END","MENU IN 120s",
               "PARTIAL FIRST 16 AND LAST","FULL LIST","END EXCL HEX","KiB COVER=")]
    assert "MR2 CHENFENG".encode("utf-16le") not in efi
assert all(m in efi for m in markers)
offset = 0
while True:
    offset = fd.find(b"\x5d\x00\x00",offset)
    if offset<0:
        raise ValueError("MR"+version+" not found in compressed firmware volume")
    try:
        fv=lzma.LZMADecompressor(lzma.FORMAT_ALONE,memlimit=128<<20).decompress(fd[offset:],max_length=32<<20)
        if all(m in fv for m in markers):
            print("MR"+version+" verified in application and embedded firmware volume",offset)
            break
    except lzma.LZMAError:
        pass
    offset += 1
