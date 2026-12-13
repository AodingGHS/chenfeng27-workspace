#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/partitioninfo-hdr.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
sed -n '1,80p' "$HOME/mu-silicium/Mu_Basecore/MdePkg/Include/Protocol/PartitionInfo.h"
echo "PARTITIONINFO_HDR_DONE"
