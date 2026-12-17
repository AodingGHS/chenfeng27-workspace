"""Offline verification of the P0-9C checkpoint kernel markers (no device access).

Usage: python3 -B diagnostics/p09c/verify_checkpoint_kernel.py <kernel.macho> [expected_sha256]
"""
import hashlib
import json
import struct
import sys
from pathlib import Path

W = Path(__file__).resolve().parents[2]
ORIGINAL = W / "out/firstboot/kernel.macho"
ORIGINAL_SHA = "170b7605cc7b96889707363df0a7f98b1a9a781312a76ca6410d30596cccc8b5"


def require(ok, label):
    if not ok:
        raise ValueError(label)


def segments(data):
    magic, cpu, sub, ft, ncmds, sizeofcmds, flags, res = struct.unpack_from("<IiiIIIII", data, 0)
    require(magic == 0xFEEDFACF, "mach magic")
    out = []
    off = 32
    for _ in range(ncmds):
        cmd, cmdsize = struct.unpack_from("<II", data, off)
        if cmd == 0x19:
            name = data[off + 8:off + 24].rstrip(b"\0").decode()
            vmaddr, vmsize, fileoff, filesize, maxprot, initprot, nsects, sgflags = \
                struct.unpack_from("<QQQQiiII", data, off + 24)
            out.append((name, vmaddr, fileoff, filesize))
        off += cmdsize
    return out


def va_to_off(segs, va):
    for name, vmaddr, fileoff, filesize in segs:
        if vmaddr <= va < vmaddr + filesize:
            return fileoff + (va - vmaddr), name
    return None, None


def find_all(data, pat):
    hits, at = [], data.find(pat)
    while at >= 0:
        hits.append(at)
        at = data.find(pat, at + 1)
    return hits


def main():
    require(len(sys.argv) in (2, 3), "usage")
    kernel = Path(sys.argv[1])
    data = kernel.read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    if len(sys.argv) == 3:
        require(digest == sys.argv[2], f"kernel sha256 {digest} != {sys.argv[2]}")
    require(ORIGINAL.is_file() and hashlib.sha256(ORIGINAL.read_bytes()).hexdigest() == ORIGINAL_SHA,
            "original out/firstboot/kernel.macho changed")
    segs = segments(data)
    a_pat = struct.pack("<2I", 0xAA0003E9, 0xF940152A)   # mov x9, x0 ; ldr x10, [x9, #0x28]
    x20_pat = struct.pack("<2I", 0xAA1403E9, 0xF940152A)  # mov x9, x20 ; ldr x10, [x9, #0x28]
    a_hits = find_all(data, a_pat)
    x20_hits = find_all(data, x20_pat)
    require(len(a_hits) == 1, f"A marker expected once, got {len(a_hits)}")
    require(len(x20_hits) == 3, f"B/C/D x20 markers expected 3, got {len(x20_hits)}")
    # Check the marker instructions actually sit in executable segments and map their VAs.
    markers = []
    for label, off in [("A", a_hits[0])] + [("BCD", h) for h in x20_hits]:
        va = None
        seg = None
        for name, vmaddr, fileoff, filesize in segs:
            if fileoff <= off < fileoff + filesize:
                va = vmaddr + (off - fileoff)
                seg = name
                break
        require(va is not None and seg == "__TEXT_EXEC", f"{label} marker not in __TEXT_EXEC: {seg}")
        markers.append({"label": label, "file_offset": hex(off), "va": hex(va), "segment": seg})
    # Check the built kernel's own banner and the retained stock banner both exist.
    built = data.find(b"Darwin Kernel Version 25.5.0")
    stock = data.find(b"Darwin Kernel Version 27.0.0")
    require(built >= 0 and stock >= 0, "expected built 25.5.0 and stock 27.0.0 banners")
    report = {
        "kernel": str(kernel), "bytes": len(data), "sha256": digest,
        "original_kernel_sha256": ORIGINAL_SHA,
        "markers": markers,
        "built_banner_offset": hex(built), "stock_banner_offset": hex(stock),
        "marker_check": "PASS", "device_tested": False,
    }
    print(json.dumps(report, indent=2))
    print("PASS checkpoint kernel markers (offline)")


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(f"FAIL checkpoint kernel verification: {error}", file=sys.stderr)
        sys.exit(1)
