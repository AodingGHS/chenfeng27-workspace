#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-pool-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
A="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/osfmk/DEVELOPMENT/assym.s"
echo "=== BOOTSTRAP_TABLE_BYTES ==="
grep -n "BOOTSTRAP_TABLE_BYTES" "$A"
python3 - <<'PY'
print('expected 34 pages = %#x' % (34 * 4096))
PY
echo
echo "=== crumb sites in the kernel object ==="
llvm-objdump -d --start-address=0xfffffff007426000 --stop-address=0xfffffff007426a00 "$N" 2>/dev/null \
  | grep -E "mov	x9, x0$|mov	x9, x20$|bootstrap_tables|msr	SCTLR"
echo
echo "=== the pool guard (add x6, x25, #0x22, lsl #12) ==="
llvm-objdump -d --start-address=0xfffffff007426000 --stop-address=0xfffffff007426a00 "$N" 2>/dev/null \
  | grep -E "add	x6, x25|cmp	x4, x6|b.hs" | head
echo
echo "=== crumb prologues ==="
python3 - "$N" "$HOME/UniXNU/out/chenfeng/payload/payload.img" <<'PY'
import struct, sys, pathlib
VAS = {'A  mov x9, x0 ': struct.pack('<2I', 0xAA0003E9, 0xF940152A),
       'B/C/D mov x9, x20': struct.pack('<2I', 0xAA1403E9, 0xF940152A)}
for path in sys.argv[1:]:
    data = pathlib.Path(path).read_bytes()
    print('---', pathlib.Path(path).name)
    for name, pat in VAS.items():
        hits, at = [], data.find(pat)
        while at >= 0:
            hits.append(hex(at))
            at = data.find(pat, at + 1)
        print('   %-18s %d hit(s) %s' % (name, len(hits), hits))
PY
echo "CRUMB_POOL_VERIFY_DONE"
