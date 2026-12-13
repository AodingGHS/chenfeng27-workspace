#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/post-caller.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
llvm-nm --numeric-sort "$K" 2>/dev/null > /tmp/k.nm
python3 - <<'EOF'
addr = 0xfffffff0079fc91c
sym = []
for line in open("/tmp/k.nm"):
    p = line.split()
    if len(p) < 3: continue
    try: a = int(p[0], 16)
    except ValueError: continue
    sym.append((a, p[2]))
best = None
for a, n in sym:
    if a <= addr: best = (a, n)
    else: break
print(f"{addr:#x} -> {best[1]} + {addr-best[0]:#x}")
EOF
echo
echo "== the panic call site =="
llvm-objdump -d --no-show-raw-insn --start-address=0xfffffff0079fc8b0 --stop-address=0xfffffff0079fc980 "$K" 2>/dev/null | tail -30
echo "POST_CALLER_DONE"
