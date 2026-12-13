#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/unixnu-help.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
for sub in payload bootimg kernel firmware ipsw status; do
  echo "===== unixnu $sub --help ====="
  ./unixnu "$sub" --help 2>&1 | head -40
  echo
done
echo "== linux toolchain script =="
ls scripts/linux 2>/dev/null
sed -n '1,40p' scripts/linux/setup-toolchain.py 2>/dev/null
echo "UNIXNU_HELP_DONE"
