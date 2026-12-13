#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/ramdisk-src.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/mu-silicium" || exit 1
echo "== FrameBufferSerialPortLib present? =="
ls Silicon/Silicium/SiliciumPkg/Library/ | grep -i -E "framebuffer|serial" 
echo
echo "== RamDiskDxe: where does it get the initrd =="
grep -n "initrd\|Initrd\|HOB\|Hob\|chosen\|Fdt" "$HOME/UniXNU/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c" | head -30
echo
echo "== its log lines =="
grep -rn "UNIXNURAMDISK\|DEBUG ((\|Print (" "$HOME/UniXNU/package/UniXNUPkg/Driver/UniXNURamDiskDxe/UniXNURamDiskDxe.c" | head -20
echo
echo "== menu payload status line source =="
grep -rn "payload:" "$HOME/UniXNU/package/UniXNUPkg/Library/UniXNULib/"*.c | head -10
echo "RAMDISK_SRC_DONE"
