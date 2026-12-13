#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/example-device.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU" || exit 1
echo "===== examples/device/board.toml ====="
cat examples/device/board.toml
echo
echo "===== examples/device/configs/example_defconfig ====="
cat examples/device/configs/example_defconfig
echo
echo "===== examples/device/feeds.toml ====="
cat examples/device/feeds.toml
echo
echo "===== our chenfeng board.toml (first 60) ====="
sed -n '1,60p' "$HOME/UniXNU-chenfeng/board.toml"
echo "EXAMPLE_DEVICE_DONE"
