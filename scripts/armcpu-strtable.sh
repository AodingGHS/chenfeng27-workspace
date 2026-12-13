#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-strtable.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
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

def foff(va):
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if vmaddr <= va < vmaddr + filesize:
            return fileoff + (va - vmaddr)
    raise SystemExit('no map')

page = 0xfffffff005289000
blob = data[foff(page):foff(page) + 0x900]
i = 0
while i < len(blob):
    if 32 <= blob[i] < 127:
        j = i
        while j < len(blob) and 32 <= blob[j] < 127:
            j += 1
        s = blob[i:j].decode()
        print('%#06x (page+%#06x): %s' % (page + i, i, s))
        i = j
    else:
        i += 1
PY
echo "ARMCPU_STRTABLE_DONE"
