#!/usr/bin/env bash
export LANG=C.UTF-8
LOG="/mnt/e/新建文件夹 (2)/build-logs/debug-build.log"
mkdir -p "$(dirname "$LOG")"
exec > >(tee "$LOG") 2>&1

GW=$(ip route | awk '/^default/ {print $3; exit}')
export http_proxy="http://$GW:7890" https_proxy="http://$GW:7890"

cd "$HOME/mu-silicium" || exit 1
. .venv/bin/activate

echo "== DEBUG build =="
python3 build_uefi.py -d chenfeng -r DEBUG 2>&1 | tail -45
echo "DEBUG_RC=${PIPESTATUS[0]}"
echo "== artifacts =="
ls -l Build/chenfengPkg/DEBUG_CLANGPDB/FV/SILICIUM_UEFI.fd Mu-chenfeng.img 2>&1
echo "DEBUG_DONE"
