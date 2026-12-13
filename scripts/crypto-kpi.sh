#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crypto-kpi.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== files under bsd/dev/crypto =="
ls "$X/bsd/dev/crypto" 2>/dev/null | head -20
echo
echo "== crypto_find_alg definitions/callers in XNU =="
grep -rn "crypto_find_alg" "$X/bsd" "$X/libkern" "$X/osfmk" 2>/dev/null | head -10
echo
echo "== crypto_register definitions =="
grep -rn "^crypto_register\|crypto_register(" "$X/bsd" 2>/dev/null | head -10
echo "CRYPTO_KPI_DONE"
