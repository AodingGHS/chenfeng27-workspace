#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/compare-adt-names2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
python3 scripts/qemu-entry/make-dt.py --armvirt --armcpu --smp 2 \
  --owned-memory-size 0x20000000 --trust-cache \
  --output /tmp/qemu.adt 2>&1 | tail -2
ls -l /tmp/qemu.adt /tmp/cf.adt
python3 "$W/scripts/compare-adt-names.py" /tmp/qemu.adt /tmp/cf.adt 2>&1 | head -80
echo "COMPARE_ADT_NAMES2_DONE"
