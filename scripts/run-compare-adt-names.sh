#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/compare-adt-names.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

PL="$HOME/UniXNU/out/chenfeng/payload/payload.img"
rm -f /tmp/cf.adt
MTOOLS_SKIP_CHECK=1 mcopy -i "$PL" ::/EFI/UniXNU/Payloads/kernel.macho.adt /tmp/cf.adt 2>/dev/null
ls -l /tmp/cf.adt "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho.adt" 2>/dev/null
python3 "$W/scripts/compare-adt-names.py" \
  "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho.adt" /tmp/cf.adt 2>&1 | head -80
echo "COMPARE_ADT_NAMES_DONE"
