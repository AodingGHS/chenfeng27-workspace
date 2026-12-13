#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/amfi-null-sites.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work/bsd/kern/kern_trustcache.c"
echo "== all amfi NULL handling in kern_trustcache.c =="
grep -n "amfi == NULL\|amfi interface\|amfi->TrustCache" "$F" | head -20
echo
echo "== line count =="
wc -l "$F"
echo "AMFI_NULL_SITES_DONE"
