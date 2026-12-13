#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/integrate.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate
python3 "/mnt/e/新建文件夹 (2)/scripts/integrate-unixnu.py" "$HOME/mu-silicium"
echo "rc=$?"
echo "== dsc tail =="
tail -25 Platforms/Xiaomi/chenfengPkg/chenfeng.dsc
echo "== fdf around new INFs =="
grep -n -B2 -A8 "UniXNU" Platforms/Xiaomi/chenfengPkg/chenfeng.fdf | head -30
echo "== packages path =="
grep -n -A6 "Silicium-ACPI/Silicon/Qualcomm" Platforms/Xiaomi/chenfengPkg/DeviceBuild.py
echo "INTEGRATE_DONE"
