#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fault2-symbols2.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
llvm-nm -n --defined-only "$N" > "$W/build-logs/run/nm.txt" 2>/dev/null
python3 - "$W/build-logs/run/nm.txt" <<'PY'
import bisect, pathlib, sys
sym = []
for line in pathlib.Path(sys.argv[1]).read_text().splitlines():
    parts = line.split()
    if len(parts) != 3:
        continue
    try:
        sym.append((int(parts[0], 16), parts[2]))
    except ValueError:
        pass
sym.sort()
addrs = [a for a, _ in sym]

def where(va, label):
    i = bisect.bisect_right(addrs, va) - 1
    if i < 0:
        print('%s %#x -> ?' % (label, va)); return
    a, n = sym[i]
    print('%s %#x -> %s +%#x' % (label, va, n, va - a))

PC  = 0xfffffff0078ecf58
FAR = 0xfffffff0071d5718
LR  = 0xfffffff004ab161c
X16 = 0xfffffff0078ecf4c
for va, label in ((PC, 'pc '), (FAR, 'far'), (LR, 'lr '), (X16, 'x16')):
    where(va, label)
print()
print('symbols parsed:', len(sym))
PY
echo "FAULT2_SYMBOLS2_DONE"
