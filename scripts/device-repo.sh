#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/device-repo.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
python3 "$W/scripts/make-device-repo.py" "$HOME/UniXNU-peridot" "$HOME/UniXNU-chenfeng"
echo "rc=$?"

echo "== board.toml key lines =="
grep -n "name\|soc\|description\|kit\|config\|dsc\|fd =\|volume\|size_mib\|dram_size\|title\|defines\|ENABLE_SECUREBOOT\|DEVICE_MODEL" "$HOME/UniXNU-chenfeng/board.toml" | head -30

echo "== generate the chenfeng ADT =="
cd "$HOME/UniXNU-chenfeng" || exit 1
python3 scripts/make-chenfeng-adt.py 2>&1 | tail -5
ls -l build/chenfeng/boot/ 2>&1
echo "== compare with peridot's ADT =="
ls -l "$HOME/UniXNU-peridot/build/peridot/boot/kernel.macho.adt" 2>&1
echo "DEVICE_REPO_DONE"
