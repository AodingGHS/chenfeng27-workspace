#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/install-defconfig.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

W="/mnt/e/新建文件夹 (2)"
mkdir -p "$HOME/UniXNU-chenfeng/configs"
cp "$W/chenfeng-mu/configs/chenfeng_defconfig" "$HOME/UniXNU-chenfeng/configs/chenfeng_defconfig"
echo "installed:"
ls -l "$HOME/UniXNU-chenfeng/configs"
echo "content head:"
head -5 "$HOME/UniXNU-chenfeng/configs/chenfeng_defconfig"
echo "INSTALL_DEFCONFIG_DONE"
