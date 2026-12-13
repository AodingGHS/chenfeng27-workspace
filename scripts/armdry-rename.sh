#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/armdry-rename.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cp -f "$W/out/Mu-chenfeng-fastboot.img" "$W/out/Mu-chenfeng-armdry.img"
sha256sum "$W/out/Mu-chenfeng-armdry.img"
ls -l "$W/out/Mu-chenfeng-armdry.img" "$W/out/Mu-chenfeng-crumb.img"
echo "ARMDRY_RENAME_DONE"
