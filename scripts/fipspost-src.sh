#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fipspost-src.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

FEED="$HOME/UniXNU/out/feeds/corecrypto-2023-5ef10490"
F=$(grep -rln "^fipspost_post(" "$FEED" --include=*.c | head -1)
echo "impl: $F"
grep -n -A60 "^fipspost_post(" "$F" | head -80
echo "FIPSPOST_SRC_DONE"
