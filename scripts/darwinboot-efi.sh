#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-efi.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU-qemu/scripts/build-darwinboot-efi.py"
echo "== edk2 discovery in build-darwinboot-efi.py =="
grep -n "EDK2\|edk2\|feeds\|refer" "$F" | head -20
echo
echo "== how it builds (head) =="
sed -n '1,50p' "$F"
echo "DARWINBOOT_EFI_DONE"
