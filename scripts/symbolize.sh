#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/symbolize.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
K="$HOME/UniXNU/out/chenfeng/kernel/kernel.macho"
NM=/usr/bin/llvm-nm
PC=0xfffffff007a25bf0
LR=0xfffffff007a25bc4
echo "kernel: $(sha256sum "$K" | cut -c1-16)"
$NM -n --defined-only "$K" 2>/dev/null | awk -v pc=$PC 'BEGIN{p=strtonum(pc)} {a=strtonum("0x"$1); if (a<=p) {name=$3; addr=a}} END{printf "pc %x -> %s + 0x%x\n", p, name, p-addr}'
$NM -n --defined-only "$K" 2>/dev/null | awk -v pc=$LR 'BEGIN{p=strtonum(pc)} {a=strtonum("0x"$1); if (a<=p) {name=$3; addr=a}} END{printf "lr %x -> %s + 0x%x\n", p, name, p-addr}'
echo "SYMBOLIZE_DONE"
