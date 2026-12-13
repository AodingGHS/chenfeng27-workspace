#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/fastboot-inspect.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
echo "=== DarwinBoot copies ==="
ls -l "$HOME/UniXNU/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c" 2>/dev/null
ls -l "$HOME/chenfeng-local/drivers/DarwinBoot/DarwinBootPkg/Driver/DarwinBoot.c" 2>/dev/null
ls -l "$HOME/mu-silicium/DarwinBootPkg/Driver/DarwinBoot/DarwinBoot.c" 2>/dev/null
find "$HOME/mu-silicium" -name 'DarwinBoot.c' -not -path '*/Build/*' 2>/dev/null | head
echo
echo "=== how build_uefi.py pulls drivers ==="
grep -n "DarwinBoot\|drivers\|UniXNU" "$HOME/mu-silicium/build_uefi.py" | head -20
echo
echo "=== PartitionDxe / PartitionInfo in the platform ==="
grep -rn "PartitionDxe\|PartitionInfo" "$HOME/mu-silicium/Platforms" "$HOME/mu-silicium/Silicon" 2>/dev/null | head -10
echo
echo "=== UFS write support in the firmware ==="
grep -rln "UfsWrite\|WriteBlocks" "$HOME/mu-silicium/Silicon" "$HOME/mu-silicium/Platforms" 2>/dev/null | head -10
echo "FASTBOOT_INSPECT_DONE"
