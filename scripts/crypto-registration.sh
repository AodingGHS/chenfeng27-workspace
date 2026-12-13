#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/crypto-registration.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

X="$HOME/UniXNU/out/chenfeng/tree"
echo "===== 1. the build guard that blocked the workaround ====="
grep -n -B10 -A6 "requires the real source provider" "$X/scripts/build-xnu-4k-baseline.sh" | head -40
echo
echo "===== 2. who calls register_crypto_functions in XNU ====="
grep -rn "register_crypto_functions" "$X/.cache/xnu-work" --include=*.c --include=*.cpp --include=*.h | head -10
echo
echo "===== 3. what the corecrypto archives contain ====="
ls -l "$X/build/corecrypto-2023/" 2>/dev/null
for a in "$X"/build/corecrypto-2023/*.a; do
  printf '%-70s ' "$(basename "$a")"
  if nm "$a" 2>/dev/null | grep -q "register_crypto_functions"; then echo "HAS register_crypto_functions"; else echo "-"; fi
done
echo
echo "===== 4. does the archive carry a constructor ====="
for a in "$X"/build/corecrypto-2023/*.a; do
  echo "-- $(basename "$a")"
  nm "$a" 2>/dev/null | grep -i -E "init_array|ccaes_init|cc_init|corecrypto_init" | head -5
done
echo "CRYPTO_REGISTRATION_DONE"
