#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/uefi-bootimg-check.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1

echo "=== Mu checkout bootimg resources ==="
ls -l "$W/chenfeng-mu/Resources/Scripts/mkbootimg.py" "$W/chenfeng-mu/Resources/Configs/" 2>/dev/null | head -10
echo
echo "=== firmware volume candidates ==="
ls -l "$W/out/SILICIUM_UEFI.fd" 2>/dev/null
sha256sum "$W/out/SILICIUM_UEFI.fd" 2>/dev/null
echo
echo "=== the freshest DarwinBoot.efi from the UEFI build ==="
ls -l "$W/build-logs/chenfeng-ios27-cpu/DarwinBoot.efi" 2>/dev/null
sha256sum "$W/build-logs/chenfeng-ios27-cpu/DarwinBoot.efi" 2>/dev/null
echo
echo "=== board firmware config ==="
grep -n -A 8 '\["firmware"\]' "$W/device-repos/UniXNU-chenfeng27/board.toml" | head -12
echo
echo "=== can unixnu build bootimg run? (help) ==="
cd "$HOME/UniXNU-fork" && ./unixnu bootimg --help 2>&1 | head -20
echo "UEFI_BOOTIMG_CHECK_DONE"
