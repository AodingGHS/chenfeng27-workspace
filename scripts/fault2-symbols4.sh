#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fault2-symbols4.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
llvm-nm -n --defined-only "$N" > "$W/build-logs/run/nm4.txt" 2>/dev/null

python3 - "$W/build-logs/run/nm4.txt" "$N" "$K" <<'PY'
import bisect, struct, sys, pathlib

def segments(path):
    data = open(path, 'rb').read()
    ncmds = struct.unpack_from('<I', data, 16)[0]
    at, out = 32, []
    for _ in range(ncmds):
        cmd, size = struct.unpack_from('<2I', data, at)
        if cmd == 0x19:
            name = data[at+8:at+24].rstrip(b'\0').decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<4Q', data, at+24)
            if vmsize:
                out.append((name, vmaddr, vmsize))
        at += size
    return out

sym = []
for line in pathlib.Path(sys.argv[1]).read_text().splitlines():
    parts = line.split()
    if len(parts) == 3:
        try:
            sym.append((int(parts[0], 16), parts[2]))
        except ValueError:
            pass
sym.sort()
addrs = [a for a, _ in sym]

noctf = segments(sys.argv[2])
pre   = segments(sys.argv[3])
print('=== prelinked native segments ===')
for n, va, sz in pre:
    if n in ('__TEXT', '__DATA_CONST', '__TEXT_EXEC'):
        print('  %-14s %#x .. %#x' % (n, va, va + sz))
print('=== noctf segments ===')
for n, va, sz in noctf:
    if n in ('__TEXT', '__DATA_CONST', '__TEXT_EXEC'):
        print('  %-14s %#x .. %#x' % (n, va, va + sz))

def shift_for(va):
    for n, pva, psz in pre:
        if n in ('__TEXT', '__DATA_CONST', '__TEXT_EXEC') and pva <= va < pva + psz:
            for m, nva, nsz in noctf:
                if m == n:
                    return n, va - pva, nva
    return None, None, None

def where(va, label):
    seg, off, base = shift_for(va)
    if seg is None:
        print('%-4s %#x : not in a native segment' % (label, va))
        return
    nv = base + off
    i = bisect.bisect_right(addrs, nv) - 1
    a, n = sym[i]
    print('%-4s %#x -> %s:%#x -> noctf %#x = %s +%#x' % (label, va, seg, off, nv, n, nv - a))

where(0xfffffff0078ecf58, 'pc')
where(0xfffffff0071d5718, 'far')
where(0xfffffff0071d6000, 'x8')
where(0xfffffff0078ecf4c, 'x16')
PY
echo "FAULT2_SYMBOLS4_DONE"
