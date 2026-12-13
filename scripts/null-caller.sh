#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/null-caller.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
llvm-nm --numeric-sort "$K" 2>/dev/null > /tmp/kc4.nm
python3 - <<'EOF'
addrs = [0xfffffff0079ec6bc, 0xfffffff0079ec6a0]
sym = []
for line in open("/tmp/kc4.nm"):
    p = line.split()
    if len(p) < 3: continue
    try: a = int(p[0], 16)
    except ValueError: continue
    sym.append((a, p[2]))
def resolve(addr):
    best = None
    for a, n in sym:
        if a <= addr: best = (a, n)
        else: break
    return f"{best[1]}+{addr-best[0]:#x}" if best else "?"
for a in addrs:
    print(f"{a:#018x} -> {resolve(a)}")
EOF
echo
echo "== instructions around the NULL call =="
llvm-objdump -d --no-show-raw-insn --start-address=0xfffffff0079ec680 --stop-address=0xfffffff0079ec6e0 "$K" 2>/dev/null | tail -22
echo "NULL_CALLER_DONE"
