#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-validate-find.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
python3 - "$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed" <<'PY'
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

def va_of(off):
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if fileoff <= off < fileoff + filesize:
            return vmaddr + (off - fileoff), name
    return None, None

def find(s):
    out, o = [], data.find(s)
    while o >= 0:
        out.append(o)
        o = data.find(s, o + 1)
    return out

strings = [b'bool AppleARMCPU::_validateConfiguration()',
           b'Invalid cpus/%s property length: %d.',
           b'fromPath failed to find /cpus in device tree.',
           b'Max CPU count is zero.',
           b'Actual CPU count (%d) greater than max (']
vas = {}
for s in strings:
    for o in find(s):
        va, seg = va_of(o)
        print('%-55s off=%#x va=%#x %s' % (s.decode(errors='replace'), o, va, seg))
        vas[s] = va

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

targets = {v for v in vas.values() if v}
print()
for name, vmaddr, vmsize, fileoff, filesize in segs:
    if name not in ('__PLK_TEXT_EXEC', '__TEXT_EXEC'):
        continue
    blob = data[fileoff:fileoff + filesize]
    n = len(blob) // 4
    for i in range(n):
        target, rd = adrp(struct.unpack_from('<I', blob, i * 4)[0], vmaddr + i * 4)
        if target is None:
            continue
        for j in range(i + 1, min(i + 9, n)):
            a = add_imm(struct.unpack_from('<I', blob, j * 4)[0])
            if a and a[1] == rd and (target + a[0]) in targets:
                print('ref to %#x at %s %#x' % (target + a[0], name, vmaddr + i * 4))
                break
PY
echo "ARMCPU_VALIDATE_FIND_DONE"
