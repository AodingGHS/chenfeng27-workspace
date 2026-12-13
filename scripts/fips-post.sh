#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fips-post.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

T="$HOME/UniXNU/out/chenfeng/tree"
echo "== where the POST panic string lives =="
grep -rn "Kernel POST Failed" "$T" --include=*.c --include=*.cpp --include=*.h --include=*.s 2>/dev/null | head -5
echo
echo "== corecrypto source dirs =="
ls -d "$T"/build/corecrypto-2023/include 2>/dev/null
find "$T" -maxdepth 3 -type d -name "*corecrypto*" 2>/dev/null | head -10
echo
echo "== ccpost entry points in the kernel image =="
export PATH="/opt/unixnu-linux/bin:$PATH"
llvm-nm "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" 2>/dev/null | grep -i "ccpost\|fips" | head -20
echo "FIPS_POST_DONE"
