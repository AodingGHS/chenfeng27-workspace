#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/find-msg2.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

cd "$HOME/mu-silicium" || exit 1
echo "== grep in Mu_Basecore / Common/Mu / QcomPkg =="
grep -rn "Failed to find an operating system" Mu_Basecore Common Silicon 2>/dev/null | grep -v openssl | head -10
echo "== who prints it? context =="
f=$(grep -rl "Failed to find an operating system" Mu_Basecore Common Silicon 2>/dev/null | grep -v openssl | head -1)
echo "file: $f"
[ -n "$f" ] && grep -n -B8 -A20 "Failed to find an operating system" "$f" | head -60
echo "FIND2_DONE"
