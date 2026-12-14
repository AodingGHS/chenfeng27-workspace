#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/menu-schema.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
P="$HOME/UniXNU/package/UniXNUPkg"
echo "=== UniXNU.c entry/type handling ==="
grep -n -i 'type\|action\|entry\|loader\|boot' "$P/Application/UniXNU/UniXNU.c" 2>/dev/null | grep -iE '"action"|"loader"|"kernel"|"boot"|type.*=|Action|Entry' | head -30
echo
echo "=== Config.c: type strings it accepts ==="
grep -n -i '"action"\|"loader"\|"kernel"\|"boot"\|"image"\|AsciiStrCmp.*Type\|Entry.*Type' "$P/Library/UniXNULib/Config.c" 2>/dev/null | head -20
echo
echo "=== the Qemu test unixnu.toml (reference schema) ==="
cat "$P/Test/Qemu/esp/EFI/UniXNU/unixnu.toml" 2>/dev/null | head -40
echo
echo "=== UniXNU.c: how the loader/kernel is started ==="
grep -n -i 'LoadImage\|StartImage\|loader\|kernel\|UniXNULoader\|DarwinBoot' "$P/Application/UniXNU/UniXNU.c" 2>/dev/null | head -20
echo "MENU_SCHEMA_DONE"
