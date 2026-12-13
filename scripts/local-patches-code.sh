#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/local-patches-code.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

S="$HOME/UniXNU/scripts/unixnu"
echo "== files mentioning local_patches =="
grep -rln "local_patches\|local-patches" "$S" 2>/dev/null | head -5
echo
echo "== how local patches are merged =="
grep -rn "local_patches\|local-patches" "$S"/*.py 2>/dev/null | head -20
echo "LOCAL_PATCHES_CODE_DONE"
