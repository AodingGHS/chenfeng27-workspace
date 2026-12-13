#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-verify2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
python3 - "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" \
         "$HOME/UniXNU/out/chenfeng/payload/payload.img" \
         "$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf" <<'PY'
import hashlib, pathlib, struct, sys
sys.path.insert(0, '/home/sx/UniXNU/out/chenfeng/tree/kits/NativePrelink')
import native_prelink as np

ENTRY = 0xfffffff007424488          # _start:  b start_first_cpu
FIRST = 0xfffffff00742605c          # start_first_cpu: crumb, from llvm-nm
PRE, PAYLOAD, NOCTF = (pathlib.Path(p) for p in sys.argv[1:4])


def region(path, va, size):
    data = path.read_bytes()
    meta = np.macho(data)
    off = np.backed_offset(meta['segments'], va, size, len(data))
    return data[off:off+size]


print('=== prelinked kernel %s' % hashlib.sha256(PRE.read_bytes()).hexdigest()[:16])
print('   _start            : %08x  (b start_first_cpu = 140006f5)' % struct.unpack('<I', region(PRE, ENTRY, 4))[0])
print('   start_first_cpu   : ' + ' '.join('%08x' % w for w in struct.unpack('<8I', region(PRE, FIRST, 32))))

noctf = region(NOCTF, FIRST, 0x40)
print('   built object crumb: ' + ' '.join('%08x' % w for w in struct.unpack('<8I', noctf[:32])))
print('   prelinked == built: %s' % (region(PRE, FIRST, 0x40) == noctf))

print()
print('=== payload.img %s (%d bytes)' % (hashlib.sha256(PAYLOAD.read_bytes()).hexdigest()[:16], PAYLOAD.stat().st_size))
img = PAYLOAD.read_bytes()

crumb = noctf[:64]
hits = []
at = img.find(crumb)
while at >= 0 and len(hits) < 5:
    hits.append(at)
    at = img.find(crumb, at + 1)
print('   crumb sequence found at file offsets: %s' % [hex(h) for h in hits])

cave = struct.pack('<3I', 0xF9401401, 0xF9401C02, 0xF9402403)   # stage-1 blue band paint
hits = []
at = img.find(cave)
while at >= 0 and len(hits) < 5:
    hits.append(at)
    at = img.find(cave, at + 1)
print('   stage-1 cave found at: %s' % [hex(h) for h in hits])
for h in hits:
    before = struct.unpack('<I', img[h-0x78:h-0x78+4])[0]
    print('      cave %#x: entry word at cave-0x78 = %08x (b to cave+? = %s)' % (h, before, 'yes' if before & 0xFC000000 == 0x14000000 else 'NO'))

# the crumb must sit exactly 0xBD4 after the entry inside the image
if hits:
    pass
PY
echo "CRUMB_VERIFY2_DONE"
