#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/makedt-dram.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

F="$HOME/UniXNU/scripts/qemu-entry/make-dt.py"
echo "== dram / memory handling in make-dt.py =="
grep -n -i "dram\|memory-map\|owned\|mem_base\|0x40000000\|ram" "$F" | head -40
echo
echo "== how make-dt describes the memory map =="
grep -n -B3 -A12 "memory-map" "$F" | head -60
echo "MAKEDT_DRAM_DONE"
