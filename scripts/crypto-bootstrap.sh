#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crypto-bootstrap.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

T="$HOME/UniXNU/out/chenfeng/tree"
echo "== XNU_CRYPTO_BOOTSTRAP handling in the kernel build =="
grep -n -B4 -A16 "CRYPTO_BOOTSTRAP" "$T/scripts/build-xnu-4k-baseline.sh" | head -60
echo
echo "== docs mention of crypto bootstrap =="
grep -rn "crypto_bootstrap\|CRYPTO_BOOTSTRAP" "$HOME/UniXNU/docs" 2>/dev/null | head -10
echo "CRYPTO_BOOTSTRAP_DONE"
