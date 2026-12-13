#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crumb-probe10.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
U="$HOME/UniXNU"
echo "=== zzz / chenfeng patches ==="
ls -la "$U/patches/xnu" | grep -i "zzz\|chenfeng"
echo
echo "=== who applies patches/xnu ==="
grep -rn "patches/xnu" "$U/scripts" --include='*.sh' --include='*.py' | head -20
echo
echo "=== build-xnu scripts ==="
ls "$U/scripts" | grep -i "build-xnu\|tree\|patch"
echo
echo "=== grep boot-progress ==="
grep -rn "boot-progress" "$U/scripts" | head -20
echo "CRUMB_PROBE10_DONE"
