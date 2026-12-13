#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/device-repo-defconfig.log"
mkdir -p "$(dirname "$LOG")"
exec >"$LOG" 2>&1
cd "$HOME/UniXNU" || exit 1
for d in UniXNU-chenfeng27 UniXNU-chenfeng27-probe; do
  echo "=== $d ==="
  ./unixnu defconfig chenfeng27_defconfig -D "$W/device-repos/$d" 2>&1 | tail -12
  echo "exit=$?"
  echo
done
echo "DEVICE_REPO_DEFCONFIG_DONE"
