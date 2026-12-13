#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/cf-screen2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
rm -f /tmp/screen-k.macho /tmp/screen-k.adt
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho /tmp/screen-k.macho 2>/dev/null
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho.adt /tmp/screen-k.adt 2>/dev/null
cp -f /tmp/screen-k.macho "$ESP/EFI/UniXNU/Payloads/kernel.macho"
cp -f /tmp/screen-k.adt "$ESP/EFI/UniXNU/Payloads/kernel.macho.adt"
cp -f /tmp/chenfeng-trust.bundle "$ESP/EFI/UniXNU/Payloads/kernel.macho.trustcache"
ls -l "$ESP/EFI/UniXNU/Payloads/"

python3 "$W/scripts/cf-screen.py"
echo "rc=$?"
ls -l "$HOME/cf-panic.ppm" 2>/dev/null
echo "CF_SCREEN2_DONE"
