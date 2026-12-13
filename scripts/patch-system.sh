#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/patch-system.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== main repo patches dir =="
ls "$HOME/UniXNU/patches" 2>/dev/null | head -15
echo "count:"; ls "$HOME/UniXNU/patches" 2>/dev/null | wc -l
echo
echo "== device repo patches? =="
ls "$HOME/UniXNU-chenfeng/patches" 2>/dev/null | head -5 || echo "no device patches dir"
echo
echo "== how the build applies patches (script) =="
grep -rn "patches" "$HOME/UniXNU/out/chenfeng/tree/scripts/build-xnu-4k-baseline.sh" 2>/dev/null | head -10
echo "PATCH_SYSTEM_DONE"
