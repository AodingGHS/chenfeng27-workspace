#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/hob-check.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/mu-silicium" || exit 1
echo "== does Mu-Silicium create the UniXNU entry-arg HOB? =="
grep -rn "DAEE82E6\|0xDAEE82E6\|EntryArg" --include=*.c --include=*.h --include=*.S . 2>/dev/null | grep -v "^./Build/" | head -10
echo
echo "== SEC sources =="
ls Silicon/Silicium/SiliciumPkg/Sec/
echo
echo "== how SEC passes the FDT (grep fdt/dtb/x0) =="
grep -rn "Fdt\|Dtb\|DTB\|x0\|EntryPoint" Silicon/Silicium/SiliciumPkg/Sec/*.c Silicon/Silicium/SiliciumPkg/Sec/*.h 2>/dev/null | head -25
echo "HOB_CHECK_DONE"
