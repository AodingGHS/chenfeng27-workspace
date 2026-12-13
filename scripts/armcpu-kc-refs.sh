#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-kc-refs.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
python3 - "$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed" <<'PY' > "$W/build-logs/run/refs.txt" 2>&1
import pathlib, struct, sys
data = pathlib.Path(sys.argv[1]).read_bytes()
STRING = 0xfffffff005289e45
PAGE = STRING & ~0xFFF

def segments():
    ncmds = struct.unpack_from('<I', data, 16)[0]
    at, segs = 32, []
    for _ in range(ncmds):
        cmd, size = struct.unpack_from('<2I', data, at)
        if cmd == 0x19:
            name = data[at+8:at+24].rstrip(b'\0').decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<4Q', data, at+24)
            segs.append((name, vmaddr, vmsize, fileoff, filesize))
        at += size
    return segs

def adrp(word, pc):
    if (word & 0x9F00001F) != 0x90000000:
        return None, None
    imm = ((word >> 5) & 0x7FFFF) << 2 | ((word >> 29) & 3)
    if imm & (1 << 20):
        imm -= 1 << 21
    return (pc & ~0xFFF) + (imm << 12), word & 0x1F

def add_imm(word):
    if (word & 0xFFC00000) != 0x91000000:
        return None
    return (word >> 10) & 0xFFF, (word >> 5) & 0x1F

hits = []
for name, vmaddr, vmsize, fileoff, filesize in segments():
    blob = data[fileoff:fileoff + filesize]
    n = len(blob) // 4
    for i in range(n):
        target, rd = adrp(struct.unpack_from('<I', blob, i * 4)[0], vmaddr + i * 4)
        if target != PAGE:
            continue
        for j in range(i + 1, min(i + 9, n)):
            a = add_imm(struct.unpack_from('<I', blob, j * 4)[0])
            if a and a[1] == rd and PAGE + a[0] == STRING:
                hits.append((name, vmaddr + i * 4))
                break
print('references to %#x: %d' % (STRING, len(hits)))
for h in hits:
    print('%s %#x' % h)
PY
cat "$W/build-logs/run/refs.txt"
head -1 "$W/build-logs/run/refs.txt"
echo "ARMCPU_KC_REFS_DONE"
