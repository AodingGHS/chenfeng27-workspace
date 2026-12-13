#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-lengths.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed"
RUN="$W/build-logs/run"
mkdir -p "$RUN"

python3 - "$K" > "$RUN/name_refs.txt" <<'PY'
import pathlib, struct, sys
data = pathlib.Path(sys.argv[1]).read_bytes()
ncmds = struct.unpack_from('<I', data, 16)[0]
segs, at = [], 32
for _ in range(ncmds):
    cmd, size = struct.unpack_from('<2I', data, at)
    if cmd == 0x19:
        name = data[at+8:at+24].rstrip(b'\0').decode()
        vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<4Q', data, at+24)
        segs.append((name, vmaddr, vmsize, fileoff, filesize))
    at += size

def adrp(word, pc):
    if (word & 0x9F000000) != 0x90000000:
        return None, None
    imm = ((word >> 5) & 0x7FFFF) << 2 | ((word >> 29) & 3)
    if imm & (1 << 20):
        imm -= 1 << 21
    return (pc & ~0xFFF) + (imm << 12), word & 0x1F

def add_imm(word):
    if (word & 0xFFC00000) != 0x91000000:
        return None
    return (word >> 10) & 0xFFF, (word >> 5) & 0x1F

names = {'reg': 0xfffffff005289dcd, 'reg-private': 0xfffffff005289dd1,
         'l2-access-penalty': 0xfffffff005289ddd, 'cluster-type': 0xfffffff005289def,
         'l2-cache-id': 0xfffffff005289dfc, 'l3-cache-id': 0xfffffff005289e08,
         'l2-cache-size': 0xfffffff005289e14, 'l3-cache-size': 0xfffffff005289e22,
         'no-aic-ipi-required': 0xfffffff005289e30, 'cpu-id': 0xfffffff00528a110,
         'interrupts': 0xfffffff00528a1e7}
for label, va in names.items():
    page = va & ~0xFFF
    hits = []
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if name not in ('__PLK_TEXT_EXEC', '__TEXT_EXEC'):
            continue
        blob = data[fileoff:fileoff + filesize]
        n = len(blob) // 4
        for i in range(n):
            t, rd = adrp(struct.unpack_from('<I', blob, i * 4)[0], vmaddr + i * 4)
            if t != page:
                continue
            for j in range(i + 1, min(i + 6, n)):
                a = add_imm(struct.unpack_from('<I', blob, j * 4)[0])
                if a and a[1] == rd and page + a[0] == va:
                    hits.append(vmaddr + i * 4)
                    break
    print('%s %s' % (label, ' '.join('%#x' % h for h in hits)))
PY
cat "$RUN/name_refs.txt"

echo
echo "=== disassembly of the validator region ==="
python3 - "$K" 0xfffffff005986b00 0xfffffff005987200 > "$RUN/vwords.txt" <<'PY'
import pathlib, struct, sys
data = pathlib.Path(sys.argv[1]).read_bytes()
start, stop = int(sys.argv[2], 0), int(sys.argv[3], 0)
ncmds = struct.unpack_from('<I', data, 16)[0]
segs, at = [], 32
for _ in range(ncmds):
    cmd, size = struct.unpack_from('<2I', data, at)
    if cmd == 0x19:
        vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<4Q', data, at + 24)
        segs.append((vmaddr, vmsize, fileoff, filesize))
    at += size
def foff(va):
    for vmaddr, vmsize, fileoff, filesize in segs:
        if vmaddr <= va < vmaddr + filesize:
            return fileoff + (va - vmaddr)
blob = data[foff(start):foff(stop)]
for i in range(0, len(blob) - 3, 4):
    print(', '.join('0x%02x' % b for b in blob[i:i + 4]))
PY
llvm-mc --disassemble -triple=aarch64 < "$RUN/vwords.txt" 2>/dev/null | grep -v '^\.' > "$RUN/vout.txt"
python3 - "$RUN/vout.txt" <<'PY'
import pathlib, sys
base = 0xfffffff005986b00
lines = [l.strip() for l in pathlib.Path(sys.argv[1]).read_text().splitlines() if l.strip()]
for i, ins in enumerate(lines):
    print('%012x: %s' % (base + i * 4, ins))
PY
echo "ARMCPU_LENGTHS_DONE"
