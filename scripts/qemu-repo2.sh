#!/usr/bin/env bash
export LANG=C.UTF-8
W="/mnt/e/新建文件夹 (2)"
LOG="$W/build-logs/qemu-repo2.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

cd "$HOME/UniXNU-qemu" || exit 1
echo "== board.toml: payload / boot section =="
sed -n '/^\[payload\]/,/^\[firmware\]/p' board.toml | head -60
echo
echo "== board.toml tail =="
sed -n '/^\[firmware\]/,$p' board.toml | head -40
echo
echo "== qemu_defconfig =="
cat configs/qemu_defconfig
echo "QEMU_REPO2_DONE"
