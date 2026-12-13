#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/archive-config.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== chenfeng .config archive-related =="
grep -n -i "archive\|CORECRYPTO\|AES" "$HOME/UniXNU/out/chenfeng/.config" | head -20
echo
echo "== qemu .config archive-related =="
grep -n -i "archive\|CORECRYPTO\|AES" "$HOME/UniXNU/out/qemu/.config" | head -20
echo
echo "== how the driver reads archives (source) =="
grep -rn "archives" "$HOME/UniXNU/unixnu/"*.py 2>/dev/null | head -20
echo
echo "== board schema versions =="
grep -rn "schema" "$HOME/UniXNU/scripts/"*.py 2>/dev/null | grep -i "board\|version" | head -10
echo "ARCHIVE_CONFIG_DONE"
