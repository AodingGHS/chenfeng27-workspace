#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fastboot-inspect3.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
M="$HOME/mu-silicium"
P="$M/Platforms/Xiaomi/chenfengPkg"
echo "=== chenfeng.dsc includes ==="
grep -n "include\|!include" "$P/chenfeng.dsc" | head -20
echo
echo "=== chenfeng.fdf includes ==="
grep -n "include\|!include" "$P/chenfeng.fdf" | head -20
echo
echo "=== where is DarwinBootPkg ==="
find "$M" -maxdepth 3 -type d -name 'DarwinBootPkg' 2>/dev/null | head
ls -l "$M" | head -20
echo
echo "=== disk drivers in the FDF (grep Disk/Fat/Partition/Ufs) ==="
grep -rn "PartitionDxe\|FatDxe\|Ufs" "$P"/*.fdf "$P"/*.dsc 2>/dev/null | head -20
echo "FASTBOOT_INSPECT3_DONE"
