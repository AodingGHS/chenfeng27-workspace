#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/sec-files.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

S="$HOME/mu-silicium/Silicon/Silicium/SiliciumPkg"
echo "===== Sec.inf ====="
cat "$S/Sec/Sec.inf"
echo
echo "===== SiliciumPkg.dec (head 60) ====="
sed -n '1,60p' "$S/SiliciumPkg.dec"
echo
echo "===== ModuleEntryPoint.S ====="
cat "$S/Sec/AArch64/ModuleEntryPoint.S"
echo
echo "===== Helper.S (tail 20) ====="
tail -20 "$S/Sec/AArch64/Helper.S"
echo "SEC_FILES_DONE"
