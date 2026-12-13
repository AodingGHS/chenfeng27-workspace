#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sym-adopt-crash.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
PC=0xfffffff007a27fe0
LR=0xfffffff0
python3 - "$K" "$(printf '%d' $PC)" <<'PY'
import subprocess, sys
kernel, pc = sys.argv[1], int(sys.argv[2])
# nearest preceding symbol
out = subprocess.run(['llvm-nm', '-n', kernel], capture_output=True, text=True).stdout
best = None
for line in out.splitlines():
    parts = line.split()
    if len(parts) < 3:
        continue
    try:
        addr = int(parts[0], 16)
    except ValueError:
        continue
    if addr <= pc and (best is None or addr > best[0]):
        best = (addr, parts[2])
if best:
    addr, name = best
    print(f'pc 0x{pc:x} -> {name} + 0x{pc - addr:x} (symbol at 0x{addr:x})')
    # also show the following symbols for range context
    nxt = None
    for line in out.splitlines():
        parts = line.split()
        if len(parts) < 3:
            continue
        try:
            a = int(parts[0], 16)
        except ValueError:
            continue
        if a > pc:
            nxt = (a, parts[2]); break
    if nxt:
        print(f'next symbol: {nxt[1]} at 0x{nxt[0]:x} (function size <= 0x{nxt[0]-addr:x})')
else:
    print('no symbol found')
PY
echo "SYM_DONE"
