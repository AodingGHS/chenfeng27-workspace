#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fault3-resolve.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
llvm-nm -n --defined-only "$N" > "$W/build-logs/run/nm5.txt" 2>/dev/null
python3 - "$W/build-logs/run/nm5.txt" <<'PY'
import bisect, pathlib, sys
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

def where(va, label):
    i = bisect.bisect_right(addrs, va) - 1
    a, n = sym[i]
    print('%-4s %#x = %s +%#x' % (label, va, n, va - a))

where(0xfffffff00731e1c8, 'pc ')
where(0xfffffff00731e0d4, 'lr ')
where(0xfffffff007172f9c, 'far')
where(0xfffffff00731e0c8, 'x28')
PY
echo
echo "=== disassembly around pc ==="
llvm-objdump -d --start-address=0xfffffff00731e1a0 --stop-address=0xfffffff00731e1f0 "$N" 2>&1 | tail -25
echo "FAULT3_RESOLVE_DONE"
