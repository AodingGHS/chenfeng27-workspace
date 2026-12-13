#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/manifest-props.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== qemu ADT tool mentions =="
grep -n -i "manifest\|amnm\|nonce\|defaults" "$HOME/UniXNU-qemu/scripts/make-qemu-adt.py" 2>/dev/null | head -15
echo
echo "== chenfeng ADT tool mentions =="
grep -n -i "manifest\|amnm\|nonce\|defaults" "$HOME/UniXNU-chenfeng/scripts/make-chenfeng-adt.py" 2>/dev/null | head -15
echo
echo "== the make-dt fixture node =="
grep -n -A3 -B3 "manifest-properties" "$HOME/UniXNU/scripts/qemu-entry/make-dt.py" | head -20
echo "MANIFEST_PROPS_DONE"
