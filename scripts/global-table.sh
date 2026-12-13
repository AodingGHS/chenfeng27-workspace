#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/global-table.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

export PATH="/opt/unixnu-linux/bin:$PATH"
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
llvm-nm --numeric-sort "$K" 2>/dev/null > /tmp/k.nm
python3 - <<'EOF'
def resolve(addr):
    best = None
    for line in open("/tmp/k.nm"):
        p = line.split()
        if len(p) < 3: continue
        try: a = int(p[0], 16)
        except ValueError: continue
        if a <= addr: best = (a, p[2], p[1])
        else: break
    return f"0x{addr:x} -> {best[1]} + 0x{addr-best[0]:x} ({best[2]})" if best else "none"

for a in (0xfffffff0071b46e8, 0xfffffff0071b4000):
    print(resolve(a))
EOF
echo
echo "== ccdigest / corecrypto init symbols =="
llvm-nm "$K" 2>/dev/null | grep -i -E "ccdigest_init|corecrypto_init|cc_init|_SHA512_Init|register_crypto|ccdigest_disable" | head -15
echo
echo "== is the table referenced in code we can find =="
llvm-objdump -d "$K" 2>/dev/null | grep -c "0xfffffff0071b46e8"
echo "GLOBAL_TABLE_DONE"
