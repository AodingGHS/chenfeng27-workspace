#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fastboot-inspect4.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
M="$HOME/mu-silicium"
P="$M/Platforms/Xiaomi/chenfengPkg"
echo "=== symlinks / dirs in the workspace root ==="
ls -la "$M" | grep -i "darwin\|unixnu\|Drivers"
echo
echo "=== Include/DXE.inc: disk drivers ==="
grep -n "Partition\|Fat\|Disk\|Ufs\|Scsi" "$P/Include/DXE.inc" 2>/dev/null | head -20
echo
echo "=== Include/APRIORI.inc ==="
grep -n "Partition\|Fat\|Disk\|Ufs" "$P/Include/APRIORI.inc" 2>/dev/null | head
echo
echo "=== the FDF drivers list around the disk entries ==="
grep -n "Fat\|Partition\|Ufs\|BlockIo\|DiskIo" "$P/chenfeng.fdf" | head
echo
echo "=== where the build found DarwinBootPkg ==="
grep -rn "DarwinBootPkg" "$M/Conf" 2>/dev/null | head
echo "FASTBOOT_INSPECT4_DONE"
