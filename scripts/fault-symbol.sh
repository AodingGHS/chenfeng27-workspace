#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fault-symbol.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
llvm-nm --numeric-sort "$K" 2>/dev/null > /tmp/k.nm
python3 - <<'EOF'
addr = 0xfffffff0078c6238
best = None
for line in open("/tmp/k.nm"):
    p = line.split()
    if len(p) < 3: continue
    try: a = int(p[0], 16)
    except ValueError: continue
    if a <= addr: best = (a, p[2], p[1])
    else: break
print(f"faulting PC 0x{addr:x} -> {best[1]} + 0x{addr-best[0]:x} ({best[2]})")
EOF
echo
echo "== disassembly around the faulting instruction =="
llvm-objdump -d --no-show-raw-insn --start-address=0xfffffff0078c61f0 --stop-address=0xfffffff0078c6270 "$K" 2>/dev/null | tail -25
echo "FAULT_SYMBOL_DONE"
