#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/callchain.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
llvm-nm --numeric-sort "$K" 2>/dev/null > /tmp/k.nm
python3 - <<'EOF'
addrs = [0xfffffff00740dfd4, 0xfffffff00740d5d8, 0xfffffff0073e42ac,
         0xfffffff0079d0b24, 0xfffffff0072c0648]
sym = []
for line in open("/tmp/k.nm"):
    p = line.split()
    if len(p) < 3:
        continue
    try:
        a = int(p[0], 16)
    except ValueError:
        continue
    sym.append((a, p[2]))

def resolve(addr):
    best = None
    for a, n in sym:
        if a <= addr:
            best = (a, n)
        else:
            break
    return f"{best[1]} + {addr - best[0]:#x}" if best else "?"

for a in addrs:
    print(f"{a:#018x} -> {resolve(a)}")
EOF
echo
echo "== disassembly of the frame that made the NULL call =="
llvm-objdump -d --no-show-raw-insn --start-address=0xfffffff00740df90 --stop-address=0xfffffff00740e000 "$K" 2>/dev/null | tail -20
echo "CALLCHAIN_DONE"
