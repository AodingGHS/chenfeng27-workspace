#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/early-init-symbol.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
Q="$HOME/UniXNU/out/qemu/kernel/kernel.macho"
C="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
HOOK_FINAL=0xfffffff004ab4ae0

echo "== is the qemu hook inside its native kernel __TEXT? =="
llvm-objdump -h "$Q" 2>/dev/null | awk '{print $2, $4, $6}' | head -8
echo
echo "== nearest symbols in the qemu kernel around the hook =="
llvm-nm --numeric-sort "$Q" 2>/dev/null > /tmp/q.nm
python3 - <<'EOF'
addr = 0xfffffff004ab4ae0
best = None
for line in open("/tmp/q.nm"):
    p = line.split()
    if len(p) < 3:
        continue
    try:
        a = int(p[0], 16)
    except ValueError:
        continue
    if a <= addr:
        best = (a, p[2])
    else:
        print("before:", hex(best[0]) if best else "-", best[1] if best else "-", "offset", hex(addr - best[0]) if best else "-")
        print("after :", hex(a), p[2])
        break
EOF
echo "EARLY_INIT_SYMBOL_DONE"
