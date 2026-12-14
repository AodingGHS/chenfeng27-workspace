#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/uefi-resources.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
for d in /home/sx/mu-silicium /home/sx/chenfeng-local/main/mu /home/sx/chenfeng-local/memreview.2FYwjRXN/mu; do
  echo "=== $d ==="
  ls "$d/Resources/Configs/" 2>/dev/null | head -5
  if [ -f "$d/Resources/Scripts/mkbootimg.py" ]; then echo "  mkbootimg: yes"; else echo "  mkbootimg: no"; fi
  if [ -d "$d/Platforms/Xiaomi/chenfengPkg" ]; then echo "  chenfengPkg: yes"; else echo "  chenfengPkg: no"; fi
done
echo
echo "=== chenfeng-local checkouts ==="
ls -d /home/sx/chenfeng-local/*/ 2>/dev/null | head -8
echo "UEFI_RESOURCES_DONE"
