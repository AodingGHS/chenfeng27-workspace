#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-kc-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - "$HOME/UniXNU/out/ipsw/21H461/kernelcache.decompressed" <<'PY'
import pathlib, struct, sys

data = pathlib.Path(sys.argv[1]).read_bytes()
needle = b'CPU configuration in device tree is invalid'
off = data.find(needle)
print('string found in kernelcache at file offset %#x' % off if off >= 0 else 'string NOT found')

# parse the outer / fileset headers to map file offsets to VAs
def headers(base):
    magic, cputype, cpusub, filetype, ncmds, sizeofcmds, flags, res = struct.unpack_from('<8I', data, base)
    return magic, filetype, ncmds

def segments(base):
    magic, filetype, ncmds = headers(base)
    at = base + 32
    segs = []
    for _ in range(ncmds):
        cmd, size = struct.unpack_from('<2I', data, at)
        if cmd == 0x19:
            name = data[at+8:at+24].rstrip(b'\0').decode()
            vmaddr, vmsize, fileoff, filesize = struct.unpack_from('<4Q', data, at+24)
            segs.append((name, vmaddr, vmsize, fileoff, filesize))
        at += size
    return segs, filetype, ncmds

segs, filetype, ncmds = segments(0)
print('outer: filetype %d ncmds %d segments %d' % (filetype, ncmds, len(segs)))
for s in segs:
    print('   %-22s va=%#x vmsize=%#x fileoff=%#x filesize=%#x' % s)

def va_of(off, segs):
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if fileoff <= off < fileoff + filesize:
            return vmaddr + (off - fileoff), name
    return None, None

va, seg = va_of(off, segs)
print('string VA = %#x in %s' % (va, seg) if va else 'no mapping')
PY
echo "ARMCPU_KC_CHECK_DONE"
