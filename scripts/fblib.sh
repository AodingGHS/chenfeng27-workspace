#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/fblib.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/mu-silicium/Silicon/Silicium/SiliciumPkg/Library/FrameBufferSerialPortLib/FrameBufferSerialPortLib.c"
echo "== exported functions =="
grep -n "^SerialPort\|^EFIAPI\|^VOID\|^UINTN\|^BOOLEAN" "$F" | head -30
echo
echo "== SerialPortWrite body =="
sed -n "/SerialPortWrite/,/^}/p" "$F" | head -60
echo
echo "== where the cursor lives =="
grep -n "Cursor\|static\|STATIC" "$F" | head -20
echo "FBLIB_DONE"
