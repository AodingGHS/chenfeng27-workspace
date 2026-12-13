#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-pool-sites.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
export PATH="/opt/unixnu-linux/bin:$PATH"
N="$HOME/UniXNU/out/chenfeng/tree/build/xnu/ios-obj/DEVELOPMENT_ARM64_BCM2837/mach.development.bcm2837.unstripped.noctf"
for va in 0xfffffff0074362dc 0xfffffff00743633c 0xfffffff007436448; do
  end=$(printf '0x%x' $((va + 0x30)))
  echo "=== $va ==="
  llvm-objdump -d --start-address=$va --stop-address=$end "$N" 2>/dev/null | tail -14
done
echo "CRUMB_POOL_SITES_DONE"
