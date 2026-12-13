#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fastboot-inspect5.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
M="$HOME/mu-silicium"
P="$M/Platforms/Xiaomi/chenfengPkg"
echo "=== DarwinBoot.inf location ==="
find "$M" -name 'DarwinBoot.inf' -not -path '*/Build/*' 2>/dev/null | head
echo
echo "=== PartitionInfo header ==="
find "$M/Mu_Basecore" "$M/Common" -name 'PartitionInfo.h' 2>/dev/null | head
grep -rn "gEfiPartitionInfoProtocolGuid" "$M/Mu_Basecore/MdePkg/Include/Protocol/PartitionInfo.h" 2>/dev/null | head -3
echo
echo "=== storage drivers in chenfeng includes ==="
grep -rn "Ufs\|UFS\|Scsi\|BlockIo" "$P/Include/DXE.inc" 2>/dev/null | head
echo
echo "=== UfsDxe WriteBlocks? ==="
for f in $(find "$M/Silicon" -name 'UfsDxe.c' 2>/dev/null); do
  echo "--- $f"
  grep -n "WriteBlocks\|ReadBlocks\|BlockIo.WriteBlocks" "$f" | head -5
done
echo "FASTBOOT_INSPECT5_DONE"
