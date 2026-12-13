#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-anchors.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
echo "=== msr SCTLR_EL1 sites in the entry body ==="
llvm-objdump -d --start-address=0xfffffff00742605c --stop-address=0xfffffff00742705c "$N" 2>/dev/null \
  | grep -n "msr.*SCTLR_EL1" 
echo
echo "=== b common_start / Lbootstrap_tables_ready area ==="
llvm-objdump -d --start-address=0xfffffff00742605c --stop-address=0xfffffff00742705c "$N" 2>/dev/null \
  | grep -E "common_start|bootstrap_tables_ready|dsb|b\t0xfffffff00742" | head -20
echo "CRUMB_ANCHORS_DONE"
