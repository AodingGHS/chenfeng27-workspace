#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/collect-debug.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
W="/mnt/e/新建文件夹 (2)"
cp "$HOME/mu-silicium/Mu-chenfeng.img" "$W/out/Mu-chenfeng-debug.img"
cp "$HOME/mu-silicium/Build/chenfengPkg/DEBUG_CLANGPDB/FV/SILICIUM_UEFI.fd" "$W/out/SILICIUM_UEFI_debug.fd"
ls -l "$W/out"
echo "COLLECT_DEBUG_DONE"
