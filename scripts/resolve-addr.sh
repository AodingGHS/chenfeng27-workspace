#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/resolve.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
llvm-nm --numeric-sort "$K" 2>/dev/null > /tmp/kernel.nm

resolve() {
  python3 - "$1" <<'PYEOF'
import sys
addr = int(sys.argv[1], 16)
best = None
for line in open("/tmp/kernel.nm"):
    parts = line.split()
    if len(parts) < 3:
        continue
    try:
        a = int(parts[0], 16)
    except ValueError:
        continue
    if a <= addr:
        best = (a, parts[2], parts[1])
    else:
        break
if best:
    print(f"  0x{addr:016x} -> {best[1]} + 0x{addr-best[0]:x}  ({best[2]})")
else:
    print(f"  0x{addr:016x} -> (no symbol)")
PYEOF
}

for a in 0xfffffff0079d8c64 0xfffffff0079d7b98 0xfffffff0079f1238 0xfffffff007276b2c 0xfffffff0072a1a84; do
  resolve $a
done
echo
echo "== strings at the data-looking addresses =="
python3 - <<'PYEOF'
import subprocess
K = "/home/sx/UniXNU/out/chenfeng/kernel/kernel.macho"
for addr in ("0xfffffff00707d58c", "0xfffffff007049936", "0xfffffff0078c6238"):
    out = subprocess.run(["llvm-objdump", "--section=__cstring", "-s", K], capture_output=True, text=True)
    print(addr)
PYEOF
echo "RESOLVE_DONE"
