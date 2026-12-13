#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/darwinboot-verify.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
B="$HOME/mu-silicium/Build/chenfengPkg/RELEASE_CLANGPDB/AARCH64/DarwinBootPkg"
echo "=== build outputs ==="
find "$B" -name '*.dll' -o -name '*.efi' -o -name '*.obj' 2>/dev/null | head
echo
echo "=== strings in the driver binary ==="
for f in $(find "$B" -name '*.dll' -o -name '*.efi' 2>/dev/null | head -3); do
  echo "--- $f ($(stat -c %s "$f") bytes)"
  strings "$f" | grep -i "bootonce\|DARWINBOOT: misc\|partition info" | head
done
echo
echo "=== is the FD updated? ==="
ls -l "$HOME/mu-silicium/Mu-chenfeng.img" "$W/out/Mu-chenfeng-crumb.img" "$W/out/Mu-chenfeng-fastboot.img"
sha256sum "$HOME/mu-silicium/Mu-chenfeng.img" "$W/out/Mu-chenfeng-crumb.img"
echo "DARWINBOOT_VERIFY_DONE"
