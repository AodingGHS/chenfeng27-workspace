#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/miscprobe-copy.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cp -f "$W/out/Mu-chenfeng-fastboot.img" "$W/out/Mu-chenfeng-miscprobe.img"
sha256sum "$W/out/Mu-chenfeng-miscprobe.img"
ls -l "$W/out/Mu-chenfeng-miscprobe.img"
echo "MISCPROBE_COPY_DONE"
