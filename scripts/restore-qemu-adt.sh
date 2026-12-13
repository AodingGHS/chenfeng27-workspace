#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/restore-qemu-adt.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

ESP="$HOME/qemu-esp"
cd "$HOME/UniXNU" || exit 1
python3 scripts/qemu-entry/make-dt.py --armvirt --armcpu --smp 2 \
  --owned-memory-size 0x20000000 \
  --output "$ESP/EFI/UniXNU/Payloads/kernel.macho.adt" 2>&1 | tail -2
rm -f "$ESP/EFI/UniXNU/Payloads/kernel.macho.trustcache"
cp -f "$HOME/UniXNU/out/chenfeng/kernel/kernel.macho" "$ESP/EFI/UniXNU/Payloads/kernel.macho"
ls -l "$ESP/EFI/UniXNU/Payloads/"
echo "RESTORE_QEMU_ADT_DONE"
