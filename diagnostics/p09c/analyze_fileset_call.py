import struct
from pathlib import Path

D = Path("ios27/inputs/24A446/d93ap/kernelcache.decompressed").read_bytes()
magic, cpu, sub, ft, ncmds, sz, flags, res = struct.unpack_from("<IiiIIIII", D, 0)
off = 32
entries = []
for _ in range(ncmds):
    cmd, cs = struct.unpack_from("<II", D, off)
    if cmd == 0x80000035:
        vm, fo = struct.unpack_from("<QQ", D, off + 8)
        # dump layout
        raw = D[off:off + cs]
        # find ascii string
        start = raw.find(b"com.apple")
        if start < 0:
            start = raw.find(b"com.apple.kernel")
        name = raw[start:].split(b"\x00")[0].decode() if start >= 0 else repr(raw[:64])
        entries.append((name, vm, fo, off, cs, start))
    off += cs
print("entries", len(entries))
for e in entries[:4]:
    print(e[:3], "start", e[5], "cs", e[4])
for e in entries:
    if "IOCryptoAcceleratorFamily" in e[0]:
        eid, vm, fo, _, _, _ = e
        print("FOUND", eid, hex(vm), hex(fo))
        break

def segs_at(fo):
    m, c, s, ft, nc, sc, fl, r = struct.unpack_from("<IiiIIIII", D, fo)
    p = fo + 32
    out = []
    for _ in range(nc):
        cmd, cs = struct.unpack_from("<II", D, p)
        if cmd == 0x19:
            name = D[p + 8:p + 24].split(b"\x00")[0].decode()
            vms, vmsize, fileoff, filesize, mp, ip, ns, sf = struct.unpack_from("<QQQQiiII", D, p + 24)
            out.append((name, vms, vmsize, fileoff, filesize))
        p += cs
    return out

ss = segs_at(fo)
for s in ss:
    print(s[0], hex(s[1]), hex(s[2]), hex(s[3]), hex(s[4]))
te = [s for s in ss if s[0] == "__TEXT_EXEC"][0]
name, va, size, fileoff, filesize = te
b = D[fileoff:fileoff + filesize]
calls = []
for i in range(0, len(b) - 3, 4):
    w = struct.unpack_from("<I", b, i)[0]
    if (w & 0xFC000000) == 0x94000000:
        imm = w & 0x3FFFFFF
        if imm & 0x2000000:
            imm -= 0x4000000
        t = va + i + imm * 4
        calls.append((va + i, t))
print("total bl", len(calls))
for pc, t in calls:
    ret = pc + 4
    low = ret & 0xFFFF
    if 0xB000 <= low <= 0xC600:
        print(hex(pc), "ret", hex(ret), "->", hex(t), "rel", hex(t - va))
print("--- all ret low16")
print(" ".join(f"{(pc+4)&0xffff:04x}" for pc, t in calls))
