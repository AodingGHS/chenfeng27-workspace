#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/bootmenu-schema.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== unixnu.toml parser in Mu / handoff ==="
grep -rln 'unixnu.toml\|UNIXNU.TOML\|BootArgs\|kernel_args' "$W/chenfeng-mu" "$W/chenfeng-handoff" 2>/dev/null | head -10
echo
echo "=== entry/action/type schema references ==="
grep -rn 'action\|kernel_args\|boot_args\|BootArgs\|entry' "$W/chenfeng-handoff" --include=*.c --include=*.h 2>/dev/null | grep -iE 'kernel_args|boot_args|action.*boot|type.*boot' | head -15
echo
echo "=== the existing payload/unixnu.toml (menu schema sample) ==="
cat "$W/payload/unixnu.toml" 2>/dev/null
echo
echo "=== DarwinBoot protocol struct (BootArgs field) ==="
grep -rn -B 3 -A 12 'BootArgs' "$W/chenfeng-handoff/DarwinBootPkg/Include/Protocol/UniXNULoader.h" 2>/dev/null | head -30
echo "BOOTMENU_SCHEMA_DONE"
