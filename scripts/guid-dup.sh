#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/guid-dup.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

echo "== search GUID 6b38f7b4 in UniXNU =="
grep -rin "6b38f7b4" "$HOME/UniXNU" --include=*.inf --include=*.dec --include=*.dsc 2>/dev/null | head -10
echo "== in mu-silicium =="
grep -rin "6b38f7b4" "$HOME/mu-silicium" --include=*.inf --include=*.dec --include=*.dsc 2>/dev/null | grep -v "^.*Build/" | head -10
echo "== FVMAIN.inf entries (33rd and 98th) =="
awk 'NR>=1 {print NR": "$0}' "$HOME/mu-silicium/Build/chenfengPkg/RELEASE_CLANGPDB/FV/FVMAIN.inf" | sed -n '25,40p;90,105p'
echo "GUID_DUP_DONE"
