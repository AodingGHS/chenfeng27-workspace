#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-grep.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="/home/sx/UniXNU-chenfeng/scripts/make-chenfeng-adt.py"
grep -n 'cluster-type' "$F" | head -3
grep -n 'l2-cache-id' "$F" | head -3
grep -n 'l2-cache-size' "$F" | head -3
grep -n 'l2-access-penalty' "$F" | head -3
echo "---- context ----"
awk '/def cpu_nodes/,/^def /' "$F" | head -40
