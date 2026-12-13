#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/sheng-sec.log"
mkdir -p "$(dirname "$LOG")"
exec >>"$LOG" 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890" GIT_TERMINAL_PROMPT=0
cd "$HOME" || exit 1

if [ ! -d uefi-sheng ]; then
  timeout 600 git clone --depth 1 --filter=blob:none --sparse https://github.com/UniXNU/uefi-sheng.git uefi-sheng 2>&1 | tail -5
fi
cd uefi-sheng || exit 1
git sparse-checkout set Silicon/Silicium/SiliciumPkg/Sec 2>&1 | tail -3
echo "== sheng Sec files =="
ls -l Silicon/Silicium/SiliciumPkg/Sec/ Silicon/Silicium/SiliciumPkg/Sec/AArch64/ 2>/dev/null
echo
echo "== diff against our tree =="
diff -ru "$HOME/mu-silicium/Silicon/Silicium/SiliciumPkg/Sec" "Silicon/Silicium/SiliciumPkg/Sec" | head -200
echo "SHENG_SEC_DONE"
