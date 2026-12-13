#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armcpu-prop-table.log"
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

def va_of(off):
    for name, vmaddr, vmsize, fileoff, filesize in segs:
        if fileoff <= off < fileoff + filesize:
            return vmaddr + (off - fileoff)
    return None

page = 0xfffffff005289000
# the property names, in the order they appear in the string table
names = {}
for label, off in (('reg', None), ('reg-private', None), ('l2-access-penalty', None),
                   ('cluster-type', None), ('l2-cache-id', 0xde9), ('l3-cache-id', 0xe08),
                   ('l2-cache-size', 0xe14), ('l3-cache-size', 0xe22),
                   ('no-aic-ipi-required', 0xe30)):
    if off is not None:
        names[label] = page + off

# fill the missing ones by scanning the string table backwards
blob = data[0xa5d000:0xa5d000 + 0xf00]
i = 0
found = []
while i < len(blob):
    if 32 <= blob[i] < 127:
        j = i
        while j < len(blob) and 32 <= blob[j] < 127:
            j += 1
        found.append((page + i, blob[i:j].decode()))
        i = j
    else:
        i += 1
print('=== candidate property names in the table ===')
for va, s in found:
    if s in ('reg', 'reg-private', 'l2-access-penalty', 'cluster-type', 'l2-cache-id',
             'l3-cache-id', 'l2-cache-size', 'l3-cache-size', 'no-aic-ipi-required', 'cpu-id'):
        print('  %#x  %s' % (va, s))
        names[s] = va

print()
print('=== pointer search: is there a {name, size} table? ===')
for label, va in names.items():
    needle = struct.pack('<Q', va)
    hits = []
    o = data.find(needle)
    while o >= 0 and len(hits) < 4:
        hits.append(o)
        o = data.find(needle, o + 1)
    for o in hits:
        around = struct.unpack_from('<8Q', data, o)
        print('  %-20s ptr at %#x (%s): %s' % (label, o, va_of(o), ['%#x' % v for v in around]))
    if not hits:
        print('  %-20s no 8-byte pointer found' % label)
PY
echo "ARMCPU_PROP_TABLE_DONE"
