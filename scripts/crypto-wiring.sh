#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crypto-wiring.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree"
echo "== who assigns g_crypto_funcs / provides crypto_functions_t =="
grep -rn "g_crypto_funcs\s*=" "$X/.cache/xnu-work" --include=*.c --include=*.cpp | head -10
grep -rln "crypto_functions_t" "$X/.cache/xnu-work" --include=*.h --include=*.c | head -10
echo
echo "== the corecrypto recipe: what it builds and whether it injects registration =="
grep -n "register_crypto\|crypto_functions\|bootstrap" "$X/scripts/build-corecrypto-14.py" | head -20
echo
echo "== does the kernel call any crypto init during bsd_init? =="
grep -rn "register_crypto\|corecrypto" "$X/.cache/xnu-work/bsd/bsd_init.c" 2>/dev/null | head -10
echo
echo "== the bootstrap switch values in our config =="
grep -n "CRYPTO_BOOTSTRAP\|SOURCE_CORECRYPTO" "$HOME/UniXNU-chenfeng/configs/chenfeng_defconfig"
echo "CRYPTO_WIRING_DONE"
