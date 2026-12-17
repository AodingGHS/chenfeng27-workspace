"""Offline verification of the P0-9C stage-7 fix-reviewed checkpoint kernel markers (no device access).

Usage: python3 -B diagnostics/p09c/verify_checkpoint7_kernel.py <kernel.macho> [expected_sha256]
"""
import hashlib
import json
import struct
import subprocess
import sys
from pathlib import Path

W = Path(__file__).resolve().parents[2]
ORIGINAL = W / "out/firstboot/kernel.macho"
ORIGINAL_SHA = "170b7605cc7b96889707363df0a7f98b1a9a781312a76ca6410d30596cccc8b5"
STAGE1 = W / "out/firstboot-p09c-checkpoint/kernel.macho"
STAGE1_SHA = "5cae108970c411595d83503ea53e5bc04dc9d95bcd47e2fad705ddb1641e1899"
STAGE2 = W / "out/firstboot-p09c2-checkpoint/kernel.macho"
STAGE2_SHA = "1e5544f43a6f19eeef5b347d836704a72a6ea28ed1c8a3eef9dbe57cbddccdac"
STAGE3 = W / "out/firstboot-p09c3-checkpoint/kernel.macho"
STAGE3_SHA = "de957d7d0e732cd278edff3fe2b0d34c46184ded9d568d29e2df7b3d833c1090"
STAGE4 = W / "out/firstboot-p09c4-checkpoint/kernel.macho"
STAGE4_SHA = "db145dcbb491b68adeb53dea61ee905a31ee7f0e620cd8df1477bd21b26d03d6"
STAGE5 = W / "out/firstboot-p09c5-checkpoint/kernel.macho"
STAGE5_SHA = "660f2bc76e74b4c62b7e85e127802dd4b829c078e729414958bf6438317c3dea"
STAGE6 = W / "out/firstboot-p09c6-checkpoint/kernel.macho"
STAGE6_SHA = "3828691c59a240195bae7faa86b68b8152d30465351b7724e2d855a31ae5aedf"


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


def find_all(data, pat):
    hits, at = [], data.find(pat)
    while at >= 0:
        hits.append(at)
        at = data.find(pat, at + 1)
    return hits


def sha(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def main():
    require(len(sys.argv) in (2, 3), "usage")
    kernel = Path(sys.argv[1])
    data = kernel.read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    if len(sys.argv) == 3:
        require(digest == sys.argv[2], f"kernel sha256 {digest} != {sys.argv[2]}")
    require(ORIGINAL.is_file() and sha(ORIGINAL) == ORIGINAL_SHA,
            "original out/firstboot/kernel.macho changed")
    require(STAGE1.is_file() and sha(STAGE1) == STAGE1_SHA,
            "stage-1 checkpoint kernel changed")
    require(STAGE2.is_file() and sha(STAGE2) == STAGE2_SHA,
            "stage-2 checkpoint kernel changed")
    require(STAGE3.is_file() and sha(STAGE3) == STAGE3_SHA,
            "stage-3 checkpoint kernel changed")
    require(STAGE4.is_file() and sha(STAGE4) == STAGE4_SHA,
            "stage-4 checkpoint kernel changed")
    require(STAGE5.is_file() and sha(STAGE5) == STAGE5_SHA,
            "stage-5 checkpoint kernel changed")
    require(STAGE6.is_file() and sha(STAGE6) == STAGE6_SHA,
            "stage-6 checkpoint kernel changed")
    segs = segments(data)
    a_pat = struct.pack("<2I", 0xAA0003E9, 0xF940152A)   # mov x9, x0 ; ldr x10, [x9, #0x28]
    x20_pat = struct.pack("<2I", 0xAA1403E9, 0xF940152A)  # mov x9, x20 ; ldr x10, [x9, #0x28]
    a_hits = find_all(data, a_pat)
    x20_hits = find_all(data, x20_pat)
    require(len(a_hits) == 1, f"A marker expected once, got {len(a_hits)}")
    require(len(x20_hits) == 6, f"x20 markers expected 6 (D/B/C/E/F/G), got {len(x20_hits)}")
    markers = []
    for label, off in [("A", a_hits[0])] + [("x20", h) for h in x20_hits]:
        va = seg = None
        for name, vmaddr, fileoff, filesize in segs:
            if fileoff <= off < fileoff + filesize:
                va = vmaddr + (off - fileoff)
                seg = name
                break
        require(va is not None and seg == "__TEXT_EXEC", f"{label} marker not in __TEXT_EXEC: {seg}")
        markers.append({"label": label, "file_offset": hex(off), "va": hex(va), "segment": seg})
    built = data.find(b"Darwin Kernel Version 25.5.0")
    stock = data.find(b"Darwin Kernel Version 27.0.0")
    require(built >= 0 and stock >= 0, "expected built 25.5.0 and stock 27.0.0 banners")
    nm = subprocess.run(["llvm-nm", str(kernel)], stdout=subprocess.PIPE,
                        stderr=subprocess.PIPE, text=True, check=True).stdout
    require(" _p09c_fb_bar" in nm, "p09c_fb_bar symbol missing from kernel")
    require(" _p09c_fb_bar2" in nm, "p09c_fb_bar2 symbol missing from kernel")
    require(" _p09c_force_text_console" in nm, "p09c_force_text_console symbol missing from kernel")
    require(" _unixnu_fileset_unmapped" in nm, "unixnu_fileset_unmapped symbol missing from kernel")
    report = {
        "kernel": str(kernel), "bytes": len(data), "sha256": digest,
        "original_kernel_sha256": ORIGINAL_SHA, "stage1_kernel_sha256": STAGE1_SHA, "stage2_kernel_sha256": STAGE2_SHA, "stage3_kernel_sha256": STAGE3_SHA, "stage4_kernel_sha256": STAGE4_SHA, "stage5_kernel_sha256": STAGE5_SHA, "stage6_kernel_sha256": STAGE6_SHA,
        "markers": markers,
        "p09c_fb_bar_symbol": True,
        "built_banner_offset": hex(built), "stock_banner_offset": hex(stock),
        "marker_check": "PASS", "device_tested": False,
    }
    print(json.dumps(report, indent=2))
    print("PASS stage-7 fix-reviewed checkpoint kernel markers (offline)")


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(f"FAIL checkpoint kernel verification: {error}", file=sys.stderr)
        sys.exit(1)
