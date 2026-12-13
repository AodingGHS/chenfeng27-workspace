#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/chenfeng-halt.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
llvm-nm --numeric-sort "$K" 2>/dev/null > /tmp/kc.nm
python3 - <<'EOF'
addr = 0xfffffff007413fa4
sym = []
for line in open("/tmp/kc.nm"):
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
echo "== disassembly around the halt =="
llvm-objdump -d --no-show-raw-insn --start-address=0xfffffff007413f60 --stop-address=0xfffffff007413fd0 "$K" 2>/dev/null | tail -22
echo "CHENFENG_HALT_DONE"
