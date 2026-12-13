#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/adt-copy.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
cd "$HOME/UniXNU-chenfeng" || exit 1
python3 scripts/make-chenfeng-adt.py \
  --output "$W/out/kernel.macho.adt" \
  --dram-size 0x200000000 --owned-memory-size 0x200000000 \
  --chip-id 8015 --cpu-regs 0,0x100,0x200,0x300,0x400,0x500,0x600,0x700 \
  --psci-method smc 2>&1 | tail -3
ls -l "$W/out/kernel.macho.adt"
echo "ADT_COPY_DONE"
