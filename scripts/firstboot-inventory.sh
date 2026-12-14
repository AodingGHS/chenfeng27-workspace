#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/firstboot-inventory.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
F="$HOME/UniXNU-fork"

echo "=== dt.generate signature + ADT writing ==="
grep -n -A 20 '^def generate' "$F/scripts/unixnu/devicetree.py" 2>/dev/null | head -30
echo
echo "=== how kernel.macho.adt / adt file is produced (grep .adt) ==="
grep -rn '\.adt' "$F/scripts/unixnu" 2>/dev/null | head -15
echo
echo "=== payload.py vendor_boot / compression ==="
grep -n 'vendor_boot\|ramdisk_compression\|uefi-chunks\|uefi_chunks\|avb\|AVB\|footer\|dtb' "$F/scripts/unixnu/payload.py" 2>/dev/null | head -30
echo
echo "=== supported ramdisk compression values ==="
grep -rn 'uefi-chunks\|ramdisk_compression\|gzip\|lz4\|lzma' "$F/scripts/unixnu/payload.py" 2>/dev/null | head -15
echo
echo "=== current payload/unixnu.toml ==="
cat "$W/payload/unixnu.toml" 2>/dev/null
echo
echo "=== vendor_boot stock image ==="
ls -l "$W/cf/restore/vendor_boot-stock.img" "$W/out"/*vendor_boot* 2>/dev/null | head -5
echo "FIRSTBOOT_INVENTORY_DONE"
