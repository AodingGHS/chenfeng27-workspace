#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bsdinit-calls.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
llvm-nm -n --defined-only "$N" > "$W/build-logs/run/nm6.txt" 2>/dev/null
python3 - "$W/build-logs/run/nm6.txt" <<'PY'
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
i = bisect.bisect_right(addrs, 0xfffffff007000000)
print('total symbols:', len(sym))
PY
echo
echo "=== calls inside _bsd_init, in order ==="
llvm-objdump -d --disassemble-symbols=_bsd_init "$N" 2>/dev/null > "$W/build-logs/run/bsdinit.s"
grep -n "bl\s" "$W/build-logs/run/bsdinit.s" | head -80
echo "BSDINIT_CALLS_DONE"
