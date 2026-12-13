#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/adt-keys.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1
python3 "$W/scripts/adt-keys.py" "$HOME/UniXNU/out/chenfeng/payload/stage/EFI/UniXNU/Payloads/kernel.macho.adt" 2>/dev/null || \
python3 "$W/scripts/adt-keys.py" "$HOME/qemu-esp/EFI/UniXNU/Payloads/kernel.macho.adt"
echo "ADT_KEYS_DONE"
