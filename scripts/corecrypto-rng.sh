#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/corecrypto-rng.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

FEED="$HOME/UniXNU/out/feeds/corecrypto-2023-5ef10490"
echo "== where the message lives =="
grep -rn "Kernel POST Failed" "$FEED" 2>/dev/null | head -5
echo
F=$(grep -rln "Kernel POST Failed" "$FEED" 2>/dev/null | head -1)
echo "file: $F"
[ -n "$F" ] && sed -n '1,120p' "$F"
echo "CORECRYPTO_RNG_DONE"
