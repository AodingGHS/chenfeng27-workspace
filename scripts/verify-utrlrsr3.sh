#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/verify-utrlrsr3.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
echo "=== boot args present in the binary (proves this build carries the probes) ==="
strings -a "$K" | grep -E '^native-ufs-(reset|regdump|pwr-sweep|doorbell|dma-bias)$' | sort -u
echo
echo "=== stores to 0x5c / 92 across the whole kernel (may take a minute) ==="
llvm-objdump -d "$K" 2>/dev/null > /tmp/kernel.dis
grep -c '' /tmp/kernel.dis
grep -n -E 'str[[:space:]]+w[0-9]+, \[x[0-9]+, #0x5c\]' /tmp/kernel.dis | head -6
grep -n -E 'str[[:space:]]+w[0-9]+, \[x[0-9]+, #92\]' /tmp/kernel.dis | head -6
echo "VERIFY_UTRLRSR3_DONE"
