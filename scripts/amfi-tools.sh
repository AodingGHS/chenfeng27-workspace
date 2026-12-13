#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/amfi-tools.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== scripts mentioning AMFI =="
ls "$HOME/UniXNU/scripts" | grep -i amfi | head -20
echo "== tree scripts mentioning AMFI =="
ls "$HOME/UniXNU/out/chenfeng/tree/scripts" | grep -i amfi | head -20
echo "== prelink kit: how early_security_init is validated/used =="
grep -rn "early_security_init" "$HOME/UniXNU/out/chenfeng/tree/kits/NativePrelink"/*.py 2>/dev/null | head -10
echo "AMFI_TOOLS_DONE"
