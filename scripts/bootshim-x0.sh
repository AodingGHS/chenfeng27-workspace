#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/bootshim-x0.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/mu-silicium" || exit 1
echo "== BootShim.S: what goes into x0 for the FD =="
grep -n "x0\|KERNEL_HEADER\|launch\|br \|blr" BootShim/BootShim.S | head -40

echo
echo "== mu-silicium SEC: where the entry arg HOB is written =="
grep -rn "DAEE82E6-8090-4E72-BFB9-78C13CD4E359\|EntryArg\|x0" Silicon/Silicium/SiliciumPkg/Sec/*.c 2>/dev/null | head -15

echo
echo "== UniXNU menu status lines =="
grep -rn "initrd\|payload" "$HOME/UniXNU/package/UniXNUPkg/Library/UniXNULib/Ui.c" "$HOME/UniXNU/package/UniXNUPkg/Library/UniXNULib/Main.c" 2>/dev/null | head -20
echo "BOOTSHIM_X0_DONE"
