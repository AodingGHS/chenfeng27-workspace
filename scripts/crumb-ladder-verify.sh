#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-ladder-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
echo "=== symbols ==="
llvm-nm --defined-only "$N" 2>/dev/null | grep -E " (_start|_start_first_cpu|_common_start)$"
echo
echo "=== crumb prologues in the built object ==="
python3 - "$N" <<'PY'
import struct, sys, pathlib
data = pathlib.Path(sys.argv[1]).read_bytes()
for name, pat in (('A  mov x9, x0 ', struct.pack('<2I', 0xAA0003E9, 0xF940152A)),
                  ('B/C mov x9, x20', struct.pack('<2I', 0xAA1403E9, 0xF940152A))):
    hits, at = [], data.find(pat)
    while at >= 0:
        hits.append(at)
        at = data.find(pat, at + 1)
    print('%s : %d hit(s) at file offsets %s' % (name, len(hits), [hex(h) for h in hits]))
PY
echo
echo "=== sites in the payload image ==="
python3 - "$HOME/UniXNU/out/chenfeng/payload/payload.img" "$N" <<'PY'
import struct, sys, pathlib
img = pathlib.Path(sys.argv[1]).read_bytes()
noctf = pathlib.Path(sys.argv[2]).read_bytes()
for name, pat in (('A', struct.pack('<2I', 0xAA0003E9, 0xF940152A)),
                  ('B/C', struct.pack('<2I', 0xAA1403E9, 0xF940152A))):
    hits, at = [], img.find(pat)
    while at >= 0:
        hits.append(at)
        at = img.find(pat, at + 1)
    print('%s: %d hit(s) in payload.img at %s' % (name, len(hits), [hex(h) for h in hits]))
cave = struct.pack('<3I', 0xF9401401, 0xF9401C02, 0xF9402403)
hits, at = [], img.find(cave)
while at >= 0:
    hits.append(at)
    at = img.find(cave, at + 1)
print('stage-1 cave paint at %s' % [hex(h) for h in hits])
for h in hits:
    e = struct.unpack('<I', img[h-0x78:h-0x78+4])[0]
    print('   entry word %08x (branch: %s)' % (e, e >> 26 == 0x5))
PY
echo
echo "=== disassembly around each crumb ==="
llvm-objdump -d --start-address=0xfffffff00742605c --stop-address=0xfffffff00742606c "$N" 2>&1 | tail -6
echo "--- B site ---"
llvm-objdump -d --start-address=0xfffffff007426300 --stop-address=0xfffffff0074263b0 "$N" 2>&1 | tail -50
echo "CRUMB_LADDER_VERIFY_DONE"
