#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/sha2-source.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree/.cache/xnu-work"
echo "== sha2.c: SHA512_Init and the CORECRYPTO14 branch =="
grep -n "SHA512_Init\|XNU_SOURCE_CORECRYPTO14\|g_crypto_funcs" "$X/libkern/crypto/sha2.c" | head -30
echo
echo "== which file defines SHA512_Init in our kernel? =="
grep -rn "SHA512_Init" "$X/libkern" --include=*.c | head -10
echo
echo "== callers of register_and_init_prng =="
grep -rn "register_and_init_prng" "$X" --include=*.c --include=*.cpp | head -10
echo "SHA2_SOURCE_DONE"
