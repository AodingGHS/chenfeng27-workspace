#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/collect-diag.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
W="/mnt/e/新建文件夹 (2)"
cp "$HOME/mu-silicium/Mu-chenfeng.img" "$W/out/Mu-chenfeng-diag.img"
cp "$HOME/mu-silicium/Build/chenfengPkg/RELEASE_CLANGPDB/FV/SILICIUM_UEFI.fd" "$W/out/SILICIUM_UEFI_diag.fd"
ls -l "$W/out/Mu-chenfeng-diag.img" "$W/out/SILICIUM_UEFI_diag.fd"
echo "COLLECT_DIAG_DONE"
